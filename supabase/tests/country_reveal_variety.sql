begin;
do $$
declare player uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); i integer; picked text;
begin
 perform set_config('request.jwt.claim.sub',player::text,true);
 perform public.start_solo_geography_selected(room,array['country-reveal']);
 for i in 2..40 loop
  perform private.open_geography_round_before_dart(room,i);
  select country into strict picked from private.country_reveal_rounds where room_id=room and round_number=i;
  if exists(select 1 from (select country from private.country_reveal_rounds where room_id=room and round_number<i order by round_number desc limit 10) recent where country=picked) then
   raise exception 'Land blev gentaget blandt de seneste ti runder';
  end if;
  if not exists(select 1 from private.context_countries where code=picked) then raise exception 'Land mangler verdensdel'; end if;
 end loop;
end $$;
rollback;
