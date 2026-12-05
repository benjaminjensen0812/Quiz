begin;

alter table private.geography_games add column selected_formats text[];

create or replace function private.open_geography_round_original(p_room_id uuid, p_round integer)
returns void
language plpgsql
set search_path = ''
as $$
declare
  -- Adding a format here gives it the same draw probability as the existing ones.
  formats text[] := coalesce((select array_agg(v) from unnest((select selected_formats from private.geography_games where room_id = p_room_id)) v where v in ('globe', 'rare-answer')), array['globe', 'rare-answer']);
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

create or replace function private.open_geography_round(p_room_id uuid, p_round integer)
returns void language plpgsql set search_path = '' as $$
declare start_code text; end_code text; best text[]; first_player uuid; i integer; formats text[];
begin
  select selected_formats into formats from private.geography_games where room_id = p_room_id;
  if formats is not null and not ('shortest-route' = any(formats)) then
    perform private.open_geography_round_original(p_room_id, p_round);
    return;
  end if;
  if (formats is null and random() >= 1.0 / 3.0) or (formats is not null and random() >= 1.0 / cardinality(formats)) then
    perform private.open_geography_round_original(p_room_id, p_round);
    return;
  end if;
  for i in 1..100 loop
    select c.code into start_code from private.globe_map_countries c
      where exists (select 1 from private.route_borders b where c.code in (b.first_country,b.second_country)) order by random() limit 1;
    select c.code into end_code from private.globe_map_countries c
      where c.code <> start_code and exists (select 1 from private.route_borders b where c.code in (b.first_country,b.second_country)) order by random() limit 1;
    best := private.route_shortest_path(start_code, end_code);
    exit when cardinality(best) between 3 and 8;
  end loop;
  if best is null or cardinality(best) not between 3 and 8 then
    if formats = array['shortest-route']::text[] then
      start_code := 'FRA'; end_code := 'NLD';
      best := private.route_shortest_path(start_code, end_code);
    else
      perform private.open_geography_round_original(p_room_id, p_round);
      return;
    end if;
  end if;
  select p.player_id into strict first_player from public.party_players p
    join private.globe_players g on g.room_id=p.room_id and g.player_id=p.player_id
    where p.room_id=p_room_id and g.lives>0 order by p.position limit 1;
  insert into private.route_rounds(room_id,round_number,destination,path,optimum,turn_player)
    values(p_room_id,p_round,end_code,array[start_code],best,first_player);
  update private.globe_players set lat=null,lng=null,distance_m=null,lost_life=false where room_id=p_room_id;
  update public.party_games set quiz_type='shortest-route',phase='guessing',round_number=p_round,
    deadline=clock_timestamp()+interval '100 years',revision=revision+1 where room_id=p_room_id;
end;
$$;
create or replace function public.start_solo_geography_selected(p_room_id uuid, p_formats text[])
returns uuid language plpgsql security definer set search_path = '' as $$
declare deck text[];
begin
  if p_formats is null or cardinality(p_formats) = 0 or not p_formats <@ array['globe','rare-answer','shortest-route']::text[] or cardinality(p_formats) <> (select count(distinct x) from unnest(p_formats) x) then raise exception 'solo_invalid_formats'; end if;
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


create function public.skip_solo_round(p_room_id uuid, p_round integer)
returns boolean language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.party_rooms r join private.geography_games g on g.room_id = r.id
    where r.id = p_room_id and r.host_id = auth.uid() and g.is_solo) then
    raise exception 'party_room_unavailable';
  end if;
  perform 1 from public.party_games where room_id = p_room_id and round_number = p_round
    and phase in ('guessing', 'results') for update;
  if not found then return false; end if;
  perform private.open_geography_round(p_room_id, p_round + 1);
  return true;
end;
$$;
revoke all on function public.start_solo_geography_selected(uuid,text[]), public.skip_solo_round(uuid,integer) from public,anon,authenticated;
grant execute on function public.start_solo_geography_selected(uuid,text[]), public.skip_solo_round(uuid,integer) to authenticated;
commit;
