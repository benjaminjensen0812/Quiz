begin;

-- Exclude intercontinental overseas borders when drawing singleplayer routes.
create function private.route_is_local(path text[])
returns boolean language sql immutable strict set search_path = '' as $$
  select not exists (
    select 1 from generate_subscripts(path,1) i where i < cardinality(path)
      and (least(path[i],path[i+1]),greatest(path[i],path[i+1])) in
        (('CAN','DNK'),('BRA','FRA'),('FRA','SUR'))
  );
$$;
revoke all on function private.route_is_local(text[]) from public,anon,authenticated;

create or replace function private.open_geography_round(p_room_id uuid, p_round integer)
returns void language plpgsql set search_path = '' as $$
declare start_code text; end_code text; best text[]; first_player uuid; i integer; formats text[]; is_single boolean;
begin
  select selected_formats, is_solo into formats, is_single from private.geography_games where room_id = p_room_id;
  if formats is not null and not ('shortest-route' = any(formats)) then
    perform private.open_geography_round_original(p_room_id, p_round);
    return;
  end if;
  if (formats is null and random() >= 1.0 / 3.0) or (formats is not null and random() >= 1.0 / cardinality(formats)) then
    perform private.open_geography_round_original(p_room_id, p_round);
    return;
  end if;
  for i in 1..100 loop
    select c.code into start_code from private.globe_map_countries c
      where exists (select 1 from private.route_borders b where c.code in (b.first_country,b.second_country)) order by random() limit 1;
    select c.code into end_code from private.globe_map_countries c
      where c.code <> start_code and exists (select 1 from private.route_borders b where c.code in (b.first_country,b.second_country)) order by random() limit 1;
    best := private.route_shortest_path(start_code, end_code);
    exit when cardinality(best) between 3 and 8 and (not is_single or private.route_is_local(best));
  end loop;
  if best is null or cardinality(best) not between 3 and 8 or (is_single and not private.route_is_local(best)) then
    if formats = array['shortest-route']::text[] then
      start_code := 'FRA'; end_code := 'NLD';
      best := private.route_shortest_path(start_code, end_code);
    else
      perform private.open_geography_round_original(p_room_id, p_round);
      return;
    end if;
  end if;
  select p.player_id into strict first_player from public.party_players p
    join private.globe_players g on g.room_id=p.room_id and g.player_id=p.player_id
    where p.room_id=p_room_id and g.lives>0 order by p.position limit 1;
  insert into private.route_rounds(room_id,round_number,destination,path,optimum,turn_player)
    values(p_room_id,p_round,end_code,array[start_code],best,first_player);
  update private.globe_players set lat=null,lng=null,distance_m=null,lost_life=false where room_id=p_room_id;
  update public.party_games set quiz_type='shortest-route',phase='guessing',round_number=p_round,
    deadline=clock_timestamp()+interval '100 years',revision=revision+1 where room_id=p_room_id;
end;
$$;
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
      last_error=player::text where room_id=p_room_id and round_number=p_round;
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
  select p.player_id into next_player from public.party_players p join private.globe_players g on g.room_id=p.room_id and g.player_id=p.player_id
    where p.room_id=p_room_id and g.lives>0 and (solo or p.player_id<>player) order by p.position limit 1;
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
commit;
