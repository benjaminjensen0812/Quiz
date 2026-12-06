begin;
do $$
declare
  host uuid := gen_random_uuid(); guest uuid := gen_random_uuid();
  fresh uuid := gen_random_uuid(); old_room uuid := gen_random_uuid(); code text;
begin
  perform set_config('request.jwt.claim.sub', host::text, true);
  perform public.create_geography_party(fresh, 'Vært', true);
  perform public.create_geography_party(old_room, 'Vært', true);
  update public.party_rooms set created_at = now() - interval '61 minutes' where id = old_room;
  select invite_code into code from public.party_rooms where id = old_room;

  perform set_config('request.jwt.claim.sub', guest::text, true);
  if not exists (select 1 from public.list_open_geography_parties() where room_id = fresh)
    or exists (select 1 from public.list_open_geography_parties() where room_id = old_room) then
    raise exception 'Open party list has the wrong expiry';
  end if;
  begin
    perform public.join_party('geografi', code, 'Gæst');
    raise exception 'Expired party accepted a new player';
  exception when raise_exception then
    if sqlerrm <> 'party_expired' then raise; end if;
  end;
  begin
    perform public.join_open_geography_party(old_room, 'Gæst');
    raise exception 'Expired open party accepted a new player';
  exception when raise_exception then
    if sqlerrm <> 'party_expired' then raise; end if;
  end;
  perform public.join_open_geography_party(fresh, 'Gæst');

  perform set_config('request.jwt.claim.sub', host::text, true);
  if public.join_party('geografi', code, 'Vært') <> old_room then
    raise exception 'Existing player cannot return';
  end if;
end;
$$;
rollback;
