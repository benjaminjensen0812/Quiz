begin;
do $$
declare a uuid:=gen_random_uuid(); b uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); solo uuid:=gen_random_uuid(); invite text; snap jsonb;
begin
 perform set_config('request.jwt.claim.sub',a::text,true);perform public.start_solo_geography_selected(solo,array['flag-reveal']);
 perform public.give_up_flag_round(solo,1);snap:=public.get_geography_game(solo);
 if snap->>'phase'<>'results' or snap->>'answer' is null then raise exception 'Solo answer not revealed';end if;
 perform public.create_party(room,'geografi','A');select invite_code into invite from public.party_rooms where id=room;
 perform set_config('request.jwt.claim.sub',b::text,true);perform public.join_party('geografi',invite,'B');
 perform set_config('request.jwt.claim.sub',a::text,true);perform public.start_geography_game(room);update private.geography_games set selected_formats=array['flag-reveal'] where room_id=room;perform private.open_geography_round(room,2);
 perform public.give_up_flag_round(room,2);snap:=public.get_geography_game(room);
 if snap->>'phase'<>'guessing' or (snap->>'turn_player')::uuid<>b then raise exception 'Vote did not transfer turn';end if;
 if public.give_up_flag_round(room,2) then raise exception 'Duplicate vote accepted';end if;
 perform set_config('request.jwt.claim.sub',b::text,true);perform public.give_up_flag_round(room,2);snap:=public.get_geography_game(room);
 if snap->>'phase'<>'results' or snap->>'answer' is null then raise exception 'Votes did not reveal answer';end if;
 if exists(select 1 from private.globe_players where room_id=room and lives<>5) then raise exception 'Lives changed after all gave up';end if;
end $$;
rollback;
