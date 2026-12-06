begin;

-- The authoritative spelling is the Danish name in rare_countries. Only the
-- sovereign-country set used by Name all countries participates. Existing
-- aliases still resolve to their country code when an answer is submitted.
create temporary table rare_letter_answers on commit drop as
with letters(letter, slug) as (values ('a','a'),('b','b'),('c','c'),('d','d'),('e','e'),('f','f'),('g','g'),('h','h'),('i','i'),('j','j'),('k','k'),('l','l'),('m','m'),('n','n'),('o','o'),('p','p'),('q','q'),('r','r'),('s','s'),('t','t'),('u','u'),('v','v'),('w','w'),('x','x'),('y','y'),('z','z'),('æ','ae'),('ø','oe'),('å','aa')),
formats(kind, verb) as (values ('indeholder','indeholder'),('begynder','begynder med'),('slutter','slutter på'),('mindstto','indeholder mindst to')),
candidates as (
  select 'bogstav-' || f.kind || '-' || l.slug as question_id,
    'Nævn et land, hvis danske navn ' || f.verb || ' ' || upper(l.letter) || case when f.kind='mindstto' then '''er.' else '.' end as prompt,
    c.code
  from letters l cross join formats f cross join private.rare_countries c
  where c.code in ('AFG','ALB','DZA','AND','AGO','ATG','ARG','ARM','AUS','AUT','AZE','BHS','BHR','BGD','BRB','BLR','BEL','BLZ','BEN','BTN','BOL','BIH','BWA','BRA','BRN','BGR','BFA','BDI','CPV','KHM','CMR','CAN','CAF','TCD','CHL','CHN','COL','COM','COG','CRI','HRV','CUB','CYP','CZE','PRK','COD','DNK','DJI','DMA','DOM','ECU','EGY','SLV','GNQ','ERI','EST','SWZ','ETH','FJI','FIN','FRA','GAB','GMB','GEO','DEU','GHA','GRC','GRD','GTM','GIN','GNB','GUY','HTI','VAT','HND','HUN','ISL','IND','IDN','IRN','IRQ','IRL','ISR','ITA','CIV','JAM','JPN','JOR','KAZ','KEN','KIR','KWT','KGZ','LAO','LVA','LBN','LSO','LBR','LBY','LIE','LTU','LUX','MDG','MWI','MYS','MDV','MLI','MLT','MHL','MRT','MUS','MEX','FSM','MCO','MNG','MNE','MAR','MOZ','MMR','NAM','NRU','NPL','NLD','NZL','NIC','NER','NGA','MKD','NOR','OMN','PAK','PLW','PAN','PNG','PRY','PER','PHL','POL','PRT','QAT','KOR','MDA','ROU','RUS','RWA','KNA','LCA','VCT','WSM','SMR','STP','SAU','SEN','SRB','SYC','SLE','SGP','SVK','SVN','SLB','SOM','ZAF','SSD','ESP','LKA','PSE','SDN','SUR','SWE','CHE','SYR','TJK','THA','TLS','TGO','TON','TTO','TUN','TUR','TKM','TUV','UGA','UKR','ARE','GBR','TZA','USA','URY','UZB','VUT','VEN','VNM','YEM','ZMB','ZWE')
    and case f.kind
      when 'indeholder' then position(l.letter in lower(c.name_da)) > 0
      when 'begynder' then left(lower(c.name_da),1) = l.letter
      when 'mindstto' then length(lower(c.name_da)) - length(replace(lower(c.name_da),l.letter,'')) >= 2
      else right(lower(c.name_da),1) = l.letter
    end
), playable as (
  select question_id from candidates group by question_id having count(*) >= 5
)
select c.* from candidates c join playable p using (question_id);

insert into private.rare_questions (id,category,prompt)
select distinct question_id,'geografi',prompt from rare_letter_answers
on conflict (id) do update set prompt=excluded.prompt;

-- Existing World Bank population-ranked weights provide an initial estimate;
-- the existing Rare Answer scoring gradually incorporates actual choices.
insert into private.rare_options (question_id,country_code,start_weight)
select answer.question_id,answer.code,
  coalesce((select max(case when o.question_id='wb-pop-over-100m' then 100+o.start_weight else o.start_weight end) from private.rare_options o
    where o.country_code=answer.code and o.question_id in ('wb-pop-under-1m','wb-pop-under-5m','wb-pop-over-100m')), 75)
from rare_letter_answers answer
on conflict (question_id,country_code) do nothing;
commit;
