begin;
alter table public.party_rooms add column starting_lives integer not null default 5 check(starting_lives between 1 and 5);
create function public.set_geography_starting_lives(p_room_id uuid,p_lives integer) returns boolean language plpgsql security definer set search_path='' as $$
begin
 if p_lives is null or p_lives not between 1 and 5 then raise exception 'geography_invalid_lives';end if;
 perform 1 from public.party_rooms where id=p_room_id and host_id=auth.uid() and category='geografi' for update;
 if not found then raise exception 'geography_host_required';end if;
 if exists(select 1 from public.party_games where room_id=p_room_id) then raise exception 'globe_game_in_progress';end if;
 update public.party_rooms set starting_lives=p_lives where id=p_room_id;return true;
end; $$;
create function private.set_initial_geography_lives() returns trigger language plpgsql set search_path='' as $$
begin
 if not coalesce((select is_solo from private.geography_games where room_id=new.room_id),false) then
  select starting_lives into new.lives from public.party_rooms where id=new.room_id;
 end if;
 return new;
end; $$;
create trigger geography_initial_lives before insert on private.globe_players for each row execute function private.set_initial_geography_lives();
create function public.host_skip_geography_round(p_room_id uuid,p_round integer) returns boolean language plpgsql security definer set search_path='' as $$
begin
 if not exists(select 1 from public.party_rooms where id=p_room_id and host_id=auth.uid() and category='geografi') then raise exception 'geography_host_required';end if;
 perform 1 from public.party_games where room_id=p_room_id and round_number=p_round and phase in ('guessing','results') for update;
 if not found or exists(select 1 from private.geography_games where room_id=p_room_id and is_solo) then return false;end if;
 perform private.open_geography_round(p_room_id,p_round+1);
 return true;
end; $$;
revoke all on function private.set_initial_geography_lives(),public.set_geography_starting_lives(uuid,integer),public.host_skip_geography_round(uuid,integer) from public,anon,authenticated;
grant execute on function public.set_geography_starting_lives(uuid,integer),public.host_skip_geography_round(uuid,integer) to authenticated;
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
 next_player:=private.next_quiz_player(p_room_id,auth.uid());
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
