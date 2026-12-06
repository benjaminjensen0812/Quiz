begin;

create function public.host_return_geography_lobby(p_room_id uuid, p_round integer)
returns boolean language plpgsql security definer set search_path = '' as $$
begin
  -- Match the lock order used when starting a game or joining a room.
  perform 1 from public.party_rooms where id = p_room_id and host_id = auth.uid() and category = 'geografi' for update;
  if not found then raise exception 'geography_host_required'; end if;
  perform 1 from public.party_games where room_id = p_room_id and round_number = p_round and phase = 'finished' for update;
  if not found then return false; end if;
  if exists (select 1 from private.geography_games where room_id = p_room_id and is_solo) then return false; end if;

  -- Dart rounds belong to the room, while the other round data cascades from the game.
  delete from private.dart_rounds where room_id = p_room_id;
  delete from public.party_games where room_id = p_room_id;
  update public.party_rooms set created_at = clock_timestamp() where id = p_room_id;
  return true;
end;
$$;

revoke all on function public.host_return_geography_lobby(uuid, integer) from public, anon, authenticated;
grant execute on function public.host_return_geography_lobby(uuid, integer) to authenticated;
commit;
