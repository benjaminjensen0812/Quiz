begin;
alter table private.top10_rounds add column healed_players uuid[] not null default '{}';

-- Scores come from each found answer's actual rank in this round's list.
create function private.top10_player_score(p_room uuid,p_round integer,p_player uuid)
returns table(points integer,correct_count integer,best_rank integer)
language sql stable set search_path='' as $$
 select coalesce(sum(11-x.n),0)::integer,count(*)::integer,min(x.n)::integer
 from private.top10_rounds r join private.top10_questions q on q.id=r.question_id
 cross join lateral unnest(q.answers) with ordinality x(code,n)
 where r.room_id=p_room and r.round_number=p_round and r.found->>x.code=p_player::text;
$$;

create function private.finish_top10_points(p_room uuid,p_round integer) returns void language plpgsql set search_path='' as $$
declare loser uuid; tied integer; winner uuid;
begin
 -- A shared last place after points, answer count and best rank costs no life.
 with ranked as (
  select g.player_id,rank() over (order by s.points,s.correct_count,coalesce(s.best_rank,11) desc) position
  from private.globe_players g cross join lateral private.top10_player_score(p_room,p_round,g.player_id) s
  where g.room_id=p_room and g.lives>0
 ) select count(*),min(player_id::text)::uuid into tied,loser from ranked where position=1;
 if tied=1 then update private.globe_players set lives=lives-1,lost_life=true where room_id=p_room and player_id=loser and lives>0;end if;
 if (select count(*) from private.globe_players where room_id=p_room and lives>0)=1 then
  select player_id into winner from private.globe_players where room_id=p_room and lives>0;
 end if;
 update public.party_games set phase=case when winner is null then 'results' else 'finished' end,
  winner_id=winner,deadline=case when winner is null then clock_timestamp() else null end,revision=revision+1
  where room_id=p_room and round_number=p_round and phase='guessing';
end; $$;

create or replace function public.submit_top10_answer(p_room_id uuid,p_round integer,p_answer text) returns jsonb language plpgsql security definer set search_path='' as $$
declare game public.party_games%rowtype; rr private.top10_rounds%rowtype; answer text; solo boolean; next_player uuid;
begin
 if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable'; end if;
 if p_answer is null or char_length(btrim(p_answer)) not between 1 and 140 then raise exception 'rare_answer_length'; end if;
 select * into game from public.party_games where room_id=p_room_id for update;
 if not found or game.quiz_type<>'top10' or game.round_number<>p_round or game.phase<>'guessing' or game.deadline<=clock_timestamp() then raise exception 'globe_round_closed'; end if;
 select * into strict rr from private.top10_rounds where room_id=p_room_id and round_number=p_round;
 if rr.turn_player<>auth.uid() then raise exception 'party_turn_changed'; end if;
 select is_solo into solo from private.geography_games where room_id=p_room_id;
 -- Match names and aliases within this list first; only accept an unambiguous typo.
 select min(code) into answer from (
   select distinct e.code from private.top10_answer_entries e
   cross join lateral unnest(array_prepend(e.name,e.aliases)) n(name)
   where e.question_id=rr.question_id and private.rare_normalize(n.name)=private.rare_normalize(btrim(p_answer))
 ) exact_matches having count(*)=1;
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
 if answer is null or not exists(select 1 from private.top10_questions where id=rr.question_id and answer=any(answers)) then
  if not solo then perform private.top10_error(p_room_id,p_round,auth.uid(),false); end if;
  return jsonb_build_object('status','incorrect');
 end if;
 next_player:=private.next_quiz_player(p_room_id,auth.uid());
 update private.top10_rounds t set found=t.found||jsonb_build_object(answer,auth.uid()),turn_player=coalesce(next_player,auth.uid()) where room_id=p_room_id and round_number=p_round returning * into rr;
 if not solo and not (auth.uid()=any(rr.healed_players)) and (select points from private.top10_player_score(p_room_id,p_round,auth.uid()))>30 then
  update private.top10_rounds set healed_players=array_append(healed_players,auth.uid()) where room_id=p_room_id and round_number=p_round;
  update private.globe_players set lives=least(lives+1,5) where room_id=p_room_id and player_id=auth.uid() and lives>0;
 end if;
 if not solo and (select count(*) from jsonb_object_keys(rr.found))=10 then
  perform private.finish_top10_points(p_room_id,p_round);
 else
  update public.party_games set phase=case when (select count(*) from jsonb_object_keys(rr.found))=10 then 'results' else 'guessing' end,deadline=case when (select count(*) from jsonb_object_keys(rr.found))=10 then clock_timestamp() when solo then clock_timestamp()+interval '100 years' else clock_timestamp()+interval '30 seconds' end,revision=revision+1 where room_id=p_room_id;
 end if;
 return jsonb_build_object('status','correct','code',answer);
end; $$;
-- Add point totals to the existing snapshot without exposing unrevealed answers.
alter function public.get_geography_game(uuid) rename to get_geography_game_before_top10_points;
alter function public.get_geography_game_before_top10_points(uuid) set schema private;
create function public.get_geography_game(p_room_id uuid) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare snapshot jsonb; players jsonb; round_number integer;
begin
 snapshot:=private.get_geography_game_before_top10_points(p_room_id);
 if snapshot is null or snapshot->>'type'<>'top10' then return snapshot;end if;
 round_number:=(snapshot->>'round')::integer;
 select jsonb_agg(p.player || jsonb_build_object('points',s.points,'correct_count',s.correct_count,'best_rank',s.best_rank) order by p.n) into players
 from jsonb_array_elements(snapshot->'players') with ordinality p(player,n)
 cross join lateral private.top10_player_score(p_room_id,round_number,(p.player->>'id')::uuid) s;
 return jsonb_set(snapshot,'{players}',coalesce(players,'[]'::jsonb));
end; $$;
revoke all on function private.top10_player_score(uuid,integer,uuid),private.finish_top10_points(uuid,integer),private.get_geography_game_before_top10_points(uuid),public.get_geography_game(uuid) from public,anon,authenticated;
grant execute on function public.get_geography_game(uuid) to authenticated;
commit;
