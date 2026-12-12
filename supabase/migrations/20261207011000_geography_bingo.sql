begin;

create table private.geography_bingo_rounds (
  room_id uuid not null references public.party_games(room_id) on delete cascade,
  round_number integer not null,
  categories jsonb not null check (jsonb_array_length(categories) = 16),
  country_codes text[] not null check (cardinality(country_codes) = 32),
  round_winner uuid,
  primary key (room_id, round_number)
);

create table private.geography_bingo_players (
  room_id uuid not null,
  round_number integer not null,
  player_id uuid not null,
  country_index integer not null default 1 check (country_index between 1 and 33),
  deadline timestamptz,
  placements text[] not null default array_fill(null::text, array[16]) check (cardinality(placements) = 16),
  score integer check (score between 0 and 16),
  primary key (room_id, round_number, player_id),
  foreign key (room_id, round_number) references private.geography_bingo_rounds on delete cascade
);

alter table private.geography_bingo_rounds enable row level security;
alter table private.geography_bingo_players enable row level security;
revoke all on private.geography_bingo_rounds, private.geography_bingo_players from public, anon, authenticated;

-- Reuse the country lists from Kryds og Bolle. The extra flag category uses the
-- same archived CIA World Factbook palette convention as that migration.
create view private.geography_bingo_categories as
select id, label, countries from private.geography_grid_categories where cardinality(countries) >= 4
union all
select 'bingo-flag-green', 'Grønt i flaget', string_to_array(
  'AFG ARE AZE BDI BEN BFA BGD BGR BLR BLZ BOL BRA CAF CIV CMR COG COM CRI CYP DJI DMA DOM DZA ECU ERI ESP ETH FJI GAB GHA GIN GMB GNB GNQ GRD GTM GUY HTI HUN IND IRL IRN IRQ ITA JAM JOR KEN KNA KWT LBN LBY LKA LSO LTU MAR MDA MDG MDV MEX MLI MMR MNE MOZ MRT MUS MWI NAM NER NGA NIC OMN PAK PRT PRY PSE RWA SAU SDN SEN SLB SLE SLV SMR SSD STP SUR SYC SYR TGO TJK TKM TZA UZB VCT VEN VUT ZAF ZMB ZWE', ' ');
revoke all on private.geography_bingo_categories from public, anon, authenticated;

create function private.draw_geography_bingo_board()
returns table (categories jsonb, country_codes text[])
language plpgsql set search_path = '' as $$
declare
  used_categories text[] := '{}';
  matching_countries text[] := '{}';
  chosen record;
  filler text[];
begin
  categories := '[]'::jsonb;
  -- Build a distinct match for each tile as the board is drawn. Those 16
  -- witnesses stay in the shared country deck, mixed with 16 other countries.
  for tile in 1..16 loop
    select c.id, c.label, c.countries, available.code into strict chosen
    from private.geography_bingo_categories c
    cross join lateral (
      select r.code from private.rare_countries r
      where r.code = any(c.countries) and not (r.code = any(matching_countries))
      order by random() limit 1
    ) available
    where not (c.id = any(used_categories))
    order by random() limit 1;

    used_categories := array_append(used_categories, chosen.id);
    matching_countries := array_append(matching_countries, chosen.code);
    categories := categories || jsonb_build_array(jsonb_build_object(
      'label', chosen.label, 'answers', chosen.countries
    ));
  end loop;

  filler := array(select code from private.rare_countries
    where not (code = any(matching_countries)) order by random() limit 16);
  country_codes := array(select code from unnest(matching_countries || filler) code order by random());
  return next;
end;
$$;

create function private.open_geography_bingo(p_room_id uuid, p_round integer)
returns void language plpgsql set search_path = '' as $$
declare
  board record;
  first_deadline timestamptz;
begin
  if (select count(*) from private.globe_players where room_id = p_room_id and lives > 0) <> 2 then
    raise exception 'bingo_requires_two_players';
  end if;
  select * into strict board from private.draw_geography_bingo_board();
  insert into private.geography_bingo_rounds(room_id, round_number, categories, country_codes)
  values (p_room_id, p_round, board.categories, board.country_codes);

  update private.globe_players set lat = null, lng = null, distance_m = null, lost_life = false where room_id = p_room_id;
  first_deadline := clock_timestamp() + interval '10 seconds';
  insert into private.geography_bingo_players(room_id, round_number, player_id, deadline)
  select p_room_id, p_round, player_id, first_deadline from private.globe_players where room_id = p_room_id and lives > 0;

  update public.party_games set quiz_type = 'geography-bingo', phase = 'guessing',
    round_number = p_round, deadline = first_deadline, revision = revision + 1
  where room_id = p_room_id;
end;
$$;

create or replace function private.open_geography_round(p_room_id uuid, p_round integer)
returns void language plpgsql set search_path = '' as $$
declare
  formats text[];
  eligible text[];
  solo boolean;
  chosen text;
begin
  select selected_formats, is_solo into formats, solo from private.geography_games where room_id = p_room_id;
  if solo or formats is null or cardinality(formats) = 0 then
    perform private.open_geography_round_before_format_deck(p_room_id, p_round);
    return;
  end if;

  eligible := formats;
  if 'geography-bingo' = any(formats)
     and (select count(*) from private.globe_players where room_id = p_room_id and lives > 0) <> 2 then
    eligible := array_remove(formats, 'geography-bingo');
    if cardinality(eligible) = 0 then raise exception 'bingo_requires_two_players'; end if;
  end if;

  chosen := private.draw_question(p_room_id, 'multiplayer-format', eligible);
  if chosen = 'geography-grid' then
    perform private.open_geography_grid(p_room_id, p_round);
  elsif chosen = 'geography-bingo' then
    perform private.open_geography_bingo(p_room_id, p_round);
  else
    update private.geography_games set selected_formats = array[chosen] where room_id = p_room_id;
    perform private.open_geography_round_before_format_deck(p_room_id, p_round);
    update private.geography_games set selected_formats = formats where room_id = p_room_id;
  end if;
end;
$$;

-- Callers hold the party_games row lock. While either player is still active,
-- the shared deadline points at the next expiry for the existing party timer.
create function private.sync_geography_bingo(p_room_id uuid, p_round integer)
returns void language plpgsql set search_path = '' as $$
declare
  next_deadline timestamptz;
  winner uuid;
  match_winner uuid;
begin
  select min(deadline) into next_deadline from private.geography_bingo_players
  where room_id = p_room_id and round_number = p_round;

  if next_deadline is not null then
    update public.party_games set deadline = next_deadline, revision = revision + 1 where room_id = p_room_id;
    return;
  end if;

  update private.geography_bingo_players p
  set score = (
    select count(*) from generate_subscripts(p.placements, 1) i
    where (r.categories->(i - 1)->'answers') ? p.placements[i]
  )
  from private.geography_bingo_rounds r
  where p.room_id = p_room_id and p.round_number = p_round
    and r.room_id = p.room_id and r.round_number = p.round_number;

  select p.player_id into winner from private.geography_bingo_players p
  where p.room_id = p_room_id and p.round_number = p_round
    and p.score > (select min(other.score) from private.geography_bingo_players other
                   where other.room_id = p_room_id and other.round_number = p_round);
  if winner is not null then
    update private.globe_players set lives = lives - 1, lost_life = true
    where room_id = p_room_id and player_id <> winner and lives > 0;
    if (select count(*) from private.globe_players where room_id = p_room_id and lives > 0) = 1 then
      match_winner := winner;
    end if;
  end if;

  update private.geography_bingo_rounds set round_winner = winner
  where room_id = p_room_id and round_number = p_round;
  update public.party_games set phase = case when match_winner is null then 'results' else 'finished' end,
    winner_id = match_winner, deadline = case when match_winner is null then clock_timestamp() end,
    revision = revision + 1 where room_id = p_room_id;
end;
$$;

create function private.expire_geography_bingo(p_room_id uuid, p_round integer)
returns boolean language plpgsql set search_path = '' as $$
declare
  checked_at timestamptz := clock_timestamp();
begin
  -- A reconnect or a slow poll can span several ten-second windows. Process
  -- those timeouts without giving either player extra time or touching tiles.
  with expired as (
    select player_id, least(33 - country_index, 1 + floor(extract(epoch from checked_at - deadline) / 10)::integer) as elapsed
    from private.geography_bingo_players
    where room_id = p_room_id and round_number = p_round and deadline <= checked_at
  )
  update private.geography_bingo_players p
  set country_index = p.country_index + e.elapsed,
    deadline = case when p.country_index + e.elapsed <= 32 then p.deadline + interval '10 seconds' * e.elapsed end
  from expired e where p.room_id = p_room_id and p.round_number = p_round and p.player_id = e.player_id;

  if not found then return false; end if;
  perform private.sync_geography_bingo(p_room_id, p_round);
  return true;
end;
$$;

alter function public.advance_geography_game(uuid, integer, text) rename to advance_geography_game_before_bingo;
alter function public.advance_geography_game_before_bingo(uuid, integer, text) set schema private;

create function public.advance_geography_game(p_room_id uuid, p_round integer, p_phase text)
returns boolean language plpgsql security definer set search_path = '' as $$
declare
  game public.party_games%rowtype;
begin
  if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable'; end if;
  select * into game from public.party_games where room_id = p_room_id for update;
  if not found or game.quiz_type <> 'geography-bingo' then
    return private.advance_geography_game_before_bingo(p_room_id, p_round, p_phase);
  end if;
  if game.phase <> 'guessing' or p_phase is distinct from 'guessing'
     or game.round_number is distinct from p_round then return false; end if;
  return private.expire_geography_bingo(p_room_id, p_round);
end;
$$;

create function private.geography_bingo_placements(p_categories jsonb, p_placements text[], p_reveal boolean)
returns jsonb language sql stable set search_path = '' as $$
  select jsonb_agg(case when c.code is null then null else jsonb_build_object('name', r.name_da) ||
    case when p_reveal then jsonb_build_object('correct', (p_categories->(c.n::integer - 1)->'answers') ? c.code)
         else '{}'::jsonb end end order by c.n)
  from unnest(p_placements) with ordinality c(code, n)
  left join private.rare_countries r using (code);
$$;

alter function public.get_geography_game(uuid) rename to get_geography_game_before_bingo;
alter function public.get_geography_game_before_bingo(uuid) set schema private;

create function public.get_geography_game(p_room_id uuid)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  game public.party_games%rowtype;
  board private.geography_bingo_rounds%rowtype;
  own private.geography_bingo_players%rowtype;
  reveal boolean;
begin
  if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable'; end if;
  select * into game from public.party_games where room_id = p_room_id;
  if not found or game.quiz_type <> 'geography-bingo' then return private.get_geography_game_before_bingo(p_room_id); end if;

  select * into strict board from private.geography_bingo_rounds
  where room_id = p_room_id and round_number = game.round_number;
  select * into own from private.geography_bingo_players
  where room_id = p_room_id and round_number = game.round_number and player_id = auth.uid();
  reveal := game.phase <> 'guessing';

  return jsonb_build_object(
    'type', game.quiz_type, 'phase', game.phase, 'round', game.round_number, 'revision', game.revision,
    'deadline', game.deadline, 'server_now', clock_timestamp(), 'winner_id', game.winner_id,
    'round_winner', board.round_winner,
    'categories', (select jsonb_agg(c.value->>'label' order by c.n) from jsonb_array_elements(board.categories) with ordinality c(value, n)),
    'country_total', cardinality(board.country_codes),
    'country_index', own.country_index,
    'bingo_deadline', case when not reveal then own.deadline end,
    'country', case when not reveal and own.deadline is not null then
      (select name_da from private.rare_countries where code = board.country_codes[own.country_index]) end,
    'placements', case when not reveal and own.player_id is not null then
      private.geography_bingo_placements(board.categories, own.placements, false) end,
    'boards', case when reveal then (
      select jsonb_agg(jsonb_build_object('player_id', p.player_id, 'score', p.score,
        'cells', private.geography_bingo_placements(board.categories, p.placements, true)) order by pp.position)
      from private.geography_bingo_players p join public.party_players pp using (room_id, player_id)
      where p.room_id = p_room_id and p.round_number = game.round_number
    ) end,
    'players', (
      select jsonb_agg(jsonb_build_object('id', p.player_id, 'name', p.display_name,
        'lives', g.lives, 'lost_life', g.lost_life) order by p.position)
      from public.party_players p join private.globe_players g using (room_id, player_id)
      where p.room_id = p_room_id
    )
  );
end;
$$;

create function public.play_geography_bingo(p_room_id uuid, p_round integer, p_country_index integer, p_cell integer)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  game public.party_games%rowtype;
  own private.geography_bingo_players%rowtype;
  played_at timestamptz;
  drawn_country text;
begin
  if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable'; end if;
  select * into game from public.party_games where room_id = p_room_id for update;
  if not found or game.quiz_type <> 'geography-bingo' or game.phase <> 'guessing'
     or game.round_number is distinct from p_round then return null; end if;

  select * into own from private.geography_bingo_players
  where room_id = p_room_id and round_number = p_round and player_id = auth.uid();
  if not found or own.deadline is null or own.country_index is distinct from p_country_index then return null; end if;
  played_at := clock_timestamp();
  if own.deadline <= played_at then
    perform private.expire_geography_bingo(p_room_id, p_round);
    return public.get_geography_game(p_room_id);
  end if;

  if p_cell is not null then
    if p_cell not between 1 and 16 or own.placements[p_cell] is not null then return null; end if;
    select country_codes[own.country_index] into strict drawn_country
    from private.geography_bingo_rounds where room_id = p_room_id and round_number = p_round;
    own.placements[p_cell] := drawn_country;
  end if;
  update private.geography_bingo_players set placements = own.placements, country_index = own.country_index + 1,
    deadline = case when own.country_index < 32 and cardinality(array_remove(own.placements, null)) < 16
                    then played_at + interval '10 seconds' end
  where room_id = p_room_id and round_number = p_round and player_id = own.player_id;
  perform private.sync_geography_bingo(p_room_id, p_round);
  return public.get_geography_game(p_room_id);
end;
$$;

create or replace function public.set_geography_party_formats(p_room_id uuid, p_formats text[])
returns boolean language plpgsql security definer set search_path = '' as $$
begin
  if p_formats is null or cardinality(p_formats) = 0
     or not p_formats <@ array['globe','rare-answer','shortest-route','top10','geoconnections','flag-reveal',
       'country-reveal','geography-dart','scrambled','country-context','geography-grid','geography-bingo']::text[]
     or cardinality(p_formats) <> (select count(distinct x) from unnest(p_formats) x) then
    raise exception 'solo_invalid_formats';
  end if;
  perform 1 from public.party_rooms where id = p_room_id and host_id = auth.uid() and category = 'geografi' for update;
  if not found then raise exception 'geography_host_required'; end if;
  if exists(select 1 from public.party_games where room_id = p_room_id) then raise exception 'globe_game_in_progress'; end if;
  update public.party_rooms set selected_formats = p_formats where id = p_room_id;
  return true;
end;
$$;

alter table public.party_rooms alter column selected_formats set default
  array['globe','rare-answer','shortest-route','top10','geoconnections','flag-reveal','country-reveal',
    'geography-dart','scrambled','country-context','geography-grid','geography-bingo'];

revoke all on function private.draw_geography_bingo_board(), private.open_geography_bingo(uuid, integer),
  private.sync_geography_bingo(uuid, integer), private.expire_geography_bingo(uuid, integer),
  private.geography_bingo_placements(jsonb, text[], boolean), private.advance_geography_game_before_bingo(uuid, integer, text),
  private.get_geography_game_before_bingo(uuid), public.get_geography_game(uuid),
  public.advance_geography_game(uuid, integer, text), public.play_geography_bingo(uuid, integer, integer, integer)
from public, anon, authenticated;
grant execute on function public.get_geography_game(uuid), public.advance_geography_game(uuid, integer, text),
  public.play_geography_bingo(uuid, integer, integer, integer) to authenticated;

commit;
