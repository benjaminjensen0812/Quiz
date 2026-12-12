-- Run after both migrations. The clock and life totals are adjusted only for test rooms.
begin;

do $$
declare
  host uuid := gen_random_uuid();
  guest uuid := gen_random_uuid();
  third uuid := gen_random_uuid();
  outsider uuid := gen_random_uuid();
  room uuid := gen_random_uuid();
  deck_room uuid := gen_random_uuid();
  code text;
  snapshot jsonb;
  target private.globe_targets%rowtype;
  seen text[] := '{}';
  current_code text;
  round_index integer;
begin
  if exists (
    select 1 from pg_class
    where oid in ('public.party_games'::regclass, 'private.globe_targets'::regclass,
      'private.globe_games'::regclass, 'private.globe_players'::regclass)
      and not relrowsecurity
  ) then
    raise exception 'Every globe game table must have row level security enabled';
  end if;

  perform set_config('request.jwt.claim.sub', host::text, true);
  set local role authenticated;
  perform public.create_party(room, 'geografi', 'Vært');
  select invite_code into strict code from public.party_rooms where id = room;
  begin
    perform public.start_globe_game(room);
    raise exception 'One player started a game';
  exception when raise_exception then
    if sqlerrm <> 'party_waiting_for_players' then raise; end if;
  end;

  perform set_config('request.jwt.claim.sub', guest::text, true);
  perform public.join_party('geografi', code, 'Gæst');
  begin
    perform public.start_globe_game(room);
    raise exception 'Guest started the game';
  exception when raise_exception then
    if sqlerrm <> 'globe_host_required' then raise; end if;
  end;

  perform set_config('request.jwt.claim.sub', third::text, true);
  perform public.join_party('geografi', code, 'Tredje');

  perform set_config('request.jwt.claim.sub', host::text, true);
  perform public.start_globe_game(room);
  perform public.start_globe_game(room);
  snapshot := public.get_globe_game(room);
  if snapshot->>'phase' <> 'guessing' or snapshot->'reference' <> 'null'::jsonb
    or date_part('epoch', (snapshot->>'deadline')::timestamptz - clock_timestamp()) not between 29 and 30
    or jsonb_array_length(snapshot->'players') <> 3 then
    raise exception 'Round did not start with the expected shared state';
  end if;
  if public.advance_globe_game(room, 1, 'guessing') then
    raise exception 'A round finished before its deadline';
  end if;

  perform set_config('request.jwt.claim.sub', outsider::text, true);
  if exists (select 1 from public.party_games where room_id = room) then
    raise exception 'An outsider read the game';
  end if;
  begin
    perform public.join_party('geografi', code, 'For sent');
    raise exception 'A new player joined an active game';
  exception when raise_exception then
    if sqlerrm <> 'globe_game_in_progress' then raise; end if;
  end;

  perform set_config('request.jwt.claim.sub', guest::text, true);
  perform public.join_party('geografi', code, 'Gæst');
  perform public.submit_globe_guess(room, 1, 0, 0);
  perform public.submit_globe_guess(room, 1, 1, 2);

  perform set_config('request.jwt.claim.sub', host::text, true);
  snapshot := public.get_globe_game(room);
  if not (snapshot->'players'->1->>'has_guess')::boolean or snapshot->'players'->1->'guess' <> 'null'::jsonb then
    raise exception 'An open round exposed another player''s coordinates';
  end if;
  perform public.submit_globe_guess(room, 1, -60, 120);

  reset role;
  update public.party_games set deadline = clock_timestamp() - interval '1 second' where room_id = room;
  set local role authenticated;
  begin
    perform public.submit_globe_guess(room, 1, 0, 0);
    raise exception 'A late pin was accepted';
  exception when raise_exception then
    if sqlerrm <> 'globe_round_closed' then raise; end if;
  end;
  if not public.advance_globe_game(room, 1, 'guessing') or public.advance_globe_game(room, 1, 'guessing') then
    raise exception 'The same round could not be settled exactly once';
  end if;
  snapshot := public.get_globe_game(room);
  if snapshot->>'phase' <> 'results' or snapshot->'reference' = 'null'::jsonb
    or (snapshot->'players'->0->>'lives')::int <> 5 or (snapshot->'players'->1->>'lives')::int <> 5
    or (snapshot->'players'->2->>'lives')::int <> 4 or (snapshot->'players'->1->'guess'->>'lng')::numeric <> 2
    or (snapshot->'players'->1->>'distance_m')::int <= 0 then
    raise exception 'Missing pin penalty or round reveal was incorrect';
  end if;

  reset role;
  update public.party_games set deadline = clock_timestamp() - interval '1 second' where room_id = room;
  set local role authenticated;
  perform set_config('request.jwt.claim.sub', host::text, true);
  perform public.host_next_geography_round(room, 1);
  snapshot := public.get_globe_game(room);
  if snapshot->>'round' <> '2' or snapshot->'reference' <> 'null'::jsonb
    or (snapshot->'players'->1->>'has_guess')::boolean then
    raise exception 'Previous guesses leaked into the next round';
  end if;
  perform public.submit_globe_guess(room, 2, 0, 0);

  reset role;
  update public.party_games set deadline = clock_timestamp() - interval '1 second' where room_id = room;
  set local role authenticated;
  perform public.advance_globe_game(room, 2, 'guessing');
  snapshot := public.get_globe_game(room);
  if (snapshot->'players'->1->>'lives')::int <> 5 or (snapshot->'players'->2->>'lives')::int <> 4 then
    raise exception 'Two missing pins should tie and preserve their lives';
  end if;

  reset role;
  update public.party_games set deadline = clock_timestamp() - interval '1 second' where room_id = room;
  set local role authenticated;
  perform set_config('request.jwt.claim.sub', host::text, true);
  perform public.host_next_geography_round(room, 2);

  reset role;
  select t.* into strict target from private.globe_games g join private.globe_targets t using (country_code)
  where g.room_id = room;
  set local role authenticated;
  perform public.submit_globe_guess(room, 3, target.lat, target.lng);
  perform set_config('request.jwt.claim.sub', guest::text, true);
  perform public.submit_globe_guess(room, 3, target.lat, target.lng);
  perform set_config('request.jwt.claim.sub', third::text, true);
  perform public.submit_globe_guess(room, 3, -target.lat, case when target.lng > 0 then target.lng - 180 else target.lng + 180 end);

  reset role;
  update public.party_games set deadline = clock_timestamp() - interval '1 second' where room_id = room;
  set local role authenticated;
  perform public.advance_globe_game(room, 3, 'guessing');
  snapshot := public.get_globe_game(room);
  if (snapshot->'players'->2->>'lives')::int <> 3
    or (snapshot->'players'->0->>'distance_m')::int <> 0
    or (snapshot->'players'->2->>'distance_m')::int not between 20015000 and 20016000 then
    raise exception 'The uniquely farthest guess or its distance was incorrect';
  end if;

  perform set_config('request.jwt.claim.sub', host::text, true);
  perform public.create_party(deck_room, 'geografi', 'Vært');
  select invite_code into strict code from public.party_rooms where id = deck_room;
  perform set_config('request.jwt.claim.sub', guest::text, true);
  perform public.join_party('geografi', code, 'Gæst');
  perform set_config('request.jwt.claim.sub', host::text, true);
  perform public.start_globe_game(deck_room);

  for round_index in 1..50 loop
    snapshot := public.get_globe_game(deck_room);
    current_code := snapshot->'country'->>'code';
    if current_code = any(seen) then raise exception 'A country repeated before the deck was used'; end if;
    seen := array_append(seen, current_code);
    reset role;
    update public.party_games set deadline = clock_timestamp() - interval '1 second' where room_id = deck_room;
    set local role authenticated;
    perform public.advance_globe_game(deck_room, round_index, 'guessing');
    reset role;
    update public.party_games set deadline = clock_timestamp() - interval '1 second' where room_id = deck_room;
    set local role authenticated;
    perform set_config('request.jwt.claim.sub', host::text, true);
    perform public.host_next_geography_round(deck_room, round_index);
  end loop;

  snapshot := public.get_globe_game(deck_room);
  if snapshot->'country'->>'code' = seen[50] then raise exception 'The next deck began with the previous country'; end if;

  reset role;
  update private.globe_players set lives = 1 where room_id = deck_room and player_id = guest;
  select t.* into strict target from private.globe_games g join private.globe_targets t using (country_code)
  where g.room_id = deck_room;
  set local role authenticated;
  perform public.submit_globe_guess(deck_room, 51, target.lat, target.lng);
  perform set_config('request.jwt.claim.sub', guest::text, true);
  perform public.submit_globe_guess(deck_room, 51, target.lat, target.lng);
  reset role;
  update public.party_games set deadline = clock_timestamp() - interval '1 second' where room_id = deck_room;
  set local role authenticated;
  perform public.advance_globe_game(deck_room, 51, 'guessing');
  snapshot := public.get_globe_game(deck_room);
  if snapshot->>'phase' <> 'results' or (snapshot->'players'->1->>'lives')::int <> 1 then
    raise exception 'Equal guesses should not cost a life';
  end if;

  reset role;
  update public.party_games set deadline = clock_timestamp() - interval '1 second' where room_id = deck_room;
  set local role authenticated;
  perform set_config('request.jwt.claim.sub', host::text, true);
  perform public.host_next_geography_round(deck_room, 51);
  perform set_config('request.jwt.claim.sub', host::text, true);
  perform public.submit_globe_guess(deck_room, 52, 0, 0);

  reset role;
  update public.party_games set deadline = clock_timestamp() - interval '1 second' where room_id = deck_room;
  set local role authenticated;
  perform public.advance_globe_game(deck_room, 52, 'guessing');
  snapshot := public.get_globe_game(deck_room);
  if snapshot->>'phase' <> 'finished' or snapshot->>'winner_id' <> host::text
    or (snapshot->'players'->1->>'lives')::int <> 0 then
    raise exception 'The final surviving player did not win';
  end if;
end;
$$;

rollback;
