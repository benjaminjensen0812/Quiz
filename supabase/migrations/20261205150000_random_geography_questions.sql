begin;

-- Draw from the current question pool on each round, including newly added questions.
create or replace function private.open_geography_round_original(p_room_id uuid, p_round integer)
returns void language plpgsql set search_path = '' as $$
declare
  formats text[] := coalesce((select array_agg(v) from unnest((select selected_formats from private.geography_games where room_id = p_room_id)) v where v in ('globe', 'rare-answer')), array['globe', 'rare-answer']);
  question_type text := formats[1 + floor(random() * cardinality(formats))::int];
  chosen text;
begin
  if question_type = 'globe' then
    select country_code into strict chosen from private.globe_targets order by random() limit 1;
    update private.globe_games set country_code = chosen where room_id = p_room_id;
  elsif question_type = 'rare-answer' then
    select id into strict chosen from private.rare_questions where category = 'geografi' order by random() limit 1;
    update private.geography_games set last_question_id = chosen where room_id = p_room_id;
    insert into private.rare_rounds (room_id, round_number, question_id, points)
      values (p_room_id, p_round, chosen, private.rare_points(chosen));
  else
    raise exception 'geography_unknown_format';
  end if;
  update private.globe_players set lat = null, lng = null, distance_m = null, lost_life = false where room_id = p_room_id;
  update public.party_games set quiz_type = question_type, phase = 'guessing', round_number = p_round,
    deadline = clock_timestamp() + interval '30 seconds', revision = revision + 1 where room_id = p_room_id;
end;
$$;

-- Each format has the same chance among the selected formats. Top 10 also draws
-- from the complete current set, independently of previous rounds.
create or replace function private.open_geography_round(p_room_id uuid,p_round integer)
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
 select id into strict q from private.top10_questions order by random() limit 1;
 select p.player_id into strict first_player from public.party_players p join private.globe_players g on g.room_id=p.room_id and g.player_id=p.player_id where p.room_id=p_room_id and g.lives>0 order by p.position limit 1;
 insert into private.top10_rounds(room_id,round_number,question_id,turn_player) values(p_room_id,p_round,q,first_player);
 update private.globe_players set lat=null,lng=null,distance_m=null,lost_life=false where room_id=p_room_id;
 update public.party_games set quiz_type='top10',phase='guessing',round_number=p_round,deadline=clock_timestamp()+case when (select is_solo from private.geography_games where room_id=p_room_id) then interval '100 years' else interval '30 seconds' end,revision=revision+1 where room_id=p_room_id;
end;
$$;
revoke all on function private.open_geography_round_original(uuid,integer), private.open_geography_round(uuid,integer) from public,anon,authenticated;
commit;
