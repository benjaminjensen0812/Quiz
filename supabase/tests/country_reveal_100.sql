begin;
do $$
declare host uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); q record; i integer; seen text[]:='{}'; order_now integer[]; snap jsonb; last_clue text;
begin
 perform set_config('request.jwt.claim.sub',host::text,true);perform public.start_solo_geography_selected(room,array['country-reveal']);
 if (select count(*) from private.country_reveal_questions)<>120 then raise exception 'Expected 120 countries';end if;
 for q in select * from private.country_reveal_questions loop
  if not exists(select 1 from private.rare_countries where code=q.code) then raise exception 'Missing answer %',q.code;end if;
  update private.country_reveal_rounds set country=q.code,step=0 where room_id=room and round_number=1;
  delete from private.country_reveal_guesses where room_id=room and round_number=1;
  update public.party_games set phase='guessing',winner_id=null,deadline=clock_timestamp()+interval '30 seconds' where room_id=room;
  perform public.submit_country_reveal_answer(room,1,0,(select name_da from private.rare_countries where code=q.code));
  if public.get_geography_game(room)->>'phase'<>'results' then raise exception 'Country % not accepted',q.code;end if;
 end loop;
 for i in 2..20 loop
  perform private.open_geography_round(room,i);
  select clue_order into order_now from private.country_reveal_rounds where room_id=room and round_number=i;
  if order_now[4]<>4 or not order_now[1:3] @> array[1,2,3] then raise exception 'Invalid clue order %',order_now;end if;
  seen:=array_append(seen,order_now::text);
  update private.country_reveal_rounds set step=4 where room_id=room and round_number=i;
  snap:=public.get_geography_game(room);
  select clues[4] into last_clue from private.country_reveal_questions where code=(select country from private.country_reveal_rounds where room_id=room and round_number=i);
  if snap->'clues'->>3<>last_clue then raise exception 'Capital clue not last';end if;
 end loop;
 if (select count(distinct x) from unnest(seen) x)<2 then raise exception 'Clue order did not vary';end if;
end $$;
rollback;
