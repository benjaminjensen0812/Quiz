begin;
do $$
declare c record; mixed text; changed integer; i integer;
begin
 if (select count(*) from private.scrambled_countries)<100 then raise exception 'Too few unambiguous countries';end if;
 if private.scrambled_letters(' Ærø-Å ')<>'ÆRØÅ' then raise exception 'Danish letters not preserved';end if;
 if exists(select 1 from private.scrambled_countries sc join private.rare_countries other on other.code<>sc.code cross join lateral unnest(array_prepend(other.name_da,other.aliases)) n(name) where private.scrambled_signature(n.name)=private.scrambled_signature(sc.letters)) then raise exception 'Ambiguous answer';end if;
 if exists(select 1 from private.scrambled_countries sc join private.globe_map_countries other on (case other.code when 'SDS' then 'SSD' else other.code end)<>sc.code where private.scrambled_signature(other.name_da)=private.scrambled_signature(sc.letters)) then raise exception 'Ambiguous map answer';end if;
 for c in select * from private.scrambled_countries loop
  if private.match_flag_answer((select name_da from private.rare_countries where code=c.code)) is distinct from c.code then raise exception 'Canonical answer not accepted for %',c.code;end if;
  for i in 1..3 loop
   mixed:=private.scramble_country(c.letters);
   select count(*) into changed from generate_series(1,char_length(c.letters)) n where substr(c.letters,n,1)<>substr(mixed,n,1);
   if private.scrambled_signature(mixed)<>private.scrambled_signature(c.letters) or changed*2<char_length(c.letters) then raise exception 'Invalid shuffle for %',c.code;end if;
  end loop;
 end loop;
end $$;
do $$
declare host uuid:=gen_random_uuid(); guest uuid:=gen_random_uuid(); third uuid:=gen_random_uuid(); room uuid:=gen_random_uuid(); solo uuid:=gen_random_uuid(); invite text; a jsonb; b jsonb; answer text; outcome boolean; old_deadline timestamptz;
begin
 perform set_config('request.jwt.claim.sub',host::text,true);
 perform public.create_geography_party(room,'Vært',true);select r.invite_code into invite from public.party_rooms r where r.id=room;
 perform public.set_geography_party_formats(room,array['scrambled']);
 perform set_config('request.jwt.claim.sub',guest::text,true);perform public.join_party('geografi',invite,'Gæst');
 perform set_config('request.jwt.claim.sub',third::text,true);perform public.join_party('geografi',invite,'Tredje');
 perform set_config('request.jwt.claim.sub',host::text,true);perform public.start_geography_game(room);
 a:=public.get_geography_game(room);select deadline into old_deadline from public.party_games where room_id=room;
 if a->>'type'<>'scrambled' or a->>'answer' is not null then raise exception 'Bad initial snapshot %',a;end if;
 outcome:=public.submit_scrambled_answer(room,1,'xyz ugyldigt svar');
 if outcome or old_deadline<>(select deadline from public.party_games where room_id=room) then raise exception 'Wrong answer ended round or reset timer';end if;
 perform set_config('request.jwt.claim.sub',guest::text,true);b:=public.get_geography_game(room);
 if a->>'letters'<>b->>'letters' or b->>'answer' is not null then raise exception 'Participants received different puzzle or answer';end if;
 select c.name_da into answer from private.scrambled_rounds r join private.rare_countries c on c.code=r.country where r.room_id=room;
 outcome:=public.submit_scrambled_answer(room,1,lower(answer));
 if not outcome then raise exception 'Canonical answer rejected';end if;
 b:=public.get_geography_game(room);
 if b->>'phase'<>'results' or b->>'answer'<>answer or b->>'round_winner'<>guest::text or (select lives from private.globe_players where room_id=room and player_id=host)<>4 or (select lives from private.globe_players where room_id=room and player_id=third)<>4 then raise exception 'Incorrect winner or lives %',b;end if;
 perform set_config('request.jwt.claim.sub',host::text,true);
 begin perform public.submit_scrambled_answer(room,1,answer);raise exception 'Second winner accepted';exception when raise_exception then if sqlerrm<>'globe_round_closed' then raise;end if;end;
 if (select lives from private.globe_players where room_id=room and player_id=host)<>4 then raise exception 'Life lost twice';end if;
 perform public.host_next_geography_round(room,1);
 update public.party_games set deadline=clock_timestamp()-interval '1 second' where room_id=room;
 perform public.advance_geography_game(room,2,'guessing');
 if (public.get_geography_game(room)->>'phase')<>'results' or exists(select 1 from private.globe_players where room_id=room and lost_life) then raise exception 'Timeout changed lives';end if;
 perform public.start_solo_geography_selected(solo,array['scrambled']);
 if exists(select 1 from private.scrambled_countries where code='DNK') then
  update private.scrambled_rounds set country='DNK',letters=private.scramble_country('DANMARK') where room_id=solo and round_number=1;
  if not public.submit_scrambled_answer(solo,1,'denMARK') then raise exception 'Country alias rejected';end if;
  perform public.host_next_geography_round(solo,1);
 end if;
 select c.name_da into answer from private.scrambled_rounds r join private.rare_countries c on c.code=r.country where r.room_id=solo order by r.round_number desc limit 1;
 if (select phase from public.party_games where room_id=solo)='guessing' then perform public.submit_scrambled_answer(solo,(select round_number from public.party_games where room_id=solo),answer);end if;
 if public.get_geography_game(solo)->>'phase'<>'results' or (select lives from private.globe_players where room_id=solo and player_id=host)<>5 then raise exception 'Solo game failed';end if;
end $$;
rollback;
