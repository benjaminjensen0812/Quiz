begin;
alter function private.open_geography_round(uuid,integer) rename to open_geography_round_before_format_deck;
create function private.open_geography_round(p_room_id uuid,p_round integer)
returns void language plpgsql set search_path='' as $$
declare formats text[]; solo boolean; chosen text;
begin
 select selected_formats,is_solo into formats,solo from private.geography_games where room_id=p_room_id;
 if solo or formats is null or cardinality(formats)=0 then
  perform private.open_geography_round_before_format_deck(p_room_id,p_round);
  return;
 end if;
 chosen:=private.draw_question(p_room_id,'multiplayer-format',formats);
 update private.geography_games set selected_formats=array[chosen] where room_id=p_room_id;
 perform private.open_geography_round_before_format_deck(p_room_id,p_round);
 update private.geography_games set selected_formats=formats where room_id=p_room_id;
end; $$;
revoke all on function private.open_geography_round_before_format_deck(uuid,integer),private.open_geography_round(uuid,integer) from public,anon,authenticated;
commit;
