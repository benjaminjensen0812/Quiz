begin;

create schema if not exists private;

create table public.party_rooms (
  id uuid primary key,
  category text not null check (category ~ '^[a-z0-9-]{1,50}$'),
  invite_code text not null unique check (invite_code ~ '^[0-9A-F]{12}$'),
  host_id uuid not null,
  active_player_id uuid not null,
  turn_number integer not null default 1 check (turn_number > 0),
  created_at timestamptz not null default now()
);

create table public.party_players (
  room_id uuid not null references public.party_rooms (id) on delete cascade,
  player_id uuid not null,
  display_name text not null check (char_length(btrim(display_name)) between 1 and 32),
  position bigint generated always as identity,
  primary key (room_id, player_id)
);

alter table public.party_rooms
  add foreign key (id, host_id) references public.party_players (room_id, player_id) deferrable initially deferred,
  add foreign key (id, active_player_id) references public.party_players (room_id, player_id) deferrable initially deferred;

alter table public.party_rooms enable row level security;
alter table public.party_players enable row level security;

revoke all on public.party_rooms, public.party_players from public, anon, authenticated;
revoke all on sequence public.party_players_position_seq from public, anon, authenticated;
grant select on public.party_rooms, public.party_players to authenticated;

create function private.is_party_member(p_room_id uuid)
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.party_players
    where room_id = p_room_id and player_id = (select auth.uid())
  );
$$;

grant usage on schema private to authenticated;
revoke all on function private.is_party_member(uuid) from public, anon, authenticated;
grant execute on function private.is_party_member(uuid) to authenticated;

create policy "Members can read their rooms" on public.party_rooms
  for select to authenticated using (private.is_party_member(id));

create policy "Members can read their fellow players" on public.party_players
  for select to authenticated using (private.is_party_member(room_id));

create function public.create_party(p_room_id uuid, p_category text, p_display_name text)
returns uuid
language plpgsql security definer
set search_path = ''
as $$
declare
  player uuid := auth.uid();
begin
  if player is null then
    raise exception 'party_auth_required' using errcode = '42501';
  end if;
  if p_display_name is null or char_length(btrim(p_display_name)) not between 1 and 32 then
    raise exception 'party_invalid_name';
  end if;

  insert into public.party_rooms (id, category, invite_code, host_id, active_player_id)
  values (
    p_room_id, p_category,
    upper(left(replace(gen_random_uuid()::text, '-', ''), 12)),
    player, player
  )
  on conflict (id) do nothing;

  if not found then
    if exists (
      select 1 from public.party_rooms
      where id = p_room_id and host_id = player and category = p_category
    ) then
      return p_room_id;
    end if;
    raise exception 'party_room_unavailable';
  end if;

  insert into public.party_players (room_id, player_id, display_name)
  values (p_room_id, player, btrim(p_display_name));
  return p_room_id;
end;
$$;

create function public.join_party(p_category text, p_invite_code text, p_display_name text)
returns uuid
language plpgsql security definer
set search_path = ''
as $$
declare
  player uuid := auth.uid();
  target_room uuid;
begin
  if player is null then
    raise exception 'party_auth_required' using errcode = '42501';
  end if;
  if p_display_name is null or char_length(btrim(p_display_name)) not between 1 and 32 then
    raise exception 'party_invalid_name';
  end if;

  -- Serialize joins with turn changes so the player order is consistent.
  select id into target_room from public.party_rooms
  where category = p_category and invite_code = upper(btrim(p_invite_code))
  for update;

  if not found then
    raise exception 'party_invalid_code';
  end if;

  insert into public.party_players (room_id, player_id, display_name)
  values (target_room, player, btrim(p_display_name))
  on conflict (room_id, player_id) do nothing;
  return target_room;
end;
$$;

create function public.pass_party_turn(p_room_id uuid, p_expected_turn integer)
returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  room public.party_rooms%rowtype;
  current_position bigint;
  next_player uuid;
begin
  if not private.is_party_member(p_room_id) then
    raise exception 'party_room_unavailable';
  end if;

  select * into room from public.party_rooms where id = p_room_id for update;

  if room.turn_number is distinct from p_expected_turn or room.active_player_id is distinct from auth.uid() then
    raise exception 'party_turn_changed';
  end if;

  select position into current_position from public.party_players
  where room_id = p_room_id and player_id = room.active_player_id;

  select player_id into next_player from public.party_players
  where room_id = p_room_id and player_id <> room.active_player_id
  order by (position <= current_position), position
  limit 1;

  if next_player is null then
    raise exception 'party_waiting_for_players';
  end if;

  update public.party_rooms
  set active_player_id = next_player, turn_number = turn_number + 1
  where id = p_room_id;
end;
$$;

revoke all on function public.create_party(uuid, text, text), public.join_party(text, text, text),
  public.pass_party_turn(uuid, integer) from public, anon, authenticated;

grant execute on function public.create_party(uuid, text, text), public.join_party(text, text, text),
  public.pass_party_turn(uuid, integer) to authenticated;

commit;
