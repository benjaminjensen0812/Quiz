begin;
alter table private.geography_games add column is_solo boolean not null default false;

create function public.start_solo_geography(p_room_id uuid)
returns uuid language plpgsql security definer set search_path = '' as $$
declare deck text[];
begin
  if exists (select 1 from public.party_rooms where id = p_room_id) then
    if exists (select 1 from private.geography_games g join public.party_rooms r on r.id = g.room_id
      where g.room_id = p_room_id and g.is_solo and r.host_id = auth.uid()) then return p_room_id; end if;
    raise exception 'party_room_unavailable';
  end if;
  perform public.create_party(p_room_id, 'geografi', 'Dig');
  insert into public.party_games (room_id, quiz_type, round_number, phase, deadline)
    values (p_room_id, 'globe', 1, 'guessing', clock_timestamp() + interval '30 seconds');
  insert into private.geography_games (room_id, is_solo, country_selection_from_round)
    values (p_room_id, true, 2147483647);
  deck := private.globe_deck(null);
  insert into private.globe_games (room_id, country_code, remaining) values (p_room_id, deck[1], deck);
  insert into private.globe_players (room_id, player_id) values (p_room_id, auth.uid());
  perform private.open_geography_round(p_room_id, 1);
  return p_room_id;
end;
$$;

create or replace function public.advance_geography_game(p_room_id uuid, p_round integer, p_phase text)
returns boolean language plpgsql security definer set search_path = '' as $$
declare game public.party_games%rowtype; target private.globe_targets%rowtype; question text;
begin
  if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable'; end if;
  if not exists (select 1 from private.geography_games where room_id = p_room_id and is_solo) then
    if p_phase <> 'guessing' then return false; end if;
    return private.advance_geography_game(p_room_id, p_round, p_phase);
  end if;
  select * into game from public.party_games where room_id = p_room_id for update;
  if not found or game.round_number is distinct from p_round or game.phase is distinct from p_phase
    or game.phase <> 'guessing' or game.deadline > clock_timestamp() then return false; end if;
  if game.quiz_type = 'globe' then
    select t.* into strict target from private.globe_games g join private.globe_targets t using (country_code) where g.room_id = p_room_id;
    update private.globe_players set distance_m = round(12742017.6 * asin(sqrt(least(1.0, greatest(0.0,
      power(sin(radians(lat - target.lat) / 2), 2) + cos(radians(lat)) * cos(radians(target.lat)) * power(sin(radians(lng - target.lng) / 2), 2))))))
    where room_id = p_room_id and lat is not null;
  elsif game.quiz_type = 'rare-answer' then
    select question_id into strict question from private.rare_rounds where room_id = p_room_id and round_number = p_round;
    perform 1 from private.rare_options where question_id = question order by country_code for update;
    update private.rare_options o set answer_count = o.answer_count + 1
    from private.rare_answers a where a.room_id = p_room_id and a.round_number = p_round
      and a.country_code = o.country_code and o.question_id = question;
  else raise exception 'geography_unknown_format'; end if;
  update public.party_games set phase = 'results', deadline = clock_timestamp(), revision = revision + 1 where room_id = p_room_id;
  return true;
end;
$$;

revoke all on function public.start_solo_geography(uuid) from public, anon, authenticated;
grant execute on function public.start_solo_geography(uuid) to authenticated;
commit;
