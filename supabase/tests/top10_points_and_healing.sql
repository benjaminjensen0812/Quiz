begin;
do $$
declare host uuid:=gen_random_uuid(); guest uuid:=gen_random_uuid(); third uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); solo uuid:=gen_random_uuid(); invite text; answers text[]; question text; answer text; result jsonb; snap jsonb; score integer;
begin
 perform set_config('request.jwt.claim.sub',host::text,true);
 perform public.create_geography_party(room,'Vært',true); select r.invite_code into invite from public.party_rooms r where r.id=room;
 perform public.set_geography_party_formats(room,array['top10']);
 perform set_config('request.jwt.claim.sub',guest::text,true); perform public.join_party('geografi',invite,'Gæst');
 perform set_config('request.jwt.claim.sub',third::text,true); perform public.join_party('geografi',invite,'Tredje');
 perform set_config('request.jwt.claim.sub',host::text,true); perform public.start_geography_game(room);
 update private.top10_rounds set question_id='befolkning-verdensbanken-2023' where room_id=room;
 select q.answers,q.id into answers,question from private.top10_rounds r join private.top10_questions q on q.id=r.question_id where r.room_id=room;
 update private.globe_players set lives=3 where room_id=room and player_id=host;
 update private.top10_rounds set found=jsonb_build_object(answers[1],host,answers[2],host,answers[3],host),turn_player=host where room_id=room;
 if (select points from private.top10_player_score(room,1,host))<>27 then raise exception 'Incorrect score';end if;
 select coalesce(e.name,c.name_da,g.name_da) into answer from (select answers[4] value) v left join private.top10_answer_entries e on e.question_id=question and e.code=v.value left join private.rare_countries c on c.code=v.value left join private.globe_map_countries g on g.code=v.value;
 result:=public.submit_top10_answer(room,1,answer);
 if result->>'status'<>'correct' or (select lives from private.globe_players where room_id=room and player_id=host)<>4 then raise exception 'Healing threshold failed: %',result;end if;
 snap:=public.get_geography_game(room);
 if (snap->'players'->0->>'points')::int<>34 or (snap->'players'->0->>'correct_count')::int<>4 or (snap->'players'->0->>'best_rank')::int<>1 then raise exception 'Snapshot points incorrect %',snap;end if;
 update private.top10_rounds set turn_player=host where room_id=room;
 select coalesce(e.name,c.name_da,g.name_da) into answer from (select answers[5] value) v left join private.top10_answer_entries e on e.question_id=question and e.code=v.value left join private.rare_countries c on c.code=v.value left join private.globe_map_countries g on g.code=v.value;
 perform public.submit_top10_answer(room,1,answer);
 if (select lives from private.globe_players where room_id=room and player_id=host)<>4 then raise exception 'Healed twice';end if;
 -- A player on five lives consumes the bonus without gaining a sixth or saving it.
 update private.top10_rounds set found=jsonb_build_object(answers[1],guest,answers[2],guest,answers[3],guest),turn_player=guest,healed_players='{}' where room_id=room;
 perform set_config('request.jwt.claim.sub',guest::text,true);
 select coalesce(e.name,c.name_da,g.name_da) into answer from (select answers[4] value) v left join private.top10_answer_entries e on e.question_id=question and e.code=v.value left join private.rare_countries c on c.code=v.value left join private.globe_map_countries g on g.code=v.value;
 perform public.submit_top10_answer(room,1,answer);
 if (select lives from private.globe_players where room_id=room and player_id=guest)<>5 or not (select guest=any(healed_players) from private.top10_rounds where room_id=room) then raise exception 'Five-life cap failed';end if;
 update private.globe_players set lives=4 where room_id=room and player_id=guest;
 update private.top10_rounds set turn_player=guest where room_id=room;
 select coalesce(e.name,c.name_da,g.name_da) into answer from (select answers[5] value) v left join private.top10_answer_entries e on e.question_id=question and e.code=v.value left join private.rare_countries c on c.code=v.value left join private.globe_map_countries g on g.code=v.value;
 perform public.submit_top10_answer(room,1,answer);
 if (select lives from private.globe_players where room_id=room and player_id=guest)<>4 then raise exception 'Saved bonus was granted';end if;
 -- 10 points each: one answer loses to two answers.
 update private.top10_rounds set found=jsonb_build_object(answers[1],host,answers[5],guest,answers[7],guest) where room_id=room;
 update private.globe_players set lives=5,lost_life=false where room_id=room;
 perform private.finish_top10_points(room,1);
 if not (select lost_life from private.globe_players where room_id=room and player_id=third) then raise exception 'Zero-score player should lose';end if;
 -- Remove third player from this check: equal points, fewer answers loses.
 update public.party_games set phase='guessing',winner_id=null,deadline=clock_timestamp()+interval '30 seconds' where room_id=room;
 update private.globe_players set lives=case when player_id=third then 0 else 5 end,lost_life=false where room_id=room;
 perform private.finish_top10_points(room,1);
 if not (select lost_life from private.globe_players where room_id=room and player_id=guest) then raise exception 'Highest-answer tiebreak failed';end if;
 -- 12 points and two answers each: worse best rank loses.
 update public.party_games set phase='guessing',winner_id=null,deadline=clock_timestamp()+interval '30 seconds' where room_id=room;
 update private.globe_players set lives=case when player_id=third then 0 else 5 end,lost_life=false where room_id=room;
 update private.top10_rounds set found=jsonb_build_object(answers[1],host,answers[9],host,answers[2],guest,answers[8],guest) where room_id=room;
 perform private.finish_top10_points(room,1);
 if not (select lost_life from private.globe_players where room_id=room and player_id=guest) then raise exception 'Best-rank tiebreak failed';end if;
 -- Both zero: no penalty.
 update public.party_games set phase='guessing',winner_id=null,deadline=clock_timestamp()+interval '30 seconds' where room_id=room;
 update private.globe_players set lives=case when player_id=third then 0 else 5 end,lost_life=false where room_id=room;
 update private.top10_rounds set found='{}' where room_id=room;perform private.finish_top10_points(room,1);
 if exists(select 1 from private.globe_players where room_id=room and lost_life) then raise exception 'Exact tie lost life';end if;
 -- Submitting the tenth correct answer settles scores and removes exactly one life.
 update public.party_games set phase='guessing',winner_id=null,deadline=clock_timestamp()+interval '30 seconds' where room_id=room;
 update private.globe_players set lives=5,lost_life=false where room_id=room;
 update private.top10_rounds set found=jsonb_build_object(answers[1],host,answers[2],host,answers[3],host,answers[4],guest,answers[5],guest,answers[6],guest,answers[7],third,answers[8],third,answers[9],third),turn_player=host where room_id=room;
 perform set_config('request.jwt.claim.sub',host::text,true);
 select coalesce(e.name,c.name_da,g.name_da) into answer from (select answers[10] value) v left join private.top10_answer_entries e on e.question_id=question and e.code=v.value left join private.rare_countries c on c.code=v.value left join private.globe_map_countries g on g.code=v.value;
 perform public.submit_top10_answer(room,1,answer);snap:=public.get_geography_game(room);
 if snap->>'phase'<>'results' or not (select lost_life from private.globe_players where room_id=room and player_id=third) or (select count(*) from private.globe_players where room_id=room and lost_life)<>1 then raise exception 'Full list did not settle correctly %',snap;end if;
 -- Singleplayer shows points but never heals.
 perform set_config('request.jwt.claim.sub',host::text,true);perform public.start_solo_geography_selected(solo,array['top10']);
 select q.answers,q.id into answers,question from private.top10_rounds r join private.top10_questions q on q.id=r.question_id where r.room_id=solo;
 update private.globe_players set lives=3 where room_id=solo and player_id=host;
 update private.top10_rounds set found=jsonb_build_object(answers[1],host,answers[2],host,answers[3],host) where room_id=solo;
 select coalesce(e.name,c.name_da,g.name_da) into answer from (select answers[4] value) v left join private.top10_answer_entries e on e.question_id=question and e.code=v.value left join private.rare_countries c on c.code=v.value left join private.globe_map_countries g on g.code=v.value;
 perform public.submit_top10_answer(solo,1,answer);
 if (select lives from private.globe_players where room_id=solo and player_id=host)<>3 or (public.get_geography_game(solo)->'players'->0->>'points')::int<>34 then raise exception 'Solo points or life changed incorrectly';end if;
end $$;
rollback;
