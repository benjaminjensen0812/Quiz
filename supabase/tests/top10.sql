-- Kør efter migrationerne; testdata rulles tilbage.
begin;
do $$ declare host uuid:=gen_random_uuid(); guest uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); solo_room uuid:=gen_random_uuid(); code text; snap jsonb; ans text; result jsonb; begin
 perform set_config('request.jwt.claim.sub',host::text,true);
 perform public.start_solo_geography_selected(solo_room,array['top10']);
 snap:=public.get_geography_game(solo_room); if snap->>'type'<>'top10' or jsonb_array_length(snap->'slots')<>10 then raise exception 'solo start failed'; end if;
 select coalesce(e.name,c.name_da) into ans from private.top10_rounds r join private.top10_questions q on q.id=r.question_id left join private.top10_answer_entries e on e.question_id=q.id and e.code=q.answers[1] left join private.rare_countries c on c.code=q.answers[1] where r.room_id=solo_room;
 result:=public.submit_top10_answer(solo_room,1,ans); if result->>'status'<>'correct' then raise exception 'solo answer failed %', result; end if;
 result:=public.submit_top10_answer(solo_room,1,ans); if result->>'status'<>'duplicate' then raise exception 'duplicate failed'; end if;
 perform public.reveal_solo_top10(solo_room,1); if public.get_geography_game(solo_room)->>'phase'<>'results' then raise exception 'reveal failed'; end if;
 perform public.create_party(room,'geografi','Vært'); select invite_code into code from public.party_rooms where id=room;
 perform set_config('request.jwt.claim.sub',guest::text,true); perform public.join_party('geografi',code,'Gæst');
 perform set_config('request.jwt.claim.sub',host::text,true); perform public.start_geography_game(room);
 update private.geography_games set selected_formats=array['top10'] where room_id=room; perform private.open_geography_round(room,2); update private.top10_rounds set turn_player=host where room_id=room and round_number=2;
 select coalesce(e.name,c.name_da) into ans from private.top10_rounds r join private.top10_questions q on q.id=r.question_id left join private.top10_answer_entries e on e.question_id=q.id and e.code=q.answers[1] left join private.rare_countries c on c.code=q.answers[1] where r.room_id=room and r.round_number=2;
 result:=public.submit_top10_answer(room,2,ans); if result->>'status'<>'correct' then raise exception 'party correct failed'; end if;
 perform set_config('request.jwt.claim.sub',guest::text,true); result:=public.submit_top10_answer(room,2,ans); if result->>'status'<>'duplicate' then raise exception 'party duplicate failed'; end if;
 perform public.submit_top10_answer(room,2,'forkert');
 perform set_config('request.jwt.claim.sub',host::text,true); perform public.submit_top10_answer(room,2,'forkert');
 perform set_config('request.jwt.claim.sub',guest::text,true); perform public.submit_top10_answer(room,2,'forkert');
 perform set_config('request.jwt.claim.sub',host::text,true); perform public.submit_top10_answer(room,2,'forkert');
 perform set_config('request.jwt.claim.sub',guest::text,true); perform public.submit_top10_answer(room,2,'forkert');
 perform set_config('request.jwt.claim.sub',host::text,true); perform public.submit_top10_answer(room,2,'forkert');
 if (select lives from private.globe_players where room_id=room and player_id=guest)<>4 or public.get_geography_game(room)->>'phase'<>'results' then raise exception 'party penalty failed'; end if;
 end $$;
do $$ declare host uuid:=gen_random_uuid(); guest uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); code text; snap jsonb; i int; begin
 perform set_config('request.jwt.claim.sub',host::text,true); perform public.create_party(room,'geografi','Vært'); select invite_code into code from public.party_rooms where id=room;
 perform set_config('request.jwt.claim.sub',guest::text,true); perform public.join_party('geografi',code,'Gæst');
 perform set_config('request.jwt.claim.sub',host::text,true); perform public.start_geography_game(room); update private.geography_games set selected_formats=array['top10'] where room_id=room; perform private.open_geography_round(room,2); update private.top10_rounds set turn_player=host where room_id=room and round_number=2;
 update private.top10_rounds r set found=jsonb_build_object((select answers[1] from private.top10_questions where id=r.question_id),guest) where room_id=room and round_number=2;
 for i in 1..6 loop update public.party_games set deadline=clock_timestamp()-interval '1 second' where room_id=room; perform public.advance_geography_game(room,2,'guessing'); end loop;
 snap:=public.get_geography_game(room); if snap->>'phase'<>'results' or (select lives from private.globe_players where room_id=room and player_id=host)<>4 then raise exception 'timeout penalty failed %',snap; end if;
 if public.advance_geography_game(room,2,'guessing') then raise exception 'duplicate timeout applied'; end if;
 if not public.host_next_geography_round(room,2) then raise exception 'host next failed'; end if;
 if public.get_geography_game(room)->>'type'<>'top10' then raise exception 'selected format ignored'; end if;
 end $$;
do $$ declare host uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); question record; code text; name text; result jsonb; begin
 perform set_config('request.jwt.claim.sub',host::text,true); perform public.start_solo_geography_selected(room,array['top10']);
 for question in select * from private.top10_questions loop
  update private.top10_rounds set question_id=question.id,found='{}' where room_id=room and round_number=1;
  update public.party_games set phase='guessing',deadline=clock_timestamp()+interval '1 hour' where room_id=room;
  foreach code in array question.answers loop
   select coalesce(e.name,r.name_da,c.name_da) into name from (select code value) v left join private.top10_answer_entries e on e.question_id=question.id and e.code=v.value left join private.rare_countries r on r.code=v.value left join private.globe_map_countries c on c.code=v.value;
   result:=public.submit_top10_answer(room,1,name); if result->>'status'<>'correct' then raise exception 'answer % (%) in % failed: %',name,code,question.id,result; end if;
  end loop;
  if public.get_geography_game(room)->>'phase'<>'results' then raise exception 'list not finished: %',question.id; end if;
 end loop;
end $$;
rollback;
