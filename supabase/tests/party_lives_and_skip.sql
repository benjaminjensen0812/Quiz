begin;
do $$
declare host uuid:=gen_random_uuid(); guest uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); invite text; fmt text; n int:=1;
begin
 perform set_config('request.jwt.claim.sub',host::text,true);perform public.create_geography_party(room,'Vært',true);select invite_code into invite from public.party_rooms where id=room;
 perform public.set_geography_starting_lives(room,3);
 perform set_config('request.jwt.claim.sub',guest::text,true);perform public.join_party('geografi',invite,'Gæst');
 begin perform public.set_geography_starting_lives(room,2);raise exception 'guest changed lives';exception when raise_exception then if sqlerrm<>'geography_host_required' then raise;end if;end;
 perform set_config('request.jwt.claim.sub',host::text,true);perform public.start_geography_game(room);
 if exists(select 1 from private.globe_players where room_id=room and lives<>3) then raise exception 'Initial lives incorrect';end if;
 foreach fmt in array array['globe','rare-answer','shortest-route','top10','geoconnections','flag-reveal','country-reveal','geography-dart','scrambled','country-context'] loop
  update private.geography_games set selected_formats=array[fmt] where room_id=room;
  if not public.host_skip_geography_round(room,n) then raise exception 'Skip failed %',fmt;end if;n:=n+1;
  if (select round_number from public.party_games where room_id=room)<>n or (select quiz_type from public.party_games where room_id=room)<>fmt then raise exception 'Wrong round %',fmt;end if;
  if exists(select 1 from private.globe_players where room_id=room and lives<>3) then raise exception 'Skip changed lives';end if;
 end loop;
 perform set_config('request.jwt.claim.sub',guest::text,true);
 begin perform public.host_skip_geography_round(room,n);raise exception 'guest skipped';exception when raise_exception then if sqlerrm<>'geography_host_required' then raise;end if;end;
end $$;
rollback;
