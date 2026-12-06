begin;
do $$
declare host uuid:=gen_random_uuid(); guest uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); invite text; i int;
begin
 perform set_config('request.jwt.claim.sub',host::text,true);perform public.create_party(room,'geografi','Vært');select invite_code into invite from public.party_rooms where id=room;
 perform public.set_geography_party_formats(room,array['flag-reveal']);
 perform set_config('request.jwt.claim.sub',guest::text,true);perform public.join_party('geografi',invite,'Gæst');
 begin perform public.set_geography_party_formats(room,array['globe']);raise exception 'guest changed selection';exception when raise_exception then if sqlerrm<>'geography_host_required' then raise;end if;end;
 perform set_config('request.jwt.claim.sub',host::text,true);
 begin perform public.set_geography_party_formats(room,array[]::text[]);raise exception 'empty selection accepted';exception when raise_exception then if sqlerrm<>'solo_invalid_formats' then raise;end if;end;
 perform public.start_geography_game(room);
 if (select quiz_type from public.party_games where room_id=room)<>'flag-reveal' then raise exception 'start ignored selection';end if;
 for i in 2..5 loop perform private.open_geography_round(room,i);if (select quiz_type from public.party_games where room_id=room)<>'flag-reveal' then raise exception 'round ignored selection';end if;end loop;
 begin perform public.set_geography_party_formats(room,array['globe']);raise exception 'changed after start';exception when raise_exception then if sqlerrm<>'globe_game_in_progress' then raise;end if;end;
end $$;
rollback;
