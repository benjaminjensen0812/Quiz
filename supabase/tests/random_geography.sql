-- Run after all migrations. The test data is rolled back.
begin;
do $$
declare host uuid := gen_random_uuid(); room uuid := gen_random_uuid();
  q text; stale text; format text; n integer;
begin
  perform set_config('request.jwt.claim.sub',host::text,true);
  perform public.start_solo_geography_selected(room,array['rare-answer']);
  select id into q from private.rare_questions where category='geografi' order by id limit 1;
  select id into stale from private.rare_questions where category='geografi' and id<>q order by id limit 1;
  update private.rare_questions set category='test-hidden' where category='geografi' and id<>q;
  update private.geography_games set rare_deck=array[stale],last_question_id=stale where room_id=room;
  perform private.open_geography_round(room,2);
  if (select question_id from private.rare_rounds where room_id=room and round_number=2) <> q then
    raise exception 'Rare Answer did not draw from the current pool';
  end if;
  update private.rare_questions set category='geografi' where category='test-hidden';
  n:=2;
  foreach format in array array['globe','rare-answer','shortest-route','top10','geoconnections','flag-reveal','country-reveal'] loop
    update private.geography_games set selected_formats=array[format] where room_id=room;
    for i in 1..3 loop
      n:=n+1; perform private.open_geography_round(room,n);
      if (select quiz_type from public.party_games where room_id=room)<>format then
        raise exception 'Incorrect format selected when only % is enabled', format;
      end if;
    end loop;
  end loop;
end;
$$;
rollback;
