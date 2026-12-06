begin;
do $$
declare host uuid:=gen_random_uuid(); guest uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); code text;
begin
 perform set_config('request.jwt.claim.sub',host::text,true);
 perform public.create_geography_party(room,'Vært',true);
 select invite_code into code from public.party_rooms where id=room;
 perform public.set_geography_party_formats(room,array['geography-dart']);
 perform set_config('request.jwt.claim.sub',guest::text,true); perform public.join_party('geografi',code,'Gæst');
 perform set_config('request.jwt.claim.sub',host::text,true); perform public.start_geography_game(room);
 if public.host_return_geography_lobby(room,1) then raise exception 'Unfinished game reset';end if;
 update private.globe_players set lives=1 where room_id=room;
 update private.dart_rounds set region='WORLD',target=10000000 where room_id=room;
 perform public.change_geography_dart(room,1,'add','Kina');
 perform set_config('request.jwt.claim.sub',guest::text,true);perform public.change_geography_dart(room,1,'add','Kina');
 begin
  perform public.host_return_geography_lobby(room,1);
  raise exception 'Guest reset the game';
 exception when raise_exception then if sqlerrm<>'geography_host_required' then raise;end if;end;
 perform set_config('request.jwt.claim.sub',host::text,true);
 if not public.host_return_geography_lobby(room,1) then raise exception 'Host could not reset';end if;
 if exists(select 1 from public.party_games where room_id=room) or exists(select 1 from private.dart_rounds where room_id=room) or (select count(*) from public.party_players where room_id=room)<>2 then raise exception 'Reset did not preserve room and players';end if;
 if public.get_geography_game(room) is not null then raise exception 'Game snapshot still exists';end if;
 perform public.start_geography_game(room);
 if not exists(select 1 from public.party_games where room_id=room and phase='guessing') or (select count(*) from private.globe_players where room_id=room and lives=5)<>2 then raise exception 'Could not start a fresh game';end if;
end $$;
rollback;
