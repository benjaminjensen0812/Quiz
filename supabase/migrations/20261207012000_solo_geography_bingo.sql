begin;

create or replace function public.start_solo_geography_selected(p_room_id uuid, p_formats text[])
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  deck text[];
begin
  if p_formats is null or cardinality(p_formats) = 0
     or not p_formats <@ array['globe','rare-answer','shortest-route','top10','geoconnections',
       'flag-reveal','country-reveal','geography-dart','scrambled','country-context','geography-bingo']::text[]
     or cardinality(p_formats) <> (select count(distinct x) from unnest(p_formats) x) then
    raise exception 'solo_invalid_formats';
  end if;
  if exists (select 1 from public.party_rooms where id = p_room_id) then
    if exists (select 1 from private.geography_games g join public.party_rooms r on r.id = g.room_id
      where g.room_id = p_room_id and g.is_solo and r.host_id = auth.uid() and g.selected_formats = p_formats) then return p_room_id; end if;
    raise exception 'party_room_unavailable';
  end if;
  perform public.create_party(p_room_id, 'geografi', 'Dig');
  insert into public.party_games (room_id, quiz_type, round_number, phase, deadline)
    values (p_room_id, 'globe', 1, 'guessing', clock_timestamp() + interval '30 seconds');
  insert into private.geography_games (room_id, is_solo, country_selection_from_round, selected_formats)
    values (p_room_id, true, 1, p_formats);
  deck := private.globe_deck(null);
  insert into private.globe_games (room_id, country_code, remaining) values (p_room_id, deck[1], deck);
  insert into private.globe_players (room_id, player_id) values (p_room_id, auth.uid());
  perform private.open_geography_round(p_room_id, 1);
  return p_room_id;
end;
$$;

create or replace function private.open_geography_bingo(p_room_id uuid, p_round integer)
returns void language plpgsql set search_path = '' as $$
declare
  required_players integer;
  board record;
  first_deadline timestamptz;
begin
  select case when is_solo then 1 else 2 end into strict required_players
  from private.geography_games where room_id = p_room_id;
  if (select count(*) from private.globe_players where room_id = p_room_id and lives > 0) <> required_players then
    raise exception 'bingo_requires_two_players';
  end if;
  select * into strict board from private.draw_geography_bingo_board();
  insert into private.geography_bingo_rounds(room_id, round_number, categories, country_codes)
  values (p_room_id, p_round, board.categories, board.country_codes);

  update private.globe_players set lat = null, lng = null, distance_m = null, lost_life = false where room_id = p_room_id;
  first_deadline := clock_timestamp() + interval '10 seconds';
  insert into private.geography_bingo_players(room_id, round_number, player_id, deadline)
  select p_room_id, p_round, player_id, first_deadline from private.globe_players where room_id = p_room_id and lives > 0;

  update public.party_games set quiz_type = 'geography-bingo', phase = 'guessing',
    round_number = p_round, deadline = first_deadline, revision = revision + 1
  where room_id = p_room_id;
end;
$$;

create or replace function private.open_geography_round(p_room_id uuid, p_round integer)
returns void language plpgsql set search_path = '' as $$
declare
  formats text[];
  eligible text[];
  solo boolean;
  chosen text;
begin
  select selected_formats, is_solo into formats, solo from private.geography_games where room_id = p_room_id;
  if formats is null or cardinality(formats) = 0 or (solo and not ('geography-bingo' = any(formats))) then
    perform private.open_geography_round_before_format_deck(p_room_id, p_round);
    return;
  end if;

  eligible := formats;
  if not solo and 'geography-bingo' = any(formats)
     and (select count(*) from private.globe_players where room_id = p_room_id and lives > 0) <> 2 then
    eligible := array_remove(formats, 'geography-bingo');
    if cardinality(eligible) = 0 then raise exception 'bingo_requires_two_players'; end if;
  end if;

  chosen := private.draw_question(p_room_id,
    case when solo then 'solo-format' else 'multiplayer-format' end, eligible);
  if chosen = 'geography-grid' then
    perform private.open_geography_grid(p_room_id, p_round);
  elsif chosen = 'geography-bingo' then
    perform private.open_geography_bingo(p_room_id, p_round);
  else
    update private.geography_games set selected_formats = array[chosen] where room_id = p_room_id;
    perform private.open_geography_round_before_format_deck(p_room_id, p_round);
    update private.geography_games set selected_formats = formats where room_id = p_room_id;
  end if;
end;
$$;

commit;
