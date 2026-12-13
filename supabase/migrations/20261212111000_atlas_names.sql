begin;

-- Alternate country names from mledoze/countries, plus the Danish US name.
-- Only extend the existing aliases; preserve display names and saved IDs.
with extra(code,alias) as (values
  ('USA','De Forenede Stater'),
  ('NOR','Noreg'),
  ('NZL','Aotearoa'),
  ('AUT','Österreich'),
  ('DEU','Deutschland'),
  ('ESP','España'),
  ('EST','Eesti'),
  ('FIN','Suomi'),
  ('HRV','Hrvatska'),
  ('HUN','Magyarország'),
  ('IRL','Ireland'),
  ('ITA','Italia'),
  ('LTU','Lietuva'),
  ('LVA','Latvija'),
  ('NLD','Nederland'),
  ('POL','Polska'),
  ('ROU','România'),
  ('SVK','Slovensko'),
  ('SVN','Slovenija'),
  ('CZE','Česko')
)
update private.rare_countries c set aliases = array_append(c.aliases,e.alias)
from extra e where c.code=e.code and not e.alias=any(c.aliases);

-- Complete the relative clauses of the first batch, including existing installs.
update private.rare_questions
set prompt=replace(prompt,'Nævn et land, ','Nævn et land, der ')
where id like 'atlas-%' and prompt ~ '^Nævn et land, (deler|ligger|i 2023) ';

commit;
