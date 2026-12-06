begin;
create table private.geography_draws (room_id uuid not null references public.party_games(room_id) on delete cascade, kind text not null, item text not null, primary key(room_id,kind,item));
alter table private.geography_draws enable row level security;
revoke all on private.geography_draws from public, anon, authenticated;
create function private.draw_question(p_room uuid,p_kind text,p_candidates text[]) returns text language plpgsql set search_path='' as $$
declare chosen text;
begin
 select candidate into chosen from unnest(p_candidates) candidate where not exists(select 1 from private.geography_draws d where d.room_id=p_room and d.kind=p_kind and d.item=candidate) order by random() limit 1;
 if chosen is null then
  delete from private.geography_draws where room_id=p_room and kind=p_kind;
  select candidate into strict chosen from unnest(p_candidates) candidate order by random() limit 1;
 end if;
 insert into private.geography_draws values(p_room,p_kind,chosen);
 return chosen;
end; $$;
revoke all on function private.draw_question(uuid,text,text[]) from public,anon,authenticated;
create or replace function private.open_geography_round_original(p_room_id uuid, p_round integer)
returns void language plpgsql set search_path = '' as $$
declare
  formats text[] := coalesce((select array_agg(v) from unnest((select selected_formats from private.geography_games where room_id = p_room_id)) v where v in ('globe', 'rare-answer')), array['globe', 'rare-answer']);
  question_type text := formats[1 + floor(random() * cardinality(formats))::int];
  chosen text;
begin
  if question_type = 'globe' then
    chosen := private.draw_question(p_room_id,'globe',array(select country_code from private.globe_targets));
    update private.globe_games set country_code = chosen where room_id = p_room_id;
  elsif question_type = 'rare-answer' then
    chosen := private.draw_question(p_room_id,'rare-answer',array(select id from private.rare_questions where category = 'geografi')); 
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
 select p.player_id into strict first_player from public.party_players p join private.globe_players g on g.room_id=p.room_id and g.player_id=p.player_id where p.room_id=p_room_id and g.lives>0 order by p.position limit 1;
 insert into private.top10_rounds(room_id,round_number,question_id,turn_player) values(p_room_id,p_round,q,first_player);
 update private.globe_players set lat=null,lng=null,distance_m=null,lost_life=false where room_id=p_room_id;
 update public.party_games set quiz_type='top10',phase='guessing',round_number=p_round,deadline=clock_timestamp()+case when (select is_solo from private.geography_games where room_id=p_room_id) then interval '100 years' else interval '30 seconds' end,revision=revision+1 where room_id=p_room_id;
end;
$$;
create or replace function private.open_geography_round_before_flag(p_room_id uuid,p_round integer) returns void language plpgsql set search_path='' as $$
declare formats text[]; solo boolean; board integer; first_player uuid; participants uuid[]; cards jsonb;
begin
 select selected_formats,is_solo into formats,solo from private.geography_games where room_id=p_room_id;
 if formats is not null and not ('geoconnections'=any(formats)) then perform private.open_geography_round_before_connections(p_room_id,p_round);return;end if;
 if random() >= 1.0/coalesce(cardinality(formats),5) then
  if formats is not null then update private.geography_games set selected_formats=array_remove(formats,'geoconnections') where room_id=p_room_id;end if;
  perform private.open_geography_round_before_connections(p_room_id,p_round);
  if formats is not null then update private.geography_games set selected_formats=formats where room_id=p_room_id;end if;
  return;
 end if;
 board := private.draw_question(p_room_id,'geoconnections',array(select id::text from private.geoconnection_boards))::integer;
 select array_agg(p.player_id order by p.position) into participants from public.party_players p join private.globe_players g on g.room_id=p.room_id and g.player_id=p.player_id where p.room_id=p_room_id and g.lives>0;
 first_player:=participants[1];
 select jsonb_agg(card order by random()) into cards from private.geoconnection_boards b join private.geoconnection_groups g on g.id=any(b.group_ids) cross join lateral jsonb_array_elements(g.countries) card where b.id=board;
 insert into private.geoconnection_rounds(room_id,round_number,board_id,cards,turn_player,participants) values(p_room_id,p_round,board,cards,first_player,participants);
 update private.globe_players set lat=null,lng=null,distance_m=null,lost_life=false where room_id=p_room_id;
 update public.party_games set quiz_type='geoconnections',phase='guessing',round_number=p_round,deadline=clock_timestamp()+case when solo then interval '100 years' else interval '30 seconds' end,revision=revision+1 where room_id=p_room_id;
end; $$;
create or replace function private.open_geography_round_before_country_reveal(p_room_id uuid,p_round integer) returns void language plpgsql set search_path='' as $$
declare formats text[]; solo boolean; country text; first_player uuid;
begin
 select selected_formats,is_solo into formats,solo from private.geography_games where room_id=p_room_id;
 if formats is not null and not ('flag-reveal'=any(formats)) then perform private.open_geography_round_before_flag(p_room_id,p_round);return;end if;
 if random()>=1.0/coalesce(cardinality(formats),6) then
  if formats is not null then update private.geography_games set selected_formats=array_remove(formats,'flag-reveal') where room_id=p_room_id;end if;
  perform private.open_geography_round_before_flag(p_room_id,p_round);
  if formats is not null then update private.geography_games set selected_formats=formats where room_id=p_room_id;end if;return;
 end if;
 country := private.draw_question(p_room_id,'flag-reveal',array(select code from private.flag_countries));
 select p.player_id into strict first_player from public.party_players p join private.globe_players g on g.room_id=p.room_id and g.player_id=p.player_id where p.room_id=p_room_id and g.lives>0 order by p.position limit 1;
 insert into private.flag_rounds(room_id,round_number,country,turn_player) values(p_room_id,p_round,country,first_player);
 update private.globe_players set lat=null,lng=null,distance_m=null,lost_life=false where room_id=p_room_id;
 update public.party_games set quiz_type='flag-reveal',phase='guessing',round_number=p_round,deadline=clock_timestamp()+interval '15 seconds',revision=revision+1 where room_id=p_room_id;
end; $$;
create or replace function private.open_geography_round_before_dart(p_room_id uuid,p_round integer) returns void language plpgsql set search_path='' as $$
declare formats text[]; selected_country text;
begin
 select selected_formats into formats from private.geography_games where room_id=p_room_id;
 if formats is not null and not ('country-reveal'=any(formats)) then perform private.open_geography_round_before_country_reveal(p_room_id,p_round);return;end if;
 if random()>=1.0/coalesce(cardinality(formats),7) then
  if formats is not null then update private.geography_games set selected_formats=array_remove(formats,'country-reveal') where room_id=p_room_id;end if;
  perform private.open_geography_round_before_country_reveal(p_room_id,p_round);
  if formats is not null then update private.geography_games set selected_formats=formats where room_id=p_room_id;end if;return;
 end if;
 -- En tilfældig verdensdel vælges blandt de lande, der endnu ikke er brugt.
 if not exists(select 1 from private.country_reveal_questions q where not exists(select 1 from private.geography_draws d where d.room_id=p_room_id and d.kind='country-reveal' and d.item=q.code)) then
  delete from private.geography_draws where room_id=p_room_id and kind='country-reveal';
 end if;
 with eligible as (
  select q.code,c.region from private.country_reveal_questions q join private.context_countries c on c.code=q.code
  where not exists(select 1 from private.geography_draws d where d.room_id=p_room_id and d.kind='country-reveal' and d.item=q.code)
 ), regions as (select distinct region from eligible), chosen_region as (select region from regions order by random() limit 1)
 select code into strict selected_country from eligible where region=(select region from chosen_region) order by random() limit 1;
 insert into private.geography_draws values(p_room_id,'country-reveal',selected_country);
 insert into private.country_reveal_rounds(room_id,round_number,country) values(p_room_id,p_round,selected_country);
 update private.globe_players set lat=null,lng=null,distance_m=null,lost_life=false where room_id=p_room_id;
 update public.party_games set quiz_type='country-reveal',phase='guessing',round_number=p_round,deadline=clock_timestamp()+interval '30 seconds',revision=revision+1 where room_id=p_room_id;
end; $$;
create or replace function private.open_geography_round_before_context(p_room_id uuid,p_round integer) returns void language plpgsql set search_path='' as $$
declare formats text[]; selected private.scrambled_countries%rowtype; picked text;
begin
 select selected_formats into formats from private.geography_games where room_id=p_room_id;
 if formats is not null and not ('scrambled'=any(formats)) then perform private.open_geography_round_before_scrambled(p_room_id,p_round);return;end if;
 if random()>=1.0/coalesce(cardinality(formats),9) then
  if formats is not null then update private.geography_games set selected_formats=array_remove(formats,'scrambled') where room_id=p_room_id;end if;
  perform private.open_geography_round_before_scrambled(p_room_id,p_round);
  if formats is not null then update private.geography_games set selected_formats=formats where room_id=p_room_id;end if;return;
 end if;
 picked:=private.draw_question(p_room_id,'scrambled',array(select code from private.scrambled_countries));
 select * into strict selected from private.scrambled_countries where code=picked;
 insert into private.scrambled_rounds(room_id,round_number,country,letters) values(p_room_id,p_round,selected.code,private.scramble_country(selected.letters));
 update private.globe_players set lat=null,lng=null,distance_m=null,lost_life=false where room_id=p_room_id;
 update public.party_games set quiz_type='scrambled',phase='guessing',round_number=p_round,deadline=clock_timestamp()+interval '30 seconds',revision=revision+1 where room_id=p_room_id;
end; $$;
create or replace function private.open_geography_round(p_room_id uuid,p_round integer) returns void language plpgsql set search_path='' as $$
declare formats text[]; v_solo boolean; v_target text; v_first uuid; v_previous uuid; v_end timestamptz; v_ranking jsonb;
begin
 select selected_formats,is_solo into formats,v_solo from private.geography_games where room_id=p_room_id;
 if formats is not null and not ('country-context'=any(formats)) then perform private.open_geography_round_before_context(p_room_id,p_round);return;end if;
 if random()>=1.0/coalesce(cardinality(formats),10) then
  if formats is not null then update private.geography_games set selected_formats=array_remove(formats,'country-context') where room_id=p_room_id;end if;
  perform private.open_geography_round_before_context(p_room_id,p_round);
  if formats is not null then update private.geography_games set selected_formats=formats where room_id=p_room_id;end if;return;
 end if;
 v_target:=private.draw_question(p_room_id,'country-context',array(select c.code from private.context_countries c join private.rare_countries n on n.code=c.code where private.match_flag_answer(n.name_da)=c.code));
 select starting_player into v_previous from private.context_rounds where room_id=p_room_id order by round_number desc limit 1;
 if v_previous is not null then v_first:=private.next_quiz_player(p_room_id,v_previous);end if;
 if v_first is null then select p.player_id into strict v_first from public.party_players p join private.globe_players g on g.room_id=p.room_id and g.player_id=p.player_id where p.room_id=p_room_id and g.lives>0 order by (p.player_id=(select host_id from public.party_rooms where id=p_room_id)) desc,p.position limit 1;end if;
 select jsonb_object_agg(guess_code,jsonb_build_object('rank',rank,'signals',signals)) into strict v_ranking from private.context_rankings where target_code=v_target;
 v_end:=clock_timestamp()+case when v_solo then interval '100 years' else interval '90 seconds' end;
 insert into private.context_rounds(room_id,round_number,target,turn_player,starting_player,round_ends,ranking) values(p_room_id,p_round,v_target,v_first,v_first,v_end,v_ranking);
 update private.globe_players set lat=null,lng=null,distance_m=null,lost_life=false where room_id=p_room_id;
 update public.party_games set quiz_type='country-context',phase='guessing',round_number=p_round,deadline=case when v_solo then v_end else least(v_end,clock_timestamp()+interval '15 seconds') end,revision=revision+1 where room_id=p_room_id;
end; $$;
create or replace function private.open_geography_round_before_scrambled(p_room_id uuid,p_round integer) returns void language plpgsql set search_path='' as $$
declare formats text[]; selected private.dart_targets%rowtype; v_blind boolean; parts text[];
begin
 select selected_formats into formats from private.geography_games where room_id=p_room_id;
 if formats is not null and not ('geography-dart'=any(formats)) then perform private.open_geography_round_before_dart(p_room_id,p_round);return;end if;
 if random()>=1.0/coalesce(cardinality(formats),8) then
  if formats is not null then update private.geography_games set selected_formats=array_remove(formats,'geography-dart') where room_id=p_room_id;end if;
  perform private.open_geography_round_before_dart(p_room_id,p_round);
  if formats is not null then update private.geography_games set selected_formats=formats where room_id=p_room_id;end if;return;
 end if;
 parts:=string_to_array(private.draw_question(p_room_id,'geography-dart',array(
  select region || ':' || target::text || ':' || variant from private.dart_targets cross join unnest(array['open','blind']) variant
  where target between 10000000 and case when variant='blind' then 300000000 else 4000000000 end
 )),':');
 select * into strict selected from private.dart_targets where region=parts[1] and target=parts[2]::bigint;
 v_blind:=parts[3]='blind';
 insert into private.dart_rounds values(p_room_id,p_round,selected.region,selected.target,v_blind);
 insert into private.dart_players(room_id,round_number,player_id) select p_room_id,p_round,player_id from private.globe_players where room_id=p_room_id and lives>0;
 update private.globe_players set lat=null,lng=null,distance_m=null,lost_life=false where room_id=p_room_id;
 update public.party_games set quiz_type='geography-dart',phase='guessing',round_number=p_round,deadline=clock_timestamp()+interval '60 seconds',revision=revision+1 where room_id=p_room_id;
end; $$;
create or replace function private.open_geography_round_before_top10(p_room_id uuid, p_round integer)
returns void language plpgsql set search_path = '' as $$
declare start_code text; end_code text; best text[]; first_player uuid; i integer; pair record; formats text[]; is_single boolean;
begin
  select selected_formats, is_solo into formats, is_single from private.geography_games where room_id = p_room_id;
  if formats is not null and not ('shortest-route' = any(formats)) then
    perform private.open_geography_round_original(p_room_id, p_round);
    return;
  end if;
  if (formats is null and random() >= 1.0 / 3.0) or (formats is not null and random() >= 1.0 / cardinality(formats)) then
    perform private.open_geography_round_original(p_room_id, p_round);
    return;
  end if;
  -- Gennemgå uprøvede landepar i tilfældig rækkefølge og behold reglerne for gyldige ruter.
  for i in 1..2 loop
    best := null;
    for pair in
      select * from (select distinct origin.code as start_code, destination.code as end_code
      from private.route_country_regions origin join private.route_country_regions destination on origin.region=destination.region and origin.code<>destination.code
      join private.globe_map_countries a on a.code=origin.code
      join private.globe_map_countries b on b.code=destination.code
      where exists(select 1 from private.route_borders edge where origin.code in (edge.first_country,edge.second_country))
        and exists(select 1 from private.route_borders edge where destination.code in (edge.first_country,edge.second_country))
        and not exists(select 1 from private.geography_draws d where d.room_id=p_room_id and d.kind='shortest-route' and d.item=origin.code||':'||destination.code)) candidates
      order by random()
    loop
      start_code:=pair.start_code; end_code:=pair.end_code;
      best:=private.route_shortest_path(start_code,end_code);
      exit when cardinality(best) between 3 and 8 and (not is_single or private.route_is_local(best));
      best:=null;
    end loop;
    exit when best is not null;
    delete from private.geography_draws where room_id=p_room_id and kind='shortest-route';
  end loop;
  if best is null then raise exception 'geography_no_route_questions'; end if;
  insert into private.geography_draws values(p_room_id,'shortest-route',start_code||':'||end_code);
  select p.player_id into strict first_player from public.party_players p
    join private.globe_players g on g.room_id=p.room_id and g.player_id=p.player_id
    where p.room_id=p_room_id and g.lives>0 order by p.position limit 1;
  insert into private.route_rounds(room_id,round_number,destination,path,optimum,turn_player)
    values(p_room_id,p_round,end_code,array[start_code],best,first_player);
  update private.globe_players set lat=null,lng=null,distance_m=null,lost_life=false where room_id=p_room_id;
  update public.party_games set quiz_type='shortest-route',phase='guessing',round_number=p_round,
    deadline=clock_timestamp()+interval '100 years',revision=revision+1 where room_id=p_room_id;
end;
$$;
commit;
