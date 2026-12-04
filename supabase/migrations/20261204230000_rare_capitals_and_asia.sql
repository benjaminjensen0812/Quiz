begin;

do $$
begin
  if not exists (
    select 1 from private.rare_options where question_id = 'alpekonventionen' and country_code = 'LIE'
  ) then
    raise exception 'Kør først hele migrationen 20261204220000_expand_rare_answer.sql.';
  end if;
end;
$$;

alter table private.rare_questions
  add column if not exists answer_kind text not null default 'country' check (answer_kind in ('country', 'capital'));
alter table private.rare_countries
  add column if not exists capital_name_da text,
  add column if not exists capital_aliases text[] not null default '{}';

insert into private.rare_countries (code, name_da, aliases) values
  ('ALB', 'Albanien', array['Albania']::text[]),
  ('ARE', 'De Forenede Arabiske Emirater', array['United Arab Emirates', 'UAE', 'De Forenede Emirater']::text[]),
  ('ARM', 'Armenien', array['Armenia']::text[]),
  ('AZE', 'Aserbajdsjan', array['Azerbaijan']::text[]),
  ('BHR', 'Bahrain', array[]::text[]),
  ('BIH', 'Bosnien-Hercegovina', array['Bosnia & Herzegovina']::text[]),
  ('BLR', 'Belarus', array[]::text[]),
  ('CHN', 'Kina', array['China']::text[]),
  ('GBR', 'Storbritannien', array['United Kingdom', 'UK', 'Great Britain', 'Det Forenede Kongerige']::text[]),
  ('GEO', 'Georgien', array['Georgia']::text[]),
  ('IRQ', 'Irak', array['Iraq']::text[]),
  ('ISR', 'Israel', array[]::text[]),
  ('JOR', 'Jordan', array[]::text[]),
  ('JPN', 'Japan', array[]::text[]),
  ('KAZ', 'Kasakhstan', array['Kazakhstan']::text[]),
  ('KGZ', 'Kirgisistan', array['Kyrgyzstan']::text[]),
  ('KOR', 'Sydkorea', array['South Korea', 'Republic of Korea']::text[]),
  ('KWT', 'Kuwait', array[]::text[]),
  ('LBN', 'Libanon', array['Lebanon']::text[]),
  ('MKD', 'Nordmakedonien', array['North Macedonia']::text[]),
  ('MNE', 'Montenegro', array[]::text[]),
  ('MNG', 'Mongoliet', array['Mongolia']::text[]),
  ('OMN', 'Oman', array[]::text[]),
  ('PRK', 'Nordkorea', array['North Korea', 'DPRK', 'Democratic People''s Republic of Korea']::text[]),
  ('PSE', 'Palæstina', array['Palestinian Territories', 'De palæstinensiske områder', 'Palestine', 'Staten Palæstina', 'State of Palestine']::text[]),
  ('QAT', 'Qatar', array[]::text[]),
  ('SAU', 'Saudi-Arabien', array['Saudi Arabia']::text[]),
  ('SMR', 'San Marino', array[]::text[]),
  ('SYR', 'Syrien', array['Syria']::text[]),
  ('TJK', 'Tadsjikistan', array['Tajikistan']::text[]),
  ('TKM', 'Turkmenistan', array[]::text[]),
  ('TUR', 'Tyrkiet', array['Türkiye', 'Turkey']::text[]),
  ('UZB', 'Usbekistan', array['Uzbekistan']::text[]),
  ('VAT', 'Vatikanstaten', array['Vatican City', 'Holy See', 'Vatikanet']::text[]),
  ('YEM', 'Yemen', array[]::text[])
on conflict (code) do nothing;

update private.rare_countries country
set capital_name_da = seed.name, capital_aliases = seed.aliases
from (values
  ('VAT', 'Vatikanbyen', array['Vatikanstaten', 'Vatikanet', 'Vatican City']::text[]),
  ('SMR', 'San Marino', array['City of San Marino']::text[]),
  ('LIE', 'Vaduz', array[]::text[]),
  ('AND', 'Andorra la Vella', array[]::text[]),
  ('MCO', 'Monaco', array['Monaco-Ville', 'Monaco City']::text[]),
  ('MLT', 'Valletta', array['Valetta']::text[]),
  ('MNE', 'Podgorica', array[]::text[]),
  ('MDA', 'Chișinău', array['Kishinev']::text[]),
  ('MKD', 'Skopje', array[]::text[]),
  ('BIH', 'Sarajevo', array[]::text[]),
  ('ALB', 'Tirana', array['Tiranë', 'Tirane']::text[]),
  ('SVN', 'Ljubljana', array[]::text[]),
  ('BLR', 'Minsk', array[]::text[]),
  ('LTU', 'Vilnius', array[]::text[]),
  ('LVA', 'Riga', array['Rīga']::text[]),
  ('EST', 'Tallinn', array['Tallin']::text[]),
  ('LUX', 'Luxembourg', array['Luxembourg City', 'Stad Lëtzebuerg']::text[]),
  ('SVK', 'Bratislava', array[]::text[]),
  ('HRV', 'Zagreb', array[]::text[]),
  ('SRB', 'Beograd', array['Belgrade']::text[]),
  ('ISL', 'Reykjavík', array[]::text[]),
  ('ROU', 'Bukarest', array['Bucharest', 'București']::text[]),
  ('BGR', 'Sofia', array['Sofiya']::text[]),
  ('CHE', 'Bern', array['Berne']::text[]),
  ('UKR', 'Kyiv', array['Kiev', 'Kijiv']::text[]),
  ('NOR', 'Oslo', array[]::text[]),
  ('FIN', 'Helsinki', array['Helsingfors']::text[]),
  ('CZE', 'Prag', array['Prague', 'Praha']::text[]),
  ('HUN', 'Budapest', array[]::text[]),
  ('POL', 'Warszawa', array['Warsaw']::text[]),
  ('GRC', 'Athen', array['Athens', 'Athina']::text[]),
  ('PRT', 'Lissabon', array['Lisbon', 'Lisboa']::text[]),
  ('IRL', 'Dublin', array[]::text[]),
  ('BEL', 'Bruxelles', array['Brussels', 'Brussel']::text[]),
  ('AUT', 'Wien', array['Vienna']::text[]),
  ('NLD', 'Amsterdam', array[]::text[]),
  ('DNK', 'København', array['Copenhagen', 'Kobenhavn', 'Kopenhagen']::text[]),
  ('SWE', 'Stockholm', array[]::text[]),
  ('RUS', 'Moskva', array['Moscow', 'Moscou']::text[]),
  ('ESP', 'Madrid', array[]::text[]),
  ('ITA', 'Rom', array['Rome', 'Roma']::text[]),
  ('DEU', 'Berlin', array[]::text[]),
  ('FRA', 'Paris', array[]::text[]),
  ('GBR', 'London', array[]::text[])
) seed(code, name, aliases)
where country.code = seed.code;

insert into private.rare_questions (id, category, prompt, answer_kind) values
  ('europaeiske-hovedstaeder', 'geografi', 'Nævn hovedstaden i et land i FN’s region Europa.', 'capital'),
  ('lande-i-asien', 'geografi', 'Nævn et land i Asien ifølge FN’s inddeling.', 'country')
on conflict (id) do nothing;

-- The weight follows the initial estimate of how often each answer will be picked.
insert into private.rare_options (question_id, country_code, start_weight)
select seed.id, answer.code, answer.weight
from (values
  ('europaeiske-hovedstaeder', 'VAT SMR LIE AND MCO MLT MNE MDA MKD BIH ALB SVN BLR LTU LVA EST LUX SVK HRV SRB ISL ROU BGR CHE UKR NOR FIN CZE HUN POL GRC PRT IRL BEL AUT NLD DNK SWE RUS ESP ITA DEU FRA GBR'),
  ('lande-i-asien', 'TLS BTN BRN TJK KGZ TKM BHR PSE ARM AZE LAO GEO OMN YEM SYR LBN MDV LKA MMR KHM MNG PRK UZB KAZ JOR KWT QAT AFG NPL BGD IRQ IRN CYP SGP MYS VNM PHL ISR PAK ARE SAU IDN THA TUR KOR IND CHN JPN')
) seed(id, codes)
cross join lateral unnest(string_to_array(seed.codes, ' ')) with ordinality as answer(code, weight)
on conflict (question_id, country_code) do nothing;

create or replace function private.rare_answer_name(p_kind text, p_country private.rare_countries)
returns text
language sql immutable strict
set search_path = ''
as $$
  select case when p_kind = 'capital' then p_country.capital_name_da else p_country.name_da end;
$$;

revoke all on function private.rare_answer_name(text, private.rare_countries) from public, anon, authenticated;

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
  kind text;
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

  select q.answer_kind into strict kind
  from private.rare_rounds r join private.rare_questions q on q.id = r.question_id
  where r.room_id = p_room_id and r.round_number = p_round;

  select private.rare_answer_name(kind, c) into accepted_name
  from private.rare_answers a join private.rare_countries c on c.code = a.country_code
  where a.room_id = p_room_id and a.round_number = p_round and a.player_id = viewer;
  if found then
    return jsonb_build_object('valid', true, 'answer', accepted_name);
  end if;

  normalized := private.rare_normalize(submitted_text);
  select o.country_code, private.rare_answer_name(kind, c) into accepted, accepted_name
  from private.rare_rounds r
  join private.rare_options o using (question_id)
  join private.rare_countries c on c.code = o.country_code
  where r.room_id = p_room_id and r.round_number = p_round and normalized <> ''
    and exists (
      select 1 from unnest(array_prepend(private.rare_answer_name(kind, c),
        case when kind = 'capital' then c.capital_aliases else c.aliases end)) n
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

create or replace function public.get_geography_game(p_room_id uuid)
returns jsonb
language plpgsql stable security definer
set search_path = ''
as $$
declare
  game public.party_games%rowtype;
  viewer uuid := auth.uid();
  reveal boolean;
  snapshot jsonb;
begin
  if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable'; end if;
  select * into game from public.party_games where room_id = p_room_id;
  if not found then return null; end if;
  if game.quiz_type = 'globe' then
    return public.get_globe_game(p_room_id) || jsonb_build_object('type', game.quiz_type);
  end if;
  if game.quiz_type <> 'rare-answer' then raise exception 'geography_unknown_format'; end if;

  reveal := game.phase <> 'guessing';
  select jsonb_build_object(
    'type', game.quiz_type, 'phase', game.phase, 'round', game.round_number, 'deadline', game.deadline,
    'server_now', clock_timestamp(), 'revision', game.revision, 'winner_id', game.winner_id,
    'prompt', question.prompt, 'answer_kind', question.answer_kind,
    'answer_options', case when reveal then (
      select jsonb_agg(jsonb_build_object('name', private.rare_answer_name(question.answer_kind, country), 'points', score.value::int)
        order by score.value::int desc, private.rare_answer_name(question.answer_kind, country))
      from jsonb_each_text(round.points) as score(code, value)
      join private.rare_countries country using (code)
    ) end,
    'players', (
      select jsonb_agg(jsonb_build_object(
        'id', member.player_id, 'name', member.display_name, 'lives', p.lives,
        'locked', a.country_code is not null, 'lost_life', p.lost_life,
        'answer', case when reveal or p.player_id = viewer then coalesce(private.rare_answer_name(question.answer_kind, country), a.submitted) end,
        'valid', case when (reveal or p.player_id = viewer) and a.submitted is not null then a.country_code is not null end,
        'code', case when reveal then a.country_code end,
        'points', case when reveal and (p.lives > 0 or p.lost_life)
          then coalesce((round.points->>a.country_code)::int, 0) end
      ) order by member.position)
      from private.globe_players p
      join public.party_players member using (room_id, player_id)
      left join private.rare_answers a on a.room_id = p.room_id and a.player_id = p.player_id and a.round_number = game.round_number
      left join private.rare_countries country on country.code = a.country_code
      where p.room_id = p_room_id
    )
  ) into snapshot
  from private.rare_rounds round join private.rare_questions question on question.id = round.question_id
  where round.room_id = p_room_id and round.round_number = game.round_number;

  return snapshot;
end;
$$;

commit;
