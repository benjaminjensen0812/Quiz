begin;
do $$
declare host uuid:=gen_random_uuid(); guest uuid:=gen_random_uuid(); third uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); solo_room uuid:=gen_random_uuid(); code text; snap jsonb; target bigint;
begin
 perform set_config('request.jwt.claim.sub',host::text,true);
 perform public.create_geography_party(room,'Vært',true);
 select invite_code into code from public.party_rooms where id=room;
 perform public.set_geography_party_formats(room,array['geography-dart']);
 perform set_config('request.jwt.claim.sub',guest::text,true); perform public.join_party('geografi',code,'Gæst');
 perform set_config('request.jwt.claim.sub',third::text,true); perform public.join_party('geografi',code,'Tredje');
 perform set_config('request.jwt.claim.sub',host::text,true); perform public.start_geography_game(room);
 update private.dart_rounds set region='WORLD',target=100000000,blind=true where room_id=room and round_number=1;
 perform public.change_geography_dart(room,1,'add','Danmark');
 snap:=public.get_geography_game(room);
 if (snap->'players'->0->'picks'->0->>'population') is not null or (snap->'players'->0->>'sum') is not null then raise exception 'Blind value leaked';end if;
 perform public.change_geography_dart(room,1,'lock');
 perform set_config('request.jwt.claim.sub',guest::text,true); snap:=public.get_geography_game(room);
 if snap->'players'->0->'picks'<>'null'::jsonb then raise exception 'Opponent picks leaked';end if;
 perform public.change_geography_dart(room,1,'add','Sverige');perform public.change_geography_dart(room,1,'lock');
 perform set_config('request.jwt.claim.sub',third::text,true);perform public.change_geography_dart(room,1,'add','Kina');
 snap:=public.get_geography_game(room);
 if snap->>'phase'<>'results' or not (snap->'players'->2->>'bust')::boolean or not (snap->'players'->2->>'lost_life')::boolean or (snap->'players'->0->>'lost_life')::boolean then raise exception 'Bust settlement failed %',snap;end if;
 if (snap->'players'->0->'picks'->0->>'population')::bigint is null then raise exception 'Result population missing';end if;
 if public.advance_geography_game(room,1,'guessing') then raise exception 'Settled twice';end if;
 perform set_config('request.jwt.claim.sub',host::text,true);
 perform public.start_solo_geography_selected(solo_room,array['geography-dart']);
 select (public.get_geography_game(solo_room)->>'target')::bigint into target;
 if target<10000000 then raise exception 'Invalid target';end if;
 perform public.change_geography_dart(solo_room,1,'lock');
 if public.get_geography_game(solo_room)->>'phase'<>'results' then raise exception 'Solo lock failed';end if;
end $$;

do $$
declare host uuid:=gen_random_uuid(); guest uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); code text; snap jsonb;
begin
 perform set_config('request.jwt.claim.sub',host::text,true);
 perform public.create_geography_party(room,'Vært',true);
 select invite_code into code from public.party_rooms where id=room;
 perform public.set_geography_party_formats(room,array['geography-dart']);
 perform set_config('request.jwt.claim.sub',guest::text,true); perform public.join_party('geografi',code,'Gæst');
 perform set_config('request.jwt.claim.sub',host::text,true); perform public.start_geography_game(room);
 update private.dart_rounds set region='WORLD',target=100000000 where room_id=room and round_number=1;
 perform public.change_geography_dart(room,1,'add','Danmark');
 perform public.change_geography_dart(room,1,'remove','Danmark');
 perform public.change_geography_dart(room,1,'add','Danmark');
 begin
  perform public.change_geography_dart(room,1,'add','Danmark');
  raise exception 'Duplicate accepted';
 exception when raise_exception then if sqlerrm<>'dart_duplicate' then raise;end if;end;
 perform public.change_geography_dart(room,1,'lock');
 perform set_config('request.jwt.claim.sub',guest::text,true);perform public.change_geography_dart(room,1,'add','Danmark');
 update public.party_games set deadline=clock_timestamp()-interval '1 second' where room_id=room;
 perform public.advance_geography_game(room,1,'guessing');snap:=public.get_geography_game(room);
 if snap->>'phase'<>'results' or (snap->'players'->0->>'lost_life')::boolean or (snap->'players'->1->>'lost_life')::boolean then raise exception 'Timeout or tied result failed';end if;
 perform set_config('request.jwt.claim.sub',host::text,true);perform public.host_next_geography_round(room,1);
 update private.dart_rounds set region='WORLD',target=(select population-1 from private.dart_countries c where c.code='DNK') where room_id=room and round_number=2;
 update private.globe_players set lives=1 where room_id=room;
 perform public.change_geography_dart(room,2,'add','Danmark');
 perform set_config('request.jwt.claim.sub',guest::text,true);perform public.change_geography_dart(room,2,'add','Danmark');
 snap:=public.get_geography_game(room);
 if snap->>'phase'<>'finished' or snap->>'winner_id' is not null or (snap->'players'->0->>'lives')::int<>0 or (snap->'players'->1->>'lives')::int<>0 then raise exception 'Simultaneous elimination failed %',snap;end if;
end $$;
rollback;
