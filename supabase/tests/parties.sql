-- Run after the migration. Test data and role changes are rolled back.
begin;
set local role authenticated;

do $$
declare
  host uuid := gen_random_uuid();
  guest uuid := gen_random_uuid();
  outsider uuid := gen_random_uuid();
  room uuid := gen_random_uuid();
  code text;
begin
  perform set_config('request.jwt.claim.sub', host::text, true);
  perform public.create_party(room, 'geografi', 'Vært');
  perform public.create_party(room, 'geografi', 'Vært');
  select invite_code into strict code from public.party_rooms where id = room;
  if (select count(*) from public.party_players where room_id = room) <> 1 then
    raise exception 'Expected one host after retry';
  end if;

  perform set_config('request.jwt.claim.sub', outsider::text, true);
  if exists (select 1 from public.party_rooms where id = room)
    or exists (select 1 from public.party_players where room_id = room) then
    raise exception 'An outsider can read the room';
  end if;

  perform set_config('request.jwt.claim.sub', guest::text, true);
  perform public.join_party('geografi', code, 'Gæst');
  perform public.join_party('geografi', code, 'Gæst');
  if (select count(*) from public.party_players where room_id = room) <> 2 then
    raise exception 'Expected two players after retry';
  end if;

  begin
    perform public.pass_party_turn(room, 1);
    raise exception 'A guest passed the turn out of order';
  exception when raise_exception then
    if sqlerrm <> 'party_turn_changed' then raise; end if;
  end;

  begin
    update public.party_rooms set active_player_id = guest where id = room;
    raise exception 'A guest wrote directly to the room';
  exception when insufficient_privilege then
    null;
  end;

  perform set_config('request.jwt.claim.sub', host::text, true);
  perform public.pass_party_turn(room, 1);
  if not exists (
    select 1 from public.party_rooms where id = room and turn_number = 2 and active_player_id = guest
  ) then
    raise exception 'The turn did not advance to the guest';
  end if;

  perform set_config('request.jwt.claim.sub', guest::text, true);
  begin
    perform public.pass_party_turn(room, 1);
    raise exception 'A stale turn was accepted';
  exception when raise_exception then
    if sqlerrm <> 'party_turn_changed' then raise; end if;
  end;

  perform public.pass_party_turn(room, 2);
  if not exists (
    select 1 from public.party_rooms where id = room and turn_number = 3 and active_player_id = host
  ) then
    raise exception 'The turn did not wrap back to the host';
  end if;
end;
$$;

set local role anon;
do $$
begin
  if has_function_privilege('public.create_party(uuid,text,text)', 'EXECUTE')
    or has_function_privilege('public.join_party(text,text,text)', 'EXECUTE')
    or has_function_privilege('public.pass_party_turn(uuid,integer)', 'EXECUTE') then
    raise exception 'Party functions are exposed without a session';
  end if;
end;
$$;

rollback;
