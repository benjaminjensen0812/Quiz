begin;
do $$
declare a uuid:=gen_random_uuid(); b uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); invite text; snap jsonb; result jsonb;
begin
 if private.match_flag_answer('danmakr')<>'DNK' then raise exception 'transposed spelling not recognised';end if;
 perform set_config('request.jwt.claim.sub',a::text,true);perform public.create_party(room,'geografi','A');select invite_code into invite from public.party_rooms where id=room;
 perform set_config('request.jwt.claim.sub',b::text,true);perform public.join_party('geografi',invite,'B');
 perform set_config('request.jwt.claim.sub',a::text,true);perform public.start_geography_game(room);update private.geography_games set selected_formats=array['flag-reveal'] where room_id=room;perform private.open_geography_round(room,2);
 update private.flag_rounds set country='USA' where room_id=room and round_number=2;
 snap:=public.get_geography_game(room);if snap->>'stage'<>'choose' or snap->>'answer' is not null then raise exception 'incorrect initial state';end if;
 perform public.reveal_flag_circle(room,2,250,300);snap:=public.get_geography_game(room);if snap->>'stage'<>'countdown' or jsonb_array_length(snap->'reveals')<>1 then raise exception 'reveal failed';end if;
 begin perform public.submit_flag_answer(room,2,'USA');raise exception 'early answer accepted';exception when raise_exception then if sqlerrm<>'party_turn_changed' then raise;end if;end;
 update public.party_games set deadline=clock_timestamp()-interval '1 second' where room_id=room;perform public.advance_geography_game(room,2,'guessing');
 result:=public.submit_flag_answer(room,2,'Canada');if (result->>'correct')::boolean then raise exception 'wrong answer accepted';end if;
 begin perform public.submit_flag_answer(room,2,'USA');raise exception 'second guess accepted';exception when raise_exception then if sqlerrm<>'party_turn_changed' then raise;end if;end;
 perform set_config('request.jwt.claim.sub',b::text,true);result:=public.submit_flag_answer(room,2,'USA');if not (result->>'correct')::boolean then raise exception 'correct answer rejected';end if;
 if (select lives from private.globe_players where room_id=room and player_id=a)<>4 then raise exception 'life not deducted';end if;
 snap:=public.get_geography_game(room);if snap->>'phase'<>'results' or snap->>'answer' is null then raise exception 'result not revealed';end if;
end $$;

do $$
declare a uuid:=gen_random_uuid(); b uuid:=gen_random_uuid(); c uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); solo uuid:=gen_random_uuid(); invite text; snap jsonb; player uuid; before_radius numeric;
begin
 perform set_config('request.jwt.claim.sub',a::text,true);perform public.create_party(room,'geografi','A');select invite_code into invite from public.party_rooms where id=room;
 perform set_config('request.jwt.claim.sub',b::text,true);perform public.join_party('geografi',invite,'B');
 perform set_config('request.jwt.claim.sub',c::text,true);perform public.join_party('geografi',invite,'C');
 perform set_config('request.jwt.claim.sub',a::text,true);perform public.start_geography_game(room);update private.geography_games set selected_formats=array['flag-reveal'] where room_id=room;perform private.open_geography_round(room,2);update private.flag_rounds set country='USA' where room_id=room and round_number=2;
 update public.party_games set deadline=clock_timestamp()-interval '1 second' where room_id=room;perform public.advance_geography_game(room,2,'guessing');
 snap:=public.get_geography_game(room);if snap->>'stage'<>'countdown' or jsonb_array_length(snap->'reveals')<>1 then raise exception 'automatic reveal failed';end if;
 before_radius:=(snap->'reveals'->0->>'r')::numeric;
 update public.party_games set deadline=clock_timestamp()-interval '1 second' where room_id=room;perform public.advance_geography_game(room,2,'guessing');
 foreach player in array array[a,b,c] loop perform set_config('request.jwt.claim.sub',player::text,true);perform public.submit_flag_answer(room,2,'Canada');end loop;
 snap:=public.get_geography_game(room);if snap->>'stage'<>'choose' or (snap->>'turn_player')::uuid<>b then raise exception 'turn did not advance after all guesses';end if;
 perform set_config('request.jwt.claim.sub',b::text,true);perform public.reveal_flag_circle(room,2,500,300);snap:=public.get_geography_game(room);
 if (snap->'reveals'->1->>'r')::numeric<=before_radius then raise exception 'circle did not grow';end if;
 update public.party_games set deadline=clock_timestamp()-interval '1 second' where room_id=room;perform public.advance_geography_game(room,2,'guessing');perform public.submit_flag_answer(room,2,'USA');
 if (select count(*) from private.globe_players where room_id=room and lives=4)<>2 then raise exception 'three player penalty failed';end if;
 if public.advance_geography_game(room,2,'guessing') then raise exception 'round settled twice';end if;
 perform set_config('request.jwt.claim.sub',a::text,true);perform public.start_solo_geography_selected(solo,array['flag-reveal']);
 update private.flag_rounds set country='USA' where room_id=solo;perform public.reveal_flag_circle(solo,1,100,100);update public.party_games set deadline=clock_timestamp()-interval '1 second' where room_id=solo;perform public.advance_geography_game(solo,1,'guessing');perform public.submit_flag_answer(solo,1,'USA');
 if public.get_geography_game(solo)->>'phase'<>'results' or (select lives from private.globe_players where room_id=solo and player_id=a)<>5 then raise exception 'solo failed';end if;
end $$;
rollback;
