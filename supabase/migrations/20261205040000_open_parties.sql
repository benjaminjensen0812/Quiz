begin;
alter table public.party_rooms add column is_public boolean not null default false;

create function public.create_geography_party(p_room_id uuid, p_display_name text, p_public boolean)
returns uuid language plpgsql security definer set search_path = '' as $$
begin
  if p_public is null then raise exception 'party_room_unavailable'; end if;
  if exists (select 1 from public.party_rooms where id = p_room_id) then
    if exists (select 1 from public.party_rooms where id = p_room_id and host_id = auth.uid() and category = 'geografi' and is_public = p_public) then return p_room_id; end if;
    raise exception 'party_room_unavailable';
  end if;
  perform public.create_party(p_room_id, 'geografi', p_display_name);
  update public.party_rooms set is_public = p_public where id = p_room_id;
  return p_room_id;
end;
$$;

create function public.list_open_geography_parties()
returns table (room_id uuid, host_name text) language sql stable security definer set search_path = '' as $$
  select r.id, p.display_name from public.party_rooms r
  join public.party_players p on p.room_id = r.id and p.player_id = r.host_id
  where auth.uid() is not null and r.category = 'geografi' and r.is_public
    and not exists (select 1 from public.party_games g where g.room_id = r.id)
    and (select count(*) from public.party_players m where m.room_id = r.id) = 1
  order by r.created_at desc limit 50;
$$;

create or replace function public.join_party(p_category text, p_invite_code text, p_display_name text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare player uuid := auth.uid(); target_room uuid; game_phase text;
begin
  if player is null then raise exception 'party_auth_required' using errcode = '42501'; end if;
  if p_display_name is null or char_length(btrim(p_display_name)) not between 1 and 32 then raise exception 'party_invalid_name'; end if;
  select id into target_room from public.party_rooms where category = p_category and invite_code = upper(btrim(p_invite_code)) for update;
  if not found then raise exception 'party_invalid_code'; end if;
  if exists (select 1 from public.party_players where room_id = target_room and player_id = player) then return target_room; end if;
  select phase into game_phase from public.party_games where room_id = target_room;
  if game_phase = 'finished' then raise exception 'globe_game_finished'; end if;
  if game_phase is not null then raise exception 'globe_game_in_progress'; end if;
  if (select count(*) from public.party_players where room_id = target_room) >= 2 then raise exception 'party_full'; end if;
  insert into public.party_players (room_id, player_id, display_name) values (target_room, player, btrim(p_display_name));
  return target_room;
end;
$$;

create function public.join_open_geography_party(p_room_id uuid, p_display_name text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare code text;
begin
  if auth.uid() is null then raise exception 'party_auth_required' using errcode = '42501'; end if;
  select invite_code into code from public.party_rooms where id = p_room_id and category = 'geografi' and is_public for update;
  if not found then raise exception 'party_room_unavailable'; end if;
  return public.join_party('geografi', code, p_display_name);
end;
$$;
revoke all on function public.create_geography_party(uuid, text, boolean), public.list_open_geography_parties(), public.join_open_geography_party(uuid, text) from public, anon, authenticated;
grant execute on function public.create_geography_party(uuid, text, boolean), public.list_open_geography_parties(), public.join_open_geography_party(uuid, text) to authenticated;
commit;
