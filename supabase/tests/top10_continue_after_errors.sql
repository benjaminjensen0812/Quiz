begin;
do $$
declare a uuid:=gen_random_uuid(); b uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); invite text; answers text[]; snap jsonb; response jsonb;
begin
 perform set_config('request.jwt.claim.sub',a::text,true);perform public.create_geography_party(room,'A',true);select invite_code into invite from public.party_rooms where id=room;
 perform public.set_geography_party_formats(room,array['top10']);perform set_config('request.jwt.claim.sub',b::text,true);perform public.join_party('geografi',invite,'B');
 perform set_config('request.jwt.claim.sub',a::text,true);perform public.start_geography_game(room);
 update private.top10_rounds set question_id='befolkning-verdensbanken-2023',turn_player=a where room_id=room;
 select q.answers into answers from private.top10_questions q where q.id='befolkning-verdensbanken-2023';
 update private.top10_rounds set found=jsonb_build_object(answers[1],a,answers[2],b) where room_id=room;
 perform private.top10_error(room,1,a,false);perform private.top10_error(room,1,a,false);perform private.top10_error(room,1,a,false);
 if (select phase from public.party_games where room_id=room)<>'guessing' or (select lives from private.globe_players where room_id=room and player_id=a)<>5 or (select turn_player from private.top10_rounds where room_id=room)<>b then raise exception 'First player must stop without penalty';end if;
 perform set_config('request.jwt.claim.sub',b::text,true);response:=public.submit_top10_answer(room,1,'USA');
 if response->>'status'<>'correct' or (select turn_player from private.top10_rounds where room_id=room)<>b then raise exception 'Remaining player cannot continue';end if;
 perform private.top10_error(room,1,b,true);perform private.top10_error(room,1,b,true);perform private.top10_error(room,1,b,true);
 if (select phase from public.party_games where room_id=room)<>'results' or (select lives from private.globe_players where room_id=room and player_id=a)<>4 then raise exception 'Lowest score should lose life';end if;
 -- Equal points: best single answer decides, even if the other player found more answers.
 update public.party_games set phase='guessing',winner_id=null,deadline=clock_timestamp()+interval '30 seconds' where room_id=room;
 update private.globe_players set lives=5,lost_life=false where room_id=room;
 update private.top10_rounds set found=jsonb_build_object(answers[1],a,answers[5],b,answers[7],b) where room_id=room;
 perform private.finish_top10_points(room,1);
 if not (select lost_life from private.globe_players where room_id=room and player_id=b) then raise exception 'Highest answer tiebreak failed';end if;
end $$;
rollback;
