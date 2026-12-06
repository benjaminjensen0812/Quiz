begin;
-- Use the Danish country display name, while rejecting collisions against any
-- accepted alias belonging to another country (including Danish aliases).
create function private.scrambled_letters(p_name text) returns text language sql immutable set search_path='' as $$
 select regexp_replace(upper(p_name),'[[:space:][:punct:]]','','g');
$$;
create function private.scrambled_signature(p_name text) returns text language sql immutable set search_path='' as $$
 select coalesce(string_agg(ch,'' order by ch),'') from regexp_split_to_table(private.scrambled_letters(p_name),'') ch;
$$;
create table private.scrambled_countries (code text primary key references private.rare_countries(code), letters text not null);
with variants as (
 select c.code,private.scrambled_signature(n.name) signature
 from private.rare_countries c cross join lateral unnest(array_prepend(c.name_da,c.aliases)) n(name)
 -- Compare with every recognised country alias, including additional territories.
 -- Candidate countries remain limited to the project’s main land list.
 union
 select c.code,private.scrambled_signature(c.name_da) from private.globe_map_countries c
), canonical as (
 select c.code,private.scrambled_letters(c.name_da) letters,private.scrambled_signature(c.name_da) signature
 from private.rare_countries c where c.code in ('AFG','ALB','DZA','AND','AGO','ATG','ARG','ARM','AUS','AUT','AZE','BHS','BHR','BGD','BRB','BLR','BEL','BLZ','BEN','BTN','BOL','BIH','BWA','BRA','BRN','BGR','BFA','BDI','CPV','KHM','CMR','CAN','CAF','TCD','CHL','CHN','COL','COM','COG','CRI','HRV','CUB','CYP','CZE','PRK','COD','DNK','DJI','DMA','DOM','ECU','EGY','SLV','GNQ','ERI','EST','SWZ','ETH','FJI','FIN','FRA','GAB','GMB','GEO','DEU','GHA','GRC','GRD','GTM','GIN','GNB','GUY','HTI','VAT','HND','HUN','ISL','IND','IDN','IRN','IRQ','IRL','ISR','ITA','CIV','JAM','JPN','JOR','KAZ','KEN','KIR','KWT','KGZ','LAO','LVA','LBN','LSO','LBR','LBY','LIE','LTU','LUX','MDG','MWI','MYS','MDV','MLI','MLT','MHL','MRT','MUS','MEX','FSM','MCO','MNG','MNE','MAR','MOZ','MMR','NAM','NRU','NPL','NLD','NZL','NIC','NER','NGA','MKD','NOR','OMN','PAK','PLW','PAN','PNG','PRY','PER','PHL','POL','PRT','QAT','KOR','MDA','ROU','RUS','RWA','KNA','LCA','VCT','WSM','SMR','STP','SAU','SEN','SRB','SYC','SLE','SGP','SVK','SVN','SLB','SOM','ZAF','SSD','ESP','LKA','PSE','SDN','SUR','SWE','CHE','SYR','TJK','THA','TLS','TGO','TON','TTO','TUN','TUR','TKM','TUV','UGA','UKR','ARE','GBR','TZA','USA','URY','UZB','VUT','VEN','VNM','YEM','ZMB','ZWE')
)
insert into private.scrambled_countries(code,letters)
select c.code,c.letters from canonical c
where char_length(c.letters)>=2
 and 4 * (char_length(c.letters) - (select max(f.frequency) from (select count(*) frequency from regexp_split_to_table(c.letters,'') letter group by letter) f)) >= char_length(c.letters)
 and not exists(select 1 from variants v where v.signature=c.signature and v.code<>c.code);

create table private.scrambled_rounds (
 room_id uuid not null references public.party_games(room_id) on delete cascade,
 round_number integer not null,
 country text not null references private.scrambled_countries(code),
 letters text not null,
 round_winner uuid,
 primary key(room_id,round_number)
);
revoke all on private.scrambled_countries,private.scrambled_rounds from public,anon,authenticated;

create function private.scramble_country(p_letters text) returns text language plpgsql volatile set search_path='' as $$
declare scrambled text; changes integer; attempt integer;
begin
 for attempt in 1..256 loop
  select string_agg(substr(p_letters,n,1),'' order by random()) into scrambled from generate_series(1,char_length(p_letters)) n;
  select count(*) into changes from generate_series(1,char_length(p_letters)) n where substr(p_letters,n,1)<>substr(scrambled,n,1);
  if changes*2>=char_length(p_letters) then return scrambled;end if;
 end loop;
 raise exception 'scrambled_shuffle_unavailable';
end; $$;
create or replace function public.set_geography_party_formats(p_room_id uuid,p_formats text[]) returns boolean language plpgsql security definer set search_path='' as $$
begin
 if p_formats is null or cardinality(p_formats)=0 or not p_formats <@ array['globe','rare-answer','shortest-route','top10','geoconnections','flag-reveal','country-reveal','geography-dart','scrambled']::text[] or cardinality(p_formats)<>(select count(distinct x) from unnest(p_formats) x) then raise exception 'solo_invalid_formats';end if;
 perform 1 from public.party_rooms where id=p_room_id and host_id=auth.uid() and category='geografi' for update;
 if not found then raise exception 'geography_host_required';end if;
 if exists(select 1 from public.party_games where room_id=p_room_id) then raise exception 'globe_game_in_progress';end if;
 update public.party_rooms set selected_formats=p_formats where id=p_room_id;return true;
end; $$;
create or replace function public.start_solo_geography_selected(p_room_id uuid, p_formats text[])
returns uuid language plpgsql security definer set search_path = '' as $$
declare deck text[];
begin
  if p_formats is null or cardinality(p_formats) = 0 or not p_formats <@ array['globe','rare-answer','shortest-route','top10','geoconnections','flag-reveal','country-reveal','geography-dart','scrambled']::text[] or cardinality(p_formats) <> (select count(distinct x) from unnest(p_formats) x) then raise exception 'solo_invalid_formats'; end if;
  if exists (select 1 from public.party_rooms where id = p_room_id) then
    if exists (select 1 from private.geography_games g join public.party_rooms r on r.id = g.room_id
      where g.room_id = p_room_id and g.is_solo and r.host_id = auth.uid() and g.selected_formats = p_formats) then return p_room_id; end if;
    raise exception 'party_room_unavailable';
  end if;
  perform public.create_party(p_room_id, 'geografi', 'Dig');
  insert into public.party_games (room_id, quiz_type, round_number, phase, deadline)
    values (p_room_id, 'globe', 1, 'guessing', clock_timestamp() + interval '30 seconds');
  insert into private.geography_games (room_id, is_solo, country_selection_from_round, selected_formats)
    values (p_room_id, true, 1, p_formats);
  deck := private.globe_deck(null);
  insert into private.globe_games (room_id, country_code, remaining) values (p_room_id, deck[1], deck);
  insert into private.globe_players (room_id, player_id) values (p_room_id, auth.uid());
  perform private.open_geography_round(p_room_id, 1);
  return p_room_id;
end;
$$;

alter table public.party_rooms alter column selected_formats set default array['globe','rare-answer','shortest-route','top10','geoconnections','flag-reveal','country-reveal','geography-dart','scrambled'];
alter function private.open_geography_round(uuid,integer) rename to open_geography_round_before_scrambled;
create function private.open_geography_round(p_room_id uuid,p_round integer) returns void language plpgsql set search_path='' as $$
declare formats text[]; selected private.scrambled_countries%rowtype;
begin
 select selected_formats into formats from private.geography_games where room_id=p_room_id;
 if formats is not null and not ('scrambled'=any(formats)) then perform private.open_geography_round_before_scrambled(p_room_id,p_round);return;end if;
 if random()>=1.0/coalesce(cardinality(formats),9) then
  if formats is not null then update private.geography_games set selected_formats=array_remove(formats,'scrambled') where room_id=p_room_id;end if;
  perform private.open_geography_round_before_scrambled(p_room_id,p_round);
  if formats is not null then update private.geography_games set selected_formats=formats where room_id=p_room_id;end if;return;
 end if;
 select * into strict selected from private.scrambled_countries c
 where not exists(select 1 from private.scrambled_rounds r where r.room_id=p_room_id and r.round_number>=p_round-10 and r.country=c.code)
 order by random() limit 1;
 insert into private.scrambled_rounds(room_id,round_number,country,letters) values(p_room_id,p_round,selected.code,private.scramble_country(selected.letters));
 update private.globe_players set lat=null,lng=null,distance_m=null,lost_life=false where room_id=p_room_id;
 update public.party_games set quiz_type='scrambled',phase='guessing',round_number=p_round,deadline=clock_timestamp()+interval '30 seconds',revision=revision+1 where room_id=p_room_id;
end; $$;

alter function public.get_geography_game(uuid) rename to get_geography_game_before_scrambled;
alter function public.get_geography_game_before_scrambled(uuid) set schema private;
create function public.get_geography_game(p_room_id uuid) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare game public.party_games%rowtype; rr private.scrambled_rounds%rowtype; solo boolean;
begin
 if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable';end if;
 select * into game from public.party_games where room_id=p_room_id;
 if not found or game.quiz_type<>'scrambled' then return private.get_geography_game_before_scrambled(p_room_id);end if;
 select * into strict rr from private.scrambled_rounds where room_id=p_room_id and round_number=game.round_number;
 select is_solo into solo from private.geography_games where room_id=p_room_id;
 return jsonb_build_object('type','scrambled','phase',game.phase,'round',game.round_number,'deadline',game.deadline,'server_now',clock_timestamp(),'revision',game.revision,'winner_id',game.winner_id,'round_winner',rr.round_winner,'letters',rr.letters,'solo',solo,
 'answer',case when game.phase<>'guessing' then (select name_da from private.rare_countries where code=rr.country) end,
 'players',(select jsonb_agg(jsonb_build_object('id',p.player_id,'name',p.display_name,'lives',g.lives,'lost_life',g.lost_life) order by p.position) from public.party_players p join private.globe_players g on g.room_id=p.room_id and g.player_id=p.player_id where p.room_id=p_room_id));
end; $$;

create function public.submit_scrambled_answer(p_room_id uuid,p_round integer,p_answer text) returns boolean language plpgsql security definer set search_path='' as $$
declare game public.party_games%rowtype; rr private.scrambled_rounds%rowtype; solo boolean; answer text; winner uuid;
begin
 if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable';end if;
 if p_answer is null or char_length(btrim(p_answer)) not between 1 and 64 then raise exception 'rare_answer_length';end if;
 select * into game from public.party_games where room_id=p_room_id for update;
 if not found or game.quiz_type<>'scrambled' or game.round_number<>p_round or game.phase<>'guessing' or game.deadline<=clock_timestamp() then raise exception 'globe_round_closed';end if;
 if not exists(select 1 from private.globe_players where room_id=p_room_id and player_id=auth.uid() and lives>0) then raise exception 'globe_eliminated';end if;
 select * into strict rr from private.scrambled_rounds where room_id=p_room_id and round_number=p_round;
 answer:=private.match_flag_answer(p_answer);
 if answer is distinct from rr.country then return false;end if;
 select is_solo into solo from private.geography_games where room_id=p_room_id;
 update private.scrambled_rounds set round_winner=auth.uid() where room_id=p_room_id and round_number=p_round;
 if not solo then
  update private.globe_players set lives=lives-1,lost_life=true where room_id=p_room_id and player_id<>auth.uid() and lives>0;
  if (select count(*) from private.globe_players where room_id=p_room_id and lives>0)=1 then select player_id into winner from private.globe_players where room_id=p_room_id and lives>0;end if;
 end if;
 update public.party_games set phase=case when winner is null then 'results' else 'finished' end,winner_id=winner,deadline=case when winner is null then clock_timestamp() else null end,revision=revision+1 where room_id=p_room_id;
 return true;
end; $$;

alter function public.advance_geography_game(uuid,integer,text) rename to advance_geography_game_before_scrambled;
alter function public.advance_geography_game_before_scrambled(uuid,integer,text) set schema private;
create function public.advance_geography_game(p_room_id uuid,p_round integer,p_phase text) returns boolean language plpgsql security definer set search_path='' as $$
declare game public.party_games%rowtype;
begin
 if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable';end if;
 select * into game from public.party_games where room_id=p_room_id for update;
 if not found or game.quiz_type<>'scrambled' then return private.advance_geography_game_before_scrambled(p_room_id,p_round,p_phase);end if;
 if game.round_number<>p_round or game.phase<>p_phase or p_phase<>'guessing' or game.deadline>clock_timestamp() then return false;end if;
 update public.party_games set phase='results',deadline=clock_timestamp(),revision=revision+1 where room_id=p_room_id;return true;
end; $$;
revoke all on function private.scrambled_letters(text),private.scrambled_signature(text),private.scramble_country(text),private.open_geography_round_before_scrambled(uuid,integer),private.open_geography_round(uuid,integer),private.get_geography_game_before_scrambled(uuid),private.advance_geography_game_before_scrambled(uuid,integer,text),public.get_geography_game(uuid),public.advance_geography_game(uuid,integer,text),public.submit_scrambled_answer(uuid,integer,text) from public,anon,authenticated;
grant execute on function public.get_geography_game(uuid),public.advance_geography_game(uuid,integer,text),public.submit_scrambled_answer(uuid,integer,text) to authenticated;
commit;
