begin;

-- Seven continental edges from 20261207008000_exact_country_reveal_borders.
-- No new shortcuts between existing route countries.
insert into private.route_borders (first_country,second_country) values
  ('AND','ESP'),
  ('AND','FRA'),
  ('AUT','LIE'),
  ('CHE','LIE'),
  ('FRA','MCO'),
  ('ITA','SMR'),
  ('ITA','VAT');

-- SSD and Natural Earth's SDS denote the same country. Project both spellings
-- onto the same answer ID before the existing exact/typo ambiguity check.
-- Keep globe_map_countries and all click/route map IDs unchanged.
create or replace function private.match_quiz_answer(answer text, kind text)
returns text language sql stable set search_path = '' as $$
  with input as (select private.rare_normalize(answer) value),
  names as (
    select c.code, private.rare_normalize(n.name) value
    from private.rare_countries c cross join lateral unnest(
      case when kind = 'capital' then array_prepend(c.capital_name_da, c.capital_aliases)
        else array_prepend(c.name_da, c.aliases) end) n(name)
    union
    select case c.code when 'SDS' then 'SSD' else c.code end, private.rare_normalize(c.name_da)
    from private.globe_map_countries c where kind = 'country'
  ), matches as (
    select names.code, min(case when names.value = input.value then 0 else 1 end) distance
    from names cross join input
    where input.value <> '' and (names.value = input.value or
      (char_length(input.value) >= 5 and private.quiz_edit_distance_one(names.value, input.value)))
    group by names.code
  ), best as (select code from matches where distance = (select min(distance) from matches))
  select min(code) from best having count(*) = 1;
$$;

insert into private.scrambled_countries (code,letters)
select code,private.scrambled_letters(name_da) from private.rare_countries where code='SSD';

commit;
