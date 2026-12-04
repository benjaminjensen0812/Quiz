begin;

-- FN's M49 definerer Asien. Det Kaspiske Hav giver ikke adgang til verdenshavene.
-- Kilder og afgrænsninger er dokumenteret i README.md.
insert into private.rare_questions (id, category, prompt) values
  ('graense-tyskland-polen', 'geografi', 'Nævn et land, der har landegrænse til både Tyskland og Polen.'),
  ('graense-tyskland-frankrig', 'geografi', 'Nævn et land, der har landegrænse til både Tyskland og det europæiske Frankrig.'),
  ('sortehavet-kyst', 'geografi', 'Nævn et land med kyst til Sortehavet.'),
  ('asien-indlandslande', 'geografi', 'Nævn et land uden adgang til verdenshavene i FN’s region Asien.'),
  ('sydamerika-indlandslande', 'geografi', 'Nævn et land uden kyst i Sydamerika.'),
  ('skandinavien-lande', 'geografi', 'Nævn et land i Skandinavien.'),
  ('landenavn-stan', 'geografi', 'Nævn et land, hvis danske navn slutter på -stan.')
on conflict (id) do nothing;

insert into private.rare_options (question_id, country_code, start_weight)
select seed.id, answer.code, answer.weight
from (values
  ('graense-tyskland-polen', 'CZE'),
  ('graense-tyskland-frankrig', 'LUX BEL CHE'),
  ('sortehavet-kyst', 'GEO BGR ROU UKR RUS TUR'),
  ('asien-indlandslande', 'TJK KGZ TKM AZE ARM BTN LAO UZB KAZ MNG AFG NPL'),
  ('sydamerika-indlandslande', 'PRY BOL'),
  ('skandinavien-lande', 'NOR SWE DNK'),
  ('landenavn-stan', 'TJK KGZ TKM UZB KAZ AFG PAK')
) seed(id, codes)
cross join lateral unnest(string_to_array(seed.codes, ' ')) with ordinality as answer(code, weight)
on conflict (question_id, country_code) do nothing;

commit;
