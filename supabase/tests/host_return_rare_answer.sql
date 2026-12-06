begin;
do $$
declare host uuid:=gen_random_uuid(); guest uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); code text;
begin
 perform set_config('request.jwt.claim.sub',host::text,true);perform public.create_geography_party(room,'Vært',true);select invite_code into code from public.party_rooms where id=room;
 perform public.set_geography_party_formats(room,array['rare-answer']);perform set_config('request.jwt.claim.sub',guest::text,true);perform public.join_party('geografi',code,'Gæst');
 perform set_config('request.jwt.claim.sub',host::text,true);perform public.start_geography_game(room);
 insert into private.rare_answers(room_id,round_number,player_id,submitted) values(room,1,host,'Danmark');
 update public.party_games set phase='finished',deadline=null,winner_id=host where room_id=room;
 if not public.host_return_geography_lobby(room,1) then raise exception 'Host reset failed';end if;
 if exists(select 1 from private.rare_answers where room_id=room) or public.get_geography_game(room) is not null then raise exception 'Old game data remains'; end if;
 if (select count(*) from public.party_players where room_id=room)<>2 then raise exception 'Players lost during reset'; end if;
 perform public.start_geography_game(room);
 if (select count(*) from private.globe_players where room_id=room and lives=5)<>2 then raise exception 'New game did not restore lives'; end if;
end $$;
rollback;
