-- Run after the lock migration. All test rows are rolled back.
begin;

do $$
declare
  host uuid := gen_random_uuid();
  guest uuid := gen_random_uuid();
  room uuid := gen_random_uuid();
  code text;
  snapshot jsonb;
  round_deadline timestamptz;
  settled_revision bigint;
  target private.globe_targets%rowtype;
  away_lng double precision;
begin
  set local role authenticated;
  perform set_config('request.jwt.claim.sub', host::text, true);
  perform public.create_party(room, 'geografi', 'Vært');
  select invite_code into strict code from public.party_rooms where id = room;
  perform set_config('request.jwt.claim.sub', guest::text, true);
  perform public.join_party('geografi', code, 'Gæst');
  perform set_config('request.jwt.claim.sub', host::text, true);
  perform public.start_globe_game(room);

  reset role;
  select t.* into strict target from private.globe_games g join private.globe_targets t using (country_code)
  where g.room_id = room;
  away_lng := case when target.lng > 0 then target.lng - 180 else target.lng + 180 end;
  set local role authenticated;
  round_deadline := (public.get_globe_game(room)->>'deadline')::timestamptz;

  begin
    perform public.lock_globe_guess(room, 1, target.lat, target.lng);
    raise exception 'A missing pin was locked';
  exception when raise_exception then
    if sqlerrm <> 'globe_guess_required' then raise; end if;
  end;

  perform public.submit_globe_guess(room, 1, target.lat, target.lng);

  perform set_config('request.jwt.claim.sub', guest::text, true);
  perform public.submit_globe_guess(room, 1, -target.lat, away_lng);
  begin
    perform public.lock_globe_guess(room, 1, target.lat, target.lng);
    raise exception 'Different coordinates were locked';
  exception when raise_exception then
    if sqlerrm <> 'globe_guess_changed' then raise; end if;
  end;
  perform public.lock_globe_guess(room, 1, -target.lat, away_lng);

  begin
    perform public.submit_globe_guess(room, 1, target.lat, target.lng);
    raise exception 'A locked pin was moved';
  exception when raise_exception then
    if sqlerrm <> 'globe_guess_locked' then raise; end if;
  end;

  perform set_config('request.jwt.claim.sub', host::text, true);
  snapshot := public.get_globe_game(room);
  if snapshot->>'phase' <> 'guessing' or (snapshot->>'deadline')::timestamptz <> round_deadline
    or snapshot->'players'->1->'locked' <> 'true'::jsonb or snapshot->'players'->1->'guess' <> 'null'::jsonb then
    raise exception 'The first lock did not remain private or changed the round deadline';
  end if;

  perform public.lock_globe_guess(room, 1, target.lat, target.lng);
  snapshot := public.get_globe_game(room);
  settled_revision := (snapshot->>'revision')::bigint;
  if round_deadline <= clock_timestamp() or snapshot->>'phase' <> 'results' or snapshot->'reference' = 'null'::jsonb
    or snapshot->'players'->1->'guess' = 'null'::jsonb or (snapshot->'players'->1->>'lives')::int <> 4 then
    raise exception 'All locks did not reveal the round and settle the score before the original deadline';
  end if;

  perform public.lock_globe_guess(room, 1, target.lat, target.lng);
  if (public.get_globe_game(room)->>'revision')::bigint <> settled_revision then
    raise exception 'A retry changed a settled round';
  end if;

  reset role;
  update public.party_games set deadline = clock_timestamp() - interval '1 second' where room_id = room;
  set local role authenticated;
  perform set_config('request.jwt.claim.sub', host::text, true);
  perform public.host_next_geography_round(room, 1);
  snapshot := public.get_globe_game(room);
  if snapshot->>'round' <> '2' or snapshot->'players'->0->'locked' <> 'false'::jsonb
    or snapshot->'players'->1->'locked' <> 'false'::jsonb then
    raise exception 'Locks carried into the next round';
  end if;
  perform public.submit_globe_guess(room, 2, 0, 0);

  begin
    perform public.lock_globe_guess(room, 1, target.lat, target.lng);
    raise exception 'A previous round was accepted';
  exception when raise_exception then
    if sqlerrm <> 'globe_round_closed' then raise; end if;
  end;
end;
$$;

rollback;
