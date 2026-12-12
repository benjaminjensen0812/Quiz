begin;

do $$
declare
  host uuid := gen_random_uuid();
  guest uuid := gen_random_uuid();
  third uuid := gen_random_uuid();
  room uuid := gen_random_uuid();
  invite text;
  board private.geography_bingo_rounds%rowtype;
  first_land text;
  guest_deadline timestamptz;
  snap jsonb;
  assignment text[] := array_fill(null::text, array[16]);
  route integer[];
  replacements text[];
  fillers text[];
  match_position integer;
  match_tile integer;
begin
  perform set_config('request.jwt.claim.sub', host::text, true);
  perform public.create_geography_party(room, 'Vært', true);
  perform public.set_geography_party_formats(room, array['geography-bingo']);
  select invite_code into invite from public.party_rooms where id = room;
  perform set_config('request.jwt.claim.sub', guest::text, true);
  perform public.join_party('geografi', invite, 'Gæst');
  perform set_config('request.jwt.claim.sub', host::text, true);
  perform public.start_geography_game(room);
  select * into strict board from private.geography_bingo_rounds where room_id = room and round_number = 1;

  if (select count(distinct code) from unnest(board.country_codes) code) <> 32
     or (select count(distinct c->>'label') from jsonb_array_elements(board.categories) c) <> 16 then
    raise exception 'The two-player board must contain 16 distinct categories and 32 distinct countries';
  end if;

  -- Verify the actual shuffled deck with an independent augmenting-path match.
  for tile in 1..16 loop
    with recursive paths(tile_index, visited, chosen) as (
      select tile, array[tile], '{}'::text[]
      union all
      select next_tile, p.visited || next_tile, p.chosen || code
      from paths p cross join unnest(board.country_codes) code
      cross join lateral (select array_position(assignment, code) next_tile) neighbour
      where (board.categories->(p.tile_index - 1)->'answers') ? code
        and (next_tile is null or not (next_tile = any(p.visited)))
    )
    select visited, chosen into strict route, replacements from paths where tile_index is null limit 1;
    for step in 1..cardinality(replacements) loop
      assignment[route[step]] := replacements[step];
    end loop;
  end loop;

  -- Fix the test sequence now that the production draw has been checked.
  -- One wrong placement, two skips, and then 15 right answers fill the first board.
  fillers := array(select code from unnest(board.country_codes) code where not (code = any(assignment)));
  update private.geography_bingo_rounds
  set country_codes = fillers[1:3] || assignment || fillers[4:16],
      categories = jsonb_set(categories, '{15,answers}', to_jsonb(array[assignment[16]]))
  where room_id = room and round_number = 1;

  snap := public.get_geography_game(room);
  first_land := snap->>'country';
  guest_deadline := (snap->>'bingo_deadline')::timestamptz;
  if snap->>'type' <> 'geography-bingo' or jsonb_typeof(snap->'boards') <> 'null'
     or snap ? 'country_codes' or snap::text like '%"answers"%' then
    raise exception 'Live snapshot exposed Bingo answers';
  end if;
  if has_table_privilege('authenticated', 'private.geography_bingo_players', 'select')
     or has_table_privilege('authenticated', 'private.geography_bingo_rounds', 'select')
     or has_function_privilege('anon', 'public.play_geography_bingo(uuid,integer,integer,integer)', 'execute') then
    raise exception 'Private board data or the anonymous mutation RPC was granted';
  end if;

  snap := public.play_geography_bingo(room, 1, 1, 16);
  if snap->'placements'->15->>'name' is distinct from first_land
     or snap->'placements'->15 ? 'correct' or snap->>'country_index' <> '2'
     or (snap->>'bingo_deadline')::timestamptz - (snap->>'server_now')::timestamptz
        not between interval '14 seconds' and interval '15 seconds' then
    raise exception 'A wrong placement must lock without exposing correctness';
  end if;
  if public.play_geography_bingo(room, 1, 1, 1) is not null
     or public.play_geography_bingo(room, 1, 2, 16) is not null then
    raise exception 'Duplicate action or locked field was accepted';
  end if;
  snap := public.play_geography_bingo(room, 1, 2, null);
  if (snap->>'bingo_deadline')::timestamptz - (snap->>'server_now')::timestamptz
       not between interval '14 seconds' and interval '15 seconds' then
    raise exception 'Skipping an item must start a 15-second window';
  end if;
  perform public.play_geography_bingo(room, 1, 3, null);

  perform set_config('request.jwt.claim.sub', guest::text, true);
  snap := public.get_geography_game(room);
  if snap->>'country_index' <> '1' or snap->>'country' is distinct from first_land
     or (snap->>'bingo_deadline')::timestamptz is distinct from guest_deadline
     or jsonb_typeof(snap->'placements'->15) <> 'null' then
    raise exception 'The guest did not keep a separate cursor, deadline or board';
  end if;

  update private.geography_bingo_players set deadline = clock_timestamp() - interval '100 milliseconds'
  where room_id = room and round_number = 1 and player_id = guest;
  snap := public.play_geography_bingo(room, 1, 1, 1);
  if snap->>'country_index' <> '2' or jsonb_typeof(snap->'placements'->0) <> 'null'
     or (snap->>'bingo_deadline')::timestamptz - (snap->>'server_now')::timestamptz
        not between interval '14 seconds' and interval '15 seconds'
     or public.advance_geography_game(room, 1, 'guessing') then
    raise exception 'The expired item was played or processed twice';
  end if;

  perform set_config('request.jwt.claim.sub', host::text, true);
  for tile in 1..15 loop
    snap := public.play_geography_bingo(room, 1, tile + 3, tile);
  end loop;
  if snap->>'phase' <> 'guessing' or jsonb_typeof(snap->'bingo_deadline') <> 'null'
     or jsonb_typeof(snap->'boards') <> 'null' or snap::text like '%"correct"%' then
    raise exception 'The first finisher did not wait for the other player';
  end if;

  update private.geography_bingo_players set deadline = clock_timestamp() - interval '436 seconds'
  where room_id = room and round_number = 1 and player_id = guest;
  perform public.advance_geography_game(room, 1, 'guessing');
  perform set_config('request.jwt.claim.sub', guest::text, true);
  snap := public.get_geography_game(room);
  if snap->>'country_index' <> '32' or snap->>'phase' <> 'guessing' then
    raise exception 'Catch-up did not leave the final country for the guest to play';
  end if;
  snap := public.play_geography_bingo(room, 1, 32, null);
  if snap->>'phase' <> 'results' or snap->>'round_winner' <> host::text
     or (snap->'boards'->0->>'score')::integer <> 15 or (snap->'boards'->1->>'score')::integer <> 0
     or snap->'boards'->0->'cells'->0->>'correct' <> 'true'
     or snap->'boards'->0->'cells'->15->>'correct' <> 'false'
     or jsonb_typeof(snap->'boards'->1->'cells'->0) <> 'null' then
    raise exception 'Both completed boards must reveal the same correct score, errors and blanks';
  end if;
  if public.play_geography_bingo(room, 1, 32, 1) is not null
     or public.advance_geography_game(room, 1, 'guessing')
     or (select lives from private.globe_players where room_id = room and player_id = guest) <> 4 then
    raise exception 'A finished round was settled twice or the loser did not lose exactly one life';
  end if;

  perform set_config('request.jwt.claim.sub', host::text, true);
  if not public.host_next_geography_round(room, 1) then raise exception 'The host could not open the next round'; end if;
  update private.geography_bingo_players set deadline = clock_timestamp() - interval '481 seconds'
  where room_id = room and round_number = 2;
  perform public.advance_geography_game(room, 2, 'guessing');
  snap := public.get_geography_game(room);
  if snap->>'phase' <> 'results' or jsonb_typeof(snap->'round_winner') <> 'null' or
     (select sum(lives) from private.globe_players where room_id = room) <> 9 then
    raise exception 'A tied round must have no winner and cost no lives';
  end if;

  update private.globe_players set lives = 1 where room_id = room and player_id = guest;
  perform public.host_next_geography_round(room, 2);
  select d.n::integer, c.n::integer into strict match_position, match_tile
  from private.geography_bingo_rounds r
  cross join lateral unnest(r.country_codes) with ordinality d(code, n)
  cross join lateral jsonb_array_elements(r.categories) with ordinality c(category, n)
  where r.room_id = room and r.round_number = 3 and (c.category->'answers') ? d.code
  order by d.n limit 1;
  update private.geography_bingo_players set country_index = match_position
  where room_id = room and round_number = 3 and player_id = host;
  perform public.play_geography_bingo(room, 3, match_position, match_tile);
  update private.geography_bingo_players set deadline = clock_timestamp() - interval '481 seconds'
  where room_id = room and round_number = 3 and deadline is not null;
  perform public.advance_geography_game(room, 3, 'guessing');
  snap := public.get_geography_game(room);
  if snap->>'phase' <> 'finished' or snap->>'winner_id' <> host::text then
    raise exception 'Losing the last life must finish the match';
  end if;
  if not public.host_return_geography_lobby(room, 3) then raise exception 'Host return to lobby failed'; end if;
  if exists (select 1 from private.geography_bingo_players where room_id = room) then
    raise exception 'Returning to the lobby did not clear the Bingo game';
  end if;

  room := gen_random_uuid();
  perform public.create_geography_party(room, 'Vært', true);
  perform public.set_geography_party_formats(room, array['geography-bingo', 'geography-grid']);
  select invite_code into invite from public.party_rooms where id = room;
  perform set_config('request.jwt.claim.sub', guest::text, true);
  perform public.join_party('geografi', invite, 'Gæst');
  perform set_config('request.jwt.claim.sub', third::text, true);
  perform public.join_party('geografi', invite, 'Tredje');
  perform set_config('request.jwt.claim.sub', host::text, true);
  perform public.start_geography_game(room);
  if public.get_geography_game(room)->>'type' <> 'geography-grid' then
    raise exception 'Bingo was eligible with three active players';
  end if;
end;
$$;

rollback;
