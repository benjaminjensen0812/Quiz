begin;
do $$
declare host uuid:=gen_random_uuid(); guest uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); second_room uuid:=gen_random_uuid(); solo uuid:=gen_random_uuid(); invite text; first_question text; next_question text; v_kind text; i int;
begin
 perform set_config('request.jwt.claim.sub',host::text,true);
 perform public.create_geography_party(room,'Vært',true);
 select invite_code into invite from public.party_rooms where id=room;
 perform public.set_geography_party_formats(room,array['top10']);
 perform set_config('request.jwt.claim.sub',guest::text,true);perform public.join_party('geografi',invite,'Gæst');
 perform set_config('request.jwt.claim.sub',host::text,true);perform public.start_geography_game(room);
 select question_id into first_question from private.top10_rounds where room_id=room and round_number=1;
 update public.party_games set phase='finished',deadline=null,winner_id=host where room_id=room;
 if not public.host_return_geography_lobby(room,1) then raise exception 'Could not return';end if;
 perform public.start_geography_game(room);
 select question_id into next_question from private.top10_rounds where room_id=room and round_number=1;
 if first_question=next_question then raise exception 'Question repeated after lobby reset';end if;
 if not exists(select 1 from private.geography_question_history where owner_id=host and kind='top10' and item=first_question) then raise exception 'History lost on reset';end if;
 perform public.start_solo_geography_selected(solo,array['top10']);
 select question_id into next_question from private.top10_rounds where room_id=solo and round_number=1;
 if next_question=first_question then raise exception 'Party question repeated in solo';end if;
 perform public.create_geography_party(second_room,'Vært',true);
 perform public.set_geography_party_formats(second_room,array['top10']);
 select invite_code into invite from public.party_rooms where id=second_room;
 perform set_config('request.jwt.claim.sub',guest::text,true);perform public.join_party('geografi',invite,'Gæst');
 perform set_config('request.jwt.claim.sub',host::text,true);perform public.start_geography_game(second_room);
 select question_id into next_question from private.top10_rounds where room_id=second_room and round_number=1;
 if next_question=first_question then raise exception 'Question repeated in new lobby';end if;
 foreach v_kind in array array['country-reveal','shortest-route'] loop
  for i in 1..2 loop
   solo:=gen_random_uuid();perform public.start_solo_geography_selected(solo,array[v_kind]);
  end loop;
  if (select count(*) from private.geography_question_history where owner_id=host and kind=v_kind)<>2 then raise exception '% history not shared',v_kind;end if;
 end loop;
 if has_table_privilege('authenticated','private.geography_question_history','select') then raise exception 'History exposed';end if;
end $$;
rollback;
