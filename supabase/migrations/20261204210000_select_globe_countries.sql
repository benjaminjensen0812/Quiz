begin;

create table private.globe_map_countries (
  code text primary key,
  name_da text not null,
  lat double precision not null check (lat between -90 and 90),
  lng double precision not null check (lng between -180 and 180)
);
alter table private.globe_map_countries enable row level security;
revoke all on private.globe_map_countries from public, anon, authenticated;

-- Natural Earth 5.1.1 ADM0_A3 codes, matched to public/world-countries.geojson.
insert into private.globe_map_countries (code, name_da, lat, lng) values
  ('FJI', 'Fiji', -17.8261, 177.9754),
  ('TZA', 'Tanzania', -6.0519, 34.9592),
  ('SAH', 'Vestsahara', 23.9676, -12.6303),
  ('CAN', 'Canada', 60.3243, -101.9107),
  ('USA', 'USA', 39.5385, -97.4826),
  ('KAZ', 'Kasakhstan', 49.0541, 68.6855),
  ('UZB', 'Usbekistan', 41.6936, 64.0054),
  ('PNG', 'Papua Ny Guinea', -5.6953, 143.9102),
  ('IDN', 'Indonesien', -0.9544, 101.8929),
  ('ARG', 'Argentina', -33.5012, -64.1733),
  ('CHL', 'Chile', -38.1518, -72.3189),
  ('COD', 'Congo-Kinshasa', -1.8582, 23.4588),
  ('SOM', 'Somalia', 3.5689, 45.1924),
  ('KEN', 'Kenya', 0.5490, 37.9076),
  ('SDN', 'Sudan', 16.3307, 29.2607),
  ('TCD', 'Tchad', 15.1430, 18.6450),
  ('HTI', 'Haiti', 19.2638, -72.2241),
  ('DOM', 'Den Dominikanske Republik', 19.1041, -70.6540),
  ('RUS', 'Rusland', 58.2494, 44.6865),
  ('BHS', 'Bahamas', 26.4018, -77.1467),
  ('FLK', 'Falklandsøerne', -51.6089, -58.7386),
  ('NOR', 'Norge', 61.3571, 9.6800),
  ('GRL', 'Grønland', 74.3194, -39.3353),
  ('ATF', 'De Franske Besiddelser i Det Sydlige Indiske Ocean og Antarktis', -49.3037, 69.1221),
  ('TLS', 'Timor-Leste', -8.8037, 125.8547),
  ('ZAF', 'Sydafrika', -29.7088, 23.6657),
  ('LSO', 'Lesotho', -29.4802, 28.2466),
  ('MEX', 'Mexico', 23.9200, -102.2894),
  ('URY', 'Uruguay', -32.9611, -55.9669),
  ('BRA', 'Brasilien', -12.0987, -49.5594),
  ('BOL', 'Bolivia', -16.6660, -64.5934),
  ('PER', 'Peru', -12.9767, -72.9002),
  ('COL', 'Colombia', 3.3731, -73.1743),
  ('PAN', 'Panama', 8.7220, -80.3521),
  ('CRI', 'Costa Rica', 10.0651, -84.0779),
  ('NIC', 'Nicaragua', 12.6707, -85.0693),
  ('HND', 'Honduras', 14.7948, -86.8876),
  ('SLV', 'El Salvador', 13.6854, -88.8901),
  ('GTM', 'Guatemala', 14.9821, -90.4971),
  ('BLZ', 'Belize', 17.2021, -88.7130),
  ('VEN', 'Venezuela', 7.1825, -64.5994),
  ('GUY', 'Guyana', 5.1243, -58.9426),
  ('SUR', 'Surinam', 4.1440, -55.9109),
  ('FRA', 'Frankrig', 46.6961, 2.5523),
  ('ECU', 'Ecuador', -1.2591, -78.1884),
  ('PRI', 'Puerto Rico', 18.2347, -66.4811),
  ('JAM', 'Jamaica', 18.1371, -77.3188),
  ('CUB', 'Cuba', 21.3340, -77.9759),
  ('ZWE', 'Zimbabwe', -18.9116, 29.9254),
  ('BWA', 'Botswana', -22.1026, 24.1792),
  ('NAM', 'Namibia', -20.5753, 17.1082),
  ('SEN', 'Senegal', 15.1381, -14.7786),
  ('MLI', 'Mali', 18.6927, -2.0385),
  ('MRT', 'Mauretanien', 19.5871, -9.7403),
  ('BEN', 'Benin', 10.3248, 2.3520),
  ('NER', 'Niger', 17.4462, 9.5044),
  ('NGA', 'Nigeria', 9.4398, 7.5032),
  ('CMR', 'Cameroun', 4.5850, 12.4735),
  ('TGO', 'Togo', 8.8072, 1.0581),
  ('GHA', 'Ghana', 7.7176, -1.0369),
  ('CIV', 'Elfenbenskysten', 7.4914, -5.5686),
  ('GIN', 'Guinea', 10.6185, -10.0164),
  ('GNB', 'Guinea-Bissau', 12.1637, -14.5241),
  ('LBR', 'Liberia', 6.4472, -9.4604),
  ('SLE', 'Sierra Leone', 8.6174, -11.7637),
  ('BFA', 'Burkina Faso', 12.6730, -1.3639),
  ('CAF', 'Den Centralafrikanske Republik', 6.9897, 20.9069),
  ('COG', 'Congo-Brazzaville', 0.1423, 15.9005),
  ('GAB', 'Gabon', -0.4377, 11.8359),
  ('GNQ', 'Ækvatorialguinea', 1.6460, 10.3660),
  ('ZMB', 'Zambia', -14.6608, 26.3953),
  ('MWI', 'Malawi', -13.3867, 33.6081),
  ('MOZ', 'Mozambique', -13.9432, 37.8379),
  ('SWZ', 'Eswatini', -26.5337, 31.4673),
  ('AGO', 'Angola', -12.1828, 17.9842),
  ('BDI', 'Burundi', -3.3328, 29.9171),
  ('ISR', 'Israel', 30.9111, 34.8479),
  ('LBN', 'Libanon', 34.1334, 35.9929),
  ('MDG', 'Madagaskar', -18.6283, 46.7042),
  ('PSX', 'De palæstinensiske områder', 32.0474, 35.2913),
  ('GMB', 'Gambia', 13.6417, -14.9983),
  ('TUN', 'Tunesien', 33.6873, 9.0079),
  ('DZA', 'Algeriet', 27.3974, 2.8082),
  ('JOR', 'Jordan', 30.8050, 36.3760),
  ('ARE', 'De Forenede Arabiske Emirater', 23.4663, 54.5473),
  ('QAT', 'Qatar', 25.2374, 51.1435),
  ('KWT', 'Kuwait', 29.4136, 47.3140),
  ('IRQ', 'Irak', 33.0940, 43.2618),
  ('OMN', 'Oman', 22.1204, 57.3366),
  ('VUT', 'Vanuatu', -15.3715, 166.9088),
  ('KHM', 'Cambodja', 12.6476, 104.5049),
  ('THA', 'Thailand', 15.4597, 101.0732),
  ('LAO', 'Laos', 19.4318, 102.5339),
  ('MMR', 'Myanmar (Burma)', 21.5739, 95.8045),
  ('VNM', 'Vietnam', 21.7154, 105.3873),
  ('PRK', 'Nordkorea', 39.8853, 126.4445),
  ('KOR', 'Sydkorea', 36.3849, 128.1295),
  ('MNG', 'Mongoliet', 45.9975, 104.1504),
  ('IND', 'Indien', 22.6869, 79.3581),
  ('BGD', 'Bangladesh', 24.2150, 89.6850),
  ('BTN', 'Bhutan', 27.5367, 90.0403),
  ('NPL', 'Nepal', 28.2979, 83.6399),
  ('PAK', 'Pakistan', 29.3284, 68.5456),
  ('AFG', 'Afghanistan', 34.1643, 66.4966),
  ('TJK', 'Tadsjikistan', 38.1998, 72.5873),
  ('KGZ', 'Kirgisistan', 41.6685, 74.5326),
  ('TKM', 'Turkmenistan', 39.8552, 58.6766),
  ('IRN', 'Iran', 32.1662, 54.9315),
  ('SYR', 'Syrien', 35.0066, 38.2778),
  ('ARM', 'Armenien', 40.4591, 44.8006),
  ('SWE', 'Sverige', 65.8592, 19.0171),
  ('BLR', 'Belarus', 53.8219, 28.4177),
  ('UKR', 'Ukraine', 49.7247, 32.1409),
  ('POL', 'Polen', 51.9903, 19.4905),
  ('AUT', 'Østrig', 47.5189, 14.1305),
  ('HUN', 'Ungarn', 47.0868, 19.4479),
  ('MDA', 'Moldova', 47.4350, 28.4879),
  ('ROU', 'Rumænien', 45.7332, 24.9726),
  ('LTU', 'Litauen', 55.1037, 24.0899),
  ('LVA', 'Letland', 57.0669, 25.4587),
  ('EST', 'Estland', 58.7249, 25.8671),
  ('DEU', 'Tyskland', 50.9617, 9.6783),
  ('BGR', 'Bulgarien', 42.5088, 25.1571),
  ('GRC', 'Grækenland', 39.4928, 21.7257),
  ('TUR', 'Tyrkiet', 39.3454, 34.5083),
  ('ALB', 'Albanien', 40.6549, 20.1138),
  ('HRV', 'Kroatien', 45.8058, 16.3724),
  ('CHE', 'Schweiz', 46.7191, 7.4640),
  ('LUX', 'Luxembourg', 49.7337, 6.0776),
  ('BEL', 'Belgien', 50.7854, 4.8004),
  ('NLD', 'Nederlandene', 52.4222, 5.6114),
  ('PRT', 'Portugal', 39.6067, -8.2718),
  ('ESP', 'Spanien', 40.0910, -3.4647),
  ('IRL', 'Irland', 53.0787, -7.7986),
  ('NCL', 'Ny Kaledonien', -21.0647, 165.0840),
  ('SLB', 'Salomonøerne', -8.0295, 159.1705),
  ('NZL', 'New Zealand', -41.5516, 172.9508),
  ('AUS', 'Australien', -24.1295, 134.0497),
  ('LKA', 'Sri Lanka', 7.5811, 80.7048),
  ('CHN', 'Kina', 32.4982, 106.3373),
  ('TWN', 'Taiwan', 23.6524, 120.8682),
  ('ITA', 'Italien', 44.7325, 11.0769),
  ('DNK', 'Danmark', 55.9670, 9.0182),
  ('GBR', 'Storbritannien', 54.4027, -2.1163),
  ('ISL', 'Island', 64.7793, -18.6737),
  ('AZE', 'Aserbajdsjan', 40.4024, 47.2110),
  ('GEO', 'Georgien', 41.8701, 43.7357),
  ('PHL', 'Filippinerne', 11.1980, 122.4650),
  ('MYS', 'Malaysia', 2.5287, 113.8371),
  ('BRN', 'Brunei', 4.4483, 114.5519),
  ('SVN', 'Slovenien', 46.0608, 14.9153),
  ('FIN', 'Finland', 63.2524, 27.2764),
  ('SVK', 'Slovakiet', 48.7340, 19.0499),
  ('CZE', 'Tjekkiet', 49.8824, 15.3776),
  ('ERI', 'Eritrea', 15.7874, 38.2856),
  ('JPN', 'Japan', 36.1425, 138.4422),
  ('PRY', 'Paraguay', -21.6745, -60.1464),
  ('YEM', 'Yemen', 15.3282, 45.8744),
  ('SAU', 'Saudi-Arabien', 23.8069, 44.6996),
  ('ATA', 'Antarktis', -79.8432, 35.8855),
  ('CYN', 'Nordcypern', 35.2161, 33.6924),
  ('CYP', 'Cypern', 34.9133, 33.0842),
  ('MAR', 'Marokko', 31.6507, -7.1873),
  ('EGY', 'Egypten', 26.1862, 29.4458),
  ('LBY', 'Libyen', 26.6389, 18.0110),
  ('ETH', 'Etiopien', 8.0328, 39.0886),
  ('DJI', 'Djibouti', 11.9763, 42.4988),
  ('SOL', 'Somaliland', 9.4439, 46.7316),
  ('UGA', 'Uganda', 1.9726, 32.9486),
  ('RWA', 'Rwanda', -1.8972, 30.1039),
  ('BIH', 'Bosnien-Hercegovina', 44.0911, 18.0684),
  ('MKD', 'Nordmakedonien', 41.5582, 21.5558),
  ('SRB', 'Serbien', 44.1899, 20.7880),
  ('MNE', 'Montenegro', 42.8031, 19.1437),
  ('KOS', 'Kosovo', 42.5936, 20.8607),
  ('TTO', 'Trinidad og Tobago', 10.4283, -61.3305),
  ('SDS', 'Sydsudan', 7.2305, 30.3902);

alter table private.geography_games add column country_selection_from_round integer;
update private.geography_games mixed
set country_selection_from_round = game.round_number + 1
from public.party_games game where game.room_id = mixed.room_id;
alter table private.geography_games
  alter column country_selection_from_round set default 1,
  alter column country_selection_from_round set not null;

alter table private.globe_players
  add column selected_country text references private.globe_map_countries (code),
  add column selected_round integer check (selected_round > 0),
  add check ((selected_country is null) = (selected_round is null));

create function private.globe_uses_countries(p_room_id uuid, p_round integer)
returns boolean
language sql stable
set search_path = ''
as $$
  select exists (
    select 1 from private.geography_games where room_id = p_room_id and p_round >= country_selection_from_round
  );
$$;

-- Reuse the existing saved-guess, locking and result functions. The public coordinate RPCs
-- remain available to pin rounds that were already running when the mode changed.
alter function public.submit_globe_guess(uuid, integer, double precision, double precision) set schema private;
alter function public.lock_globe_guess(uuid, integer, double precision, double precision) set schema private;
alter function public.get_globe_game(uuid) set schema private;

create function public.submit_globe_guess(p_room_id uuid, p_round integer, p_lat double precision, p_lng double precision)
returns bigint
language plpgsql security definer
set search_path = ''
as $$
begin
  if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable'; end if;
  if private.globe_uses_countries(p_room_id, p_round) then raise exception 'globe_country_required'; end if;
  return private.submit_globe_guess(p_room_id, p_round, p_lat, p_lng);
end;
$$;

create function public.lock_globe_guess(p_room_id uuid, p_round integer, p_lat double precision, p_lng double precision)
returns void
language plpgsql security definer
set search_path = ''
as $$
begin
  if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable'; end if;
  if private.globe_uses_countries(p_room_id, p_round) then raise exception 'globe_country_required'; end if;
  perform private.lock_globe_guess(p_room_id, p_round, p_lat, p_lng);
end;
$$;

create function private.require_country_round(p_room_id uuid, p_round integer)
returns void
language plpgsql
set search_path = ''
as $$
begin
  if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable'; end if;

  perform 1 from public.party_games
  where room_id = p_room_id and round_number = p_round and quiz_type = 'globe' for update;
  if not found or not private.globe_uses_countries(p_room_id, p_round) then
    raise exception 'globe_round_closed';
  end if;
end;
$$;

create function public.submit_globe_country(p_room_id uuid, p_round integer, p_country_code text)
returns bigint
language plpgsql security definer
set search_path = ''
as $$
declare
  answer_lat double precision;
  answer_lng double precision;
  saved_revision bigint;
begin
  perform private.require_country_round(p_room_id, p_round);

  -- Use the target's exact reference for a correct selection, so every correct choice scores zero distance.
  select coalesce(target.lat, country.lat), coalesce(target.lng, country.lng)
  into answer_lat, answer_lng
  from private.globe_map_countries country
  left join private.globe_games globe on globe.room_id = p_room_id and globe.country_code = country.code
  left join private.globe_targets target on target.country_code = globe.country_code
  where country.code = p_country_code;
  if not found then raise exception 'globe_country_required'; end if;

  saved_revision := private.submit_globe_guess(p_room_id, p_round, answer_lat, answer_lng);
  update private.globe_players
  set selected_country = p_country_code, selected_round = p_round
  where room_id = p_room_id and player_id = auth.uid();
  return saved_revision;
end;
$$;

create function public.lock_globe_country(p_room_id uuid, p_round integer, p_country_code text)
returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  guess private.globe_players%rowtype;
begin
  perform private.require_country_round(p_room_id, p_round);

  select * into guess from private.globe_players where room_id = p_room_id and player_id = auth.uid();
  if not found then raise exception 'globe_eliminated'; end if;
  if guess.selected_round is distinct from p_round then raise exception 'globe_country_required'; end if;
  if guess.selected_country is distinct from p_country_code then raise exception 'globe_country_changed'; end if;

  perform private.lock_globe_guess(p_room_id, p_round, guess.lat, guess.lng);
end;
$$;

create function public.get_globe_game(p_room_id uuid)
returns jsonb
language plpgsql stable security definer
set search_path = ''
as $$
declare
  snapshot jsonb := private.get_globe_game(p_room_id);
  round_number integer := (snapshot->>'round')::integer;
  reveal boolean := snapshot->>'phase' <> 'guessing';
  players jsonb;
begin
  if snapshot is null or not private.globe_uses_countries(p_room_id, round_number) then return snapshot; end if;

  select jsonb_agg(
    player || jsonb_build_object(
      'guess', null,
      'selection', case when country.code is not null and (reveal or p.player_id = auth.uid()) then
        jsonb_build_object('code', country.code, 'name', country.name_da, 'correct',
          case when reveal then country.code = snapshot#>>'{country,code}' end)
      end
    ) order by item.position
  ) into players
  from jsonb_array_elements(snapshot->'players') with ordinality as item(player, position)
  join private.globe_players p on p.room_id = p_room_id and p.player_id = (player->>'id')::uuid
  left join private.globe_map_countries country on country.code = p.selected_country and p.selected_round = round_number;

  return snapshot || jsonb_build_object('country_selection', true, 'players', players);
end;
$$;

create or replace function public.submit_rare_answer(p_room_id uuid, p_round integer, p_answer text)
returns jsonb
language plpgsql security definer
set search_path = ''
as $$
declare
  game public.party_games%rowtype;
  viewer uuid := auth.uid();
  submitted_text text := btrim(p_answer);
  normalized text;
  accepted text;
  accepted_name text;
begin
  if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable'; end if;
  if submitted_text is null or char_length(submitted_text) not between 1 and 64 then
    raise exception 'rare_answer_length';
  end if;

  select * into game from public.party_games where room_id = p_room_id for update;
  if not found or game.quiz_type <> 'rare-answer' or game.round_number is distinct from p_round
    or game.phase <> 'guessing' or game.deadline <= clock_timestamp() then raise exception 'rare_round_closed'; end if;

  if not exists (
    select 1 from private.globe_players where room_id = p_room_id and player_id = viewer and lives > 0
  ) then raise exception 'globe_eliminated'; end if;

  select c.name_da into accepted_name
  from private.rare_answers a join private.rare_countries c on c.code = a.country_code
  where a.room_id = p_room_id and a.round_number = p_round and a.player_id = viewer;
  if found then
    return jsonb_build_object('valid', true, 'answer', accepted_name);
  end if;

  normalized := private.rare_normalize(submitted_text);
  select o.country_code, c.name_da into accepted, accepted_name
  from private.rare_rounds r
  join private.rare_options o using (question_id)
  join private.rare_countries c on c.code = o.country_code
  where r.room_id = p_room_id and r.round_number = p_round and normalized <> ''
    and exists (
      select 1 from unnest(array_prepend(c.name_da, c.aliases)) n
      where private.rare_normalize(n) = normalized
    );

  insert into private.rare_answers (room_id, round_number, player_id, submitted, country_code)
  values (p_room_id, p_round, viewer, submitted_text, accepted)
  on conflict (room_id, round_number, player_id) do update
  set submitted = excluded.submitted, country_code = excluded.country_code;

  if accepted is not null and not exists (
    select 1 from private.globe_players p
    left join private.rare_answers a on a.room_id = p.room_id and a.player_id = p.player_id and a.round_number = p_round
    where p.room_id = p_room_id and p.lives > 0 and a.country_code is null
  ) then
    update public.party_games set deadline = clock_timestamp() where room_id = p_room_id;
    perform public.advance_geography_game(p_room_id, p_round, 'guessing');
  else
    update public.party_games set revision = revision + 1 where room_id = p_room_id;
  end if;
  return jsonb_build_object('valid', accepted is not null, 'answer', coalesce(accepted_name, submitted_text));
end;
$$;

revoke all on function private.globe_uses_countries(uuid, integer), private.require_country_round(uuid, integer),
  private.submit_globe_guess(uuid, integer, double precision, double precision),
  private.lock_globe_guess(uuid, integer, double precision, double precision), private.get_globe_game(uuid)
  from public, anon, authenticated;

revoke all on function public.submit_globe_country(uuid, integer, text), public.lock_globe_country(uuid, integer, text),
  public.submit_globe_guess(uuid, integer, double precision, double precision),
  public.lock_globe_guess(uuid, integer, double precision, double precision), public.get_globe_game(uuid)
  from public, anon, authenticated;
grant execute on function public.submit_globe_country(uuid, integer, text), public.lock_globe_country(uuid, integer, text),
  public.submit_globe_guess(uuid, integer, double precision, double precision),
  public.lock_globe_guess(uuid, integer, double precision, double precision), public.get_globe_game(uuid)
  to authenticated;

commit;
