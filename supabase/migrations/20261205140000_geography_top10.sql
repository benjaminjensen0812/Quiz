begin;
create table private.top10_questions (id text primary key, question text not null, source text not null, source_url text not null, data_period text not null, answers text[] not null check(cardinality(answers)=10));
create table private.top10_rounds (room_id uuid not null references public.party_games(room_id) on delete cascade, round_number integer not null, question_id text not null references private.top10_questions(id), turn_player uuid not null, found jsonb not null default '{}', errors jsonb not null default '{}', primary key(room_id,round_number));
alter table private.top10_questions enable row level security;
alter table private.top10_rounds enable row level security;
revoke all on private.top10_questions, private.top10_rounds from public, anon, authenticated;
insert into private.top10_questions values ('gladeste-lande-2026','Nævn de ti lande, der ligger højest i World Happiness Report 2026.','World Happiness Report 2026, figur 2.1','https://files.worldhappiness.report/WHR26.pdf','2023–2025',array['FIN','ISL','DNK','CRI','SWE','NOR','NLD','ISR','LUX','CHE']);
insert into private.top10_questions values ('befolkning-verdensbanken-2023','Nævn de ti lande med flest indbyggere ifølge Verdensbanken i 2023.','Verdensbanken, SP.POP.TOTL, data hentet 5. december 2026','https://data.worldbank.org/indicator/SP.POP.TOTL','2023',array['IND','CHN','USA','IDN','PAK','NGA','BRA','BGD','RUS','MEX']);
insert into private.top10_questions values ('bnp-ppp-hoej-2025','Nævn de ti lande med højest BNP pr. indbygger, justeret for købekraft, i IMF’s opgørelse for 2025.','IMF World Economic Outlook, oktober 2026, BNP pr. indbygger (PPP), data hentet 5. december 2026','https://www.imf.org/external/datamapper/PPPPC@WEO','2025',array['LIE','SGP','LUX','IRL','QAT','NOR','CHE','BRN','USA','DNK']);
insert into private.top10_questions values ('bnp-ppp-lav-2025','Nævn de ti lande med lavest BNP pr. indbygger, justeret for købekraft, i IMF’s opgørelse for 2025.','IMF World Economic Outlook, oktober 2026, BNP pr. indbygger (PPP), data hentet 5. december 2026','https://www.imf.org/external/datamapper/PPPPC@WEO','2025',array['BDI','SSD','YEM','MOZ','MWI','SOM','LBR','COD','MDG','NER']);
insert into private.top10_questions values ('registrerede-oeer-geonames-2026','Nævn de ti lande med flest registrerede øer i GeoNames’ T.ISL-opgørelse.','GeoNames, T.ISL island, hentet 5. december 2026. Antal registrerede stedobjekter pr. landekode, ikke en fuldstændig optælling af alle øer.','https://www.geonames.org/statistics/T.ISL.html','2026-12-05',array['FIN','CAN','USA','IDN','SWE','NOR','RUS','AUS','BRA','GBR']);
insert into private.top10_questions values ('areal-stoerst','Nævn de ti største lande målt på samlet areal (land og indre vand).','Worldometer, samlet areal, hentet 5. december 2026','https://www.worldometers.info/geography/largest-countries-in-the-world/','2026-12-05',array['RUS','CAN','CHN','USA','BRA','AUS','IND','ARG','KAZ','DZA']);
insert into private.top10_questions values ('areal-mindst','Nævn de ti mindste lande målt på samlet areal (land og indre vand).','Worldometer, samlet areal, hentet 5. december 2026','https://www.worldometers.info/geography/largest-countries-in-the-world/','2026-12-05',array['VAT','MCO','NRU','TUV','SMR','LIE','MHL','KNA','MDV','MLT']);
insert into private.top10_questions values ('kystlinje','Nævn de ti lande med længst registreret kystlinje i CIA World Factbook.','CIA World Factbook, opgørelse 2025, landenes særskilte landekoder','https://geographichistory.app/rankings/coastline/','2026-12-05',array['CAN','IDN','RUS','PHL','JPN','AUS','NOR','USA','NZL','CHN']);
alter function private.open_geography_round(uuid,integer) rename to open_geography_round_before_top10;
create function private.open_geography_round(p_room_id uuid,p_round integer) returns void language plpgsql set search_path='' as $$
declare formats text[]; q text; first_player uuid;
begin
 select selected_formats into formats from private.geography_games where room_id=p_room_id;
 if formats is not null and not ('top10'=any(formats)) then perform private.open_geography_round_before_top10(p_room_id,p_round); return; end if;
 if random() >= 1.0 / coalesce(cardinality(formats),4) then
  if formats is not null then update private.geography_games set selected_formats=array_remove(formats,'top10') where room_id=p_room_id; end if;
  perform private.open_geography_round_before_top10(p_room_id,p_round);
  if formats is not null then update private.geography_games set selected_formats=formats where room_id=p_room_id; end if;
  return;
 end if;
 select id into q from private.top10_questions where id is distinct from (select question_id from private.top10_rounds where room_id=p_room_id order by round_number desc limit 1) order by random() limit 1;
 select p.player_id into strict first_player from public.party_players p join private.globe_players g on g.room_id=p.room_id and g.player_id=p.player_id where p.room_id=p_room_id and g.lives>0 order by p.position limit 1;
 insert into private.top10_rounds(room_id,round_number,question_id,turn_player) values(p_room_id,p_round,q,first_player);
 update private.globe_players set lat=null,lng=null,distance_m=null,lost_life=false where room_id=p_room_id;
 update public.party_games set quiz_type='top10',phase='guessing',round_number=p_round,deadline=clock_timestamp()+case when (select is_solo from private.geography_games where room_id=p_room_id) then interval '100 years' else interval '30 seconds' end,revision=revision+1 where room_id=p_room_id;
end; $$;
create or replace function public.start_solo_geography_selected(p_room_id uuid, p_formats text[])
returns uuid language plpgsql security definer set search_path = '' as $$
declare deck text[];
begin
  if p_formats is null or cardinality(p_formats) = 0 or not p_formats <@ array['globe','rare-answer','shortest-route','top10']::text[] or cardinality(p_formats) <> (select count(distinct x) from unnest(p_formats) x) then raise exception 'solo_invalid_formats'; end if;
  if exists (select 1 from public.party_rooms where id = p_room_id) then
    if exists (select 1 from private.geography_games g join public.party_rooms r on r.id = g.room_id
      where g.room_id = p_room_id and g.is_solo and r.host_id = auth.uid() and g.selected_formats = p_formats) then return p_room_id; end if;
    raise exception 'party_room_unavailable';
  end if;
  perform public.create_party(p_room_id, 'geografi', 'Dig');
  insert into public.party_games (room_id, quiz_type, round_number, phase, deadline)
    values (p_room_id, 'globe', 1, 'guessing', clock_timestamp() + interval '30 seconds');
  insert into private.geography_games (room_id, is_solo, country_selection_from_round, selected_formats)
    values (p_room_id, true, 1, p_formats);
  deck := private.globe_deck(null);
  insert into private.globe_games (room_id, country_code, remaining) values (p_room_id, deck[1], deck);
  insert into private.globe_players (room_id, player_id) values (p_room_id, auth.uid());
  perform private.open_geography_round(p_room_id, 1);
  return p_room_id;
end;
$$;
alter function public.get_geography_game(uuid) rename to get_geography_game_before_top10;
alter function public.get_geography_game_before_top10(uuid) set schema private;
create function public.get_geography_game(p_room_id uuid) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare game public.party_games%rowtype; rr private.top10_rounds%rowtype; q private.top10_questions%rowtype;
begin
 if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable'; end if;
 select * into game from public.party_games where room_id=p_room_id;
 if not found or game.quiz_type<>'top10' then return private.get_geography_game_before_top10(p_room_id); end if;
 select * into strict rr from private.top10_rounds where room_id=p_room_id and round_number=game.round_number;
 select * into strict q from private.top10_questions where id=rr.question_id;
 return jsonb_build_object('type','top10','phase',game.phase,'round',game.round_number,'deadline',game.deadline,'server_now',clock_timestamp(),'revision',game.revision,'winner_id',game.winner_id,'question',q.question,'turn_player',rr.turn_player,'solo',(select is_solo from private.geography_games where room_id=p_room_id),
 'slots',(select jsonb_agg(case when rr.found ? x.code or game.phase<>'guessing' then jsonb_build_object('code',x.code,'name',coalesce(c.name_da,rc.name_da,x.code),'lat',c.lat,'lng',c.lng,'player_id',rr.found->>x.code) else null end order by x.n) from unnest(q.answers) with ordinality x(code,n) left join private.globe_map_countries c on c.code=case when x.code='SSD' then 'SDS' else x.code end left join private.rare_countries rc on rc.code=x.code),
 'players',(select jsonb_agg(jsonb_build_object('id',p.player_id,'name',p.display_name,'lives',g.lives,'lost_life',g.lost_life,'errors',coalesce((rr.errors->>p.player_id::text)::integer,0)) order by p.position) from public.party_players p join private.globe_players g on g.room_id=p.room_id and g.player_id=p.player_id where p.room_id=p_room_id));
end; $$;
create function private.top10_error(p_room_id uuid,p_round integer,p_player uuid,p_timeout boolean) returns void language plpgsql set search_path='' as $$
declare n integer; winner uuid; other uuid;
begin
 update private.top10_rounds set errors=jsonb_set(errors,array[p_player::text],to_jsonb(coalesce((errors->>p_player::text)::integer,0)+1),true) where room_id=p_room_id and round_number=p_round returning (errors->>p_player::text)::integer into n;
 if n>=3 then
  update private.globe_players set lives=lives-1,lost_life=true where room_id=p_room_id and player_id=p_player;
  if (select count(*) from private.globe_players where room_id=p_room_id and lives>0)=1 then select player_id into winner from private.globe_players where room_id=p_room_id and lives>0; end if;
  update public.party_games set phase=case when winner is null then 'results' else 'finished' end,winner_id=winner,deadline=case when winner is null then clock_timestamp() else null end,revision=revision+1 where room_id=p_room_id;
 elsif p_timeout then
  select p.player_id into other from public.party_players p join private.globe_players g on g.room_id=p.room_id and g.player_id=p.player_id where p.room_id=p_room_id and p.player_id<>p_player and g.lives>0 order by p.position limit 1;
  update private.top10_rounds set turn_player=coalesce(other,p_player) where room_id=p_room_id and round_number=p_round;
  update public.party_games set deadline=clock_timestamp()+interval '30 seconds',revision=revision+1 where room_id=p_room_id;
 else update public.party_games set revision=revision+1 where room_id=p_room_id; end if;
end; $$;
create function public.submit_top10_answer(p_room_id uuid,p_round integer,p_answer text) returns jsonb language plpgsql security definer set search_path='' as $$
declare game public.party_games%rowtype; rr private.top10_rounds%rowtype; answer text; solo boolean; next_player uuid;
begin
 if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable'; end if;
 if p_answer is null or char_length(btrim(p_answer)) not between 1 and 64 then raise exception 'rare_answer_length'; end if;
 select * into game from public.party_games where room_id=p_room_id for update;
 if not found or game.quiz_type<>'top10' or game.round_number<>p_round or game.phase<>'guessing' or game.deadline<=clock_timestamp() then raise exception 'globe_round_closed'; end if;
 select * into strict rr from private.top10_rounds where room_id=p_room_id and round_number=p_round;
 if rr.turn_player<>auth.uid() then raise exception 'party_turn_changed'; end if;
 select is_solo into solo from private.geography_games where room_id=p_room_id;
 answer:=case when private.rare_normalize(btrim(p_answer)) in ('sydsudan','south sudan') then 'SSD' else private.match_quiz_answer(btrim(p_answer),'country') end;
 if answer is not null and rr.found ? answer then return jsonb_build_object('status','duplicate'); end if;
 if answer is null or not exists(select 1 from private.top10_questions where id=rr.question_id and answer=any(answers)) then
  if not solo then perform private.top10_error(p_room_id,p_round,auth.uid(),false); end if;
  return jsonb_build_object('status','incorrect');
 end if;
 select p.player_id into next_player from public.party_players p join private.globe_players g on g.room_id=p.room_id and g.player_id=p.player_id where p.room_id=p_room_id and p.player_id<>auth.uid() and g.lives>0 order by p.position limit 1;
 update private.top10_rounds t set found=t.found||jsonb_build_object(answer,auth.uid()),turn_player=coalesce(next_player,auth.uid()) where room_id=p_room_id and round_number=p_round returning * into rr;
 update public.party_games set phase=case when (select count(*) from jsonb_object_keys(rr.found))=10 then 'results' else 'guessing' end,deadline=case when (select count(*) from jsonb_object_keys(rr.found))=10 then clock_timestamp() when solo then clock_timestamp()+interval '100 years' else clock_timestamp()+interval '30 seconds' end,revision=revision+1 where room_id=p_room_id;
 return jsonb_build_object('status','correct','code',answer);
end; $$;
alter function public.advance_geography_game(uuid,integer,text) rename to advance_geography_game_before_top10;
alter function public.advance_geography_game_before_top10(uuid,integer,text) set schema private;
create function public.advance_geography_game(p_room_id uuid,p_round integer,p_phase text) returns boolean language plpgsql security definer set search_path='' as $$
declare game public.party_games%rowtype; current_player uuid;
begin
 if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable'; end if;
 select * into game from public.party_games where room_id=p_room_id for update;
 if not found or game.quiz_type<>'top10' then return private.advance_geography_game_before_top10(p_room_id,p_round,p_phase); end if;
 if game.round_number<>p_round or game.phase<>p_phase or p_phase<>'guessing' or game.deadline>clock_timestamp() then return false; end if;
 select turn_player into strict current_player from private.top10_rounds where room_id=p_room_id and round_number=p_round;
 perform private.top10_error(p_room_id,p_round,current_player,true); return true;
end; $$;
create function public.reveal_solo_top10(p_room_id uuid,p_round integer) returns boolean language plpgsql security definer set search_path='' as $$
begin
 if not exists(select 1 from public.party_rooms r join private.geography_games g on g.room_id=r.id where r.id=p_room_id and r.host_id=auth.uid() and g.is_solo) then raise exception 'party_room_unavailable'; end if;
 update public.party_games set phase='results',deadline=clock_timestamp(),revision=revision+1 where room_id=p_room_id and round_number=p_round and quiz_type='top10' and phase='guessing'; return found;
end; $$;
revoke all on function private.open_geography_round_before_top10(uuid,integer),private.open_geography_round(uuid,integer),private.get_geography_game_before_top10(uuid),private.top10_error(uuid,integer,uuid,boolean),private.advance_geography_game_before_top10(uuid,integer,text),public.get_geography_game(uuid),public.advance_geography_game(uuid,integer,text),public.submit_top10_answer(uuid,integer,text),public.reveal_solo_top10(uuid,integer) from public,anon,authenticated;
grant execute on function public.get_geography_game(uuid),public.advance_geography_game(uuid,integer,text),public.submit_top10_answer(uuid,integer,text),public.reveal_solo_top10(uuid,integer) to authenticated;
commit;
