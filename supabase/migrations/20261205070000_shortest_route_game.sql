begin;

create table private.route_rounds (
  room_id uuid not null references public.party_games(room_id) on delete cascade,
  round_number integer not null,
  destination text not null references private.globe_map_countries(code),
  path text[] not null,
  contributors uuid[] not null default '{}',
  optimum text[] not null,
  turn_player uuid not null,
  errors jsonb not null default '{}',
  last_error text,
  primary key (room_id, round_number)
);
alter table private.route_rounds enable row level security;
revoke all on private.route_rounds from public, anon, authenticated;

alter function private.open_geography_round(uuid, integer) rename to open_geography_round_original;
create function private.open_geography_round(p_room_id uuid, p_round integer)
returns void language plpgsql set search_path = '' as $$
declare start_code text; end_code text; best text[]; first_player uuid; i integer;
begin
  if random() >= 1.0 / 3.0 then
    perform private.open_geography_round_original(p_room_id, p_round);
    return;
  end if;
  for i in 1..100 loop
    select c.code into start_code from private.globe_map_countries c
      where exists (select 1 from private.route_borders b where c.code in (b.first_country,b.second_country)) order by random() limit 1;
    select c.code into end_code from private.globe_map_countries c
      where c.code <> start_code and exists (select 1 from private.route_borders b where c.code in (b.first_country,b.second_country)) order by random() limit 1;
    best := private.route_shortest_path(start_code, end_code);
    exit when cardinality(best) between 3 and 8;
  end loop;
  if best is null or cardinality(best) not between 3 and 8 then
    perform private.open_geography_round_original(p_room_id, p_round);
    return;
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
revoke all on function private.open_geography_round_original(uuid,integer), private.open_geography_round(uuid,integer) from public,anon,authenticated;

alter function public.get_geography_game(uuid) rename to get_geography_game_original;
alter function public.get_geography_game_original(uuid) set schema private;
create function public.get_geography_game(p_room_id uuid)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare game public.party_games%rowtype; rr private.route_rounds%rowtype; result jsonb;
begin
  if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable'; end if;
  select * into game from public.party_games where room_id=p_room_id;
  if not found or game.quiz_type <> 'shortest-route' then return private.get_geography_game_original(p_room_id); end if;
  select * into strict rr from private.route_rounds where room_id=p_room_id and round_number=game.round_number;
  select jsonb_build_object('type',game.quiz_type,'phase',game.phase,'round',game.round_number,
    'deadline',game.deadline,'server_now',clock_timestamp(),'revision',game.revision,'winner_id',game.winner_id,
    'start',rr.path[1],'destination',rr.destination,'turn_player',rr.turn_player,'last_error',rr.last_error,
    'steps',(select jsonb_agg(jsonb_build_object('code',c.code,'name',c.name_da,'lat',c.lat,'lng',c.lng,
      'player_id',rr.contributors[x.n-1], 'player_name',p.display_name) order by x.n)
      from unnest(rr.path) with ordinality x(code,n) join private.globe_map_countries c on c.code=x.code
      left join public.party_players p on p.room_id=p_room_id and p.player_id=rr.contributors[x.n-1]),
    'destination_name',(select name_da from private.globe_map_countries where code=rr.destination),
    'destination_lat',(select lat from private.globe_map_countries where code=rr.destination),
    'destination_lng',(select lng from private.globe_map_countries where code=rr.destination),
    'optimal_length',case when game.phase<>'guessing' then cardinality(rr.optimum)-2 end,
    'optimal',case when game.phase<>'guessing' then (select jsonb_agg(c.name_da order by x.n) from unnest(rr.optimum) with ordinality x(code,n) join private.globe_map_countries c on c.code=x.code) end,
    'players',(select jsonb_agg(jsonb_build_object('id',p.player_id,'name',p.display_name,'lives',g.lives,
      'lost_life',g.lost_life,'errors',coalesce((rr.errors->>p.player_id::text)::integer,0)) order by p.position)
      from public.party_players p join private.globe_players g on g.room_id=p.room_id and g.player_id=p.player_id where p.room_id=p_room_id)) into result;
  return result;
end;
$$;
revoke all on function private.get_geography_game_original(uuid), public.get_geography_game(uuid) from public,anon,authenticated;
grant execute on function public.get_geography_game(uuid) to authenticated;

create function public.submit_route_country(p_room_id uuid,p_round integer,p_answer text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare game public.party_games%rowtype; rr private.route_rounds%rowtype; guess text; remainder text[];
  player uuid:=auth.uid(); solo boolean; error_count integer; next_player uuid; winner uuid;
begin
  if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable'; end if;
  if p_answer is null or char_length(btrim(p_answer)) not between 1 and 64 then raise exception 'rare_answer_length'; end if;
  select * into game from public.party_games where room_id=p_room_id for update;
  if not found or game.round_number<>p_round or game.phase<>'guessing' or game.quiz_type<>'shortest-route' then raise exception 'globe_round_closed'; end if;
  select * into strict rr from private.route_rounds where room_id=p_room_id and round_number=p_round for update;
  if rr.turn_player<>player then raise exception 'party_turn_changed'; end if;
  select is_solo into strict solo from private.geography_games where room_id=p_room_id;
  select c.code into guess from private.globe_map_countries c left join private.rare_countries aliases on aliases.code=c.code
    where exists (select 1 from unnest(array_prepend(c.name_da, coalesce(aliases.aliases,'{}'::text[]))) x
      where private.rare_normalize(x)=private.rare_normalize(btrim(p_answer))) limit 1;
  if guess is not null then remainder:=private.route_shortest_path(guess,rr.destination); end if;
  if guess is null or guess=any(rr.path) or not exists(select 1 from private.route_borders b where
    (b.first_country=rr.path[cardinality(rr.path)] and b.second_country=guess) or
    (b.second_country=rr.path[cardinality(rr.path)] and b.first_country=guess))
    or remainder is null or cardinality(rr.path)+cardinality(remainder)<>cardinality(rr.optimum) then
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
  update private.route_rounds set path=array_append(path,guess),contributors=array_append(contributors,player),
    turn_player=coalesce(next_player,player),last_error=null where room_id=p_room_id and round_number=p_round;
  update public.party_games set phase=case when guess=rr.destination then 'results' else 'guessing' end,
    deadline=case when guess=rr.destination then clock_timestamp() else deadline end,revision=revision+1 where room_id=p_room_id;
  return jsonb_build_object('valid',true);
end;
$$;
revoke all on function public.submit_route_country(uuid,integer,text) from public,anon,authenticated;
grant execute on function public.submit_route_country(uuid,integer,text) to authenticated;
commit;
