-- Run after all migrations. The clock and question choice are adjusted only for test rooms.
begin;

do $$
declare
  host uuid := gen_random_uuid();
  guest uuid := gen_random_uuid();
  third uuid := gen_random_uuid();
  room uuid := gen_random_uuid();
  code text;
  snapshot jsonb;
  reply jsonb;
  candidate double precision;
  globe_seed double precision;
  rare_seed double precision;
  frequency bigint;
begin
  if (select count(*) from private.rare_questions where category = 'geografi') < 18
    or exists (
      select 1 from private.rare_questions q where
        (select count(*) from private.rare_options where question_id = q.id) < 8
        or (select count(*) from jsonb_each_text(private.rare_points(q.id)) where value = '100') <> 1
    ) then raise exception 'Every seed question needs many answers and exactly one gold answer'; end if;

  if (private.rare_points('frankrig-graense')->>'ESP')::int <> 10
    or (private.rare_points('frankrig-graense')->>'MCO')::int <> 100
    or (private.rare_points('frankrig-graense')->>'AND')::int <> 70 then
    raise exception 'The initial French border tiers are incorrect';
  end if;

  -- Find seeds for both draws without depending on a particular PostgreSQL random sequence.
  for candidate in select n / 10.0 from generate_series(-10, 10) n loop
    perform setseed(candidate);
    if random() < 0.5 then globe_seed := candidate; else rare_seed := candidate; end if;
  end loop;
  if globe_seed is null or rare_seed is null then raise exception 'Could not seed both round types'; end if;

  set local role authenticated;
  perform set_config('request.jwt.claim.sub', host::text, true);
  perform public.create_party(room, 'geografi', 'Vært');
  select invite_code into strict code from public.party_rooms where id = room;
  perform set_config('request.jwt.claim.sub', guest::text, true);
  perform public.join_party('geografi', code, 'Gæst');
  begin
    perform public.start_geography_game(room);
    raise exception 'A guest started the game';
  exception when raise_exception then
    if sqlerrm <> 'geography_host_required' then raise; end if;
  end;
  perform set_config('request.jwt.claim.sub', third::text, true);
  perform public.join_party('geografi', code, 'Tredje');

  perform set_config('request.jwt.claim.sub', host::text, true);
  perform public.start_geography_game(room);
  reset role;
  if not exists (select 1 from private.rare_rounds where room_id = room and round_number = 1) then
    perform setseed(rare_seed);
    perform private.open_geography_round(room, 1);
  end if;
  update private.rare_rounds set question_id = 'frankrig-graense', points = private.rare_points('frankrig-graense')
  where room_id = room and round_number = 1;

  set local role authenticated;
  reply := public.submit_rare_answer(room, 1, 'Brazil');
  if reply->'valid' <> 'false'::jsonb then raise exception 'An unlisted answer was accepted'; end if;
  reply := public.submit_rare_answer(room, 1, '  sPaIN  ');
  if reply <> '{"valid":true,"answer":"Spanien"}'::jsonb then raise exception 'English aliases did not resolve'; end if;
  reply := public.submit_rare_answer(room, 1, 'Monaco');
  if reply->>'answer' <> 'Spanien' then raise exception 'The first accepted answer was replaced'; end if;

  perform set_config('request.jwt.claim.sub', guest::text, true);
  snapshot := public.get_geography_game(room);
  if snapshot->>'type' <> 'rare-answer' or snapshot->'players'->0->'locked' <> 'true'::jsonb
    or snapshot->'players'->0->'answer' <> 'null'::jsonb or snapshot->'players'->0->'points' <> 'null'::jsonb
    or snapshot->'answer_options' is distinct from 'null'::jsonb then
    raise exception 'Open snapshots leaked an answer or points';
  end if;
  reply := public.submit_rare_answer(room, 1, 'Mónaco');
  if reply->'valid' <> 'true'::jsonb then raise exception 'Accent normalization failed'; end if;

  perform set_config('request.jwt.claim.sub', third::text, true);
  perform public.submit_rare_answer(room, 1, 'Månen');
  if public.advance_geography_game(room, 1, 'guessing') then raise exception 'Rare Answer finished before timeout'; end if;

  reset role;
  update public.party_games set deadline = clock_timestamp() - interval '1 second' where room_id = room;

  set local role authenticated;
  if not public.advance_geography_game(room, 1, 'guessing') or public.advance_geography_game(room, 1, 'guessing') then
    raise exception 'Rare Answer did not settle exactly once';
  end if;
  snapshot := public.get_geography_game(room);
  if snapshot->>'phase' <> 'results' or snapshot->'players'->0->>'points' <> '10'
    or snapshot->'players'->1->>'points' <> '100' or snapshot->'players'->2->>'points' <> '0'
    or snapshot->'players'->2->>'answer' <> 'Månen' or snapshot->'players'->2->>'lives' <> '4' then
    raise exception 'Reveal, frozen scores or the lowest score penalty was incorrect';
  end if;
  if jsonb_array_length(snapshot->'answer_options') is distinct from 8
    or not (snapshot->'answer_options' @> '[{"name":"Monaco","points":100},{"name":"Andorra","points":70}]'::jsonb)
    or date_part('epoch', (snapshot->>'deadline')::timestamptz - clock_timestamp()) not between 19 and 20 then
    raise exception 'The reveal should include all answer tiers and leave time to browse them';
  end if;

  reset role;
  select answer_count into frequency from private.rare_options
  where question_id = 'frankrig-graense' and country_code = 'MCO';
  if frequency <> 1 then raise exception 'A completed answer was counted more or less than once'; end if;
  if (private.rare_points('frankrig-graense')->>'MCO')::int <> 100 then
    raise exception 'A single submitted answer moved the starting gold tier';
  end if;
  update private.rare_options set answer_count = answer_count + 50
  where question_id = 'frankrig-graense' and country_code = 'MCO';
  if (private.rare_points('frankrig-graense')->>'AND')::int <> 100 then
    raise exception 'Accumulating answers did not change the gold tier';
  end if;

  set local role authenticated;
  if not (public.get_geography_game(room)->'answer_options' @> '[{"name":"Monaco","points":100}]'::jsonb) then
    raise exception 'Answer options should retain the tiers frozen at the start of the round';
  end if;
  reset role;

  update public.party_games set deadline = clock_timestamp() - interval '1 second' where room_id = room;
  set local role authenticated;
  perform setseed(globe_seed);
  perform public.advance_geography_game(room, 1, 'results');
  snapshot := public.get_geography_game(room);
  if snapshot->>'type' <> 'globe' or snapshot->>'round' <> '2' or snapshot->'players'->2->>'lives' <> '4' then
    raise exception 'Switching to globe did not carry over the same roster and lives';
  end if;
  if snapshot->'country_selection' = 'true'::jsonb then
    perform public.submit_globe_country(room, 2, 'DNK');
    perform public.lock_globe_country(room, 2, 'DNK');
  else
    perform public.submit_globe_guess(room, 2, 55, 12);
    perform public.lock_globe_guess(room, 2, 55, 12);
  end if;
  if public.get_geography_game(room)->'players'->2->'locked' <> 'true'::jsonb then
    raise exception 'Globes in mixed rooms must still support pin locking';
  end if;

  reset role;
  update public.party_games set deadline = clock_timestamp() - interval '1 second' where room_id = room;
  set local role authenticated;
  perform public.advance_geography_game(room, 2, 'guessing');
  reset role;
  update public.party_games set deadline = clock_timestamp() - interval '1 second' where room_id = room;
  set local role authenticated;
  perform setseed(rare_seed);
  perform public.advance_geography_game(room, 2, 'results');

  reset role;
  update private.rare_rounds set question_id = 'frankrig-graense', points = private.rare_points('frankrig-graense')
  where room_id = room and round_number = 3;
  set local role authenticated;
  perform public.submit_rare_answer(room, 3, 'Andorra');
  perform set_config('request.jwt.claim.sub', guest::text, true);
  perform public.submit_rare_answer(room, 3, 'andorra');
  perform set_config('request.jwt.claim.sub', host::text, true);
  perform public.submit_rare_answer(room, 3, 'ANDORRA');
  snapshot := public.get_geography_game(room);
  if snapshot->>'phase' <> 'results' then raise exception 'All rare answers should reveal the round immediately'; end if;
  if exists (
    select 1 from jsonb_array_elements(snapshot->'players') p where p->>'points' <> '100' or (p->>'lost_life')::boolean
  ) then raise exception 'Players tied on the gold answer should all receive 100 and keep their lives'; end if;

  reset role;
  update public.party_games set deadline = clock_timestamp() - interval '1 second' where room_id = room;
  set local role authenticated;
  perform setseed(rare_seed);
  perform public.advance_geography_game(room, 3, 'results');
  reset role;
  update private.rare_rounds set question_id = 'europaeiske-hovedstaeder', points = private.rare_points('europaeiske-hovedstaeder')
  where room_id = room and round_number = 4;
  set local role authenticated;
  snapshot := public.get_geography_game(room);
  if snapshot->>'answer_kind' <> 'capital' or snapshot->'answer_options' is distinct from 'null'::jsonb
    or public.submit_rare_answer(room, 4, 'Danmark')->'valid' <> 'false'::jsonb
    or public.submit_rare_answer(room, 4, 'Copenhagen')->>'answer' <> 'København' then
    raise exception 'Capital rounds need to recognize city aliases and reject country names';
  end if;
  perform set_config('request.jwt.claim.sub', guest::text, true);
  if public.submit_rare_answer(room, 4, 'Vatican City')->>'answer' <> 'Vatikanbyen' then
    raise exception 'The Vatican capital alias was not recognized';
  end if;
  perform set_config('request.jwt.claim.sub', third::text, true);
  perform public.submit_rare_answer(room, 4, 'Bern');
  snapshot := public.get_geography_game(room);
  if jsonb_array_length(snapshot->'answer_options') is distinct from 44
    or not (snapshot->'answer_options' @> '[{"name":"Vatikanbyen","points":100},{"name":"København","points":10}]'::jsonb)
    or snapshot->'players'->0->>'answer' <> 'København' then
    raise exception 'The capital reveal used country names or scored the wrong answer';
  end if;

  reset role;
  update public.party_games set deadline = clock_timestamp() - interval '1 second' where room_id = room;
  set local role authenticated;
  perform setseed(rare_seed);
  perform public.advance_geography_game(room, 4, 'results');
  reset role;
  update private.rare_rounds set question_id = 'lande-i-asien', points = private.rare_points('lande-i-asien')
  where room_id = room and round_number = 5;
  if (select count(*) from private.rare_options where question_id = 'lande-i-asien') <> 48 then
    raise exception 'Expected 48 eligible answers in the Asian countries question';
  end if;
  set local role authenticated;
  if public.get_geography_game(room)->>'answer_kind' <> 'country'
    or public.submit_rare_answer(room, 5, 'Tokyo')->'valid' <> 'false'::jsonb
    or public.submit_rare_answer(room, 5, 'Japan')->>'answer' <> 'Japan' then
    raise exception 'The Asian countries round must recognize countries instead of capitals';
  end if;
end;
$$;

rollback;
