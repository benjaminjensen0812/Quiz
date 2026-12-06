begin;
alter table public.party_rooms add column selected_formats text[] not null default array['globe','rare-answer','shortest-route','top10','geoconnections','flag-reveal'];
create function public.set_geography_party_formats(p_room_id uuid,p_formats text[]) returns boolean language plpgsql security definer set search_path='' as $$
begin
 if p_formats is null or cardinality(p_formats)=0 or not p_formats <@ array['globe','rare-answer','shortest-route','top10','geoconnections','flag-reveal']::text[] or cardinality(p_formats)<>(select count(distinct x) from unnest(p_formats) x) then raise exception 'solo_invalid_formats';end if;
 perform 1 from public.party_rooms where id=p_room_id and host_id=auth.uid() and category='geografi' for update;
 if not found then raise exception 'geography_host_required';end if;
 if exists(select 1 from public.party_games where room_id=p_room_id) then raise exception 'globe_game_in_progress';end if;
 update public.party_rooms set selected_formats=p_formats where id=p_room_id;return true;
end; $$;
revoke all on function public.set_geography_party_formats(uuid,text[]) from public,anon,authenticated;
grant execute on function public.set_geography_party_formats(uuid,text[]) to authenticated;
create or replace function public.start_geography_game(p_room_id uuid)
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
  insert into private.geography_games (room_id, selected_formats) values (p_room_id, room.selected_formats);

  deck := private.globe_deck(null);
  insert into private.globe_games (room_id, country_code, remaining)
  values (p_room_id, deck[1], deck);

  insert into private.globe_players (room_id, player_id)
  select p_room_id, player_id from public.party_players where room_id = p_room_id;

  perform private.open_geography_round(p_room_id, 1);
end;
$$;

commit;
