begin;

-- UNEP's Tehran Convention identifies the five Caspian littoral states.
insert into private.rare_questions (id, category, prompt)
values ('kaspiske-hav-kyst', 'geografi', 'Nævn et land med kyst ved Det Kaspiske Hav.')
on conflict (id) do nothing;

insert into private.rare_options (question_id, country_code, start_weight)
select 'kaspiske-hav-kyst', country_code, weight
from unnest(array['TKM', 'AZE', 'KAZ', 'IRN', 'RUS']) with ordinality as seed(country_code, weight)
on conflict (question_id, country_code) do nothing;

commit;
