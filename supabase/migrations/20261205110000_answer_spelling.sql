begin;

-- Match exact names first. A single edit is accepted only for one unambiguous country.
create function private.quiz_edit_distance_one(a text, b text)
returns boolean language plpgsql immutable strict set search_path = '' as $$
declare i integer := 1; j integer := 1; mistakes integer := 0;
begin
  if abs(char_length(a) - char_length(b)) > 1 then return false; end if;
  while i <= char_length(a) and j <= char_length(b) loop
    if substr(a, i, 1) = substr(b, j, 1) then i := i + 1; j := j + 1;
    else
      mistakes := mistakes + 1;
      if mistakes > 1 then return false; end if;
      if char_length(a) >= char_length(b) then i := i + 1; end if;
      if char_length(b) >= char_length(a) then j := j + 1; end if;
    end if;
  end loop;
  return mistakes + (char_length(a) - i + 1) + (char_length(b) - j + 1) <= 1;
end;
$$;

create function private.match_quiz_answer(answer text, kind text)
returns text language sql stable set search_path = '' as $$
  with input as (select private.rare_normalize(answer) value),
  names as (
    select c.code, private.rare_normalize(n.name) value
    from private.rare_countries c cross join lateral unnest(
      case when kind = 'capital' then array_prepend(c.capital_name_da, c.capital_aliases)
        else array_prepend(c.name_da, c.aliases) end) n(name)
    union
    select c.code, private.rare_normalize(c.name_da)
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
revoke all on function private.quiz_edit_distance_one(text,text), private.match_quiz_answer(text,text) from public, anon, authenticated;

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
  accepted := private.match_quiz_answer(submitted_text, kind);
  select c.name_da into accepted_name
  from private.rare_rounds r join private.rare_options o using (question_id)
  join private.rare_countries c on c.code = o.country_code
  where r.room_id = p_room_id and r.round_number = p_round and o.country_code = accepted;
  if not found then accepted := null; else
    select private.rare_answer_name(kind, c) into accepted_name from private.rare_countries c where c.code = accepted;
  end if;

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

create or replace function public.submit_route_country(p_room_id uuid,p_round integer,p_answer text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare game public.party_games%rowtype; rr private.route_rounds%rowtype; guess text; remainder text[];
  player uuid:=auth.uid(); solo boolean; error_count integer; next_player uuid; winner uuid;
begin
  if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable'; end if;
  if p_answer is null or char_length(btrim(p_answer)) not between 1 and 64 then raise exception 'rare_answer_length'; end if;
  select * into game from public.party_games where room_id=p_room_id for update;
  if not found or game.round_number<>p_round or game.phase<>'guessing' or game.quiz_type<>'shortest-route' then raise exception 'globe_round_closed'; end if;
  select * into strict rr from private.route_rounds where room_id=p_room_id and round_number=p_round for update;
  if rr.turn_player<>player then raise exception 'party_turn_changed'; end if;
  select is_solo into strict solo from private.geography_games where room_id=p_room_id;
  guess := private.match_quiz_answer(p_answer, 'country');
  if not exists (select 1 from private.globe_map_countries where code = guess) then guess := null; end if;
  if guess is not null then remainder:=private.route_shortest_path(guess,rr.destination); end if;
  if guess is null or guess=any(rr.path) or not exists(select 1 from private.route_borders b where
    (b.first_country=rr.path[cardinality(rr.path)] and b.second_country=guess) or
    (b.second_country=rr.path[cardinality(rr.path)] and b.first_country=guess))
    or remainder is null or cardinality(rr.path)+cardinality(remainder)<>cardinality(rr.optimum) then
    error_count:=coalesce((rr.errors->>player::text)::integer,0)+1;
    update private.route_rounds set errors=jsonb_set(errors,array[player::text],to_jsonb(error_count),true),
      last_error=player::text where room_id=p_room_id and round_number=p_round;
    if not solo and error_count>=3 then
      update private.globe_players set lives=lives-1,lost_life=true where room_id=p_room_id and player_id=player;
      if (select count(*) from private.globe_players where room_id=p_room_id and lives>0)=1 then
        select player_id into winner from private.globe_players where room_id=p_room_id and lives>0;
      end if;
      update public.party_games set phase=case when winner is null then 'results' else 'finished' end,
        winner_id=winner,deadline=case when winner is null then clock_timestamp() else null end,revision=revision+1 where room_id=p_room_id;
    else update public.party_games set revision=revision+1 where room_id=p_room_id; end if;
    return jsonb_build_object('valid',false);
  end if;
  select p.player_id into next_player from public.party_players p join private.globe_players g on g.room_id=p.room_id and g.player_id=p.player_id
    where p.room_id=p_room_id and g.lives>0 and (solo or p.player_id<>player) order by p.position limit 1;
  update private.route_rounds set path=array_append(path,guess),contributors=array_append(contributors,player),
    turn_player=coalesce(next_player,player),last_error=null where room_id=p_room_id and round_number=p_round;
  update public.party_games set phase=case when guess=rr.destination then 'results' else 'guessing' end,
    deadline=case when guess=rr.destination then clock_timestamp() else deadline end,revision=revision+1 where room_id=p_room_id;
  return jsonb_build_object('valid',true);
end;
$$;
commit;
