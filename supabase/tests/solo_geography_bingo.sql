begin;

do $$
declare
  player uuid := gen_random_uuid();
  room uuid := gen_random_uuid();
  snap jsonb;
  starting_lives integer;
  match_position integer;
  match_tile integer;
  first_format text;
begin
  perform set_config('request.jwt.claim.sub', player::text, true);
  perform public.start_solo_geography_selected(room, array['geography-bingo']);
  snap := public.get_geography_game(room);
  starting_lives := (snap->'players'->0->>'lives')::integer;
  if snap->>'type' is distinct from 'geography-bingo'
     or jsonb_array_length(snap->'categories') is distinct from 16
     or jsonb_array_length(snap->'players') is distinct from 1
     or (snap->>'country_total')::integer is distinct from 32
     or jsonb_typeof(snap->'boards') is distinct from 'null'
     or (snap->>'bingo_deadline')::timestamptz - (snap->>'server_now')::timestamptz
        not between interval '14 seconds' and interval '15 seconds' then
    raise exception 'Solo Bingo did not start with one private board and a timed 32-country deck';
  end if;

  select d.n::integer, c.n::integer into strict match_position, match_tile
  from private.geography_bingo_rounds r
  cross join lateral unnest(r.country_codes) with ordinality d(code, n)
  cross join lateral jsonb_array_elements(r.categories) with ordinality c(category, n)
  where r.room_id = room and r.round_number = 1 and (c.category->'answers') ? d.code
  order by d.n limit 1;
  update private.geography_bingo_players set country_index = match_position
  where room_id = room and round_number = 1;

  snap := public.play_geography_bingo(room, 1, match_position, match_tile);
  if snap->>'phase' is distinct from 'guessing' or snap->'placements'->(match_tile - 1) ? 'correct' then
    raise exception 'Solo Bingo revealed correctness before the round ended';
  end if;
  update private.geography_bingo_players set deadline = clock_timestamp() - interval '481 seconds'
  where room_id = room and round_number = 1;
  perform public.advance_geography_game(room, 1, 'guessing');

  snap := public.get_geography_game(room);
  if snap->>'phase' is distinct from 'results'
     or jsonb_array_length(snap->'boards') is distinct from 1
     or snap->'boards'->0->>'score' is distinct from '1'
     or snap->'boards'->0->'cells'->(match_tile - 1)->>'correct' is distinct from 'true'
     or jsonb_typeof(snap->'winner_id') is distinct from 'null'
     or jsonb_typeof(snap->'round_winner') is distinct from 'null'
     or (snap->'players'->0->>'lives')::integer is distinct from starting_lives then
    raise exception 'Solo Bingo must reveal one score with no winner or life loss';
  end if;
  if not public.host_next_geography_round(room, 1) then raise exception 'Solo Bingo could not advance'; end if;
  if public.get_geography_game(room)->>'country_index' is distinct from '1' then
    raise exception 'The next Bingo board did not start with a fresh deck';
  end if;
  if not public.skip_solo_round(room, 2) then raise exception 'The solo round could not be skipped'; end if;

  perform set_config('request.jwt.claim.sub', gen_random_uuid()::text, true);
  room := gen_random_uuid();
  perform public.start_solo_geography_selected(room, array['geography-bingo','globe']);
  first_format := public.get_geography_game(room)->>'type';
  if not public.skip_solo_round(room, 1) then raise exception 'Mixed solo could not advance'; end if;
  if not (array[first_format, public.get_geography_game(room)->>'type'] @> array['geography-bingo','globe']) then
    raise exception 'The mixed selection did not draw both eligible formats';
  end if;
end;
$$;

rollback;
