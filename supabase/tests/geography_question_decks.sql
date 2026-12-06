begin;
do $$
declare player uuid:=gen_random_uuid(); room uuid; v_kind text; i integer; drawn text; chosen text[]; n integer;
begin
 foreach v_kind in array array['globe','rare-answer','shortest-route','top10','geoconnections','flag-reveal','country-reveal','geography-dart','scrambled','country-context'] loop
  room:=gen_random_uuid();
  perform set_config('request.jwt.claim.sub',player::text,true);
  perform public.start_solo_geography_selected(room,array[v_kind]);
  for i in 2..6 loop
   perform private.open_geography_round(room,i);
  end loop;
  if v_kind='geoconnections' then
   select count(*) into n from private.geoconnection_boards;
   if (select count(*) from private.geography_draws where room_id=room and geography_draws.kind=v_kind) <> ((6-1)%n)+1 then raise exception 'Board deck did not reset after exhaustion'; end if;
  elsif (select count(*) from private.geography_draws where room_id=room and geography_draws.kind=v_kind)<>6 then
   raise exception 'Missing or repeated question in %',kind;
  end if;
 end loop;
 room:=gen_random_uuid();perform public.start_solo_geography_selected(room,array['globe']);
 chosen:='{}';
 for i in 1..3 loop
  drawn:=private.draw_question(room,'test',array['a','b','c']);
  if drawn=any(chosen) then raise exception 'Repeated before exhaustion';end if;
  chosen:=array_append(chosen,drawn);
 end loop;
 perform private.draw_question(room,'test',array['a','b','c']);
 if (select count(*) from private.geography_draws where room_id=room and geography_draws.kind='test')<>1 then raise exception 'Deck was not reset';end if;
end $$;
rollback;
