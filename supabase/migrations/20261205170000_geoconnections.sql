begin;
create table private.geoconnection_groups (id text primary key, title text not null, countries jsonb not null);
create table private.geoconnection_boards (id integer primary key, group_ids text[] not null check(cardinality(group_ids)=4));
create table private.geoconnection_rounds (room_id uuid not null references public.party_games(room_id) on delete cascade,round_number integer not null,board_id integer not null references private.geoconnection_boards(id),cards jsonb not null,turn_player uuid not null,participants uuid[] not null,found jsonb not null default '{}',penalties jsonb not null default '{}',votes uuid[] not null default '{}',last_player uuid,last_attempt jsonb,extra_time boolean not null default false, zero_at_first_vote boolean not null default false,primary key(room_id,round_number));
alter table private.geoconnection_groups enable row level security;
alter table private.geoconnection_boards enable row level security;
alter table private.geoconnection_rounds enable row level security;
revoke all on private.geoconnection_groups,private.geoconnection_boards,private.geoconnection_rounds from public,anon,authenticated;
insert into private.geoconnection_groups values ('01','Flaget har kun rødt og hvidt','[{"code": "DNK", "name": "Danmark"}, {"code": "POL", "name": "Polen"}, {"code": "JPN", "name": "Japan"}, {"code": "CAN", "name": "Canada"}]'::jsonb);
insert into private.geoconnection_groups values ('02','Flaget har kun blåt og hvidt','[{"code": "FIN", "name": "Finland"}, {"code": "GRC", "name": "Grækenland"}, {"code": "ISR", "name": "Israel"}, {"code": "SOM", "name": "Somalia"}]'::jsonb);
insert into private.geoconnection_groups values ('03','Flaget består af tre lige høje, vandrette striber uden symboler','[{"code": "AUT", "name": "Østrig"}, {"code": "EST", "name": "Estland"}, {"code": "NLD", "name": "Nederlandene"}, {"code": "HUN", "name": "Ungarn"}]'::jsonb);
insert into private.geoconnection_groups values ('04','Flaget har et nordisk kors','[{"code": "DNK", "name": "Danmark"}, {"code": "SWE", "name": "Sverige"}, {"code": "NOR", "name": "Norge"}, {"code": "FIN", "name": "Finland"}]'::jsonb);
insert into private.geoconnection_groups values ('05','Flaget har både en halvmåne og en stjerne','[{"code": "DZA", "name": "Algeriet"}, {"code": "MYS", "name": "Malaysia"}, {"code": "PAK", "name": "Pakistan"}, {"code": "TUN", "name": "Tunesien"}]'::jsonb);
insert into private.geoconnection_groups values ('06','Det britiske flag ses i øverste venstre hjørne af nationalflaget','[{"code": "AUS", "name": "Australien"}, {"code": "NZL", "name": "New Zealand"}, {"code": "FJI", "name": "Fiji"}, {"code": "TUV", "name": "Tuvalu"}]'::jsonb);
insert into private.geoconnection_groups values ('07','Flaget har mindst én rød, femtakket stjerne','[{"code": "PRK", "name": "Nordkorea"}, {"code": "DJI", "name": "Djibouti"}, {"code": "ZWE", "name": "Zimbabwe"}, {"code": "SYR", "name": "Syrien"}]'::jsonb);
insert into private.geoconnection_groups values ('08','Flaget har tre lodrette felter i tre forskellige farver uden symboler','[{"code": "FRA", "name": "Frankrig"}, {"code": "ITA", "name": "Italien"}, {"code": "IRL", "name": "Irland"}, {"code": "BEL", "name": "Belgien"}]'::jsonb);
insert into private.geoconnection_groups values ('09','Flaget viser en fugl','[{"code": "MEX", "name": "Mexico"}, {"code": "UGA", "name": "Uganda"}, {"code": "KAZ", "name": "Kasakhstan"}, {"code": "PNG", "name": "Papua Ny Guinea"}]'::jsonb);
insert into private.geoconnection_groups values ('10','Flaget viser en plante eller del af en plante','[{"code": "LBN", "name": "Libanon"}, {"code": "CAN", "name": "Canada"}, {"code": "MEX", "name": "Mexico"}, {"code": "LKA", "name": "Sri Lanka"}]'::jsonb);
insert into private.geoconnection_groups values ('11','Flaget har kun rødt og gult','[{"code": "CHN", "name": "Kina"}, {"code": "VNM", "name": "Vietnam"}, {"code": "MKD", "name": "Nordmakedonien"}, {"code": "KGZ", "name": "Kirgisistan"}]'::jsonb);
insert into private.geoconnection_groups values ('12','Flaget viser en sol','[{"code": "ARG", "name": "Argentina"}, {"code": "URY", "name": "Uruguay"}, {"code": "NAM", "name": "Namibia"}, {"code": "RWA", "name": "Rwanda"}]'::jsonb);
insert into private.geoconnection_groups values ('13','Spansk er hovedsprog','[{"code": "ESP", "name": "Spanien"}, {"code": "MEX", "name": "Mexico"}, {"code": "COL", "name": "Colombia"}, {"code": "CHL", "name": "Chile"}]'::jsonb);
insert into private.geoconnection_groups values ('14','Portugisisk er et officielt sprog','[{"code": "PRT", "name": "Portugal"}, {"code": "BRA", "name": "Brasilien"}, {"code": "AGO", "name": "Angola"}, {"code": "MOZ", "name": "Mozambique"}]'::jsonb);
insert into private.geoconnection_groups values ('15','Fransk er et officielt sprog','[{"code": "FRA", "name": "Frankrig"}, {"code": "BEL", "name": "Belgien"}, {"code": "CHE", "name": "Schweiz"}, {"code": "CAN", "name": "Canada"}]'::jsonb);
insert into private.geoconnection_groups values ('16','Engelsk er et officielt sprog eller hovedsprog i landets myndigheder','[{"code": "IRL", "name": "Irland"}, {"code": "MLT", "name": "Malta"}, {"code": "JAM", "name": "Jamaica"}, {"code": "GHA", "name": "Ghana"}]'::jsonb);
insert into private.geoconnection_groups values ('17','Arabisk er et officielt sprog','[{"code": "MAR", "name": "Marokko"}, {"code": "TUN", "name": "Tunesien"}, {"code": "JOR", "name": "Jordan"}, {"code": "OMN", "name": "Oman"}]'::jsonb);
insert into private.geoconnection_groups values ('18','Tysk er et officielt sprog','[{"code": "DEU", "name": "Tyskland"}, {"code": "AUT", "name": "Østrig"}, {"code": "CHE", "name": "Schweiz"}, {"code": "LIE", "name": "Liechtenstein"}]'::jsonb);
insert into private.geoconnection_groups values ('19','Swahili er et officielt sprog','[{"code": "KEN", "name": "Kenya"}, {"code": "TZA", "name": "Tanzania"}, {"code": "UGA", "name": "Uganda"}, {"code": "RWA", "name": "Rwanda"}]'::jsonb);
insert into private.geoconnection_groups values ('20','Har præcis ét naboland over land','[{"code": "PRT", "name": "Portugal"}, {"code": "QAT", "name": "Qatar"}, {"code": "HTI", "name": "Haiti"}, {"code": "KOR", "name": "Sydkorea"}]'::jsonb);
insert into private.geoconnection_groups values ('21','Deler en landegrænse med Østrig','[{"code": "DEU", "name": "Tyskland"}, {"code": "ITA", "name": "Italien"}, {"code": "CHE", "name": "Schweiz"}, {"code": "HUN", "name": "Ungarn"}]'::jsonb);
insert into private.geoconnection_groups values ('22','Deler en landegrænse med Kina','[{"code": "LAO", "name": "Laos"}, {"code": "MNG", "name": "Mongoliet"}, {"code": "VNM", "name": "Vietnam"}, {"code": "NPL", "name": "Nepal"}]'::jsonb);
insert into private.geoconnection_groups values ('23','Deler en landegrænse med Brasilien','[{"code": "PER", "name": "Peru"}, {"code": "COL", "name": "Colombia"}, {"code": "BOL", "name": "Bolivia"}, {"code": "PRY", "name": "Paraguay"}]'::jsonb);
insert into private.geoconnection_groups values ('24','Deler en landegrænse med Tyskland','[{"code": "NLD", "name": "Nederlandene"}, {"code": "BEL", "name": "Belgien"}, {"code": "CZE", "name": "Tjekkiet"}, {"code": "POL", "name": "Polen"}]'::jsonb);
insert into private.geoconnection_groups values ('25','Deler en landegrænse med Rusland','[{"code": "NOR", "name": "Norge"}, {"code": "FIN", "name": "Finland"}, {"code": "EST", "name": "Estland"}, {"code": "LVA", "name": "Letland"}]'::jsonb);
insert into private.geoconnection_groups values ('26','Deler en landegrænse med Sydafrika','[{"code": "BWA", "name": "Botswana"}, {"code": "NAM", "name": "Namibia"}, {"code": "LSO", "name": "Lesotho"}, {"code": "SWZ", "name": "Eswatini"}]'::jsonb);
insert into private.geoconnection_groups values ('27','Deler en landegrænse med Afghanistan','[{"code": "CHN", "name": "Kina"}, {"code": "PAK", "name": "Pakistan"}, {"code": "IRN", "name": "Iran"}, {"code": "TKM", "name": "Turkmenistan"}]'::jsonb);
insert into private.geoconnection_groups values ('28','Deler en landegrænse med Polen','[{"code": "DEU", "name": "Tyskland"}, {"code": "LTU", "name": "Litauen"}, {"code": "CZE", "name": "Tjekkiet"}, {"code": "SVK", "name": "Slovakiet"}]'::jsonb);
insert into private.geoconnection_groups values ('29','Deler en landegrænse med Tyrkiet','[{"code": "GRC", "name": "Grækenland"}, {"code": "BGR", "name": "Bulgarien"}, {"code": "GEO", "name": "Georgien"}, {"code": "ARM", "name": "Armenien"}]'::jsonb);
insert into private.geoconnection_groups values ('30','Deler en landegrænse med DR Congo','[{"code": "AGO", "name": "Angola"}, {"code": "ZMB", "name": "Zambia"}, {"code": "RWA", "name": "Rwanda"}, {"code": "UGA", "name": "Uganda"}]'::jsonb);
insert into private.geoconnection_groups values ('31','Har kyst ved Sortehavet','[{"code": "BGR", "name": "Bulgarien"}, {"code": "ROU", "name": "Rumænien"}, {"code": "TUR", "name": "Tyrkiet"}, {"code": "GEO", "name": "Georgien"}]'::jsonb);
insert into private.geoconnection_groups values ('32','Har kyst ved Østersøen eller en af dens bugter','[{"code": "SWE", "name": "Sverige"}, {"code": "FIN", "name": "Finland"}, {"code": "EST", "name": "Estland"}, {"code": "LVA", "name": "Letland"}]'::jsonb);
insert into private.geoconnection_groups values ('33','Har kyst ved Middelhavet eller et af dets delhave','[{"code": "DZA", "name": "Algeriet"}, {"code": "EGY", "name": "Egypten"}, {"code": "ITA", "name": "Italien"}, {"code": "GRC", "name": "Grækenland"}]'::jsonb);
insert into private.geoconnection_groups values ('34','Har kyst ved Rødehavet','[{"code": "EGY", "name": "Egypten"}, {"code": "SDN", "name": "Sudan"}, {"code": "SAU", "name": "Saudi-Arabien"}, {"code": "ERI", "name": "Eritrea"}]'::jsonb);
insert into private.geoconnection_groups values ('35','Har kyst ved Den Persiske Golf','[{"code": "KWT", "name": "Kuwait"}, {"code": "BHR", "name": "Bahrain"}, {"code": "QAT", "name": "Qatar"}, {"code": "ARE", "name": "De Forenede Arabiske Emirater"}]'::jsonb);
insert into private.geoconnection_groups values ('36','Har kyst ved Det Caribiske Hav','[{"code": "JAM", "name": "Jamaica"}, {"code": "CUB", "name": "Cuba"}, {"code": "HTI", "name": "Haiti"}, {"code": "DOM", "name": "Den Dominikanske Republik"}]'::jsonb);
insert into private.geoconnection_groups values ('37','Har kyst ved Det Sydkinesiske Hav','[{"code": "VNM", "name": "Vietnam"}, {"code": "PHL", "name": "Filippinerne"}, {"code": "MYS", "name": "Malaysia"}, {"code": "BRN", "name": "Brunei"}]'::jsonb);
insert into private.geoconnection_groups values ('38','Er en østat i Stillehavet i Oceanien','[{"code": "KIR", "name": "Kiribati"}, {"code": "TON", "name": "Tonga"}, {"code": "WSM", "name": "Samoa"}, {"code": "TUV", "name": "Tuvalu"}]'::jsonb);
insert into private.geoconnection_groups values ('39','Er en østat i Det Indiske Ocean','[{"code": "MDG", "name": "Madagaskar"}, {"code": "MUS", "name": "Mauritius"}, {"code": "SYC", "name": "Seychellerne"}, {"code": "MDV", "name": "Maldiverne"}]'::jsonb);
insert into private.geoconnection_groups values ('40','Har kyst ved Adriaterhavet','[{"code": "ITA", "name": "Italien"}, {"code": "HRV", "name": "Kroatien"}, {"code": "MNE", "name": "Montenegro"}, {"code": "ALB", "name": "Albanien"}]'::jsonb);
insert into private.geoconnection_groups values ('41','Har kyst ved Det Kaspiske Hav','[{"code": "RUS", "name": "Rusland"}, {"code": "IRN", "name": "Iran"}, {"code": "KAZ", "name": "Kasakhstan"}, {"code": "TKM", "name": "Turkmenistan"}]'::jsonb);
insert into private.geoconnection_groups values ('42','Har søbred ved Tanganyikasøen','[{"code": "BDI", "name": "Burundi"}, {"code": "COD", "name": "DR Congo"}, {"code": "TZA", "name": "Tanzania"}, {"code": "ZMB", "name": "Zambia"}]'::jsonb);
insert into private.geoconnection_groups values ('43','Ækvator går gennem landets landjord','[{"code": "ECU", "name": "Ecuador"}, {"code": "COL", "name": "Colombia"}, {"code": "BRA", "name": "Brasilien"}, {"code": "GAB", "name": "Gabon"}]'::jsonb);
insert into private.geoconnection_groups values ('44','Den sydlige vendekreds går gennem landets landjord','[{"code": "CHL", "name": "Chile"}, {"code": "ARG", "name": "Argentina"}, {"code": "BWA", "name": "Botswana"}, {"code": "AUS", "name": "Australien"}]'::jsonb);
insert into private.geoconnection_groups values ('45','Andesbjergene strækker sig ind i landet','[{"code": "COL", "name": "Colombia"}, {"code": "ECU", "name": "Ecuador"}, {"code": "PER", "name": "Peru"}, {"code": "BOL", "name": "Bolivia"}]'::jsonb);
insert into private.geoconnection_groups values ('46','Er et afrikansk land uden kyst til havet','[{"code": "NER", "name": "Niger"}, {"code": "MLI", "name": "Mali"}, {"code": "TCD", "name": "Tchad"}, {"code": "BFA", "name": "Burkina Faso"}]'::jsonb);
insert into private.geoconnection_groups values ('47','Er et europæisk land uden kyst til havet','[{"code": "AUT", "name": "Østrig"}, {"code": "CHE", "name": "Schweiz"}, {"code": "CZE", "name": "Tjekkiet"}, {"code": "SVK", "name": "Slovakiet"}]'::jsonb);
insert into private.geoconnection_groups values ('48','Donau løber gennem landets hovedstad','[{"code": "AUT", "name": "Østrig"}, {"code": "SVK", "name": "Slovakiet"}, {"code": "HUN", "name": "Ungarn"}, {"code": "SRB", "name": "Serbien"}]'::jsonb);
insert into private.geoconnection_groups values ('49','Den nordlige vendekreds går gennem landets landjord','[{"code": "MEX", "name": "Mexico"}, {"code": "EGY", "name": "Egypten"}, {"code": "OMN", "name": "Oman"}, {"code": "IND", "name": "Indien"}]'::jsonb);
insert into private.geoconnection_groups values ('50','Bruger euro og har kyst ved Middelhavet eller et af dets delhave','[{"code": "ESP", "name": "Spanien"}, {"code": "FRA", "name": "Frankrig"}, {"code": "ITA", "name": "Italien"}, {"code": "GRC", "name": "Grækenland"}]'::jsonb);
insert into private.geoconnection_boards values (1,array['01','13','34','46']);
insert into private.geoconnection_boards values (2,array['02','14','35','45']);
insert into private.geoconnection_boards values (3,array['06','18','31','39']);
insert into private.geoconnection_boards values (4,array['12','27','33','42']);
create or replace function public.list_open_geography_parties()
returns table (room_id uuid, host_name text) language sql stable security definer set search_path = '' as $$
  select r.id, p.display_name from public.party_rooms r
  join public.party_players p on p.room_id = r.id and p.player_id = r.host_id
  where auth.uid() is not null and r.category = 'geografi' and r.is_public
    and not exists (select 1 from public.party_games g where g.room_id = r.id)
    and (select count(*) from public.party_players m where m.room_id = r.id) < 3
  order by r.created_at desc limit 50;
$$;

create or replace function public.join_party(p_category text, p_invite_code text, p_display_name text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare player uuid := auth.uid(); target_room uuid; game_phase text;
begin
  if player is null then raise exception 'party_auth_required' using errcode = '42501'; end if;
  if p_display_name is null or char_length(btrim(p_display_name)) not between 1 and 32 then raise exception 'party_invalid_name'; end if;
  select id into target_room from public.party_rooms where category = p_category and invite_code = upper(btrim(p_invite_code)) for update;
  if not found then raise exception 'party_invalid_code'; end if;
  if exists (select 1 from public.party_players where room_id = target_room and player_id = player) then return target_room; end if;
  select phase into game_phase from public.party_games where room_id = target_room;
  if game_phase = 'finished' then raise exception 'globe_game_finished'; end if;
  if game_phase is not null then raise exception 'globe_game_in_progress'; end if;
  if (select count(*) from public.party_players where room_id = target_room) >= 3 then raise exception 'party_full'; end if;
  insert into public.party_players (room_id, player_id, display_name) values (target_room, player, btrim(p_display_name));
  return target_room;
end;
$$;

create or replace function public.start_solo_geography_selected(p_room_id uuid, p_formats text[])
returns uuid language plpgsql security definer set search_path = '' as $$
declare deck text[];
begin
  if p_formats is null or cardinality(p_formats) = 0 or not p_formats <@ array['globe','rare-answer','shortest-route','top10','geoconnections']::text[] or cardinality(p_formats) <> (select count(distinct x) from unnest(p_formats) x) then raise exception 'solo_invalid_formats'; end if;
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

-- Rotate through all surviving participants, including the third player.
create function private.next_quiz_player(p_room uuid,p_current uuid,p_excluded uuid[] default '{}') returns uuid language sql stable set search_path='' as $$
 select p.player_id from public.party_players p join private.globe_players g on g.room_id=p.room_id and g.player_id=p.player_id
 where p.room_id=p_room and g.lives>0 and not p.player_id=any(p_excluded)
 order by (p.position <= (select position from public.party_players where room_id=p_room and player_id=p_current)),p.position limit 1;
$$;
create or replace function public.submit_route_country(p_room_id uuid,p_round integer,p_answer text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare game public.party_games%rowtype; rr private.route_rounds%rowtype; guess text; remainder text[];
  player uuid:=auth.uid(); solo boolean; error_count integer; next_player uuid; winner uuid; reached boolean;
begin
  if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable'; end if;
  if p_answer is null or char_length(btrim(p_answer)) not between 1 and 64 then raise exception 'rare_answer_length'; end if;
  select * into game from public.party_games where room_id=p_room_id for update;
  if not found or game.round_number<>p_round or game.phase<>'guessing' or game.quiz_type<>'shortest-route' then raise exception 'globe_round_closed'; end if;
  select * into strict rr from private.route_rounds where room_id=p_room_id and round_number=p_round for update;
  if rr.turn_player<>player then raise exception 'party_turn_changed'; end if;
  select is_solo into strict solo from private.geography_games where room_id=p_room_id;
  guess := private.match_quiz_answer(p_answer, 'country');
  if not exists (select 1 from private.globe_map_countries where code = guess) then guess := null; end if;
  if guess is not null then remainder:=private.route_shortest_path(guess,rr.destination); end if;
  if guess is null or guess=any(rr.path) or not exists(select 1 from private.route_borders b where
    (b.first_country=rr.path[cardinality(rr.path)] and b.second_country=guess) or
    (b.second_country=rr.path[cardinality(rr.path)] and b.first_country=guess))
    or (not solo and (remainder is null or cardinality(rr.path)+cardinality(remainder)<>cardinality(rr.optimum))) then
    error_count:=coalesce((rr.errors->>player::text)::integer,0)+1;
    update private.route_rounds set errors=jsonb_set(errors,array[player::text],to_jsonb(error_count),true),
      last_error=player::text where room_id=p_room_id and round_number=p_round;
    if not solo and error_count>=3 then
      update private.globe_players set lives=lives-1,lost_life=true where room_id=p_room_id and player_id=player;
      if (select count(*) from private.globe_players where room_id=p_room_id and lives>0)=1 then
        select player_id into winner from private.globe_players where room_id=p_room_id and lives>0;
      end if;
      update public.party_games set phase=case when winner is null then 'results' else 'finished' end,
        winner_id=winner,deadline=case when winner is null then clock_timestamp() else null end,revision=revision+1 where room_id=p_room_id;
    else update public.party_games set revision=revision+1 where room_id=p_room_id; end if;
    return jsonb_build_object('valid',false);
  end if;
  next_player := private.next_quiz_player(p_room_id,player);
  reached := guess=rr.destination or (solo and exists (select 1 from private.route_borders b where
    (b.first_country=least(guess,rr.destination) and b.second_country=greatest(guess,rr.destination))));
  update private.route_rounds set path=case when reached and guess<>rr.destination then array_append(array_append(path,guess),rr.destination) else array_append(path,guess) end,
    contributors=case when reached and guess<>rr.destination then array_append(array_append(contributors,player),null::uuid) else array_append(contributors,player) end,
    turn_player=coalesce(next_player,player),last_error=null where room_id=p_room_id and round_number=p_round;
  update public.party_games set phase=case when reached then 'results' else 'guessing' end,
    deadline=case when reached then clock_timestamp() else deadline end,revision=revision+1 where room_id=p_room_id;
  return jsonb_build_object('valid',true);
end;
$$;
create or replace function public.submit_top10_answer(p_room_id uuid,p_round integer,p_answer text) returns jsonb language plpgsql security definer set search_path='' as $$
declare game public.party_games%rowtype; rr private.top10_rounds%rowtype; answer text; solo boolean; next_player uuid;
begin
 if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable'; end if;
 if p_answer is null or char_length(btrim(p_answer)) not between 1 and 140 then raise exception 'rare_answer_length'; end if;
 select * into game from public.party_games where room_id=p_room_id for update;
 if not found or game.quiz_type<>'top10' or game.round_number<>p_round or game.phase<>'guessing' or game.deadline<=clock_timestamp() then raise exception 'globe_round_closed'; end if;
 select * into strict rr from private.top10_rounds where room_id=p_room_id and round_number=p_round;
 if rr.turn_player<>auth.uid() then raise exception 'party_turn_changed'; end if;
 select is_solo into solo from private.geography_games where room_id=p_room_id;
 -- Match names and aliases within this list first; only accept an unambiguous typo.
 select min(code) into answer from (
   select distinct e.code from private.top10_answer_entries e
   cross join lateral unnest(array_prepend(e.name,e.aliases)) n(name)
   where e.question_id=rr.question_id and private.rare_normalize(n.name)=private.rare_normalize(btrim(p_answer))
 ) exact_matches having count(*)=1;
 if answer is null and (select answer_kind from private.top10_questions where id=rr.question_id)='country' then
   answer:=case when private.rare_normalize(btrim(p_answer)) in ('sydsudan','south sudan') then 'SSD' else private.match_quiz_answer(btrim(p_answer),'country') end;
 end if;
 if answer is null and char_length(private.rare_normalize(p_answer))>=5 then
   select min(code) into answer from (
     select distinct e.code from private.top10_answer_entries e
     cross join lateral unnest(array_prepend(e.name,e.aliases)) n(name)
     where e.question_id=rr.question_id and private.quiz_edit_distance_one(private.rare_normalize(n.name),private.rare_normalize(btrim(p_answer)))
   ) typo_matches having count(*)=1;
 end if;
 if answer is not null and rr.found ? answer then return jsonb_build_object('status','duplicate'); end if;
 if answer is null or not exists(select 1 from private.top10_questions where id=rr.question_id and answer=any(answers)) then
  if not solo then perform private.top10_error(p_room_id,p_round,auth.uid(),false); end if;
  return jsonb_build_object('status','incorrect');
 end if;
 next_player:=private.next_quiz_player(p_room_id,auth.uid());
 update private.top10_rounds t set found=t.found||jsonb_build_object(answer,auth.uid()),turn_player=coalesce(next_player,auth.uid()) where room_id=p_room_id and round_number=p_round returning * into rr;
 update public.party_games set phase=case when (select count(*) from jsonb_object_keys(rr.found))=10 then 'results' else 'guessing' end,deadline=case when (select count(*) from jsonb_object_keys(rr.found))=10 then clock_timestamp() when solo then clock_timestamp()+interval '100 years' else clock_timestamp()+interval '30 seconds' end,revision=revision+1 where room_id=p_room_id;
 return jsonb_build_object('status','correct','code',answer);
end; $$;
create or replace function private.top10_error(p_room_id uuid,p_round integer,p_player uuid,p_timeout boolean) returns void language plpgsql set search_path='' as $$
declare n integer; winner uuid; other uuid;
begin
 update private.top10_rounds set errors=jsonb_set(errors,array[p_player::text],to_jsonb(coalesce((errors->>p_player::text)::integer,0)+1),true) where room_id=p_room_id and round_number=p_round returning (errors->>p_player::text)::integer into n;
 if n>=3 then
  update private.globe_players set lives=lives-1,lost_life=true where room_id=p_room_id and player_id=p_player;
  if (select count(*) from private.globe_players where room_id=p_room_id and lives>0)=1 then select player_id into winner from private.globe_players where room_id=p_room_id and lives>0; end if;
  update public.party_games set phase=case when winner is null then 'results' else 'finished' end,winner_id=winner,deadline=case when winner is null then clock_timestamp() else null end,revision=revision+1 where room_id=p_room_id;
 elsif p_timeout then
  other:=private.next_quiz_player(p_room_id,p_player);
  update private.top10_rounds set turn_player=coalesce(other,p_player) where room_id=p_room_id and round_number=p_round;
  update public.party_games set deadline=clock_timestamp()+interval '30 seconds',revision=revision+1 where room_id=p_room_id;
 else update public.party_games set revision=revision+1 where room_id=p_room_id; end if;
end; $$;
alter function private.open_geography_round(uuid,integer) rename to open_geography_round_before_connections;
create function private.open_geography_round(p_room_id uuid,p_round integer) returns void language plpgsql set search_path='' as $$
declare formats text[]; solo boolean; board integer; first_player uuid; participants uuid[]; cards jsonb;
begin
 select selected_formats,is_solo into formats,solo from private.geography_games where room_id=p_room_id;
 if formats is not null and not ('geoconnections'=any(formats)) then perform private.open_geography_round_before_connections(p_room_id,p_round);return;end if;
 if random() >= 1.0/coalesce(cardinality(formats),5) then
  if formats is not null then update private.geography_games set selected_formats=array_remove(formats,'geoconnections') where room_id=p_room_id;end if;
  perform private.open_geography_round_before_connections(p_room_id,p_round);
  if formats is not null then update private.geography_games set selected_formats=formats where room_id=p_room_id;end if;
  return;
 end if;
 select id into strict board from private.geoconnection_boards order by random() limit 1;
 select array_agg(p.player_id order by p.position) into participants from public.party_players p join private.globe_players g on g.room_id=p.room_id and g.player_id=p.player_id where p.room_id=p_room_id and g.lives>0;
 first_player:=participants[1];
 select jsonb_agg(card order by random()) into cards from private.geoconnection_boards b join private.geoconnection_groups g on g.id=any(b.group_ids) cross join lateral jsonb_array_elements(g.countries) card where b.id=board;
 insert into private.geoconnection_rounds(room_id,round_number,board_id,cards,turn_player,participants) values(p_room_id,p_round,board,cards,first_player,participants);
 update private.globe_players set lat=null,lng=null,distance_m=null,lost_life=false where room_id=p_room_id;
 update public.party_games set quiz_type='geoconnections',phase='guessing',round_number=p_round,deadline=clock_timestamp()+case when solo then interval '100 years' else interval '30 seconds' end,revision=revision+1 where room_id=p_room_id;
end; $$;

alter function public.get_geography_game(uuid) rename to get_geography_game_before_connections;
alter function public.get_geography_game_before_connections(uuid) set schema private;
create function public.get_geography_game(p_room_id uuid) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare game public.party_games%rowtype; rr private.geoconnection_rounds%rowtype; solo boolean;
begin
 if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable';end if;
 select * into game from public.party_games where room_id=p_room_id;
 if not found or game.quiz_type<>'geoconnections' then return private.get_geography_game_before_connections(p_room_id);end if;
 select * into strict rr from private.geoconnection_rounds where room_id=p_room_id and round_number=game.round_number;
 select is_solo into solo from private.geography_games where room_id=p_room_id;
 return jsonb_build_object('type','geoconnections','phase',game.phase,'round',game.round_number,'deadline',game.deadline,'server_now',clock_timestamp(),'revision',game.revision,'winner_id',game.winner_id,'turn_player',rr.turn_player,'solo',solo,'extra_time',rr.extra_time,'last_attempt',rr.last_attempt,'votes',to_jsonb(rr.votes),'cards',rr.cards,
 'groups',(select coalesce(jsonb_agg(jsonb_build_object('id',g.id,'title',g.title,'countries',g.countries,'player_id',rr.found->>g.id) order by b.n),'[]'::jsonb) from private.geoconnection_boards board cross join lateral unnest(board.group_ids) with ordinality b(id,n) join private.geoconnection_groups g on g.id=b.id where board.id=rr.board_id and (rr.found ? g.id or game.phase<>'guessing')),
 'players',(select jsonb_agg(jsonb_build_object('id',p.player_id,'name',p.display_name,'lives',g.lives,'lost_life',g.lost_life,'lost_lives',coalesce((rr.penalties->>p.player_id::text)::integer,0),'score',(select count(*) from jsonb_each_text(rr.found) e where e.value=p.player_id::text),'gave_up',p.player_id=any(rr.votes)) order by p.position) from public.party_players p join private.globe_players g on g.room_id=p.room_id and g.player_id=p.player_id where p.room_id=p_room_id));
end; $$;

-- Caller holds the party_games row lock; changing phase makes settlement idempotent.
create function private.settle_geoconnections(p_room uuid,p_round integer,p_all_gave_up boolean) returns void language plpgsql set search_path='' as $$
declare rr private.geoconnection_rounds%rowtype; best integer; p uuid; points integer; loss integer; winner uuid;
begin
 select * into strict rr from private.geoconnection_rounds where room_id=p_room and round_number=p_round;
 if not p_all_gave_up then
  select max((select count(*) from jsonb_each_text(rr.found) e where e.value=x::text)) into best from unnest(rr.participants) x;
  foreach p in array rr.participants loop
   select count(*) into points from jsonb_each_text(rr.found) e where e.value=p::text;
   loss:=0;
   if points<best then
    if cardinality(rr.participants)=3 then loss:=best-points;
    elsif cardinality(rr.participants)=2 then
     loss:=case when rr.extra_time and rr.zero_at_first_vote and best=2 then 2 else 1 end;
    end if;
   end if;
   if loss>0 then
    update private.geoconnection_rounds set penalties=jsonb_set(penalties,array[p::text],to_jsonb(least(loss,(select lives from private.globe_players where room_id=p_room and player_id=p))),true) where room_id=p_room and round_number=p_round;
    update private.globe_players set lives=greatest(0,lives-loss),lost_life=true where room_id=p_room and player_id=p;
   end if;
  end loop;
 end if;
 if (select count(*) from private.globe_players where room_id=p_room and lives>0)=1 then select player_id into winner from private.globe_players where room_id=p_room and lives>0;end if;
 update public.party_games set phase=case when winner is null then 'results' else 'finished' end,winner_id=winner,deadline=case when winner is null then clock_timestamp() else null end,revision=revision+1 where room_id=p_room and round_number=p_round and phase='guessing';
end; $$;

create function public.submit_geoconnections(p_room_id uuid,p_round integer,p_codes text[]) returns jsonb language plpgsql security definer set search_path='' as $$
declare game public.party_games%rowtype; rr private.geoconnection_rounds%rowtype; selected text[]; gid text; almost boolean; solo boolean; score integer; other uuid;
begin
 if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable';end if;
 select * into game from public.party_games where room_id=p_room_id for update;
 if not found or game.quiz_type<>'geoconnections' or game.round_number<>p_round or game.phase<>'guessing' or game.deadline<=clock_timestamp() then raise exception 'globe_round_closed';end if;
 select * into strict rr from private.geoconnection_rounds where room_id=p_room_id and round_number=p_round;
 if rr.turn_player<>auth.uid() or auth.uid()=any(rr.votes) then raise exception 'party_turn_changed';end if;
 if p_codes is null or cardinality(p_codes)<>4 or (select count(distinct x) from unnest(p_codes) x)<>4 then raise exception 'geoconnections_invalid_selection';end if;
 select array_agg(c->>'code') into selected from jsonb_array_elements(rr.cards) c where c->>'code'=any(p_codes) and not exists(select 1 from private.geoconnection_groups g where rr.found ? g.id and g.countries @> jsonb_build_array(jsonb_build_object('code',c->>'code')));
 if coalesce(cardinality(selected),0)<>4 then raise exception 'geoconnections_invalid_selection';end if;
 select g.id into gid from private.geoconnection_groups g join private.geoconnection_boards b on g.id=any(b.group_ids) where b.id=rr.board_id and not rr.found ? g.id and (select count(*) from jsonb_array_elements(g.countries) c where c->>'code'=any(selected))=4 limit 1;
 select exists(select 1 from private.geoconnection_groups g join private.geoconnection_boards b on g.id=any(b.group_ids) where b.id=rr.board_id and not rr.found ? g.id and (select count(*) from jsonb_array_elements(g.countries) c where c->>'code'=any(selected))=3) into almost;
 select is_solo into solo from private.geography_games where room_id=p_room_id;
 if gid is not null then update private.geoconnection_rounds t set found=t.found||jsonb_build_object(gid,auth.uid()),last_player=auth.uid() where room_id=p_room_id and round_number=p_round returning * into rr;end if;
 update private.geoconnection_rounds set last_attempt=jsonb_build_object('player_id',auth.uid(),'correct',gid is not null,'one_away',gid is null and almost) where room_id=p_room_id and round_number=p_round returning * into rr;
 select count(*) into score from jsonb_each_text(rr.found) e where e.value=auth.uid()::text;
 if (solo and (select count(*) from jsonb_object_keys(rr.found))=4) or (not solo and score>=2) then
  if solo then update public.party_games set phase='results',deadline=clock_timestamp(),revision=revision+1 where room_id=p_room_id;else perform private.settle_geoconnections(p_room_id,p_round,false);end if;
 else
  if not solo and not rr.extra_time then other:=private.next_quiz_player(p_room_id,auth.uid(),rr.votes); update private.geoconnection_rounds set turn_player=other where room_id=p_room_id and round_number=p_round;end if;
  update public.party_games set deadline=case when solo or rr.extra_time then deadline else clock_timestamp()+interval '30 seconds' end,revision=revision+1 where room_id=p_room_id;
 end if;
 return jsonb_build_object('correct',gid is not null,'one_away',gid is null and almost);
end; $$;
create function public.give_up_geoconnections(p_room_id uuid,p_round integer) returns boolean language plpgsql security definer set search_path='' as $$
declare game public.party_games%rowtype; rr private.geoconnection_rounds%rowtype; solo boolean; points integer; remaining integer; other uuid; all_zero boolean;
begin
 if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable';end if;
 select * into game from public.party_games where room_id=p_room_id for update;
 if not found or game.quiz_type<>'geoconnections' or game.round_number<>p_round or game.phase<>'guessing' or game.deadline<=clock_timestamp() then raise exception 'globe_round_closed';end if;
 select * into strict rr from private.geoconnection_rounds where room_id=p_room_id and round_number=p_round;
 if rr.turn_player<>auth.uid() or auth.uid()=any(rr.votes) then raise exception 'party_turn_changed';end if;
 select is_solo into solo from private.geography_games where room_id=p_room_id;
 if solo then update public.party_games set phase='results',deadline=clock_timestamp(),revision=revision+1 where room_id=p_room_id;return true;end if;
 select count(*) into points from jsonb_each_text(rr.found) e where e.value=auth.uid()::text;
 if points>0 and cardinality(rr.votes)=0 then raise exception 'geoconnections_cannot_give_up';end if;
 all_zero:=rr.found='{}'::jsonb;
 update private.geoconnection_rounds set votes=array_append(votes,auth.uid()),zero_at_first_vote=case when cardinality(votes)=0 then all_zero else zero_at_first_vote end where room_id=p_room_id and round_number=p_round returning * into rr;
 remaining:=cardinality(rr.participants)-cardinality(rr.votes);
 if remaining=0 then perform private.settle_geoconnections(p_room_id,p_round,true);return true;end if;
 other:=private.next_quiz_player(p_room_id,auth.uid(),rr.votes);
 update private.geoconnection_rounds set turn_player=other,extra_time=(remaining=1) where room_id=p_room_id and round_number=p_round;
 update public.party_games set deadline=clock_timestamp()+interval '30 seconds',revision=revision+1 where room_id=p_room_id;
 return true;
end; $$;

alter function public.advance_geography_game(uuid,integer,text) rename to advance_geography_game_before_connections;
alter function public.advance_geography_game_before_connections(uuid,integer,text) set schema private;
create function public.advance_geography_game(p_room_id uuid,p_round integer,p_phase text) returns boolean language plpgsql security definer set search_path='' as $$
declare game public.party_games%rowtype; rr private.geoconnection_rounds%rowtype; other uuid;
begin
 if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable';end if;
 select * into game from public.party_games where room_id=p_room_id for update;
 if not found or game.quiz_type<>'geoconnections' then return private.advance_geography_game_before_connections(p_room_id,p_round,p_phase);end if;
 if game.round_number<>p_round or game.phase<>p_phase or p_phase<>'guessing' or game.deadline>clock_timestamp() then return false;end if;
 select * into strict rr from private.geoconnection_rounds where room_id=p_room_id and round_number=p_round;
 if rr.extra_time then perform private.settle_geoconnections(p_room_id,p_round,false);
 else
  other:=private.next_quiz_player(p_room_id,rr.turn_player,rr.votes);
  update private.geoconnection_rounds set turn_player=other where room_id=p_room_id and round_number=p_round;
  update public.party_games set deadline=clock_timestamp()+interval '30 seconds',revision=revision+1 where room_id=p_room_id;
 end if;
 return true;
end; $$;
revoke all on function private.next_quiz_player(uuid,uuid,uuid[]),private.open_geography_round_before_connections(uuid,integer),private.open_geography_round(uuid,integer),private.get_geography_game_before_connections(uuid),private.settle_geoconnections(uuid,integer,boolean),private.advance_geography_game_before_connections(uuid,integer,text),public.get_geography_game(uuid),public.advance_geography_game(uuid,integer,text),public.submit_geoconnections(uuid,integer,text[]),public.give_up_geoconnections(uuid,integer) from public,anon,authenticated;
grant execute on function public.get_geography_game(uuid),public.advance_geography_game(uuid,integer,text),public.submit_geoconnections(uuid,integer,text[]),public.give_up_geoconnections(uuid,integer) to authenticated;
commit;
