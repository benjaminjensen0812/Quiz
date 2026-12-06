begin;
do $$
declare a uuid:=gen_random_uuid(); b uuid:=gen_random_uuid(); c uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); invite text; snap jsonb; i int;
begin
 perform set_config('request.jwt.claim.sub',a::text,true);perform public.create_party(room,'geografi','A');select invite_code into invite from public.party_rooms where id=room;
 perform set_config('request.jwt.claim.sub',b::text,true);perform public.join_party('geografi',invite,'B');
 perform set_config('request.jwt.claim.sub',c::text,true);perform public.join_party('geografi',invite,'C');
 perform set_config('request.jwt.claim.sub',a::text,true);perform public.set_geography_party_formats(room,array['country-reveal']);perform public.start_geography_game(room);
 update private.country_reveal_rounds set country='USA' where room_id=room and round_number=1;
 snap:=public.get_geography_game(room);if (snap->>'step')::int<>0 or jsonb_array_length(snap->'clues')<>0 or snap->>'answer' is not null then raise exception 'initial state incorrect';end if;
 perform public.submit_country_reveal_answer(room,1,0,'Canada');
 begin perform public.submit_country_reveal_answer(room,1,0,'USA');raise exception 'answer not locked';exception when raise_exception then if sqlerrm<>'globe_guess_locked' then raise;end if;end;
 perform set_config('request.jwt.claim.sub',b::text,true);perform public.submit_country_reveal_answer(room,1,0,'Brasilien');
 perform set_config('request.jwt.claim.sub',c::text,true);perform public.submit_country_reveal_answer(room,1,0,'Kina');
 snap:=public.get_geography_game(room);if (snap->>'step')::int<>1 or jsonb_array_length(snap->'clues')<>1 then raise exception 'next clue failed';end if;
 perform set_config('request.jwt.claim.sub',a::text,true);perform public.submit_country_reveal_answer(room,1,1,'USA');
 perform set_config('request.jwt.claim.sub',b::text,true);perform public.submit_country_reveal_answer(room,1,1,'USA');
 snap:=public.get_geography_game(room);if snap->>'phase'<>'guessing' or (snap->'players'->0->>'correct') is not null then raise exception 'answer leaked before everyone guessed';end if;
 perform set_config('request.jwt.claim.sub',c::text,true);perform public.submit_country_reveal_answer(room,1,1,'Kina');
 snap:=public.get_geography_game(room);if snap->>'phase'<>'results' or snap->>'answer' is null or (select lives from private.globe_players where room_id=room and player_id=c)<>4 then raise exception 'result or penalty incorrect';end if;
 perform set_config('request.jwt.claim.sub',a::text,true);perform public.host_next_geography_round(room,1);
 for i in 0..4 loop
  update public.party_games set deadline=clock_timestamp()-interval '1 second' where room_id=room;
  if not public.advance_geography_game(room,2,'guessing') then raise exception 'timeout did not advance';end if;
  if i<4 and (public.get_geography_game(room)->>'step')::int<>i+1 then raise exception 'timeout step incorrect';end if;
 end loop;
 if public.get_geography_game(room)->>'phase'<>'results' or (select lives from private.globe_players where room_id=room and player_id=c)<>4 then raise exception 'all wrong should be a tie';end if;
 if public.advance_geography_game(room,2,'guessing') then raise exception 'settled twice';end if;
end $$;
do $$
declare a uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); snap jsonb;
begin
 perform set_config('request.jwt.claim.sub',a::text,true);perform public.start_solo_geography_selected(room,array['country-reveal']);
 update private.country_reveal_rounds set country='USA' where room_id=room;
 perform public.submit_country_reveal_answer(room,1,0,'USA');snap:=public.get_geography_game(room);
 if snap->>'phase'<>'results' or (select lives from private.globe_players where room_id=room and player_id=a)<>5 then raise exception 'solo result incorrect';end if;
end $$;

do $$
declare a uuid:=gen_random_uuid(); b uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); invite text;
begin
 perform set_config('request.jwt.claim.sub',a::text,true);perform public.create_party(room,'geografi','A');select invite_code into invite from public.party_rooms where id=room;
 perform set_config('request.jwt.claim.sub',b::text,true);perform public.join_party('geografi',invite,'B');
 perform set_config('request.jwt.claim.sub',a::text,true);perform public.set_geography_party_formats(room,array['country-reveal']);perform public.start_geography_game(room);update private.country_reveal_rounds set country='USA' where room_id=room;
 perform public.submit_country_reveal_answer(room,1,0,'USA');perform set_config('request.jwt.claim.sub',b::text,true);perform public.submit_country_reveal_answer(room,1,0,'USA');
 if exists(select 1 from private.globe_players where room_id=room and lives<>5) then raise exception 'tie incorrectly removed lives';end if;
 perform set_config('request.jwt.claim.sub',a::text,true);perform public.host_next_geography_round(room,1);update private.country_reveal_rounds set country='USA' where room_id=room and round_number=2;
 perform public.submit_country_reveal_answer(room,2,0,'USA');perform set_config('request.jwt.claim.sub',b::text,true);perform public.submit_country_reveal_answer(room,2,0,'Canada');
 if (select lives from private.globe_players where room_id=room and player_id=b)<>4 then raise exception 'one correct must cost other one life';end if;
end $$;
rollback;
