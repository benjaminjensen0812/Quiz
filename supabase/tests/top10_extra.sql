begin;
do $$
declare host uuid:=gen_random_uuid(); guest uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); party uuid:=gen_random_uuid(); invite text; q record; e record; result jsonb; snap jsonb; alias text;
begin
 perform set_config('request.jwt.claim.sub',host::text,true);
 perform public.start_solo_geography_selected(room,array['top10']);
 for q in select * from private.top10_questions where id like 'geografi-ekstra-%' loop
  update private.top10_rounds set question_id=q.id,found='{}' where room_id=room and round_number=1;
  update public.party_games set phase='guessing',deadline=clock_timestamp()+interval '1 hour' where room_id=room;
  snap:=public.get_geography_game(room);
  if snap->>'answer_kind'<>q.answer_kind or jsonb_array_length(snap->'slots')<>10 or snap->'slots' <> '[null,null,null,null,null,null,null,null,null,null]'::jsonb then raise exception 'Answers exposed or malformed for %',q.id; end if;
  for e in select * from private.top10_answer_entries where question_id=q.id order by array_position(q.answers,code) loop
   result:=public.submit_top10_answer(room,1,e.name);
   if result->>'status'<>'correct' or result->>'code'<>e.code then raise exception '%: % rejected: %',q.id,e.name,result; end if;
   if cardinality(e.aliases)>0 and (select phase from public.party_games where room_id=room)='guessing' then
    foreach alias in array e.aliases loop
     result:=public.submit_top10_answer(room,1,alias);
     if result->>'status'<>'duplicate' then raise exception '%: alias % rejected: %',q.id,alias,result; end if;
    end loop;
   end if;
  end loop;
  if (select phase from public.party_games where room_id=room)<>'results' then raise exception '% did not end',q.id; end if;
 end loop;
 perform public.create_party(party,'geografi','Vært'); select invite_code into invite from public.party_rooms where id=party;
 perform set_config('request.jwt.claim.sub',guest::text,true); perform public.join_party('geografi',invite,'Gæst');
 perform set_config('request.jwt.claim.sub',host::text,true); perform public.start_geography_game(party);
 update private.geography_games set selected_formats=array['top10'] where room_id=party;
 perform private.open_geography_round(party,2); update private.top10_rounds set turn_player=host where room_id=party and round_number=2;
 update private.top10_rounds set question_id='geografi-ekstra-20' where room_id=party and round_number=2;
 result:=public.submit_top10_answer(party,2,'HND'); if result->>'status'<>'correct' then raise exception 'airport alias rejected'; end if;
 perform set_config('request.jwt.claim.sub',guest::text,true);
 result:=public.submit_top10_answer(party,2,'DXB'); if result->>'status'<>'correct' then raise exception 'party turn did not advance'; end if;
end $$;
rollback;
