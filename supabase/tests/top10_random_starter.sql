begin;
do $$
declare host uuid:=gen_random_uuid(); guest uuid:=gen_random_uuid(); third uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); invite text; i integer;
begin
 perform set_config('request.jwt.claim.sub',host::text,true);perform public.create_geography_party(room,'Vært',true);
 select invite_code into invite from public.party_rooms where id=room;
 perform public.set_geography_party_formats(room,array['top10']);
 perform set_config('request.jwt.claim.sub',guest::text,true);perform public.join_party('geografi',invite,'Gæst');
 perform set_config('request.jwt.claim.sub',third::text,true);perform public.join_party('geografi',invite,'Tredje');
 perform set_config('request.jwt.claim.sub',host::text,true);perform public.start_geography_game(room);
 perform setseed(0.42);
 for i in 2..40 loop perform private.open_geography_round(room,i);end loop;
 if (select count(distinct turn_player) from private.top10_rounds where room_id=room)<>3 then raise exception 'Not all players can start';end if;
 update private.globe_players set lives=0 where room_id=room and player_id=guest;
 for i in 41..50 loop perform private.open_geography_round(room,i);end loop;
 if exists(select 1 from private.top10_rounds where room_id=room and round_number>=41 and turn_player=guest) then raise exception 'Eliminated player started';end if;
end $$;
rollback;
