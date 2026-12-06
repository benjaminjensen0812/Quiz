begin;

-- Keep each player’s own errors, but pass the turn after a wrong answer.
create or replace function public.submit_route_country(p_room_id uuid,p_round integer,p_answer text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare game public.party_games%rowtype; rr private.route_rounds%rowtype; guess text; remainder text[];
  player uuid:=auth.uid(); solo boolean; error_count integer; next_player uuid; winner uuid; reached boolean;
begin
  if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable'; end if;
  if p_answer is null or char_length(btrim(p_answer)) not between 1 and 64 then raise exception 'rare_answer_length'; end if;
  select * into game from public.party_games where room_id=p_room_id for update;
  if not found or game.round_number<>p_round or game.phase<>'guessing' or game.quiz_type<>'shortest-route' then raise exception 'globe_round_closed'; end if;
  select * into strict rr from private.route_rounds where room_id=p_room_id and round_number=p_round for update;
  if rr.turn_player<>player then raise exception 'party_turn_changed'; end if;
  select is_solo into strict solo from private.geography_games where room_id=p_room_id;
  guess := private.match_quiz_answer(p_answer, 'country');
  if not exists (select 1 from private.globe_map_countries where code = guess) then guess := null; end if;
  if guess is not null then remainder:=private.route_shortest_path(guess,rr.destination); end if;
  if guess is null or guess=any(rr.path) or not exists(select 1 from private.route_borders b where
    (b.first_country=rr.path[cardinality(rr.path)] and b.second_country=guess) or
    (b.second_country=rr.path[cardinality(rr.path)] and b.first_country=guess))
    or (not solo and (remainder is null or cardinality(rr.path)+cardinality(remainder)<>cardinality(rr.optimum))) then
    error_count:=coalesce((rr.errors->>player::text)::integer,0)+1;
    update private.route_rounds set errors=jsonb_set(errors,array[player::text],to_jsonb(error_count),true),
      last_error=player::text,
      turn_player=case when not solo and error_count<3 then coalesce(private.next_quiz_player(p_room_id,player),player) else turn_player end where room_id=p_room_id and round_number=p_round;
    if not solo and error_count>=3 then
      update private.globe_players set lives=lives-1,lost_life=true where room_id=p_room_id and player_id=player;
      if (select count(*) from private.globe_players where room_id=p_room_id and lives>0)=1 then
        select player_id into winner from private.globe_players where room_id=p_room_id and lives>0;
      end if;
      update public.party_games set phase=case when winner is null then 'results' else 'finished' end,
        winner_id=winner,deadline=case when winner is null then clock_timestamp() else null end,revision=revision+1 where room_id=p_room_id;
    else update public.party_games set revision=revision+1 where room_id=p_room_id; end if;
    return jsonb_build_object('valid',false);
  end if;
  next_player := private.next_quiz_player(p_room_id,player);
  reached := guess=rr.destination or (solo and exists (select 1 from private.route_borders b where
    (b.first_country=least(guess,rr.destination) and b.second_country=greatest(guess,rr.destination))));
  update private.route_rounds set path=case when reached and guess<>rr.destination then array_append(array_append(path,guess),rr.destination) else array_append(path,guess) end,
    contributors=case when reached and guess<>rr.destination then array_append(array_append(contributors,player),null::uuid) else array_append(contributors,player) end,
    turn_player=coalesce(next_player,player),last_error=null where room_id=p_room_id and round_number=p_round;
  update public.party_games set phase=case when reached then 'results' else 'guessing' end,
    deadline=case when reached then clock_timestamp() else deadline end,revision=revision+1 where room_id=p_room_id;
  return jsonb_build_object('valid',true);
end;
$$;

create or replace function private.top10_error(p_room_id uuid,p_round integer,p_player uuid,p_timeout boolean) returns void language plpgsql set search_path='' as $$
declare n integer; winner uuid; other uuid;
begin
 update private.top10_rounds set errors=jsonb_set(errors,array[p_player::text],to_jsonb(coalesce((errors->>p_player::text)::integer,0)+1),true) where room_id=p_room_id and round_number=p_round returning (errors->>p_player::text)::integer into n;
 if n>=3 then
  update private.globe_players set lives=lives-1,lost_life=true where room_id=p_room_id and player_id=p_player;
  if (select count(*) from private.globe_players where room_id=p_room_id and lives>0)=1 then select player_id into winner from private.globe_players where room_id=p_room_id and lives>0; end if;
  update public.party_games set phase=case when winner is null then 'results' else 'finished' end,winner_id=winner,deadline=case when winner is null then clock_timestamp() else null end,revision=revision+1 where room_id=p_room_id;
 else
  other:=private.next_quiz_player(p_room_id,p_player);
  update private.top10_rounds set turn_player=coalesce(other,p_player) where room_id=p_room_id and round_number=p_round;
  update public.party_games set deadline=clock_timestamp()+interval '30 seconds',revision=revision+1 where room_id=p_room_id;
 end if;
end; $$;

commit;
