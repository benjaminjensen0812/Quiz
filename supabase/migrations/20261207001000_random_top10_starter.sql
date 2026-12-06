begin;
create or replace function private.open_geography_round_before_connections(p_room_id uuid,p_round integer)
returns void language plpgsql set search_path='' as $$
declare formats text[]; q text; first_player uuid;
begin
 select selected_formats into formats from private.geography_games where room_id=p_room_id;
 if formats is not null and not ('top10'=any(formats)) then perform private.open_geography_round_before_top10(p_room_id,p_round); return; end if;
 if random() >= 1.0 / coalesce(cardinality(formats),4) then
  if formats is not null then update private.geography_games set selected_formats=array_remove(formats,'top10') where room_id=p_room_id; end if;
  perform private.open_geography_round_before_top10(p_room_id,p_round);
  if formats is not null then update private.geography_games set selected_formats=formats where room_id=p_room_id; end if;
  return;
 end if;
 q := private.draw_question(p_room_id,'top10',array(select id from private.top10_questions));
 select p.player_id into strict first_player from public.party_players p join private.globe_players g on g.room_id=p.room_id and g.player_id=p.player_id where p.room_id=p_room_id and g.lives>0 order by random() limit 1;
 insert into private.top10_rounds(room_id,round_number,question_id,turn_player) values(p_room_id,p_round,q,first_player);
 update private.globe_players set lat=null,lng=null,distance_m=null,lost_life=false where room_id=p_room_id;
 update public.party_games set quiz_type='top10',phase='guessing',round_number=p_round,deadline=clock_timestamp()+case when (select is_solo from private.geography_games where room_id=p_room_id) then interval '100 years' else interval '30 seconds' end,revision=revision+1 where room_id=p_room_id;
end;
$$;
commit;
