begin;
do $$
declare host uuid:=gen_random_uuid(); guest uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); invite text; i integer;
begin
 perform set_config('request.jwt.claim.sub',host::text,true);perform public.create_geography_party(room,'Vært',true);
 select invite_code into invite from public.party_rooms where id=room;
 perform public.set_geography_party_formats(room,array['top10','flag-reveal','country-reveal']);
 perform set_config('request.jwt.claim.sub',guest::text,true);perform public.join_party('geografi',invite,'Gæst');
 perform set_config('request.jwt.claim.sub',host::text,true);perform public.start_geography_game(room);
 for i in 2..3 loop perform private.open_geography_round(room,i);end loop;
 if (select count(*) from private.geography_question_history where owner_id=host and kind='multiplayer-format')<>3 then raise exception 'Types repeated before exhaustion';end if;
 if (select count(distinct quiz_type) from (select 'top10' quiz_type from private.top10_rounds where room_id=room union all select 'flag-reveal' from private.flag_rounds where room_id=room union all select 'country-reveal' from private.country_reveal_rounds where room_id=room) x)<>3 then raise exception 'Not all types appeared';end if;
 perform private.open_geography_round(room,4);
 if (select count(*) from private.geography_question_history where owner_id=host and kind='multiplayer-format')<>1 then raise exception 'Type deck did not reset';end if;
 if (select cardinality(selected_formats) from private.geography_games where room_id=room)<>3 then raise exception 'Selection changed';end if;
end $$;
rollback;
