begin;
create or replace function private.finish_top10_points(p_room uuid,p_round integer) returns void language plpgsql set search_path='' as $$
declare loser uuid; tied integer; winner uuid;
begin
 with ranked as (
  select g.player_id,rank() over (order by s.points,coalesce(s.best_rank,11) desc) position
  from private.globe_players g cross join lateral private.top10_player_score(p_room,p_round,g.player_id) s
  where g.room_id=p_room and g.lives>0
 ) select count(*),min(player_id::text)::uuid into tied,loser from ranked where position=1;
 if tied=1 then update private.globe_players set lives=lives-1,lost_life=true where room_id=p_room and player_id=loser and lives>0;end if;
 if (select count(*) from private.globe_players where room_id=p_room and lives>0)=1 then select player_id into winner from private.globe_players where room_id=p_room and lives>0;end if;
 update public.party_games set phase=case when winner is null then 'results' else 'finished' end,winner_id=winner,deadline=case when winner is null then clock_timestamp() else null end,revision=revision+1 where room_id=p_room and round_number=p_round and phase='guessing';
end; $$;
create or replace function private.top10_error(p_room_id uuid,p_round integer,p_player uuid,p_timeout boolean) returns void language plpgsql set search_path='' as $$
declare errors jsonb; excluded uuid[]; next_player uuid;
begin
 update private.top10_rounds r set errors=jsonb_set(r.errors,array[p_player::text],to_jsonb(coalesce((r.errors->>p_player::text)::integer,0)+1),true) where room_id=p_room_id and round_number=p_round returning r.errors into errors;
 select coalesce(array_agg(key::uuid),'{}'::uuid[]) into excluded from jsonb_each_text(errors) where value::integer>=3;
 next_player:=private.next_quiz_player(p_room_id,p_player,excluded);
 if next_player is null then perform private.finish_top10_points(p_room_id,p_round);return;end if;
 update private.top10_rounds set turn_player=next_player where room_id=p_room_id and round_number=p_round;
 update public.party_games set deadline=clock_timestamp()+interval '30 seconds',revision=revision+1 where room_id=p_room_id;
end; $$;
create or replace function public.submit_top10_answer(p_room_id uuid,p_round integer,p_answer text) returns jsonb language plpgsql security definer set search_path='' as $$
declare game public.party_games%rowtype; rr private.top10_rounds%rowtype; answer text; solo boolean; next_player uuid; parts text[]; first_code text; second_code text; replacement integer; answer_rank integer;
begin
 if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable'; end if;
 if p_answer is null or char_length(btrim(p_answer)) not between 1 and 140 then raise exception 'rare_answer_length'; end if;
 select * into game from public.party_games where room_id=p_room_id for update;
 if not found or game.quiz_type<>'top10' or game.round_number<>p_round or game.phase<>'guessing' or game.deadline<=clock_timestamp() then raise exception 'globe_round_closed'; end if;
 select * into strict rr from private.top10_rounds where room_id=p_room_id and round_number=p_round;
 if rr.turn_player<>auth.uid() then raise exception 'party_turn_changed'; end if;
 select is_solo into solo from private.geography_games where room_id=p_room_id;
 if rr.question_id like 'tenable-2026-%' and private.rare_normalize(btrim(p_answer))='congo' then return jsonb_build_object('status','ambiguous'); end if;
 if (select answer_kind from private.top10_questions where id=rr.question_id)='pair' then
  parts:=regexp_split_to_array(btrim(p_answer), '\s+og\s+|\s*[,;+&/]\s*', 'i');
  if cardinality(parts)=2 then
   if private.rare_normalize(parts[1])='congo' or private.rare_normalize(parts[2])='congo' then return jsonb_build_object('status','ambiguous');end if;
   first_code:=private.match_quiz_answer(parts[1],'country'); second_code:=private.match_quiz_answer(parts[2],'country');
   select e.code into answer from private.top10_answer_entries e where e.question_id=rr.question_id and e.code in (first_code||':'||second_code,second_code||':'||first_code) limit 1;
  end if;
 end if;
 -- Match names and aliases within this list first; only accept an unambiguous typo.
 if answer is null then select min(code) into answer from (
   select distinct e.code from private.top10_answer_entries e
   cross join lateral unnest(array_prepend(e.name,e.aliases)) n(name)
   where e.question_id=rr.question_id and private.rare_normalize(n.name)=private.rare_normalize(btrim(p_answer))
 ) exact_matches having count(*)=1; end if;
 if answer is null and (select answer_kind from private.top10_questions where id=rr.question_id)='country' then
   answer:=case when private.rare_normalize(btrim(p_answer)) in ('sydsudan','south sudan') then 'SSD' else private.match_quiz_answer(btrim(p_answer),'country') end;
 end if;
 if answer is null and char_length(private.rare_normalize(p_answer))>=5 then
   select min(code) into answer from (
     select distinct e.code from private.top10_answer_entries e
     cross join lateral unnest(array_prepend(e.name,e.aliases)) n(name)
     where e.question_id=rr.question_id and private.quiz_edit_distance_one(private.rare_normalize(n.name),private.rare_normalize(btrim(p_answer)))
   ) typo_matches having count(*)=1;
 end if;
 if answer is not null and rr.found ? answer then return jsonb_build_object('status','duplicate'); end if;
 if rr.question_id in ('tenable-2026-14','tenable-2026-19') and answer is not null and not exists(select 1 from private.top10_questions where id=rr.question_id and answer=any(coalesce(rr.answers_override,answers))) and exists(select 1 from private.top10_answer_entries where question_id=rr.question_id and code=answer) then
  select display_rank into answer_rank from private.top10_answer_entries where question_id=rr.question_id and code=answer;
  select x.n::integer into replacement from private.top10_questions q cross join lateral unnest(coalesce(rr.answers_override,q.answers)) with ordinality x(code,n)
   join private.top10_answer_entries e on e.question_id=q.id and e.code=x.code
   where q.id=rr.question_id and not (rr.found ? x.code) order by (e.display_rank=answer_rank) desc, x.n desc limit 1;
  if replacement is not null then
   rr.answers_override:=coalesce(rr.answers_override,(select answers from private.top10_questions where id=rr.question_id));
   rr.answers_override[replacement]:=answer;
   update private.top10_rounds set answers_override=rr.answers_override where room_id=p_room_id and round_number=p_round;
  end if;
 end if;
 if answer is null or not exists(select 1 from private.top10_questions where id=rr.question_id and answer=any(coalesce(rr.answers_override,answers))) then
  if not solo then perform private.top10_error(p_room_id,p_round,auth.uid(),false); end if;
  return jsonb_build_object('status','incorrect');
 end if;
 select private.next_quiz_player(p_room_id,auth.uid(),coalesce(array_agg(key::uuid) filter (where value::integer>=3),'{}'::uuid[])) into next_player from jsonb_each_text(rr.errors);
 update private.top10_rounds t set found=t.found||jsonb_build_object(answer,auth.uid()),turn_player=coalesce(next_player,auth.uid()) where room_id=p_room_id and round_number=p_round returning * into rr;
 if not solo and not (auth.uid()=any(rr.healed_players)) and (select points from private.top10_player_score(p_room_id,p_round,auth.uid()))>30 then
  update private.top10_rounds set healed_players=array_append(healed_players,auth.uid()) where room_id=p_room_id and round_number=p_round;
  update private.globe_players set lives=least(lives+1,(select starting_lives from public.party_rooms where id=p_room_id)) where room_id=p_room_id and player_id=auth.uid() and lives>0;
 end if;
 if not solo and (select count(*) from jsonb_object_keys(rr.found))=10 then
  perform private.finish_top10_points(p_room_id,p_round);
 else
  update public.party_games set phase=case when (select count(*) from jsonb_object_keys(rr.found))=10 then 'results' else 'guessing' end,deadline=case when (select count(*) from jsonb_object_keys(rr.found))=10 then clock_timestamp() when solo then clock_timestamp()+interval '100 years' else clock_timestamp()+interval '30 seconds' end,revision=revision+1 where room_id=p_room_id;
 end if;
 return jsonb_build_object('status','correct','code',answer);
end; $$;
commit;
