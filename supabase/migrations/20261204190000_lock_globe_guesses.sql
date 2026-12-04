begin;

alter table private.globe_players
  add column locked_round integer check (locked_round > 0);

create or replace function public.submit_globe_guess(p_room_id uuid, p_round integer, p_lat double precision, p_lng double precision)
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

  if exists (
    select 1 from private.globe_players
    where room_id = p_room_id and player_id = player and locked_round = p_round
  ) then raise exception 'globe_guess_locked'; end if;

  update private.globe_players
  set lat = p_lat, lng = p_lng
  where room_id = p_room_id and player_id = player and lives > 0;
  if not found then raise exception 'globe_eliminated'; end if;

  update public.party_games set revision = revision + 1 where room_id = p_room_id
  returning revision into saved_revision;
  return saved_revision;
end;
$$;

create function public.lock_globe_guess(p_room_id uuid, p_round integer, p_lat double precision, p_lng double precision)
returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  game public.party_games%rowtype;
  guess private.globe_players%rowtype;
begin
  if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable'; end if;

  select * into game from public.party_games where room_id = p_room_id and quiz_type = 'globe' for update;
  if not found or game.round_number is distinct from p_round then raise exception 'globe_round_closed'; end if;

  select * into guess from private.globe_players where room_id = p_room_id and player_id = auth.uid();
  if not found then raise exception 'globe_eliminated'; end if;

  if guess.locked_round = p_round then return; end if;
  if game.phase <> 'guessing' or game.deadline <= clock_timestamp() then raise exception 'globe_round_closed'; end if;
  if guess.lives = 0 then raise exception 'globe_eliminated'; end if;
  if guess.lat is null then raise exception 'globe_guess_required'; end if;
  if guess.lat is distinct from p_lat or guess.lng is distinct from p_lng then raise exception 'globe_guess_changed'; end if;

  update private.globe_players set locked_round = p_round
  where room_id = p_room_id and player_id = guess.player_id;

  if exists (
    select 1 from private.globe_players
    where room_id = p_room_id and lives > 0 and locked_round is distinct from p_round
  ) then
    update public.party_games set revision = revision + 1 where room_id = p_room_id;
  else
    -- Reuse the timeout settlement, including scoring and winner detection, in the same transaction.
    update public.party_games set deadline = clock_timestamp() where room_id = p_room_id;
    perform public.advance_globe_game(p_room_id, p_round, 'guessing');
  end if;
end;
$$;

create or replace function public.get_globe_game(p_room_id uuid)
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
        'has_guess', p.lat is not null, 'locked', p.locked_round is not distinct from game.round_number,
        'lost_life', p.lost_life, 'distance_m', p.distance_m,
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

revoke all on function public.lock_globe_guess(uuid, integer, double precision, double precision)
  from public, anon, authenticated;
grant execute on function public.lock_globe_guess(uuid, integer, double precision, double precision)
  to authenticated;

commit;
