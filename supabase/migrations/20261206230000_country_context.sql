begin;
-- 1991–2020 Köppen-Geiger 1 km / Natural Earth 1:10m; Unicode CLDR 47.
-- Adjust the four weights in this one-row table, then rebuild the rankings.
create table private.context_weights (id boolean primary key default true check(id), region integer not null check(region between 0 and 1000000), border integer not null check(border between 0 and 1000000), language integer not null check(language between 0 and 1000000), climate integer not null check(climate between 0 and 1000000));
insert into private.context_weights(id,region,border,language,climate) values(true,25,35,25,15);
create table private.context_countries (code text primary key references private.rare_countries(code),region text not null,languages text[] not null,climates text[] not null,climate_known boolean not null);
insert into private.context_countries(code,region,languages,climates,climate_known) values
  ('AFG','AS',array['fa','ps']::text[],array['tørt','tempereret','koldt']::text[],true),
  ('ALB','EU',array['sq']::text[],array['tempereret','koldt']::text[],true),
  ('DZA','AF',array['ar','fr']::text[],array['tørt']::text[],true),
  ('AND','EU',array['ca']::text[],array['tempereret','koldt','polart']::text[],true),
  ('AGO','AF',array['pt']::text[],array['tropisk','tørt','tempereret']::text[],true),
  ('ATG','NA',array['en']::text[],array['tropisk']::text[],true),
  ('ARG','SA',array['es']::text[],array['tørt','tempereret']::text[],true),
  ('ARM','AS',array['hy']::text[],array['tørt','koldt']::text[],true),
  ('AUS','OC',array[]::text[],array['tropisk','tørt','tempereret']::text[],true),
  ('AUT','EU',array['de']::text[],array['tempereret','koldt','polart']::text[],true),
  ('AZE','AS',array['az']::text[],array['tørt','tempereret','koldt']::text[],true),
  ('BHS','NA',array['en']::text[],array['tropisk']::text[],true),
  ('BHR','AS',array['ar']::text[],array['tørt']::text[],true),
  ('BGD','AS',array['bn']::text[],array['tropisk','tempereret']::text[],true),
  ('BRB','NA',array['en']::text[],array['tropisk']::text[],true),
  ('BLR','EU',array['be','ru']::text[],array['koldt']::text[],true),
  ('BEL','EU',array['de','fr','nl']::text[],array['tempereret']::text[],true),
  ('BLZ','NA',array['en']::text[],array['tropisk']::text[],true),
  ('BEN','AF',array['fr']::text[],array['tropisk']::text[],true),
  ('BTN','AS',array['dz']::text[],array['tempereret','koldt','polart']::text[],true),
  ('BOL','SA',array['ay','es','qu']::text[],array['tropisk','tørt','tempereret']::text[],true),
  ('BIH','EU',array['bs','hr','sr']::text[],array['tempereret','koldt']::text[],true),
  ('BWA','AF',array['en','tn']::text[],array['tørt']::text[],true),
  ('BRA','SA',array['pt']::text[],array['tropisk','tørt','tempereret']::text[],true),
  ('BRN','AS',array['ms']::text[],array['tropisk']::text[],true),
  ('BGR','EU',array['bg']::text[],array['tempereret','koldt']::text[],true),
  ('BFA','AF',array['fr']::text[],array['tropisk','tørt']::text[],true),
  ('BDI','AF',array['en','fr','rn']::text[],array['tropisk','tempereret']::text[],true),
  ('CPV','AF',array['pt']::text[],array['tørt']::text[],true),
  ('KHM','AS',array['km']::text[],array['tropisk']::text[],true),
  ('CMR','AF',array['en','fr']::text[],array['tropisk','tørt']::text[],true),
  ('CAN','NA',array['en','fr']::text[],array['koldt','polart']::text[],true),
  ('CAF','AF',array['fr','sg']::text[],array['tropisk']::text[],true),
  ('TCD','AF',array['ar','fr']::text[],array['tropisk','tørt']::text[],true),
  ('CHL','SA',array['es']::text[],array['tørt','tempereret','polart']::text[],true),
  ('CHN','AS',array['zh']::text[],array['tørt','tempereret','koldt','polart']::text[],true),
  ('COL','SA',array['es']::text[],array['tropisk','tempereret']::text[],true),
  ('COM','AF',array['ar','fr','wni','zdj']::text[],array['tropisk','tempereret']::text[],true),
  ('COG','AF',array['fr']::text[],array['tropisk']::text[],true),
  ('CRI','NA',array['es']::text[],array['tropisk','tempereret']::text[],true),
  ('HRV','EU',array['hr']::text[],array['tempereret','koldt']::text[],true),
  ('CUB','NA',array['es']::text[],array['tropisk']::text[],true),
  ('CYP','EU',array['el','tr']::text[],array['tørt','tempereret']::text[],true),
  ('CZE','EU',array['cs']::text[],array['koldt']::text[],true),
  ('PRK','AS',array['ko']::text[],array['koldt']::text[],true),
  ('COD','AF',array['fr']::text[],array['tropisk']::text[],true),
  ('DNK','EU',array['da']::text[],array['tempereret']::text[],true),
  ('DJI','AF',array['ar','fr']::text[],array['tørt']::text[],true),
  ('DMA','NA',array['en']::text[],array['tropisk']::text[],true),
  ('DOM','NA',array['es']::text[],array['tropisk','tørt','tempereret']::text[],true),
  ('ECU','SA',array['es','qu']::text[],array['tropisk','tørt','tempereret','polart']::text[],true),
  ('EGY','AF',array['ar']::text[],array['tørt']::text[],true),
  ('SLV','NA',array['es']::text[],array['tropisk']::text[],true),
  ('GNQ','AF',array['es','fr','pt']::text[],array['tropisk']::text[],true),
  ('ERI','AF',array['ar','en']::text[],array['tørt']::text[],true),
  ('EST','EU',array['et']::text[],array['koldt']::text[],true),
  ('SWZ','AF',array['en','ss']::text[],array['tørt','tempereret']::text[],true),
  ('ETH','AF',array['am']::text[],array['tropisk','tørt','tempereret']::text[],true),
  ('FJI','OC',array['en','fj','hif']::text[],array['tropisk']::text[],true),
  ('FIN','EU',array['fi','sv']::text[],array['koldt']::text[],true),
  ('FRA','EU',array['fr']::text[],array['tropisk','tempereret']::text[],true),
  ('GAB','AF',array['fr']::text[],array['tropisk']::text[],true),
  ('GMB','AF',array['en']::text[],array['tropisk','tørt']::text[],true),
  ('GEO','AS',array['ka']::text[],array['tørt','tempereret','koldt']::text[],true),
  ('DEU','EU',array['de']::text[],array['tempereret','koldt']::text[],true),
  ('GHA','AF',array['en']::text[],array['tropisk']::text[],true),
  ('GRC','EU',array['el']::text[],array['tørt','tempereret','koldt']::text[],true),
  ('GRD','NA',array['en']::text[],array['tropisk']::text[],true),
  ('GTM','NA',array['es']::text[],array['tropisk','tempereret']::text[],true),
  ('GIN','AF',array['fr']::text[],array['tropisk']::text[],true),
  ('GNB','AF',array['pt']::text[],array['tropisk']::text[],true),
  ('GUY','SA',array['en']::text[],array['tropisk']::text[],true),
  ('HTI','NA',array['fr','ht']::text[],array['tropisk']::text[],true),
  ('VAT','EU',array[]::text[],array[]::text[],false),
  ('HND','NA',array['es']::text[],array['tropisk','tempereret']::text[],true),
  ('HUN','EU',array['hu']::text[],array['tempereret','koldt']::text[],true),
  ('ISL','EU',array['is']::text[],array['tempereret','koldt','polart']::text[],true),
  ('IND','AS',array['en','hi']::text[],array['tropisk','tørt','tempereret']::text[],true),
  ('IDN','AS',array['id']::text[],array['tropisk']::text[],true),
  ('IRN','AS',array['fa']::text[],array['tørt','tempereret','koldt']::text[],true),
  ('IRQ','AS',array['ar']::text[],array['tørt','tempereret']::text[],true),
  ('IRL','EU',array['en','ga']::text[],array['tempereret']::text[],true),
  ('ISR','AS',array['ar','he']::text[],array['tørt','tempereret']::text[],true),
  ('ITA','EU',array['it']::text[],array['tørt','tempereret','koldt']::text[],true),
  ('CIV','AF',array['fr']::text[],array['tropisk']::text[],true),
  ('JAM','NA',array['en']::text[],array['tropisk']::text[],true),
  ('JPN','AS',array['ja']::text[],array['tempereret','koldt']::text[],true),
  ('JOR','AS',array['ar']::text[],array['tørt']::text[],true),
  ('KAZ','AS',array['kk','ru']::text[],array['tørt','koldt']::text[],true),
  ('KEN','AF',array['en','sw']::text[],array['tropisk','tørt','tempereret']::text[],true),
  ('KIR','OC',array['en','gil']::text[],array['tropisk']::text[],true),
  ('KWT','AS',array['ar']::text[],array['tørt']::text[],true),
  ('KGZ','AS',array['ky','ru']::text[],array['tørt','koldt','polart']::text[],true),
  ('LAO','AS',array['lo']::text[],array['tropisk','tempereret']::text[],true),
  ('LVA','EU',array['lv']::text[],array['koldt']::text[],true),
  ('LBN','AS',array['ar']::text[],array['tempereret','koldt']::text[],true),
  ('LSO','AF',array['en','st']::text[],array['tempereret']::text[],true),
  ('LBR','AF',array['en']::text[],array['tropisk']::text[],true),
  ('LBY','AF',array['ar']::text[],array['tørt']::text[],true),
  ('LIE','EU',array['de']::text[],array['tempereret','koldt']::text[],true),
  ('LTU','EU',array['lt']::text[],array['koldt']::text[],true),
  ('LUX','EU',array['de','fr','lb']::text[],array['tempereret']::text[],true),
  ('MDG','AF',array['en','fr','mg']::text[],array['tropisk','tørt','tempereret']::text[],true),
  ('MWI','AF',array['en','ny']::text[],array['tropisk','tempereret']::text[],true),
  ('MYS','AS',array['ms']::text[],array['tropisk']::text[],true),
  ('MDV','AS',array['dv']::text[],array[]::text[],false),
  ('MLI','AF',array['fr']::text[],array['tropisk','tørt']::text[],true),
  ('MLT','EU',array['en','mt']::text[],array['tempereret']::text[],true),
  ('MHL','OC',array['en','mh']::text[],array[]::text[],false),
  ('MRT','AF',array['ar']::text[],array['tørt']::text[],true),
  ('MUS','AF',array['en','fr']::text[],array['tropisk']::text[],true),
  ('MEX','NA',array[]::text[],array['tropisk','tørt','tempereret']::text[],true),
  ('FSM','OC',array['en']::text[],array['tropisk']::text[],true),
  ('MCO','EU',array['fr']::text[],array['tempereret']::text[],true),
  ('MNG','AS',array['mn']::text[],array['tørt','koldt']::text[],true),
  ('MNE','EU',array['sr']::text[],array['tempereret','koldt']::text[],true),
  ('MAR','AF',array['ar','tzm']::text[],array['tørt','tempereret']::text[],true),
  ('MOZ','AF',array['pt']::text[],array['tropisk','tørt','tempereret']::text[],true),
  ('MMR','AS',array['my']::text[],array['tropisk','tempereret']::text[],true),
  ('NAM','AF',array['en']::text[],array['tørt']::text[],true),
  ('NRU','OC',array['en','na']::text[],array['tropisk']::text[],true),
  ('NPL','AS',array['ne']::text[],array['tempereret','koldt','polart']::text[],true),
  ('NLD','EU',array['nl']::text[],array['tempereret']::text[],true),
  ('NZL','OC',array['mi']::text[],array['tempereret','polart']::text[],true),
  ('NIC','NA',array['es']::text[],array['tropisk']::text[],true),
  ('NER','AF',array['fr']::text[],array['tørt']::text[],true),
  ('NGA','AF',array['en','yo']::text[],array['tropisk','tørt']::text[],true),
  ('MKD','EU',array['mk']::text[],array['tørt','tempereret','koldt']::text[],true),
  ('NOR','EU',array['nb','nn','no']::text[],array['koldt','polart']::text[],true),
  ('OMN','AS',array['ar']::text[],array['tørt']::text[],true),
  ('PAK','AS',array['en','ur']::text[],array['tørt','tempereret','polart']::text[],true),
  ('PLW','OC',array['en','pau']::text[],array['tropisk']::text[],true),
  ('PAN','NA',array['es']::text[],array['tropisk']::text[],true),
  ('PNG','OC',array['en','ho','tpi']::text[],array['tropisk','tempereret']::text[],true),
  ('PRY','SA',array['es','gn']::text[],array['tropisk','tørt','tempereret']::text[],true),
  ('PER','SA',array['es','qu']::text[],array['tropisk','tørt','tempereret','polart']::text[],true),
  ('PHL','AS',array['en','fil']::text[],array['tropisk']::text[],true),
  ('POL','EU',array['pl']::text[],array['tempereret','koldt']::text[],true),
  ('PRT','EU',array['pt']::text[],array['tempereret']::text[],true),
  ('QAT','AS',array['ar']::text[],array['tørt']::text[],true),
  ('KOR','AS',array['ko']::text[],array['tempereret','koldt']::text[],true),
  ('MDA','EU',array['ro']::text[],array['tørt','koldt']::text[],true),
  ('ROU','EU',array['ro']::text[],array['tørt','tempereret','koldt']::text[],true),
  ('RUS','EU',array['ru']::text[],array['koldt','polart']::text[],true),
  ('RWA','AF',array['en','fr','rw']::text[],array['tropisk','tempereret']::text[],true),
  ('KNA','NA',array['en']::text[],array['tropisk']::text[],true),
  ('LCA','NA',array['en']::text[],array['tropisk']::text[],true),
  ('VCT','NA',array['en']::text[],array['tropisk']::text[],true),
  ('WSM','OC',array['en','sm']::text[],array['tropisk']::text[],true),
  ('SMR','EU',array['it']::text[],array['tempereret']::text[],true),
  ('STP','AF',array['pt']::text[],array['tropisk']::text[],true),
  ('SAU','AS',array['ar']::text[],array['tørt']::text[],true),
  ('SEN','AF',array['fr']::text[],array['tropisk','tørt']::text[],true),
  ('SRB','EU',array['sr']::text[],array['tempereret','koldt']::text[],true),
  ('SYC','AF',array['en','fr']::text[],array['tropisk']::text[],true),
  ('SLE','AF',array['en']::text[],array['tropisk']::text[],true),
  ('SGP','AS',array['en','ms','ta','zh']::text[],array['tropisk']::text[],true),
  ('SVK','EU',array['sk']::text[],array['tempereret','koldt']::text[],true),
  ('SVN','EU',array['sl']::text[],array['tempereret','koldt']::text[],true),
  ('SLB','OC',array['en']::text[],array['tropisk']::text[],true),
  ('SOM','AF',array['ar','so']::text[],array['tørt']::text[],true),
  ('ZAF','AF',array['en']::text[],array['tørt','tempereret']::text[],true),
  ('SSD','AF',array['en']::text[],array['tropisk']::text[],true),
  ('ESP','EU',array['es']::text[],array['tørt','tempereret']::text[],true),
  ('LKA','AS',array['si','ta']::text[],array['tropisk']::text[],true),
  ('PSE','AS',array['ar']::text[],array['tørt','tempereret']::text[],true),
  ('SDN','AF',array['ar','en']::text[],array['tropisk','tørt']::text[],true),
  ('SUR','SA',array['nl']::text[],array['tropisk']::text[],true),
  ('SWE','EU',array['sv']::text[],array['koldt']::text[],true),
  ('CHE','EU',array['de','fr','it']::text[],array['tempereret','koldt','polart']::text[],true),
  ('SYR','AS',array['ar']::text[],array['tørt','tempereret']::text[],true),
  ('TJK','AS',array['tg']::text[],array['tørt','koldt','polart']::text[],true),
  ('THA','AS',array['th']::text[],array['tropisk']::text[],true),
  ('TLS','OC',array['pt','tet']::text[],array['tropisk','tempereret']::text[],true),
  ('TGO','AF',array['fr']::text[],array['tropisk']::text[],true),
  ('TON','OC',array['en','to']::text[],array['tropisk']::text[],true),
  ('TTO','NA',array['en']::text[],array['tropisk']::text[],true),
  ('TUN','AF',array['ar','fr']::text[],array['tørt','tempereret']::text[],true),
  ('TUR','AS',array['tr']::text[],array['tørt','tempereret','koldt']::text[],true),
  ('TKM','AS',array['tk']::text[],array['tørt']::text[],true),
  ('TUV','OC',array['en','tvl']::text[],array[]::text[],false),
  ('UGA','AF',array['en','sw']::text[],array['tropisk']::text[],true),
  ('UKR','EU',array['uk']::text[],array['tørt','koldt']::text[],true),
  ('ARE','AS',array['ar']::text[],array['tørt']::text[],true),
  ('GBR','EU',array['en']::text[],array['tempereret']::text[],true),
  ('TZA','AF',array['en','sw']::text[],array['tropisk','tørt','tempereret']::text[],true),
  ('USA','NA',array[]::text[],array['tørt','tempereret','koldt']::text[],true),
  ('URY','SA',array['es']::text[],array['tempereret']::text[],true),
  ('UZB','AS',array['uz']::text[],array['tørt','tempereret','koldt']::text[],true),
  ('VUT','OC',array['bi','en','fr']::text[],array['tropisk']::text[],true),
  ('VEN','SA',array['es']::text[],array['tropisk']::text[],true),
  ('VNM','AS',array['vi']::text[],array['tropisk','tempereret']::text[],true),
  ('YEM','AS',array['ar']::text[],array['tørt']::text[],true),
  ('ZMB','AF',array['en']::text[],array['tropisk','tørt','tempereret']::text[],true),
  ('ZWE','AF',array['en','nd','sn']::text[],array['tørt','tempereret']::text[],true);
create or replace function public.set_geography_party_formats(p_room_id uuid,p_formats text[]) returns boolean language plpgsql security definer set search_path='' as $$
begin
 if p_formats is null or cardinality(p_formats)=0 or not p_formats <@ array['globe','rare-answer','shortest-route','top10','geoconnections','flag-reveal','country-reveal','geography-dart','scrambled','country-context']::text[] or cardinality(p_formats)<>(select count(distinct x) from unnest(p_formats) x) then raise exception 'solo_invalid_formats';end if;
 perform 1 from public.party_rooms where id=p_room_id and host_id=auth.uid() and category='geografi' for update;
 if not found then raise exception 'geography_host_required';end if;
 if exists(select 1 from public.party_games where room_id=p_room_id) then raise exception 'globe_game_in_progress';end if;
 update public.party_rooms set selected_formats=p_formats where id=p_room_id;return true;
end; $$;
create or replace function public.start_solo_geography_selected(p_room_id uuid, p_formats text[])
returns uuid language plpgsql security definer set search_path = '' as $$
declare deck text[];
begin
  if p_formats is null or cardinality(p_formats) = 0 or not p_formats <@ array['globe','rare-answer','shortest-route','top10','geoconnections','flag-reveal','country-reveal','geography-dart','scrambled','country-context']::text[] or cardinality(p_formats) <> (select count(distinct x) from unnest(p_formats) x) then raise exception 'solo_invalid_formats'; end if;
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

alter table public.party_rooms alter column selected_formats set default array['globe','rare-answer','shortest-route','top10','geoconnections','flag-reveal','country-reveal','geography-dart','scrambled','country-context'];
create table private.context_rankings (target_code text not null references private.context_countries(code),guess_code text not null references private.context_countries(code),score integer not null,rank integer not null,signals jsonb not null,primary key(target_code,guess_code));
create function private.rebuild_context_rankings() returns void language plpgsql set search_path='' as $$
begin
 delete from private.context_rankings;
 with matches as (
  select t.code target_code,g.code guess_code,t.region=g.region same_region,
   exists(select 1 from private.route_borders b where b.first_country=least(case when t.code='SSD' then 'SDS' else t.code end,case when g.code='SSD' then 'SDS' else g.code end)
   and b.second_country=greatest(case when t.code='SSD' then 'SDS' else t.code end,case when g.code='SSD' then 'SDS' else g.code end)) common_border,
   array(select x from unnest(t.languages) x where x=any(g.languages) order by x) common_languages,
   array(select x from unnest(t.climates) x where x=any(g.climates) order by x) common_climates,
   cardinality(t.languages)>0 and cardinality(g.languages)>0 language_known,
   t.climate_known and g.climate_known climate_known
  from private.context_countries t cross join private.context_countries g
 ), scored as (
  select m.*,case when m.target_code=m.guess_code then 2147483647 else
   (case when m.same_region then w.region else 0 end)+(case when m.common_border then w.border else 0 end)+
   (case when cardinality(m.common_languages)>0 then w.language else 0 end)+(case when cardinality(m.common_climates)>0 then w.climate else 0 end) end score
  from matches m cross join private.context_weights w
 )
 insert into private.context_rankings(target_code,guess_code,score,rank,signals)
 select target_code,guess_code,score,dense_rank() over(partition by target_code order by score desc)::int,
 jsonb_build_object('region',same_region,'border',common_border,'languages',to_jsonb(common_languages),'climates',to_jsonb(common_climates),'language_known',language_known,'climate_known',climate_known)
 from scored;
end; $$;
select private.rebuild_context_rankings();

create table private.context_rounds (
 room_id uuid not null references public.party_games(room_id) on delete cascade,
 round_number integer not null,target text not null references private.context_countries(code),
 turn_player uuid not null,starting_player uuid not null,round_ends timestamptz not null,
 ranking jsonb not null,round_winner uuid,primary key(room_id,round_number)
);
create table private.context_guesses (
 room_id uuid not null,round_number integer not null,player_id uuid not null,
 code text not null references private.context_countries(code),rank integer not null,
 position bigint generated always as identity,primary key(room_id,round_number,code),
 foreign key(room_id,round_number) references private.context_rounds(room_id,round_number) on delete cascade
);
alter table private.context_weights enable row level security;
alter table private.context_countries enable row level security;
alter table private.context_rankings enable row level security;
alter table private.context_rounds enable row level security;
alter table private.context_guesses enable row level security;
revoke all on private.context_weights,private.context_countries,private.context_rankings,private.context_rounds,private.context_guesses from public,anon,authenticated;
alter function private.open_geography_round(uuid,integer) rename to open_geography_round_before_context;
create function private.open_geography_round(p_room_id uuid,p_round integer) returns void language plpgsql set search_path='' as $$
declare formats text[]; v_solo boolean; v_target text; v_first uuid; v_previous uuid; v_end timestamptz; v_ranking jsonb;
begin
 select selected_formats,is_solo into formats,v_solo from private.geography_games where room_id=p_room_id;
 if formats is not null and not ('country-context'=any(formats)) then perform private.open_geography_round_before_context(p_room_id,p_round);return;end if;
 if random()>=1.0/coalesce(cardinality(formats),10) then
  if formats is not null then update private.geography_games set selected_formats=array_remove(formats,'country-context') where room_id=p_room_id;end if;
  perform private.open_geography_round_before_context(p_room_id,p_round);
  if formats is not null then update private.geography_games set selected_formats=formats where room_id=p_room_id;end if;return;
 end if;
 select c.code into strict v_target from private.context_countries c join private.rare_countries n on n.code=c.code
 where private.match_flag_answer(n.name_da)=c.code and not exists(select 1 from private.context_rounds r where r.room_id=p_room_id and r.round_number>=p_round-10 and r.target=c.code) order by random() limit 1;
 select starting_player into v_previous from private.context_rounds where room_id=p_room_id order by round_number desc limit 1;
 if v_previous is not null then v_first:=private.next_quiz_player(p_room_id,v_previous);end if;
 if v_first is null then select p.player_id into strict v_first from public.party_players p join private.globe_players g on g.room_id=p.room_id and g.player_id=p.player_id where p.room_id=p_room_id and g.lives>0 order by (p.player_id=(select host_id from public.party_rooms where id=p_room_id)) desc,p.position limit 1;end if;
 select jsonb_object_agg(guess_code,jsonb_build_object('rank',rank,'signals',signals)) into strict v_ranking from private.context_rankings where target_code=v_target;
 v_end:=clock_timestamp()+case when v_solo then interval '100 years' else interval '90 seconds' end;
 insert into private.context_rounds(room_id,round_number,target,turn_player,starting_player,round_ends,ranking) values(p_room_id,p_round,v_target,v_first,v_first,v_end,v_ranking);
 update private.globe_players set lat=null,lng=null,distance_m=null,lost_life=false where room_id=p_room_id;
 update public.party_games set quiz_type='country-context',phase='guessing',round_number=p_round,deadline=case when v_solo then v_end else least(v_end,clock_timestamp()+interval '15 seconds') end,revision=revision+1 where room_id=p_room_id;
end; $$;

alter function public.get_geography_game(uuid) rename to get_geography_game_before_context;
alter function public.get_geography_game_before_context(uuid) set schema private;
create function public.get_geography_game(p_room_id uuid) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare game public.party_games%rowtype; rr private.context_rounds%rowtype; solo boolean;
begin
 if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable';end if;
 select * into game from public.party_games where room_id=p_room_id;
 if not found or game.quiz_type<>'country-context' then return private.get_geography_game_before_context(p_room_id);end if;
 select * into strict rr from private.context_rounds where room_id=p_room_id and round_number=game.round_number;
 select is_solo into solo from private.geography_games where room_id=p_room_id;
 return jsonb_build_object('type','country-context','phase',game.phase,'round',game.round_number,'deadline',game.deadline,'round_deadline',rr.round_ends,'server_now',clock_timestamp(),'revision',game.revision,'winner_id',game.winner_id,'round_winner',rr.round_winner,'turn_player',rr.turn_player,'solo',solo,
 'answer',case when game.phase<>'guessing' then (select name_da from private.rare_countries where code=rr.target) end,
 'history',(select coalesce(jsonb_agg(jsonb_build_object('name',c.name_da,'rank',h.rank,'player_id',h.player_id,'signals',case when game.phase<>'guessing' then rr.ranking->h.code->'signals' end) order by h.position),'[]'::jsonb) from private.context_guesses h join private.rare_countries c on c.code=h.code where h.room_id=p_room_id and h.round_number=game.round_number),
 'players',(select jsonb_agg(jsonb_build_object('id',p.player_id,'name',p.display_name,'lives',g.lives,'lost_life',g.lost_life) order by p.position) from public.party_players p join private.globe_players g on g.room_id=p.room_id and g.player_id=p.player_id where p.room_id=p_room_id));
end; $$;

create function private.finish_country_context(p_room uuid,p_round integer,p_winner uuid) returns void language plpgsql set search_path='' as $$
declare solo boolean; game_winner uuid;
begin
 if not exists(select 1 from public.party_games where room_id=p_room and round_number=p_round and quiz_type='country-context' and phase='guessing') then return;end if;
 select is_solo into solo from private.geography_games where room_id=p_room;
 update private.context_rounds set round_winner=p_winner where room_id=p_room and round_number=p_round;
 if p_winner is not null and not solo then
  update private.globe_players set lives=lives-1,lost_life=true where room_id=p_room and player_id<>p_winner and lives>0;
  if (select count(*) from private.globe_players where room_id=p_room and lives>0)=1 then select player_id into game_winner from private.globe_players where room_id=p_room and lives>0;end if;
 end if;
 update public.party_games set phase=case when game_winner is null then 'results' else 'finished' end,winner_id=game_winner,deadline=case when game_winner is null then clock_timestamp() else null end,revision=revision+1 where room_id=p_room;
end; $$;

create function public.submit_country_context(p_room_id uuid,p_round integer,p_answer text) returns jsonb language plpgsql security definer set search_path='' as $$
declare game public.party_games%rowtype; rr private.context_rounds%rowtype; solo boolean; v_code text; v_rank integer; v_next uuid;
begin
 if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable';end if;
 if p_answer is null or char_length(btrim(p_answer)) not between 1 and 64 then raise exception 'rare_answer_length';end if;
 select * into game from public.party_games where room_id=p_room_id for update;
 if not found or game.quiz_type<>'country-context' or game.round_number<>p_round or game.phase<>'guessing' or game.deadline<=clock_timestamp() then raise exception 'globe_round_closed';end if;
 select * into strict rr from private.context_rounds where room_id=p_room_id and round_number=p_round;
 if rr.turn_player<>auth.uid() then raise exception 'party_turn_changed';end if;
 if not exists(select 1 from private.globe_players where room_id=p_room_id and player_id=auth.uid() and lives>0) then raise exception 'globe_eliminated';end if;
 v_code:=private.match_flag_answer(p_answer);
 if v_code is null or not (rr.ranking ? v_code) then return jsonb_build_object('status','unknown');end if;
 if exists(select 1 from private.context_guesses where room_id=p_room_id and round_number=p_round and code=v_code) then return jsonb_build_object('status','duplicate');end if;
 v_rank:=(rr.ranking->v_code->>'rank')::integer;
 insert into private.context_guesses(room_id,round_number,player_id,code,rank) values(p_room_id,p_round,auth.uid(),v_code,v_rank);
 select is_solo into solo from private.geography_games where room_id=p_room_id;
 if v_code=rr.target then perform private.finish_country_context(p_room_id,p_round,auth.uid());
 else
  if not solo then v_next:=private.next_quiz_player(p_room_id,auth.uid());update private.context_rounds set turn_player=coalesce(v_next,auth.uid()) where room_id=p_room_id and round_number=p_round;end if;
  update public.party_games set deadline=case when solo then rr.round_ends else least(rr.round_ends,clock_timestamp()+interval '15 seconds') end,revision=revision+1 where room_id=p_room_id;
 end if;
 return jsonb_build_object('status','valid','rank',v_rank);
end; $$;
alter function public.advance_geography_game(uuid,integer,text) rename to advance_geography_game_before_context;
alter function public.advance_geography_game_before_context(uuid,integer,text) set schema private;
create function public.advance_geography_game(p_room_id uuid,p_round integer,p_phase text) returns boolean language plpgsql security definer set search_path='' as $$
declare game public.party_games%rowtype; rr private.context_rounds%rowtype; v_best integer; v_count integer; v_winner uuid; v_turn uuid; v_skips integer; i integer;
begin
 if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable';end if;
 select * into game from public.party_games where room_id=p_room_id for update;
 if not found or game.quiz_type<>'country-context' then return private.advance_geography_game_before_context(p_room_id,p_round,p_phase);end if;
 if game.round_number<>p_round or game.phase<>p_phase or p_phase<>'guessing' or game.deadline>clock_timestamp() then return false;end if;
 select * into strict rr from private.context_rounds where room_id=p_room_id and round_number=p_round;
 if rr.round_ends<=clock_timestamp() then
  select min(rank) into v_best from private.context_guesses where room_id=p_room_id and round_number=p_round;
  if v_best is not null then select count(distinct player_id),min(player_id::text)::uuid into v_count,v_winner from private.context_guesses where room_id=p_room_id and round_number=p_round and rank=v_best;end if;
  perform private.finish_country_context(p_room_id,p_round,case when v_count=1 then v_winner else null end);
 else
  v_skips:=floor(extract(epoch from (clock_timestamp()-game.deadline))/15)::integer+1;v_turn:=rr.turn_player;
  for i in 1..v_skips loop v_turn:=coalesce(private.next_quiz_player(p_room_id,v_turn),v_turn);end loop;
  update private.context_rounds set turn_player=v_turn where room_id=p_room_id and round_number=p_round;
  update public.party_games set deadline=least(rr.round_ends,game.deadline+v_skips*interval '15 seconds'),revision=revision+1 where room_id=p_room_id;
 end if;
 return true;
end; $$;

create function public.reveal_solo_country_context(p_room_id uuid,p_round integer) returns boolean language plpgsql security definer set search_path='' as $$
begin
 if not exists(select 1 from public.party_rooms r join private.geography_games g on g.room_id=r.id where r.id=p_room_id and r.host_id=auth.uid() and g.is_solo) then raise exception 'party_room_unavailable';end if;
 perform 1 from public.party_games where room_id=p_room_id and round_number=p_round and quiz_type='country-context' and phase='guessing' for update;
 if not found then return false;end if;
 perform private.finish_country_context(p_room_id,p_round,null);return true;
end; $$;
revoke all on function private.rebuild_context_rankings(),private.open_geography_round_before_context(uuid,integer),private.open_geography_round(uuid,integer),private.get_geography_game_before_context(uuid),private.finish_country_context(uuid,integer,uuid),private.advance_geography_game_before_context(uuid,integer,text),public.get_geography_game(uuid),public.advance_geography_game(uuid,integer,text),public.submit_country_context(uuid,integer,text),public.reveal_solo_country_context(uuid,integer) from public,anon,authenticated;
grant execute on function public.get_geography_game(uuid),public.advance_geography_game(uuid,integer,text),public.submit_country_context(uuid,integer,text),public.reveal_solo_country_context(uuid,integer) to authenticated;
commit;
