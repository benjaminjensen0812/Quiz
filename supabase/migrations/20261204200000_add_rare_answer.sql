begin;

create table private.rare_countries (
  code text primary key check (code ~ '^[A-Z]{3}$'),
  name_da text not null,
  aliases text[] not null default '{}'
);

create table private.rare_questions (
  id text primary key,
  category text not null,
  prompt text not null
);

create table private.rare_options (
  question_id text not null references private.rare_questions (id),
  country_code text not null references private.rare_countries (code),
  start_weight integer not null check (start_weight > 0),
  answer_count bigint not null default 0 check (answer_count >= 0),
  primary key (question_id, country_code)
);

create table private.geography_games (
  room_id uuid primary key references public.party_games (room_id) on delete cascade,
  rare_deck text[] not null default '{}',
  last_question_id text references private.rare_questions (id)
);

create table private.rare_rounds (
  room_id uuid not null references private.geography_games (room_id) on delete cascade,
  round_number integer not null,
  question_id text not null references private.rare_questions (id),
  points jsonb not null,
  primary key (room_id, round_number)
);

create table private.rare_answers (
  room_id uuid not null,
  round_number integer not null,
  player_id uuid not null,
  submitted text not null check (char_length(submitted) between 1 and 64),
  country_code text references private.rare_countries (code),
  primary key (room_id, round_number, player_id),
  foreign key (room_id, round_number) references private.rare_rounds (room_id, round_number) on delete cascade,
  foreign key (room_id, player_id) references private.globe_players (room_id, player_id)
);

alter table private.rare_countries enable row level security;
alter table private.rare_questions enable row level security;
alter table private.rare_options enable row level security;
alter table private.geography_games enable row level security;
alter table private.rare_rounds enable row level security;
alter table private.rare_answers enable row level security;
revoke all on private.rare_countries, private.rare_questions, private.rare_options, private.geography_games,
  private.rare_rounds, private.rare_answers from public, anon, authenticated;

insert into private.rare_countries (code, name_da, aliases) values
  ('AFG', 'Afghanistan', array[]::text[]),
  ('AND', 'Andorra', array[]::text[]),
  ('ARG', 'Argentina', array[]::text[]),
  ('AUT', 'Østrig', array['Austria']::text[]),
  ('BEL', 'Belgien', array['Belgium']::text[]),
  ('BEN', 'Benin', array['Bénin']::text[]),
  ('BFA', 'Burkina Faso', array[]::text[]),
  ('BGD', 'Bangladesh', array[]::text[]),
  ('BLZ', 'Belize', array[]::text[]),
  ('BOL', 'Bolivia', array[]::text[]),
  ('BRA', 'Brasilien', array['Brazil']::text[]),
  ('BRN', 'Brunei', array[]::text[]),
  ('BTN', 'Bhutan', array[]::text[]),
  ('CHE', 'Schweiz', array['Switzerland']::text[]),
  ('CHL', 'Chile', array[]::text[]),
  ('CIV', 'Elfenbenskysten', array['Côte d’Ivoire', 'Ivory Coast', 'Cote d Ivoire']::text[]),
  ('COL', 'Colombia', array[]::text[]),
  ('CPV', 'Kap Verde', array['Cape Verde']::text[]),
  ('CRI', 'Costa Rica', array[]::text[]),
  ('CZE', 'Tjekkiet', array['Czechia', 'Czech Republic', 'Den Tjekkiske Republik']::text[]),
  ('DEU', 'Tyskland', array['Germany']::text[]),
  ('DNK', 'Danmark', array['Denmark']::text[]),
  ('ECU', 'Ecuador', array[]::text[]),
  ('ESP', 'Spanien', array['Spain']::text[]),
  ('FRA', 'Frankrig', array['France']::text[]),
  ('GHA', 'Ghana', array[]::text[]),
  ('GIN', 'Guinea', array[]::text[]),
  ('GMB', 'Gambia', array['The Gambia']::text[]),
  ('GNB', 'Guinea-Bissau', array[]::text[]),
  ('GTM', 'Guatemala', array[]::text[]),
  ('GUY', 'Guyana', array[]::text[]),
  ('HND', 'Honduras', array[]::text[]),
  ('IDN', 'Indonesien', array['Indonesia']::text[]),
  ('IND', 'Indien', array['India']::text[]),
  ('IRN', 'Iran', array[]::text[]),
  ('ITA', 'Italien', array['Italy']::text[]),
  ('KHM', 'Cambodja', array['Cambodia']::text[]),
  ('LAO', 'Laos', array[]::text[]),
  ('LBR', 'Liberia', array[]::text[]),
  ('LKA', 'Sri Lanka', array['Ceylon']::text[]),
  ('LUX', 'Luxembourg', array[]::text[]),
  ('MCO', 'Monaco', array[]::text[]),
  ('MDV', 'Maldiverne', array['Maldives', 'Malediverne']::text[]),
  ('MEX', 'Mexico', array[]::text[]),
  ('MLI', 'Mali', array[]::text[]),
  ('MMR', 'Myanmar (Burma)', array['Burma']::text[]),
  ('MRT', 'Mauretanien', array['Mauritania']::text[]),
  ('MYS', 'Malaysia', array[]::text[]),
  ('NER', 'Niger', array[]::text[]),
  ('NGA', 'Nigeria', array[]::text[]),
  ('NIC', 'Nicaragua', array[]::text[]),
  ('NLD', 'Nederlandene', array['Netherlands', 'Holland', 'The Netherlands']::text[]),
  ('NPL', 'Nepal', array[]::text[]),
  ('PAK', 'Pakistan', array[]::text[]),
  ('PAN', 'Panama', array[]::text[]),
  ('PER', 'Peru', array[]::text[]),
  ('PHL', 'Filippinerne', array['Philippines']::text[]),
  ('POL', 'Polen', array['Poland']::text[]),
  ('PRY', 'Paraguay', array[]::text[]),
  ('SEN', 'Senegal', array[]::text[]),
  ('SGP', 'Singapore', array[]::text[]),
  ('SLE', 'Sierra Leone', array[]::text[]),
  ('SLV', 'El Salvador', array[]::text[]),
  ('SUR', 'Surinam', array['Suriname']::text[]),
  ('TGO', 'Togo', array[]::text[]),
  ('THA', 'Thailand', array[]::text[]),
  ('TLS', 'Østtimor', array['Timor-Leste', 'East Timor', 'Timor Leste']::text[]),
  ('URY', 'Uruguay', array[]::text[]),
  ('VEN', 'Venezuela', array[]::text[]),
  ('VNM', 'Vietnam', array['Viet Nam']::text[]);

insert into private.rare_questions (id, category, prompt) values
  ('frankrig-graense', 'geografi', 'Nævn et land, der har landegrænse til det europæiske Frankrig.'),
  ('tyskland-graense', 'geografi', 'Nævn et land, der har landegrænse til Tyskland.'),
  ('brasilien-graense', 'geografi', 'Nævn et selvstændigt land i Sydamerika, der har landegrænse til Brasilien.'),
  ('centralamerika-fn', 'geografi', 'Nævn et af FN’s otte lande i regionen Centralamerika.'),
  ('sydamerika-fn', 'geografi', 'Nævn et selvstændigt land i FN’s region Sydamerika.'),
  ('sydoestasien-fn', 'geografi', 'Nævn et land i FN’s region Sydøstasien.'),
  ('sydasien-fn', 'geografi', 'Nævn et land i FN’s region Sydasien.'),
  ('vestafrika-fn', 'geografi', 'Nævn et selvstændigt land i FN’s region Vestafrika.');

-- Each ordered list runs from least frequent to most frequent in the initial estimate.
insert into private.rare_options (question_id, country_code, start_weight)
select seed.id, answer.code, answer.weight
from (values
  ('frankrig-graense', 'MCO AND LUX CHE BEL ITA DEU ESP'),
  ('tyskland-graense', 'LUX CZE AUT CHE BEL DNK NLD POL FRA'),
  ('brasilien-graense', 'SUR GUY PRY URY BOL VEN PER COL ARG'),
  ('centralamerika-fn', 'BLZ SLV HND NIC GTM PAN CRI MEX'),
  ('sydamerika-fn', 'SUR GUY PRY URY BOL ECU VEN PER CHL COL ARG BRA'),
  ('sydoestasien-fn', 'TLS BRN LAO MMR KHM MYS SGP PHL VNM IDN THA'),
  ('sydasien-fn', 'BTN MDV AFG LKA NPL BGD IRN PAK IND'),
  ('vestafrika-fn', 'GNB CPV GMB SLE LBR BEN TGO MRT BFA GIN NER MLI SEN CIV GHA NGA')
) seed(id, codes)
cross join lateral unnest(string_to_array(seed.codes, ' ')) with ordinality as answer(code, weight);

create function private.rare_normalize(p_text text)
returns text
language sql immutable strict
set search_path = ''
as $$
  select regexp_replace(
    replace(replace(replace(lower(normalize(p_text, NFKD)), 'æ', 'ae'), 'ø', 'oe'), 'ß', 'ss'),
    '[^a-z0-9]', '', 'g'
  );
$$;

create function private.rare_points(p_question text)
returns jsonb
language sql stable
set search_path = ''
as $$
  with options as (
    select country_code, start_weight, answer_count, sum(start_weight) over () as total_weight,
      sum(answer_count) over () as recorded_answers
    from private.rare_options where question_id = p_question
  ), ranked as (
    select country_code, count(*) over () as option_count,
      -- Ramp in measured popularity as the sample grows. The starting estimate represents 30 answers.
      row_number() over (
        order by 30.0 * start_weight / total_weight
          + answer_count * power(least(1.0, recorded_answers / 30.0), 2), start_weight, country_code
      ) as position
    from options
  )
  select jsonb_object_agg(country_code, case
    when position = 1 then 100
    when position <= greatest(2, floor(option_count * 0.20)) then 70
    when position <= greatest(3, floor(option_count * 0.40)) then 50
    when position <= greatest(4, floor(option_count * 0.70)) then 20
    else 10
  end)
  from ranked;
$$;

create function private.open_geography_round(p_room_id uuid, p_round integer)
returns void
language plpgsql
set search_path = ''
as $$
declare
  -- Adding a format here gives it the same draw probability as the existing ones.
  formats text[] := array['globe', 'rare-answer'];
  question_type text := formats[1 + floor(random() * cardinality(formats))::int];
  deck text[];
  previous text;
begin
  if question_type = 'globe' then
    select remaining, country_code into strict deck, previous
    from private.globe_games where room_id = p_room_id;
    if cardinality(deck) = 0 then deck := private.globe_deck(previous); end if;
    update private.globe_games set country_code = deck[1], remaining = deck[2:]
    where room_id = p_room_id;
  elsif question_type = 'rare-answer' then
    select rare_deck, last_question_id into strict deck, previous
    from private.geography_games where room_id = p_room_id;
    if cardinality(deck) = 0 then
      select array_agg(id order by random()) into deck from private.rare_questions where category = 'geografi';
      if cardinality(deck) > 1 and deck[1] = previous then
        deck[1] := deck[2];
        deck[2] := previous;
      end if;
    end if;
    update private.geography_games set rare_deck = deck[2:], last_question_id = deck[1]
    where room_id = p_room_id;
    insert into private.rare_rounds (room_id, round_number, question_id, points)
    values (p_room_id, p_round, deck[1], private.rare_points(deck[1]));
  else
    raise exception 'geography_unknown_format';
  end if;

  update private.globe_players set lat = null, lng = null, distance_m = null, lost_life = false
  where room_id = p_room_id;
  update public.party_games
  set quiz_type = question_type, phase = 'guessing', round_number = p_round,
    deadline = clock_timestamp() + interval '30 seconds', revision = revision + 1
  where room_id = p_room_id;
end;
$$;

create function public.start_geography_game(p_room_id uuid)
returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  room public.party_rooms%rowtype;
  deck text[];
begin
  -- The room lock keeps the roster consistent with join_party.
  select * into room from public.party_rooms
  where id = p_room_id and host_id = auth.uid() and category = 'geografi' for update;
  if not found then raise exception 'geography_host_required'; end if;

  if exists (select 1 from public.party_games where room_id = p_room_id) then return; end if;
  if (select count(*) from public.party_players where room_id = p_room_id) < 2 then
    raise exception 'party_waiting_for_players';
  end if;

  insert into public.party_games (room_id, quiz_type, round_number, phase, deadline)
  values (p_room_id, 'globe', 1, 'guessing', clock_timestamp() + interval '30 seconds');
  insert into private.geography_games (room_id) values (p_room_id);

  deck := private.globe_deck(null);
  insert into private.globe_games (room_id, country_code, remaining)
  values (p_room_id, deck[1], deck);

  insert into private.globe_players (room_id, player_id)
  select p_room_id, player_id from public.party_players where room_id = p_room_id;

  perform private.open_geography_round(p_room_id, 1);
end;
$$;

create function public.submit_rare_answer(p_room_id uuid, p_round integer, p_answer text)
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

  select c.name_da into accepted_name
  from private.rare_answers a join private.rare_countries c on c.code = a.country_code
  where a.room_id = p_room_id and a.round_number = p_round and a.player_id = viewer;
  if found then
    return jsonb_build_object('valid', true, 'answer', accepted_name);
  end if;

  normalized := private.rare_normalize(submitted_text);
  select o.country_code, c.name_da into accepted, accepted_name
  from private.rare_rounds r
  join private.rare_options o using (question_id)
  join private.rare_countries c on c.code = o.country_code
  where r.room_id = p_room_id and r.round_number = p_round and normalized <> ''
    and exists (
      select 1 from unnest(array_prepend(c.name_da, c.aliases)) n
      where private.rare_normalize(n) = normalized
    );

  insert into private.rare_answers (room_id, round_number, player_id, submitted, country_code)
  values (p_room_id, p_round, viewer, submitted_text, accepted)
  on conflict (room_id, round_number, player_id) do update
  set submitted = excluded.submitted, country_code = excluded.country_code;

  update public.party_games set revision = revision + 1 where room_id = p_room_id;
  return jsonb_build_object('valid', accepted is not null, 'answer', coalesce(accepted_name, submitted_text));
end;
$$;

create function private.settle_rare_round(p_room_id uuid, p_round integer)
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
    deadline = case when winner is null then clock_timestamp() + interval '8 seconds' end,
    winner_id = winner, revision = revision + 1
  where room_id = p_room_id;
end;
$$;

-- Keep the existing globe adjudication and its public entry point.
alter function public.advance_globe_game(uuid, integer, text) set schema private;

create function public.advance_geography_game(p_room_id uuid, p_round integer, p_phase text)
returns boolean
language plpgsql security definer
set search_path = ''
as $$
declare
  game public.party_games%rowtype;
begin
  if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable'; end if;
  select * into game from public.party_games where room_id = p_room_id for update;

  if not found or game.round_number is distinct from p_round or game.phase is distinct from p_phase
    or game.phase = 'finished' or game.deadline > clock_timestamp() then return false; end if;

  if game.phase = 'results' and exists (
    select 1 from private.geography_games where room_id = p_room_id
  ) then
    perform private.open_geography_round(p_room_id, p_round + 1);
  elsif game.quiz_type = 'rare-answer' and game.phase = 'guessing' then
    perform private.settle_rare_round(p_room_id, p_round);
  elsif game.quiz_type = 'globe' then
    return private.advance_globe_game(p_room_id, p_round, p_phase);
  else
    return false;
  end if;
  return true;
end;
$$;

create function public.advance_globe_game(p_room_id uuid, p_round integer, p_phase text)
returns boolean
language sql security definer
set search_path = ''
as $$
  select public.advance_geography_game(p_room_id, p_round, p_phase);
$$;

alter function public.get_globe_game(uuid) stable;

create function public.get_geography_game(p_room_id uuid)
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

revoke all on function private.rare_normalize(text), private.rare_points(text),
  private.open_geography_round(uuid, integer), private.settle_rare_round(uuid, integer),
  private.advance_globe_game(uuid, integer, text)
  from public, anon, authenticated;

revoke all on function public.start_geography_game(uuid), public.submit_rare_answer(uuid, integer, text),
  public.advance_geography_game(uuid, integer, text), public.advance_globe_game(uuid, integer, text),
  public.get_geography_game(uuid) from public, anon, authenticated;
grant execute on function public.start_geography_game(uuid), public.submit_rare_answer(uuid, integer, text),
  public.advance_geography_game(uuid, integer, text), public.advance_globe_game(uuid, integer, text),
  public.get_geography_game(uuid) to authenticated;

commit;
