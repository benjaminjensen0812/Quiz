begin;

create or replace function private.open_geography_bingo(p_room_id uuid, p_round integer)
returns void language plpgsql set search_path = '' as $$
declare
  required_players integer;
  board record;
  first_deadline timestamptz;
begin
  select case when is_solo then 1 else 2 end into strict required_players
  from private.geography_games where room_id = p_room_id;
  if (select count(*) from private.globe_players where room_id = p_room_id and lives > 0) <> required_players then
    raise exception 'bingo_requires_two_players';
  end if;
  select * into strict board from private.draw_geography_bingo_board();
  insert into private.geography_bingo_rounds(room_id, round_number, categories, country_codes)
  values (p_room_id, p_round, board.categories, board.country_codes);

  update private.globe_players set lat = null, lng = null, distance_m = null, lost_life = false where room_id = p_room_id;
  first_deadline := clock_timestamp() + interval '15 seconds';
  insert into private.geography_bingo_players(room_id, round_number, player_id, deadline)
  select p_room_id, p_round, player_id, first_deadline from private.globe_players where room_id = p_room_id and lives > 0;

  update public.party_games set quiz_type = 'geography-bingo', phase = 'guessing',
    round_number = p_round, deadline = first_deadline, revision = revision + 1
  where room_id = p_room_id;
end;
$$;

create or replace function private.expire_geography_bingo(p_room_id uuid, p_round integer)
returns boolean language plpgsql set search_path = '' as $$
declare
  country_duration constant interval := interval '15 seconds';
  checked_at timestamptz := clock_timestamp();
begin
  -- A reconnect or a slow poll can span several country windows. Process
  -- those timeouts without giving either player extra time or touching tiles.
  with expired as (
    select player_id, least(33 - country_index,
      1 + floor(extract(epoch from checked_at - deadline) / extract(epoch from country_duration))::integer
    ) as elapsed
    from private.geography_bingo_players
    where room_id = p_room_id and round_number = p_round and deadline <= checked_at
  )
  update private.geography_bingo_players p
  set country_index = p.country_index + e.elapsed,
    deadline = case when p.country_index + e.elapsed <= 32 then p.deadline + country_duration * e.elapsed end
  from expired e where p.room_id = p_room_id and p.round_number = p_round and p.player_id = e.player_id;

  if not found then return false; end if;
  perform private.sync_geography_bingo(p_room_id, p_round);
  return true;
end;
$$;

create or replace function public.play_geography_bingo(p_room_id uuid, p_round integer, p_country_index integer, p_cell integer)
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
                    then played_at + interval '15 seconds' end
  where room_id = p_room_id and round_number = p_round and player_id = own.player_id;
  perform private.sync_geography_bingo(p_room_id, p_round);
  return public.get_geography_game(p_room_id);
end;
$$;

commit;
