begin;

-- Ember Yearly Electricity Data. 2023 generation, TWh. No imports,
-- regional aggregates or dependent territories. No ties through rank 11.
with lists(id,question,series,codes,labels) as (values
  ('atlas-energy-solar','Hvilke 10 lande producerede mest elektricitet fra solenergi i 2023 målt i TWh?','Solar',array['CHN','USA','IND','JPN','DEU','BRA','ESP','AUS','KOR','VNM'],array['584,15 TWh','238,94 TWh','125,514 TWh','96,358 TWh','63,87 TWh','50,633 TWh','48,59 TWh','45,922 TWh','33,236 TWh','31,097 TWh']),
  ('atlas-energy-wind','Hvilke 10 lande producerede mest elektricitet fra vindkraft i 2023 målt i TWh?','Wind',array['CHN','USA','DEU','BRA','GBR','IND','ESP','FRA','CAN','SWE'],array['885,87 TWh','421,14 TWh','140,54 TWh','95,801 TWh','82,76 TWh','82,106 TWh','64,28 TWh','50,48 TWh','40,835 TWh','34,25 TWh']),
  ('atlas-energy-nuclear','Hvilke 10 lande producerede mest elektricitet fra atomkraft i 2023 målt i TWh?','Nuclear',array['USA','CHN','FRA','RUS','KOR','CAN','JPN','ESP','SWE','IND'],array['774,87 TWh','434,72 TWh','338,2 TWh','217,382 TWh','180,494 TWh','88,428 TWh','77,461 TWh','56,87 TWh','48,47 TWh','48,204 TWh']),
  ('atlas-energy-bioenergy','Hvilke 10 lande producerede mest elektricitet fra bioenergi i 2023 målt i TWh?','Bioenergy',array['CHN','BRA','DEU','USA','JPN','GBR','THA','IDN','IND','KOR'],array['118,725 TWh','57,756 TWh','51,26 TWh','47,2 TWh','42,008 TWh','34,1 TWh','28,803 TWh','22,484 TWh','22,29 TWh','18,716 TWh']),
  ('atlas-energy-coal','Hvilke 10 lande producerede mest elektricitet fra kul i 2023 målt i TWh?','Coal',array['CHN','IND','USA','JPN','IDN','RUS','KOR','ZAF','VNM','AUS'],array['5761,32 TWh','1447,387 TWh','675,11 TWh','326,926 TWh','324,383 TWh','215,108 TWh','203,075 TWh','192,29 TWh','129,764 TWh','125,974 TWh']),
  ('atlas-energy-gas','Hvilke 10 lande producerede mest elektricitet fra gas i 2023 målt i TWh?','Gas',array['USA','RUS','JPN','CHN','IRN','SAU','MEX','EGY','KOR','THA'],array['1806,06 TWh','521,855 TWh','346,978 TWh','297,8 TWh','293,662 TWh','269,491 TWh','256,372 TWh','179,383 TWh','171,587 TWh','129,402 TWh']),
  ('atlas-energy-renewables','Hvilke 10 lande producerede mest elektricitet fra vedvarende energi i 2023 målt i TWh?','Renewables',array['CHN','USA','BRA','CAN','IND','DEU','JPN','RUS','NOR','ESP'],array['2820,895 TWh','964,74 TWh','630,186 TWh','418,133 TWh','379,257 TWh','277,1 TWh','222,854 TWh','209,194 TWh','151,316 TWh','143,78 TWh']),
  ('atlas-energy-total-generation','Hvilke 10 lande producerede mest elektricitet i 2023 målt i TWh?','Total generation',array['CHN','USA','IND','RUS','JPN','BRA','CAN','KOR','FRA','DEU'],array['9402,742 TWh','4253,91 TWh','1935,641 TWh','1178,346 TWh','1006,722 TWh','708,119 TWh','643,455 TWh','620,954 TWh','518,75 TWh','506,72 TWh'])
), added as (
  insert into private.top10_questions (id,question,source,source_url,data_period,answers,answer_kind)
  select id,question,'Ember, Yearly Electricity Data · '||series||' (TWh), lande med data',
    'https://ember-energy.org/data/yearly-electricity-data/','2023',codes,'country' from lists
  returning id
)
insert into private.top10_answer_entries (question_id,code,name,aliases,value,display_rank)
select l.id,c.code,c.name_da,c.aliases,l.labels[n],n
from added join lists l using (id)
cross join lateral generate_subscripts(l.codes,1) n
join private.rare_countries c on c.code=l.codes[n];

insert into private.geography_grid_categories (id,label,countries,description) values
  ('atlas-energy-solar','Top 10 i el fra solenergi (2023)',array['AUS','BRA','CHN','DEU','ESP','IND','JPN','KOR','USA','VNM'],'Ember, Yearly Electricity Data, 2023. Solar (TWh), lande med data.'),
  ('atlas-energy-wind','Top 10 i el fra vindkraft (2023)',array['BRA','CAN','CHN','DEU','ESP','FRA','GBR','IND','SWE','USA'],'Ember, Yearly Electricity Data, 2023. Wind (TWh), lande med data.'),
  ('atlas-energy-nuclear','Top 10 i el fra atomkraft (2023)',array['CAN','CHN','ESP','FRA','IND','JPN','KOR','RUS','SWE','USA'],'Ember, Yearly Electricity Data, 2023. Nuclear (TWh), lande med data.'),
  ('atlas-energy-bioenergy','Top 10 i el fra bioenergi (2023)',array['BRA','CHN','DEU','GBR','IDN','IND','JPN','KOR','THA','USA'],'Ember, Yearly Electricity Data, 2023. Bioenergy (TWh), lande med data.'),
  ('atlas-energy-coal','Top 10 i el fra kul (2023)',array['AUS','CHN','IDN','IND','JPN','KOR','RUS','USA','VNM','ZAF'],'Ember, Yearly Electricity Data, 2023. Coal (TWh), lande med data.'),
  ('atlas-energy-gas','Top 10 i el fra gas (2023)',array['CHN','EGY','IRN','JPN','KOR','MEX','RUS','SAU','THA','USA'],'Ember, Yearly Electricity Data, 2023. Gas (TWh), lande med data.'),
  ('atlas-energy-renewables','Top 10 i el fra vedvarende energi (2023)',array['BRA','CAN','CHN','DEU','ESP','IND','JPN','NOR','RUS','USA'],'Ember, Yearly Electricity Data, 2023. Renewables (TWh), lande med data.'),
  ('atlas-energy-total-generation','Top 10 i elproduktion (2023)',array['BRA','CAN','CHN','DEU','FRA','IND','JPN','KOR','RUS','USA'],'Ember, Yearly Electricity Data, 2023. Total generation (TWh), lande med data.');

-- Freeze the corresponding catalog sets in Rare Answer, retaining each
-- source in geography_grid_categories.description under the original ID.
with topics(category_id,prompt) as (values
  ('coast-none','Nævn et land uden kyst til verdenshavene, heller ikke via et randhav.'),
  ('latitude-north-tropic','Nævn et land, som den nordlige vendekreds krydser.'),
  ('latitude-south-tropic','Nævn et land, som den sydlige vendekreds krydser.'),
  ('elevation-high','Nævn et land med et højeste punkt over 4.000 meter.'),
  ('elevation-low','Nævn et land med et højeste punkt under 1.000 meter.'),
  ('nature-sahara','Nævn et land, hvor en del af Sahara ligger.'),
  ('language-pt','Nævn et land, hvor portugisisk er officielt sprog på landsplan.'),
  ('currency-peso','Nævn et land, der bruger en valuta med peso i navnet.'),
  ('country-phone-plus-two','Nævn et land, hvis internationale telefonkode starter med +2.'),
  ('sport-summer-olympics','Nævn et land, der har lagt jord til sommer-OL til og med Paris 2024 (nutidige grænser).'),
  ('sport-winter-olympics','Nævn et land, der har lagt jord til vinter-OL til og med 2026 (nutidige grænser).'),
  ('culture-unesco-10','Nævn et land med mindst 10 aktive UNESCO-verdensarvssteder indskrevet senest i 2025.'),
  ('culture-unesco-shared','Nævn et land, der deler et UNESCO-verdensarvssted med et andet land (til og med 2025).'),
  ('language-de','Nævn et land, hvor tysk er officielt sprog på landsplan.')
), added as (
  insert into private.rare_questions (id,category,prompt)
  select 'atlas-topic-'||category_id,'geografi',prompt from topics
  returning id
), weights as (
  select country_code, max(case when question_id='wb-pop-over-100m' then 100+start_weight else start_weight end) as weight
  from private.rare_options where question_id in ('wb-pop-under-1m','wb-pop-under-5m','wb-pop-over-100m')
  group by country_code
)
insert into private.rare_options (question_id,country_code,start_weight)
select a.id,x.code,coalesce(w.weight,75)
from added a join private.geography_grid_categories g on a.id='atlas-topic-'||g.id
cross join lateral unnest(g.countries) x(code)
left join weights w on w.country_code=x.code;

commit;
