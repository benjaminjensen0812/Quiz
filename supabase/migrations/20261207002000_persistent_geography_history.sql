begin;
-- Bevar træk for værten på tværs af kampe og lobbyer; adgang foregår kun gennem spilfunktionerne.
create table private.geography_question_history (
 owner_id uuid not null, kind text not null, item text not null,
 primary key(owner_id,kind,item)
);
alter table private.geography_question_history enable row level security;
revoke all on private.geography_question_history from public,anon,authenticated;
insert into private.geography_question_history(owner_id,kind,item)
 select distinct r.host_id,d.kind,d.item from private.geography_draws d join public.party_rooms r on r.id=d.room_id
 on conflict do nothing;
create or replace function private.draw_question(p_room uuid,p_kind text,p_candidates text[]) returns text language plpgsql set search_path='' as $$
declare chosen text; owner uuid;
begin
 select host_id into strict owner from public.party_rooms where id=p_room;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(owner::text||':'||p_kind,0));
 select candidate into chosen from unnest(p_candidates) candidate where not exists(select 1 from private.geography_question_history d where d.owner_id=owner and d.kind=p_kind and d.item=candidate) order by random() limit 1;
 if chosen is null then
  delete from private.geography_question_history where owner_id=owner and kind=p_kind;
  delete from private.geography_draws where room_id=p_room and kind=p_kind;
  select candidate into strict chosen from unnest(p_candidates) candidate order by random() limit 1;
 end if;
 insert into private.geography_question_history values(owner,p_kind,chosen);
 insert into private.geography_draws values(p_room,p_kind,chosen) on conflict do nothing;
 return chosen;
end; $$;
create or replace function private.open_geography_round_before_dart(p_room_id uuid,p_round integer) returns void language plpgsql set search_path='' as $$
declare formats text[]; selected_country text; owner uuid;
begin
 select selected_formats into formats from private.geography_games where room_id=p_room_id;
 if formats is not null and not ('country-reveal'=any(formats)) then perform private.open_geography_round_before_country_reveal(p_room_id,p_round);return;end if;
 if random()>=1.0/coalesce(cardinality(formats),7) then
  if formats is not null then update private.geography_games set selected_formats=array_remove(formats,'country-reveal') where room_id=p_room_id;end if;
  perform private.open_geography_round_before_country_reveal(p_room_id,p_round);
  if formats is not null then update private.geography_games set selected_formats=formats where room_id=p_room_id;end if;return;
 end if;
 select host_id into strict owner from public.party_rooms where id=p_room_id;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(owner::text||':country-reveal',0));
 -- En tilfældig verdensdel vælges blandt de lande, der endnu ikke er brugt.
 if not exists(select 1 from private.country_reveal_questions q where not exists(select 1 from private.geography_question_history d where d.owner_id=owner and d.kind='country-reveal' and d.item=q.code)) then
  delete from private.geography_question_history where owner_id=owner and kind='country-reveal';
  delete from private.geography_draws where room_id=p_room_id and kind='country-reveal';
 end if;
 with eligible as (
  select q.code,c.region from private.country_reveal_questions q join private.context_countries c on c.code=q.code
  where not exists(select 1 from private.geography_question_history d where d.owner_id=owner and d.kind='country-reveal' and d.item=q.code)
 ), regions as (select distinct region from eligible), chosen_region as (select region from regions order by random() limit 1)
 select code into strict selected_country from eligible where region=(select region from chosen_region) order by random() limit 1;
 insert into private.geography_question_history values(owner,'country-reveal',selected_country);
 insert into private.geography_draws values(p_room_id,'country-reveal',selected_country) on conflict do nothing;
 insert into private.country_reveal_rounds(room_id,round_number,country) values(p_room_id,p_round,selected_country);
 update private.globe_players set lat=null,lng=null,distance_m=null,lost_life=false where room_id=p_room_id;
 update public.party_games set quiz_type='country-reveal',phase='guessing',round_number=p_round,deadline=clock_timestamp()+interval '30 seconds',revision=revision+1 where room_id=p_room_id;
end; $$;
create or replace function private.open_geography_round_before_top10(p_room_id uuid, p_round integer)
returns void language plpgsql set search_path = '' as $$
declare start_code text; end_code text; best text[]; first_player uuid; i integer; pair record; formats text[]; owner uuid; is_single boolean;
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
  select host_id into strict owner from public.party_rooms where id=p_room_id;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(owner::text||':shortest-route',0));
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
        and not exists(select 1 from private.geography_question_history d where d.owner_id=owner and d.kind='shortest-route' and d.item=origin.code||':'||destination.code)) candidates
      order by random()
    loop
      start_code:=pair.start_code; end_code:=pair.end_code;
      best:=private.route_shortest_path(start_code,end_code);
      exit when cardinality(best) between 3 and 8 and (not is_single or private.route_is_local(best));
      best:=null;
    end loop;
    exit when best is not null;
    delete from private.geography_question_history where owner_id=owner and kind='shortest-route';
    delete from private.geography_draws where room_id=p_room_id and kind='shortest-route';
  end loop;
  if best is null then raise exception 'geography_no_route_questions'; end if;
  insert into private.geography_question_history values(owner,'shortest-route',start_code||':'||end_code);
  insert into private.geography_draws values(p_room_id,'shortest-route',start_code||':'||end_code) on conflict do nothing;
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
