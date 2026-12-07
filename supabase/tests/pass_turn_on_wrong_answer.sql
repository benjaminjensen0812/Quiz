begin;
do $$
declare host uuid:=gen_random_uuid(); guest uuid:=gen_random_uuid(); third uuid:=gen_random_uuid(); room uuid; solo uuid; invite text; fmt text; actor uuid; next_actor uuid; result jsonb; i integer;
begin
 foreach fmt in array array['shortest-route','top10'] loop
  room:=gen_random_uuid(); solo:=gen_random_uuid();
  perform set_config('request.jwt.claim.sub',host::text,true);
  perform public.create_geography_party(room,'Vært',true);
  select r.invite_code into invite from public.party_rooms r where r.id=room;
  perform public.set_geography_party_formats(room,array[fmt]);
  perform set_config('request.jwt.claim.sub',guest::text,true); perform public.join_party('geografi',invite,'Gæst');
  perform set_config('request.jwt.claim.sub',third::text,true); perform public.join_party('geografi',invite,'Tredje');
  perform set_config('request.jwt.claim.sub',host::text,true); perform public.start_geography_game(room);
  for i in 1..case when fmt='top10' then 9 else 7 end loop
   if fmt='top10' then select turn_player into actor from private.top10_rounds where room_id=room and round_number=1;
   else select turn_player into actor from private.route_rounds where room_id=room and round_number=1; end if;
   perform set_config('request.jwt.claim.sub',actor::text,true);
   if fmt='top10' then result:=public.submit_top10_answer(room,1,'xyz ugyldigt svar');
   else result:=public.submit_route_country(room,1,'xyz ugyldigt svar'); end if;
   if i < (case when fmt='top10' then 9 else 7 end) then
    if fmt='top10' then select turn_player into next_actor from private.top10_rounds where room_id=room and round_number=1;
    else select turn_player into next_actor from private.route_rounds where room_id=room and round_number=1; end if;
    if next_actor<>private.next_quiz_player(room,actor) then raise exception '% did not pass turn on error %',fmt,i;end if;
    if fmt='top10' and (select deadline from public.party_games where room_id=room)<clock_timestamp()+interval '29 seconds' then raise exception 'Top 10 turn timer did not reset';end if;
   end if;
  end loop;
  if (select lives from private.globe_players where room_id=room and player_id=actor)<>(case when fmt='top10' then 5 else 4 end) or (select phase from public.party_games where room_id=room)<>'results' then raise exception '% did not end after the third error',fmt;end if;
  perform set_config('request.jwt.claim.sub',host::text,true); perform public.start_solo_geography_selected(solo,array[fmt]);
  if fmt='top10' then result:=public.submit_top10_answer(solo,1,'xyz ugyldigt svar');
  else result:=public.submit_route_country(solo,1,'xyz ugyldigt svar'); end if;
  if (select phase from public.party_games where room_id=solo)<>'guessing' or (select lives from private.globe_players where room_id=solo and player_id=host)<>5 then raise exception '% changed solo on error',fmt;end if;
 end loop;
end $$;
rollback;
