begin;

insert into private.rare_countries (code, name_da, aliases) values
  ('ATG', 'Antigua og Barbuda', array['Antigua & Barbuda', 'Antigua and Barbuda']::text[]),
  ('BDI', 'Burundi', array[]::text[]),
  ('BGR', 'Bulgarien', array['Bulgaria']::text[]),
  ('BHS', 'Bahamas', array[]::text[]),
  ('BRB', 'Barbados', array[]::text[]),
  ('BWA', 'Botswana', array[]::text[]),
  ('CAF', 'Den Centralafrikanske Republik', array['Central African Republic']::text[]),
  ('CAN', 'Canada', array[]::text[]),
  ('CUB', 'Cuba', array[]::text[]),
  ('CYP', 'Cypern', array['Cyprus']::text[]),
  ('DMA', 'Dominica', array[]::text[]),
  ('DOM', 'Den Dominikanske Republik', array['Dominican Republic', 'Dominikanske Republik']::text[]),
  ('EST', 'Estland', array['Estonia']::text[]),
  ('ETH', 'Etiopien', array['Ethiopia']::text[]),
  ('FIN', 'Finland', array[]::text[]),
  ('GRC', 'Grækenland', array['Greece']::text[]),
  ('GRD', 'Grenada', array[]::text[]),
  ('HRV', 'Kroatien', array['Croatia']::text[]),
  ('HTI', 'Haiti', array[]::text[]),
  ('HUN', 'Ungarn', array['Hungary']::text[]),
  ('IRL', 'Irland', array['Ireland']::text[]),
  ('ISL', 'Island', array['Iceland']::text[]),
  ('JAM', 'Jamaica', array[]::text[]),
  ('KNA', 'Saint Kitts og Nevis', array['St. Kitts & Nevis', 'St Kitts og Nevis', 'Saint Kitts and Nevis', 'St Kitts and Nevis']::text[]),
  ('LCA', 'Saint Lucia', array['St. Lucia', 'St Lucia', 'Sankt Lucia']::text[]),
  ('LIE', 'Liechtenstein', array[]::text[]),
  ('LSO', 'Lesotho', array[]::text[]),
  ('LTU', 'Litauen', array['Lithuania']::text[]),
  ('LVA', 'Letland', array['Latvia']::text[]),
  ('MDA', 'Moldova', array['Republikken Moldova', 'Moldavien']::text[]),
  ('MLT', 'Malta', array[]::text[]),
  ('MWI', 'Malawi', array[]::text[]),
  ('NOR', 'Norge', array['Norway']::text[]),
  ('PRT', 'Portugal', array[]::text[]),
  ('ROU', 'Rumænien', array['Romania']::text[]),
  ('RUS', 'Rusland', array['Russia', 'Den Russiske Føderation', 'Russian Federation']::text[]),
  ('RWA', 'Rwanda', array[]::text[]),
  ('SRB', 'Serbien', array['Serbia']::text[]),
  ('SSD', 'Sydsudan', array['South Sudan']::text[]),
  ('SVK', 'Slovakiet', array['Slovakia']::text[]),
  ('SVN', 'Slovenien', array['Slovenia']::text[]),
  ('SWE', 'Sverige', array['Sweden']::text[]),
  ('SWZ', 'Eswatini', array['Swaziland']::text[]),
  ('TCD', 'Tchad', array['Chad']::text[]),
  ('TTO', 'Trinidad og Tobago', array['Trinidad & Tobago', 'Trinidad and Tobago']::text[]),
  ('UGA', 'Uganda', array[]::text[]),
  ('UKR', 'Ukraine', array[]::text[]),
  ('USA', 'USA', array['United States', 'Amerikas Forenede Stater', 'United States of America', 'US']::text[]),
  ('VCT', 'Saint Vincent og Grenadinerne', array['St. Vincent & Grenadines', 'St Vincent og Grenadinerne', 'St Vincent and the Grenadines']::text[]),
  ('ZMB', 'Zambia', array[]::text[]),
  ('ZWE', 'Zimbabwe', array[]::text[])
on conflict (code) do nothing;

update private.rare_countries
set aliases = array(select distinct alias from unnest(aliases || array['Kongeriget Danmark', 'Kingdom of Denmark']) alias)
where code = 'DNK';

insert into private.rare_questions (id, category, prompt) values
  ('donau-lande', 'geografi', 'Nævn et land, som Donau løber gennem eller danner grænse for.'),
  ('ostersoen-kyst', 'geografi', 'Nævn et land med kyst til Østersøen.'),
  ('alpekonventionen', 'geografi', 'Nævn et land i Alpekonventionen.'),
  ('afrikanske-indlandslande', 'geografi', 'Nævn et afrikansk land uden kyst til et hav.'),
  ('caribiske-ostater', 'geografi', 'Nævn en selvstændig østat i FN’s region Caribien.'),
  ('eurolande-2026', 'geografi', 'Nævn et EU-land, der brugte euro den 1. januar 2026.'),
  ('arktisk-raad', 'geografi', 'Nævn et medlemsland i Arktisk Råd.'),
  ('amazonas-samarbejde', 'geografi', 'Nævn et medlemsland i Amazonas-samarbejdet ACTO.')
on conflict (id) do nothing;

-- Each ordered list runs from least frequent to most frequent in the initial estimate.
insert into private.rare_options (question_id, country_code, start_weight)
select seed.id, answer.code, answer.weight
from (values
  ('donau-lande', 'MDA SVK HRV SRB BGR UKR ROU HUN AUT DEU'),
  ('ostersoen-kyst', 'LTU LVA EST POL RUS DEU FIN SWE DNK'),
  ('alpekonventionen', 'MCO LIE SVN DEU FRA ITA AUT CHE'),
  ('afrikanske-indlandslande', 'SWZ LSO BDI CAF MWI SSD TCD BFA RWA NER BWA ZMB MLI UGA ZWE ETH'),
  ('caribiske-ostater', 'KNA VCT DMA ATG LCA GRD TTO BRB HTI BHS DOM JAM CUB'),
  ('eurolande-2026', 'SVK SVN LVA LTU EST MLT CYP BGR LUX HRV FIN IRL BEL GRC AUT PRT NLD ESP ITA DEU FRA'),
  ('arktisk-raad', 'ISL FIN DNK SWE NOR RUS USA CAN'),
  ('amazonas-samarbejde', 'SUR GUY BOL ECU VEN PER COL BRA')
) seed(id, codes)
cross join lateral unnest(string_to_array(seed.codes, ' ')) with ordinality as answer(code, weight)
on conflict (question_id, country_code) do nothing;

create or replace function private.settle_rare_round(p_room_id uuid, p_round integer)
returns void
language plpgsql
set search_path = ''
as $$
declare
  round private.rare_rounds%rowtype;
  winner uuid;
begin
  select * into strict round from private.rare_rounds where room_id = p_room_id and round_number = p_round;

  with scores as (
    select p.player_id, coalesce((round.points->>a.country_code)::int, 0) as points
    from private.globe_players p
    left join private.rare_answers a on a.room_id = p.room_id and a.player_id = p.player_id and a.round_number = p_round
    where p.room_id = p_room_id and p.lives > 0
  ), ranked as (
    select player_id, rank() over (order by points) as place,
      count(*) over (partition by points) as tied
    from scores
  )
  update private.globe_players p set lives = p.lives - 1, lost_life = true
  from ranked r
  where p.room_id = p_room_id and p.player_id = r.player_id and r.place = 1 and r.tied = 1;

  -- Update the shared counts in a consistent order when several rooms finish at once.
  perform 1 from private.rare_options o
  where o.question_id = round.question_id order by o.country_code for update;

  update private.rare_options o set answer_count = o.answer_count + counts.total
  from (
    select country_code, count(*) as total from private.rare_answers
    where room_id = p_room_id and round_number = p_round and country_code is not null
    group by country_code
  ) counts
  where o.question_id = round.question_id and o.country_code = counts.country_code;

  if (select count(*) from private.globe_players where room_id = p_room_id and lives > 0) = 1 then
    select player_id into strict winner from private.globe_players where room_id = p_room_id and lives > 0;
  end if;

  update public.party_games
  set phase = case when winner is null then 'results' else 'finished' end,
    deadline = case when winner is null then clock_timestamp() + interval '20 seconds' end,
    winner_id = winner, revision = revision + 1
  where room_id = p_room_id;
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
    'prompt', question.prompt,
    'answer_options', case when reveal then (
      select jsonb_agg(jsonb_build_object('name', country.name_da, 'points', score.value::int)
        order by score.value::int desc, country.name_da)
      from jsonb_each_text(round.points) as score(code, value)
      join private.rare_countries country using (code)
    ) end,
    'players', (
      select jsonb_agg(jsonb_build_object(
        'id', member.player_id, 'name', member.display_name, 'lives', p.lives,
        'locked', a.country_code is not null, 'lost_life', p.lost_life,
        'answer', case when reveal or p.player_id = viewer then coalesce(country.name_da, a.submitted) end,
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
