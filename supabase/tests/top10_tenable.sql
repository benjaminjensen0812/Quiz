begin;
do $$
declare player uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); q record; e record; response jsonb; snap jsonb; cnt int;
begin
 perform set_config('request.jwt.claim.sub',player::text,true);
 perform public.start_solo_geography_selected(room,array['top10']);
 for q in select * from private.top10_questions where id like 'tenable-2026-%' order by id loop
  for e in select * from private.top10_answer_entries where question_id=q.id loop
   update private.top10_rounds set question_id=q.id,found='{}',answers_override=null where room_id=room and round_number=1;
   update public.party_games set phase='guessing',deadline=clock_timestamp()+interval '100 years' where room_id=room;
   response:=public.submit_top10_answer(room,1,e.name);
   if response->>'status'<>'correct' then raise exception '%: % rejected: %',q.id,e.name,response;end if;
  end loop;
 end loop;
 if (select count(*) from private.top10_questions where id like 'tenable-2026-%')<>19 then raise exception 'Missing questions';end if;
 update private.top10_rounds set question_id='tenable-2026-7',found='{}',answers_override=null where room_id=room and round_number=1;
 response:=public.submit_top10_answer(room,1,'USA, Canada');
 if response->>'status'<>'correct' then raise exception 'Reverse pair rejected: %',response;end if;
 response:=public.submit_top10_answer(room,1,'Canada og USA');
 if response->>'status'<>'duplicate' then raise exception 'Reverse pair not duplicate: %',response;end if;
 update private.top10_rounds set question_id='tenable-2026-14',found='{}',answers_override=null where room_id=room and round_number=1;
 response:=public.submit_top10_answer(room,1,'Congo');
 if response->>'status'<>'ambiguous' then raise exception 'Ambiguous Congo accepted';end if;
 response:=public.submit_top10_answer(room,1,'Zambia');
 snap:=public.get_geography_game(room);
 if response->>'status'<>'correct' or not exists(select 1 from jsonb_array_elements(snap->'slots') entry where entry->>'code'='ZMB' and (entry->>'rank')::integer=7) then raise exception 'Zambia tie missing: %',snap;end if;
 update private.top10_rounds set question_id='tenable-2026-19',found='{}',answers_override=null where room_id=room and round_number=1;
 response:=public.submit_top10_answer(room,1,'Ukraine');
 if response->>'status'<>'correct' then raise exception 'Ukraine tie rejected: %',response;end if;
 snap:=public.get_geography_game(room);
 if (snap->'players'->0->>'points')::int<>1 then raise exception 'Tied rank points incorrect';end if;
 response:=public.submit_top10_answer(room,1,'Slovenien');
 if response->>'status'<>'correct' then raise exception 'Both tied countries must be accepted';end if;
 update private.top10_rounds set question_id='tenable-2026-9',found='{}',answers_override=null where room_id=room and round_number=1;
 response:=public.submit_top10_answer(room,1,'DRC');
 if response->>'status'<>'correct' then raise exception 'DRC alias rejected: %',response;end if;
end $$;
do $$
declare host uuid:=gen_random_uuid(); guest uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); invite text; response jsonb; snap jsonb;
begin
 perform set_config('request.jwt.claim.sub',host::text,true);perform public.create_geography_party(room,'Vært',true);
 select invite_code into invite from public.party_rooms where id=room;
 perform public.set_geography_party_formats(room,array['top10']);
 perform set_config('request.jwt.claim.sub',guest::text,true);perform public.join_party('geografi',invite,'Gæst');
 perform set_config('request.jwt.claim.sub',host::text,true);perform public.start_geography_game(room);
 update private.top10_rounds set question_id='tenable-2026-7',turn_player=host where room_id=room;
 response:=public.submit_top10_answer(room,1,'USA, Canada');
 perform set_config('request.jwt.claim.sub',guest::text,true);
 response:=public.submit_top10_answer(room,1,'Rusland og Kazakhstan');
 snap:=public.get_geography_game(room);
 if response->>'status'<>'correct' or (snap->'players'->0->>'points')::int<>10 or (snap->'players'->1->>'points')::int<>9 then raise exception 'Party pair scores incorrect: %',snap;end if;
end $$;
rollback;
