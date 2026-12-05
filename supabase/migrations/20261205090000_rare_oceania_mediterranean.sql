begin;

-- FN’s regioner og kyststater, jf. kilderne i README.
insert into private.rare_countries (code, name_da, aliases) values
  ('ALB', 'Albanien', array[]::text[]),
  ('AUS', 'Australien', array[]::text[]),
  ('BIH', 'Bosnien-Hercegovina', array[]::text[]),
  ('CYP', 'Cypern', array[]::text[]),
  ('DZA', 'Algeriet', array[]::text[]),
  ('EGY', 'Egypten', array[]::text[]),
  ('ESP', 'Spanien', array[]::text[]),
  ('FJI', 'Fiji', array[]::text[]),
  ('FRA', 'Frankrig', array[]::text[]),
  ('FSM', 'Mikronesien', array[]::text[]),
  ('GBR', 'Storbritannien', array[]::text[]),
  ('GRC', 'Grækenland', array[]::text[]),
  ('HRV', 'Kroatien', array[]::text[]),
  ('ISR', 'Israel', array[]::text[]),
  ('ITA', 'Italien', array[]::text[]),
  ('KIR', 'Kiribati', array[]::text[]),
  ('LBN', 'Libanon', array[]::text[]),
  ('LBY', 'Libyen', array[]::text[]),
  ('MAR', 'Marokko', array[]::text[]),
  ('MCO', 'Monaco', array[]::text[]),
  ('MHL', 'Marshalløerne', array[]::text[]),
  ('MLT', 'Malta', array[]::text[]),
  ('MNE', 'Montenegro', array[]::text[]),
  ('NRU', 'Nauru', array[]::text[]),
  ('NZL', 'New Zealand', array[]::text[]),
  ('PLW', 'Palau', array[]::text[]),
  ('PNG', 'Papua Ny Guinea', array[]::text[]),
  ('PSE', 'De palæstinensiske områder', array[]::text[]),
  ('SLB', 'Salomonøerne', array[]::text[]),
  ('SVN', 'Slovenien', array[]::text[]),
  ('SYR', 'Syrien', array[]::text[]),
  ('TON', 'Tonga', array[]::text[]),
  ('TUN', 'Tunesien', array[]::text[]),
  ('TUR', 'Tyrkiet', array[]::text[]),
  ('TUV', 'Tuvalu', array[]::text[]),
  ('VUT', 'Vanuatu', array[]::text[]),
  ('WSM', 'Samoa', array[]::text[])
on conflict (code) do nothing;

insert into private.rare_questions (id, category, prompt) values
  ('middel-hav-kyst', 'geografi', 'Nævn et land med kyst til Middelhavet ifølge FN.'),
  ('oceanien-fn', 'geografi', 'Nævn et selvstændigt land i FN’s region Oceanien.')
on conflict (id) do nothing;

insert into private.rare_options (question_id,country_code,start_weight)
select seed.id, answer.code, answer.weight from (values
  ('middel-hav-kyst', 'PSE BIH MCO SVN ALB MNE LBN SYR CYP MLT LBY TUN DZA EGY MAR HRV ISR GRC TUR ITA ESP FRA GBR'),
  ('oceanien-fn', 'TUV NRU MHL KIR PLW FSM TON WSM VUT SLB FJI PNG NZL AUS')
) seed(id,codes) cross join lateral unnest(string_to_array(seed.codes, ' ')) with ordinality as answer(code,weight)
on conflict (question_id,country_code) do nothing;
commit;
