begin;

alter function public.advance_geography_game(uuid, integer, text) set schema private;
revoke all on function private.advance_geography_game(uuid, integer, text) from public, anon, authenticated;

create function public.advance_geography_game(p_room_id uuid, p_round integer, p_phase text)
returns boolean language plpgsql security definer set search_path = '' as $$
begin
  if p_phase <> 'guessing' then return false; end if;
  return private.advance_geography_game(p_room_id, p_round, p_phase);
end;
$$;

create function public.host_next_geography_round(p_room_id uuid, p_round integer)
returns boolean language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.party_rooms where id = p_room_id and host_id = auth.uid()) then
    raise exception 'geography_host_required';
  end if;
  perform 1 from public.party_games where room_id = p_room_id and round_number = p_round and phase = 'results' for update;
  if not found then return false; end if;
  update public.party_games set deadline = clock_timestamp() where room_id = p_room_id;
  return private.advance_geography_game(p_room_id, p_round, 'results');
end;
$$;

revoke all on function public.advance_geography_game(uuid, integer, text), public.host_next_geography_round(uuid, integer) from public, anon, authenticated;
grant execute on function public.advance_geography_game(uuid, integer, text), public.host_next_geography_round(uuid, integer) to authenticated;
commit;
