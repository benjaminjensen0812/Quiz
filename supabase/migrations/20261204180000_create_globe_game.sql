begin;

create table public.party_games (
  room_id uuid primary key references public.party_rooms (id) on delete cascade,
  quiz_type text not null,
  phase text not null check (phase in ('guessing', 'results', 'finished')),
  round_number integer not null check (round_number > 0),
  deadline timestamptz,
  winner_id uuid,
  revision bigint not null default 1,
  foreign key (room_id, winner_id) references public.party_players (room_id, player_id),
  check ((phase = 'finished') = (deadline is null)),
  check ((phase = 'finished') = (winner_id is not null))
);

alter table public.party_games enable row level security;

create table private.globe_targets (
  country_code text primary key,
  name_da text not null,
  lat double precision not null check (lat between -90 and 90),
  lng double precision not null check (lng between -180 and 180)
);

alter table private.globe_targets enable row level security;

-- Natural Earth 5.1.1 ADM0_A3 codes, matched to public/world-countries.geojson.
insert into private.globe_targets (country_code, name_da, lat, lng) values
  ('DNK', 'Danmark', 55.967, 9.0182),
  ('SWE', 'Sverige', 65.8592, 19.0171),
  ('NOR', 'Norge', 61.3571, 9.68),
  ('FIN', 'Finland', 63.2524, 27.2764),
  ('ISL', 'Island', 64.7793, -18.6737),
  ('GBR', 'Storbritannien', 54.4027, -2.1163),
  ('IRL', 'Irland', 53.0787, -7.7986),
  ('FRA', 'Frankrig', 46.6961, 2.5523),
  ('ESP', 'Spanien', 40.091, -3.4647),
  ('PRT', 'Portugal', 39.6067, -8.2718),
  ('DEU', 'Tyskland', 50.9617, 9.6783),
  ('ITA', 'Italien', 44.7325, 11.0769),
  ('GRC', 'Grækenland', 39.4928, 21.7257),
  ('POL', 'Polen', 51.9903, 19.4905),
  ('UKR', 'Ukraine', 49.7247, 32.1409),
  ('NLD', 'Nederlandene', 52.4222, 5.6114),
  ('TUR', 'Tyrkiet', 39.3454, 34.5083),
  ('JPN', 'Japan', 36.1425, 138.4422),
  ('KOR', 'Sydkorea', 36.3849, 128.1295),
  ('CHN', 'Kina', 32.4982, 106.3373),
  ('IND', 'Indien', 22.6869, 79.3581),
  ('PAK', 'Pakistan', 29.3284, 68.5456),
  ('NPL', 'Nepal', 28.2979, 83.6399),
  ('THA', 'Thailand', 15.4597, 101.0732),
  ('VNM', 'Vietnam', 21.7154, 105.3873),
  ('IDN', 'Indonesien', -0.9544, 101.8929),
  ('PHL', 'Filippinerne', 11.198, 122.465),
  ('MNG', 'Mongoliet', 45.9975, 104.1504),
  ('KAZ', 'Kasakhstan', 49.0541, 68.6855),
  ('SAU', 'Saudi-Arabien', 23.8069, 44.6996),
  ('IRN', 'Iran', 32.1662, 54.9315),
  ('EGY', 'Egypten', 26.1862, 29.4458),
  ('MAR', 'Marokko', 31.6507, -7.1873),
  ('DZA', 'Algeriet', 27.3974, 2.8082),
  ('KEN', 'Kenya', 0.549, 37.9076),
  ('TZA', 'Tanzania', -6.0519, 34.9592),
  ('ZAF', 'Sydafrika', -29.7088, 23.6657),
  ('MDG', 'Madagaskar', -18.6283, 46.7042),
  ('CAN', 'Canada', 60.3243, -101.9107),
  ('USA', 'USA', 39.5385, -97.4826),
  ('MEX', 'Mexico', 23.92, -102.2894),
  ('CUB', 'Cuba', 21.334, -77.9759),
  ('BRA', 'Brasilien', -12.0987, -49.5594),
  ('ARG', 'Argentina', -33.5012, -64.1733),
  ('CHL', 'Chile', -38.1518, -72.3189),
  ('PER', 'Peru', -12.9767, -72.9002),
  ('COL', 'Colombia', 3.3731, -73.1743),
  ('AUS', 'Australien', -24.1295, 134.0497),
  ('NZL', 'New Zealand', -44.1, 170.2),
  ('PNG', 'Papua Ny Guinea', -5.6953, 143.9102);

create table private.globe_games (
  room_id uuid primary key references public.party_games (room_id) on delete cascade,
  country_code text not null references private.globe_targets (country_code),
  remaining text[] not null
);

alter table private.globe_games enable row level security;

create table private.globe_players (
  room_id uuid not null references private.globe_games (room_id) on delete cascade,
  player_id uuid not null,
  lives integer not null default 5 check (lives between 0 and 5),
  lat double precision check (lat between -90 and 90),
  lng double precision check (lng between -180 and 180),
  distance_m integer,
  lost_life boolean not null default false,
  primary key (room_id, player_id),
  foreign key (room_id, player_id) references public.party_players (room_id, player_id),
  check ((lat is null) = (lng is null))
);

alter table private.globe_players enable row level security;
revoke all on public.party_games, private.globe_targets, private.globe_games, private.globe_players
  from public, anon, authenticated;
grant select on public.party_games to authenticated;

create policy "Members can read their game status" on public.party_games
  for select to authenticated using (private.is_party_member(room_id));

-- Only the public status and the roster are streamed. Guesses and answers use the guarded snapshot.
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'party_games'
    ) then
      alter publication supabase_realtime add table public.party_games;
    end if;
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'party_players'
    ) then
      alter publication supabase_realtime add table public.party_players;
    end if;
  end if;
end;
$$;

create function private.globe_deck(p_previous text)
returns text[]
language plpgsql volatile
set search_path = ''
as $$
declare
  deck text[];
begin
  select array_agg(country_code order by random()) into deck from private.globe_targets;
  if cardinality(deck) > 1 and deck[1] = p_previous then
    deck[1] := deck[2];
    deck[2] := p_previous;
  end if;
  return deck;
end;
$$;

create function public.start_globe_game(p_room_id uuid)
returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  room public.party_rooms%rowtype;
  deck text[];
begin
  -- The room lock also serializes this roster snapshot with join_party.
  select * into room from public.party_rooms where id = p_room_id for update;
  if not found or room.category <> 'geografi' or room.host_id is distinct from auth.uid() then
    raise exception 'globe_host_required';
  end if;

  if exists (select 1 from public.party_games where room_id = p_room_id) then return; end if;
  if (select count(*) from public.party_players where room_id = p_room_id) < 2 then
    raise exception 'party_waiting_for_players';
  end if;

  deck := private.globe_deck(null);
  insert into public.party_games (room_id, quiz_type, round_number, phase, deadline)
  values (p_room_id, 'globe', 1, 'guessing', clock_timestamp() + interval '30 seconds');

  insert into private.globe_games (room_id, country_code, remaining)
  values (p_room_id, deck[1], deck[2:]);

  insert into private.globe_players (room_id, player_id)
  select p_room_id, player_id from public.party_players where room_id = p_room_id;
end;
$$;

create or replace function public.join_party(p_category text, p_invite_code text, p_display_name text)
returns uuid
language plpgsql security definer
set search_path = ''
as $$
declare
  player uuid := auth.uid();
  target_room uuid;
  game_phase text;
begin
  if player is null then
    raise exception 'party_auth_required' using errcode = '42501';
  end if;
  if p_display_name is null or char_length(btrim(p_display_name)) not between 1 and 32 then
    raise exception 'party_invalid_name';
  end if;

  select id into target_room from public.party_rooms
  where category = p_category and invite_code = upper(btrim(p_invite_code))
  for update;
  if not found then raise exception 'party_invalid_code'; end if;

  if exists (select 1 from public.party_players where room_id = target_room and player_id = player) then
    return target_room;
  end if;
  select phase into game_phase from public.party_games where room_id = target_room;
  if game_phase = 'finished' then raise exception 'globe_game_finished'; end if;
  if game_phase is not null then raise exception 'globe_game_in_progress'; end if;

  insert into public.party_players (room_id, player_id, display_name)
  values (target_room, player, btrim(p_display_name));
  return target_room;
end;
$$;

create function public.submit_globe_guess(p_room_id uuid, p_round integer, p_lat double precision, p_lng double precision)
returns bigint
language plpgsql security definer
set search_path = ''
as $$
declare
  game public.party_games%rowtype;
  player uuid := auth.uid();
  saved_revision bigint;
begin
  if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable'; end if;
  if p_lat is null or p_lng is null or p_lat not between -90 and 90 or p_lng not between -180 and 180 then
    raise exception 'globe_bad_coordinates';
  end if;

  select * into game from public.party_games where room_id = p_room_id and quiz_type = 'globe' for update;
  if not found or game.round_number is distinct from p_round or game.phase <> 'guessing'
    or game.deadline <= clock_timestamp() then raise exception 'globe_round_closed'; end if;

  update private.globe_players
  set lat = p_lat, lng = p_lng
  where room_id = p_room_id and player_id = player and lives > 0;
  if not found then raise exception 'globe_eliminated'; end if;

  update public.party_games set revision = revision + 1 where room_id = p_room_id
  returning revision into saved_revision;
  return saved_revision;
end;
$$;

create function public.advance_globe_game(p_room_id uuid, p_round integer, p_phase text)
returns boolean
language plpgsql security definer
set search_path = ''
as $$
declare
  game public.party_games%rowtype;
  deck text[];
  target private.globe_targets%rowtype;
  previous_code text;
  survivors integer;
  winner uuid;
begin
  if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable'; end if;
  select * into game from public.party_games where room_id = p_room_id and quiz_type = 'globe' for update;

  if not found or game.round_number is distinct from p_round or game.phase is distinct from p_phase
    or game.phase = 'finished' or game.deadline > clock_timestamp() then return false; end if;

  if game.phase = 'guessing' then
    select t.* into strict target
    from private.globe_games g join private.globe_targets t using (country_code)
    where g.room_id = p_room_id;

    -- Haversine distance in whole metres. Missing pins sort ahead of the furthest distance.
    update private.globe_players
    set distance_m = round(12742017.6 * asin(sqrt(least(1.0, greatest(0.0,
      power(sin(radians(lat - target.lat) / 2), 2)
      + cos(radians(lat)) * cos(radians(target.lat)) * power(sin(radians(lng - target.lng) / 2), 2)
    )))))
    where room_id = p_room_id and lives > 0 and lat is not null;

    with ranked as (
      select player_id,
        rank() over (order by distance_m desc nulls first) as place,
        count(*) over (partition by distance_m) as tied
      from private.globe_players where room_id = p_room_id and lives > 0
    )
    update private.globe_players p set lives = p.lives - 1, lost_life = true
    from ranked r
    where p.room_id = p_room_id and p.player_id = r.player_id and r.place = 1 and r.tied = 1;

    select count(*) into survivors from private.globe_players where room_id = p_room_id and lives > 0;
    if survivors = 1 then
      select player_id into strict winner from private.globe_players where room_id = p_room_id and lives > 0;
    end if;

    update public.party_games
    set phase = case when winner is null then 'results' else 'finished' end,
      deadline = case when winner is null then clock_timestamp() + interval '8 seconds' end,
      winner_id = winner, revision = revision + 1
    where room_id = p_room_id;
  else
    select remaining, country_code into strict deck, previous_code from private.globe_games where room_id = p_room_id;
    if cardinality(deck) = 0 then deck := private.globe_deck(previous_code); end if;

    update private.globe_games set country_code = deck[1], remaining = deck[2:] where room_id = p_room_id;
    update private.globe_players set lat = null, lng = null, distance_m = null, lost_life = false where room_id = p_room_id;
    update public.party_games
    set phase = 'guessing', round_number = round_number + 1,
      deadline = clock_timestamp() + interval '30 seconds', revision = revision + 1
    where room_id = p_room_id;
  end if;

  return true;
end;
$$;

create function public.get_globe_game(p_room_id uuid)
returns jsonb
language plpgsql security definer
set search_path = ''
as $$
declare
  player uuid := auth.uid();
  snapshot jsonb;
begin
  if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable'; end if;

  select jsonb_build_object(
    'phase', game.phase,
    'round', game.round_number,
    'deadline', game.deadline,
    'server_now', clock_timestamp(),
    'revision', game.revision,
    'winner_id', game.winner_id,
    'country', jsonb_build_object('code', target.country_code, 'name', target.name_da),
    'reference', case when game.phase <> 'guessing' then jsonb_build_object('lat', target.lat, 'lng', target.lng) end,
    'players', (
      select jsonb_agg(jsonb_build_object(
        'id', member.player_id, 'name', member.display_name, 'lives', p.lives,
        'has_guess', p.lat is not null, 'lost_life', p.lost_life, 'distance_m', p.distance_m,
        'guess', case when p.lat is not null and (game.phase <> 'guessing' or p.player_id = player)
          then jsonb_build_object('lat', p.lat, 'lng', p.lng) end
      ) order by member.position)
      from private.globe_players p
      join public.party_players member using (room_id, player_id)
      where p.room_id = game.room_id
    )
  ) into snapshot
  from public.party_games game
  join private.globe_games globe using (room_id)
  join private.globe_targets target using (country_code)
  where game.room_id = p_room_id and game.quiz_type = 'globe';

  return snapshot;
end;
$$;

revoke all on function private.globe_deck(text), public.start_globe_game(uuid),
  public.submit_globe_guess(uuid, integer, double precision, double precision),
  public.advance_globe_game(uuid, integer, text), public.get_globe_game(uuid)
  from public, anon, authenticated;

grant execute on function public.start_globe_game(uuid),
  public.submit_globe_guess(uuid, integer, double precision, double precision),
  public.advance_globe_game(uuid, integer, text), public.get_globe_game(uuid)
  to authenticated;

commit;
