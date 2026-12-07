begin;
-- Grænsegrafen mangler mikrostater og Frankrigs grænse på Saint-Martin.
-- Oversøiske landegrænser tælles med, som i spillets øvrige geografispørgsmål.
with extra(a,b) as (values ('AUT','LIE'),('CHE','LIE'),('FRA','AND'),('FRA','MCO'),('FRA','NLD'),('ESP','AND'),('ITA','SMR'),('ITA','VAT')),
counts as (
 select q.code,count(distinct edge.neighbour) as neighbours
 from private.country_reveal_questions q
 cross join lateral (
  select case when b.first_country=case q.code when 'SSD' then 'SDS' else q.code end then b.second_country else b.first_country end as neighbour
  from private.route_borders b where case q.code when 'SSD' then 'SDS' else q.code end in (b.first_country,b.second_country)
  union
  select case when extra.a=q.code then extra.b else extra.a end from extra where q.code in (extra.a,extra.b)
 ) edge group by q.code
)
update private.country_reveal_questions q set clues=(
 select array_agg(case when clue like 'Har landegrænse til mindst %' then
  case when counts.neighbours=1 then 'Har landegrænse til 1 andet land' else 'Har landegrænse til '||counts.neighbours||' andre lande' end
 else clue end order by position)
 from unnest(q.clues) with ordinality c(clue,position)
) from counts where counts.code=q.code and exists(select 1 from unnest(q.clues) clue where clue like 'Har landegrænse til mindst %');
commit;
