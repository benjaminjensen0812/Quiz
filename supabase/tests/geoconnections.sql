begin;
do $$
declare a uuid:=gen_random_uuid(); b uuid:=gen_random_uuid(); c uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); solo uuid:=gen_random_uuid(); invite text; rr private.geoconnection_rounds%rowtype; ids text[]; g record; codes text[]; result jsonb; snap jsonb; i integer;
begin
 perform set_config('request.jwt.claim.sub',a::text,true); perform public.start_solo_geography_selected(solo,array['geoconnections']);
 snap:=public.get_geography_game(solo); if jsonb_array_length(snap->'cards')<>16 or jsonb_array_length(snap->'groups')<>0 then raise exception 'solo snapshot';end if;
 select * into rr from private.geoconnection_rounds where room_id=solo;
 select group_ids into ids from private.geoconnection_boards where id=rr.board_id;
 select array_agg(code order by n) into codes from (select x->>'code' code,n from private.geoconnection_groups grp cross join lateral jsonb_array_elements(grp.countries) with ordinality t(x,n) where grp.id=ids[1] and n<=3 union all select x->>'code',5 from private.geoconnection_groups grp cross join lateral jsonb_array_elements(grp.countries) with ordinality t(x,n) where grp.id=ids[2] and n=1) picked;
 result:=public.submit_geoconnections(solo,1,codes);
 if (result->>'correct')::boolean or not (result->>'one_away')::boolean then raise exception 'one-away detection failed';end if;
 for g in select * from private.geoconnection_groups where id=any(ids) loop
  select array_agg(x->>'code') into codes from jsonb_array_elements(g.countries) x;
  result:=public.submit_geoconnections(solo,1,codes);if not (result->>'correct')::boolean then raise exception 'group rejected';end if;
 end loop;
 if public.get_geography_game(solo)->>'phase'<>'results' then raise exception 'solo did not finish';end if;
 perform public.create_party(room,'geografi','Vært');select invite_code into invite from public.party_rooms where id=room;
 perform set_config('request.jwt.claim.sub',b::text,true);perform public.join_party('geografi',invite,'To');
 perform set_config('request.jwt.claim.sub',c::text,true);perform public.join_party('geografi',invite,'Tre');
 perform set_config('request.jwt.claim.sub',gen_random_uuid()::text,true);
 begin perform public.join_party('geografi',invite,'Fire');raise exception 'fourth player accepted';exception when raise_exception then if sqlerrm<>'party_full' then raise;end if;end;
 perform set_config('request.jwt.claim.sub',a::text,true);perform public.start_geography_game(room);update private.geography_games set selected_formats=array['geoconnections'] where room_id=room;perform private.open_geography_round(room,2);
 select * into rr from private.geoconnection_rounds where room_id=room and round_number=2;select group_ids into ids from private.geoconnection_boards where id=rr.board_id;
 select array_agg(x->>'code') into codes from private.geoconnection_groups grp cross join lateral jsonb_array_elements(grp.countries) x where grp.id=ids[1];
 result:=public.submit_geoconnections(room,2,codes);if not (result->>'correct')::boolean then raise exception 'party group rejected';end if;
 if (public.get_geography_game(room)->>'turn_player')::uuid<>b then raise exception 'turn not passed';end if;
 begin perform public.give_up_geoconnections(room,2);raise exception 'wrong turn accepted';exception when raise_exception then if sqlerrm<>'party_turn_changed' then raise;end if;end;
 perform set_config('request.jwt.claim.sub',b::text,true);perform public.give_up_geoconnections(room,2);
 if (public.get_geography_game(room)->>'turn_player')::uuid<>c then raise exception 'third player not reached';end if;
 perform set_config('request.jwt.claim.sub',c::text,true);perform public.give_up_geoconnections(room,2);
 if not (public.get_geography_game(room)->>'extra_time')::boolean then raise exception 'extra time missing';end if;
 update public.party_games set deadline=clock_timestamp()-interval '1 second' where room_id=room;
 perform set_config('request.jwt.claim.sub',a::text,true);perform public.advance_geography_game(room,2,'guessing');
 if (select lives from private.globe_players where room_id=room and player_id=b)<>4 or (select lives from private.globe_players where room_id=room and player_id=c)<>4 then raise exception '3-player penalty wrong';end if;
 if public.advance_geography_game(room,2,'guessing') then raise exception 'settled twice';end if;
end $$;

do $$
declare a uuid:=gen_random_uuid(); b uuid:=gen_random_uuid(); c uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); invite text; rr private.geoconnection_rounds%rowtype; ids text[]; codes text[]; snap jsonb; result jsonb;
begin
 perform set_config('request.jwt.claim.sub',a::text,true);perform public.create_party(room,'geografi','A');select invite_code into invite from public.party_rooms where id=room;
 perform set_config('request.jwt.claim.sub',b::text,true);perform public.join_party('geografi',invite,'B');
 perform set_config('request.jwt.claim.sub',a::text,true);perform public.start_geography_game(room);update private.geography_games set selected_formats=array['geoconnections'] where room_id=room;perform private.open_geography_round(room,2);
 select * into rr from private.geoconnection_rounds where room_id=room and round_number=2;select group_ids into ids from private.geoconnection_boards where id=rr.board_id;
 perform public.give_up_geoconnections(room,2);perform set_config('request.jwt.claim.sub',b::text,true);
 select array_agg(x->>'code') into codes from private.geoconnection_groups grp cross join lateral jsonb_array_elements(grp.countries) x where grp.id=ids[1];perform public.submit_geoconnections(room,2,codes);
 select array_agg(x->>'code') into codes from private.geoconnection_groups grp cross join lateral jsonb_array_elements(grp.countries) x where grp.id=ids[2];perform public.submit_geoconnections(room,2,codes);
 if (select lives from private.globe_players where room_id=room and player_id=a)<>3 then raise exception '0-0 surrender then 2 groups must lose two lives';end if;
 if not exists(select 1 from jsonb_array_elements(public.get_geography_game(room)->'players') x where x->>'id'=a::text and (x->>'lost_lives')::int=2) then raise exception 'two lost lives missing from snapshot';end if;
 if jsonb_array_length(public.get_geography_game(room)->'groups')<>4 then raise exception 'full answers not revealed';end if;
 perform set_config('request.jwt.claim.sub',a::text,true);perform public.host_next_geography_round(room,2);
 perform public.give_up_geoconnections(room,3);perform set_config('request.jwt.claim.sub',b::text,true);perform public.give_up_geoconnections(room,3);
 if (select lives from private.globe_players where room_id=room and player_id=a)<>3 or (select lives from private.globe_players where room_id=room and player_id=b)<>5 then raise exception 'all surrender changed lives';end if;
end $$;

do $$
declare a uuid:=gen_random_uuid(); b uuid:=gen_random_uuid(); c uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); invite text; codes text[]; g record; result jsonb; i integer;
begin
 perform set_config('request.jwt.claim.sub',a::text,true);perform public.create_party(room,'geografi','A');select invite_code into invite from public.party_rooms where id=room;
 perform set_config('request.jwt.claim.sub',b::text,true);perform public.join_party('geografi',invite,'B');
 perform set_config('request.jwt.claim.sub',c::text,true);perform public.join_party('geografi',invite,'C');
 perform set_config('request.jwt.claim.sub',a::text,true);perform public.start_geography_game(room);
 update private.geography_games set selected_formats=array['top10'] where room_id=room;perform private.open_geography_round(room,2);
 update private.top10_rounds set question_id='areal-stoerst',turn_player=a where room_id=room and round_number=2;
 perform public.submit_top10_answer(room,2,'Rusland');
 if (public.get_geography_game(room)->>'turn_player')::uuid<>b then raise exception 'top10 failed a->b';end if;
 perform set_config('request.jwt.claim.sub',b::text,true);perform public.submit_top10_answer(room,2,'Canada');
 if (public.get_geography_game(room)->>'turn_player')::uuid<>c then raise exception 'top10 failed b->c';end if;
 perform set_config('request.jwt.claim.sub',c::text,true);perform public.submit_top10_answer(room,2,'Kina');
 if (public.get_geography_game(room)->>'turn_player')::uuid<>a then raise exception 'top10 failed c->a';end if;
 insert into private.route_rounds(room_id,round_number,destination,path,optimum,turn_player) values(room,3,'NLD',array['ESP'],private.route_shortest_path('ESP','NLD'),a);
 update public.party_games set quiz_type='shortest-route',phase='guessing',round_number=3,deadline=clock_timestamp()+interval '1 hour' where room_id=room;
 perform set_config('request.jwt.claim.sub',a::text,true);perform public.submit_route_country(room,3,'Frankrig');
 if (public.get_geography_game(room)->>'turn_player')::uuid<>b then raise exception 'route failed a->b';end if;
 perform set_config('request.jwt.claim.sub',b::text,true);perform public.submit_route_country(room,3,'Belgien');
 if (public.get_geography_game(room)->>'turn_player')::uuid<>c then raise exception 'route failed b->c';end if;
 perform set_config('request.jwt.claim.sub',c::text,true);perform public.submit_route_country(room,3,'Nederlandene');
 if public.get_geography_game(room)->>'phase'<>'results' then raise exception 'route did not finish';end if;
 update private.geography_games set selected_formats=array['geoconnections'] where room_id=room;perform private.open_geography_round(room,4);
 select group_ids into codes from private.geoconnection_boards where id=(select board_id from private.geoconnection_rounds where room_id=room and round_number=4);
 update private.geoconnection_rounds set found=jsonb_build_object(codes[1],a,codes[2],b),turn_player=a where room_id=room and round_number=4;
 select array_agg(x->>'code') into codes from private.geoconnection_groups grp cross join lateral jsonb_array_elements(grp.countries) x where grp.id=codes[3];
 perform set_config('request.jwt.claim.sub',a::text,true);perform public.submit_geoconnections(room,4,codes);
 if (select lives from private.globe_players where room_id=room and player_id=b)<>4 or (select lives from private.globe_players where room_id=room and player_id=c)<>3 then raise exception '2-1-0 penalties wrong';end if;
end $$;

-- Semantic membership checks for the starter boards and the atlas boards, including their other cards.
do $$
declare board record; grp record; eligible text[]; actual text[]; expected text[];
begin
 for board in select * from private.geoconnection_boards loop
  if (select count(distinct card->>'code')
      from private.geoconnection_groups g cross join lateral jsonb_array_elements(g.countries) card
      where g.id=any(board.group_ids)) <> 16 then raise exception 'Missing or repeated card on board %',board.id; end if;
  for grp in select * from private.geoconnection_groups where id=any(board.group_ids) loop
   eligible:=case grp.id
    when '01' then array['DNK','POL','JPN','CAN','AUT','BHR','IDN','MCO','SGP','CHE','TUN','TUR','TON','LVA','PER','GEO']
    when '13' then array['ESP','MEX','COL','CHL','ARG','BOL','CUB','DOM','ECU','SLV','GTM','HND','NIC','PAN','PRY','PER','URY','VEN']
    when '34' then array['EGY','SDN','SAU','ERI','ISR','JOR','YEM','DJI']
    when '46' then array['NER','MLI','TCD','BFA','BWA','BDI','CAF','ETH','LSO','MWI','RWA','SSD','SWZ','UGA','ZMB','ZWE']
    when '02' then array['FIN','GRC','ISR','SOM']
    when '14' then array['PRT','BRA','AGO','MOZ','TLS','STP','GNQ','CPV','GNB']
    when '35' then array['KWT','BHR','QAT','ARE','IRN','IRQ','SAU']
    when '45' then array['COL','ECU','PER','BOL','CHL','ARG','VEN']
    when '06' then array['AUS','NZL','FJI','TUV']
    when '18' then array['DEU','AUT','CHE','LIE','BEL','LUX']
    when '31' then array['BGR','ROU','TUR','GEO','RUS','UKR']
    when '39' then array['MDG','MUS','SYC','MDV','COM','LKA']
    when '12' then array['ARG','URY','NAM','RWA','JPN','KAZ','MKD','KIR']
    when '27' then array['CHN','PAK','IRN','TKM','TJK','UZB']
    when '33' then array['ALB','DZA','BIH','HRV','CYP','EGY','FRA','GRC','ISR','ITA','LBN','LBY','MLT','MCO','MNE','MAR','PSE','SVN','ESP','SYR','TUN','TUR']
    when '42' then array['BDI','COD','TZA','ZMB']
    else case
     when grp.title like 'Landenavnet starter med _' then
      (select array_agg(code) from private.rare_countries where left(name_da,1)=right(grp.title,1))
     when grp.title='Landenavnet slutter på IA' then
      (select array_agg(code) from private.rare_countries where lower(right(name_da,2))='ia')
     else (select countries from private.geography_grid_categories where label=grp.title)
    end
   end;
   select array_agg(v.code order by v.code) into actual from private.geoconnection_groups other cross join lateral jsonb_to_recordset(other.countries) v(code text,name text) where other.id=any(board.group_ids) and v.code=any(eligible);
   select array_agg(v.code order by v.code) into expected from jsonb_to_recordset(grp.countries) v(code text,name text);
   if actual is distinct from expected then raise exception 'Ambiguous board %, group %, matches %',board.id,grp.id,actual;end if;
  end loop;
 end loop;
end $$;

do $$
declare a uuid:=gen_random_uuid(); b uuid:=gen_random_uuid(); c uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); invite text; player uuid; result jsonb;
begin
 perform set_config('request.jwt.claim.sub',a::text,true);perform public.create_party(room,'geografi','A');select invite_code into invite from public.party_rooms where id=room;
 perform set_config('request.jwt.claim.sub',b::text,true);perform public.join_party('geografi',invite,'B');
 perform set_config('request.jwt.claim.sub',c::text,true);perform public.join_party('geografi',invite,'C');
 perform set_config('request.jwt.claim.sub',a::text,true);perform public.start_geography_game(room);
 update private.geography_games set selected_formats=array['rare-answer'] where room_id=room;perform private.open_geography_round(room,2);
 update private.rare_rounds set question_id='frankrig-graense',points=private.rare_points('frankrig-graense') where room_id=room and round_number=2;
 foreach player in array array[a,b,c] loop
  perform set_config('request.jwt.claim.sub',player::text,true); result:=public.submit_rare_answer(room,2,'Spanien');
  if not (result->>'valid')::boolean then raise exception 'rare failed for player %',player;end if;
 end loop;
 if public.get_geography_game(room)->>'phase'<>'results' then raise exception 'rare did not reveal after three players';end if;
 perform set_config('request.jwt.claim.sub',a::text,true);update private.geography_games set selected_formats=array['globe'] where room_id=room;perform private.open_geography_round(room,3);
 update private.globe_games set country_code='DNK' where room_id=room;
 foreach player in array array[a,b,c] loop
  perform set_config('request.jwt.claim.sub',player::text,true);perform public.submit_globe_country(room,3,'DNK');perform public.lock_globe_country(room,3,'DNK');
 end loop;
 if public.get_geography_game(room)->>'phase'<>'results' then raise exception 'globe did not reveal after three players';end if;
end $$;
rollback;
