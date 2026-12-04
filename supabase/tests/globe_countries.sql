-- Run after all migrations. The question type is selected only for test rooms.
begin;

do $$
declare
  host uuid := gen_random_uuid();
  guest uuid := gen_random_uuid();
  room uuid := gen_random_uuid();
  code text;
  snapshot jsonb;
  candidate double precision;
  globe_seed double precision;
  target text;
begin
  for candidate in select n / 10.0 from generate_series(-10, 10) n loop
    perform setseed(candidate);
    if random() < 0.5 then globe_seed := candidate; exit; end if;
  end loop;
  if globe_seed is null then raise exception 'Could not seed a globe round'; end if;

  set local role authenticated;
  perform set_config('request.jwt.claim.sub', host::text, true);
  perform public.create_party(room, 'geografi', 'Vært');
  select invite_code into strict code from public.party_rooms where id = room;
  perform set_config('request.jwt.claim.sub', guest::text, true);
  perform public.join_party('geografi', code, 'Gæst');
  perform set_config('request.jwt.claim.sub', host::text, true);
  perform public.start_geography_game(room);
  if public.get_geography_game(room)->>'type' <> 'globe' then
    reset role;
    perform setseed(globe_seed);
    perform private.open_geography_round(room, 1);
    set local role authenticated;
  end if;
  snapshot := public.get_geography_game(room);
  target := snapshot#>>'{country,code}';
  if snapshot->'country_selection' <> 'true'::jsonb then raise exception 'New rooms must select countries'; end if;

  begin
    perform public.submit_globe_guess(room, 1, 0, 0);
    raise exception 'A coordinate guess was accepted in country mode';
  exception when raise_exception then
    if sqlerrm <> 'globe_country_required' then raise; end if;
  end;

  perform public.submit_globe_country(room, 1, target);
  perform public.lock_globe_country(room, 1, target);
  perform set_config('request.jwt.claim.sub', guest::text, true);
  snapshot := public.get_geography_game(room);
  if snapshot->>'phase' <> 'guessing' or snapshot->'players'->0->'selection' <> 'null'::jsonb then
    raise exception 'Opponent selection was revealed before the last lock';
  end if;

  perform public.submit_globe_country(room, 1, target);
  perform public.lock_globe_country(room, 1, target);
  snapshot := public.get_geography_game(room);
  if snapshot->>'phase' <> 'results' or exists (
    select 1 from jsonb_array_elements(snapshot->'players') p
    where p->>'lives' <> '5' or p->>'distance_m' <> '0' or p#>>'{selection,code}' <> target
      or p#>>'{selection,correct}' <> 'true' or p->'guess' <> 'null'::jsonb
  ) then raise exception 'Two correct country selections must reveal together without costing a life'; end if;

  reset role;
  update public.party_games set deadline = clock_timestamp() - interval '1 second' where room_id = room;
  set local role authenticated;
  perform setseed(globe_seed);
  perform public.advance_geography_game(room, 1, 'results');
  snapshot := public.get_geography_game(room);
  if snapshot->'players'->0->'selection' <> 'null'::jsonb or snapshot->'players'->1->'selection' <> 'null'::jsonb then
    raise exception 'The earlier country selection leaked into the next round';
  end if;

  target := snapshot#>>'{country,code}';
  perform public.submit_globe_country(room, 2, case when target <> 'AUS' then 'AUS' else 'ISL' end);
  perform public.lock_globe_country(room, 2, case when target <> 'AUS' then 'AUS' else 'ISL' end);
  perform set_config('request.jwt.claim.sub', host::text, true);
  perform public.submit_globe_country(room, 2, target);
  perform public.lock_globe_country(room, 2, target);
  snapshot := public.get_geography_game(room);
  if snapshot->'players'->0->>'lives' <> '5' or snapshot->'players'->1->>'lives' <> '4' then
    raise exception 'The wrong country should lose to the correct country';
  end if;
end;
$$;

rollback;
