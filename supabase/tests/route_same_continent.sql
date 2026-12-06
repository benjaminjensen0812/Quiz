begin;
do $$
declare host uuid:=gen_random_uuid(); guest uuid:=gen_random_uuid(); solo uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); invite text; rr private.route_rounds%rowtype; i int;
begin
 perform set_config('request.jwt.claim.sub',host::text,true);perform public.start_solo_geography_selected(solo,array['shortest-route']);
 for i in 1..8 loop
  if i>1 then perform private.open_geography_round(solo,i);end if;
  select * into strict rr from private.route_rounds where room_id=solo and round_number=i;
  if not exists(select 1 from private.route_country_regions a join private.route_country_regions b on a.region=b.region where a.code=rr.path[1] and b.code=rr.destination) then raise exception 'Solo countries have different continents';end if;
  if not private.route_is_local(rr.optimum) then raise exception 'Solo route crosses an excluded overseas border';end if;
 end loop;
 perform public.create_party(room,'geografi','Vært');select invite_code into invite from public.party_rooms where id=room;
 perform set_config('request.jwt.claim.sub',guest::text,true);perform public.join_party('geografi',invite,'Gæst');
 perform set_config('request.jwt.claim.sub',host::text,true);perform public.set_geography_party_formats(room,array['shortest-route']);perform public.start_geography_game(room);
 for i in 1..8 loop
  if i>1 then perform private.open_geography_round(room,i);end if;
  select * into strict rr from private.route_rounds where room_id=room and round_number=i;
  if not exists(select 1 from private.route_country_regions a join private.route_country_regions b on a.region=b.region where a.code=rr.path[1] and b.code=rr.destination) then raise exception 'Party countries have different continents';end if;
 end loop;
end $$;
rollback;
