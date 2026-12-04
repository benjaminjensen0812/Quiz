begin;

-- Keep a round already in progress on its original input mode.
update private.geography_games solo
set country_selection_from_round = game.round_number + 1
from public.party_games game
where solo.room_id = game.room_id and solo.is_solo
  and solo.country_selection_from_round = 2147483647;

create or replace function public.start_solo_geography(p_room_id uuid)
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
    values (p_room_id, true, 1);
  deck := private.globe_deck(null);
  insert into private.globe_games (room_id, country_code, remaining) values (p_room_id, deck[1], deck);
  insert into private.globe_players (room_id, player_id) values (p_room_id, auth.uid());
  perform private.open_geography_round(p_room_id, 1);
  return p_room_id;
end;
$$;

commit;
