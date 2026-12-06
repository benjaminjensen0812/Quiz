begin;
insert into private.rare_countries (code,name_da,aliases) values ('TZA','Tanzania',array['United Republic of Tanzania']),('MDG','Madagaskar',array['Madagascar']) on conflict (code) do nothing;
create table private.flag_countries (code text primary key, iso text not null);
create table private.flag_rounds (room_id uuid not null references public.party_games(room_id) on delete cascade,round_number integer not null,country text not null references private.flag_countries(code),stage text not null default 'choose',turn_player uuid not null,reveals jsonb not null default '[]',guessed uuid[] not null default '{}',round_winner uuid,primary key(room_id,round_number));
alter table private.flag_countries enable row level security;
alter table private.flag_rounds enable row level security;
revoke all on private.flag_countries,private.flag_rounds from public,anon,authenticated;
insert into private.flag_countries values ('RUS','ru');
insert into private.flag_countries values ('CAN','ca');
insert into private.flag_countries values ('CHN','cn');
insert into private.flag_countries values ('USA','us');
insert into private.flag_countries values ('BRA','br');
insert into private.flag_countries values ('AUS','au');
insert into private.flag_countries values ('IND','in');
insert into private.flag_countries values ('ARG','ar');
insert into private.flag_countries values ('KAZ','kz');
insert into private.flag_countries values ('DZA','dz');
insert into private.flag_countries values ('COD','cd');
insert into private.flag_countries values ('SAU','sa');
insert into private.flag_countries values ('MEX','mx');
insert into private.flag_countries values ('IDN','id');
insert into private.flag_countries values ('SDN','sd');
insert into private.flag_countries values ('LBY','ly');
insert into private.flag_countries values ('IRN','ir');
insert into private.flag_countries values ('MNG','mn');
insert into private.flag_countries values ('PER','pe');
insert into private.flag_countries values ('TCD','td');
insert into private.flag_countries values ('NER','ne');
insert into private.flag_countries values ('AGO','ao');
insert into private.flag_countries values ('MLI','ml');
insert into private.flag_countries values ('ZAF','za');
insert into private.flag_countries values ('COL','co');
insert into private.flag_countries values ('ETH','et');
insert into private.flag_countries values ('BOL','bo');
insert into private.flag_countries values ('MRT','mr');
insert into private.flag_countries values ('EGY','eg');
insert into private.flag_countries values ('TZA','tz');
insert into private.flag_countries values ('NGA','ng');
insert into private.flag_countries values ('VEN','ve');
insert into private.flag_countries values ('PAK','pk');
insert into private.flag_countries values ('NAM','na');
insert into private.flag_countries values ('MOZ','mz');
insert into private.flag_countries values ('TUR','tr');
insert into private.flag_countries values ('CHL','cl');
insert into private.flag_countries values ('ZMB','zm');
insert into private.flag_countries values ('MMR','mm');
insert into private.flag_countries values ('AFG','af');
insert into private.flag_countries values ('SSD','ss');
insert into private.flag_countries values ('SOM','so');
insert into private.flag_countries values ('CAF','cf');
insert into private.flag_countries values ('UKR','ua');
insert into private.flag_countries values ('MDG','mg');
insert into private.flag_countries values ('BWA','bw');
insert into private.flag_countries values ('KEN','ke');
insert into private.flag_countries values ('FRA','fr');
insert into private.flag_countries values ('YEM','ye');
insert into private.flag_countries values ('THA','th');
create or replace function public.start_solo_geography_selected(p_room_id uuid, p_formats text[])
returns uuid language plpgsql security definer set search_path = '' as $$
declare deck text[];
begin
  if p_formats is null or cardinality(p_formats) = 0 or not p_formats <@ array['globe','rare-answer','shortest-route','top10','geoconnections','flag-reveal']::text[] or cardinality(p_formats) <> (select count(distinct x) from unnest(p_formats) x) then raise exception 'solo_invalid_formats'; end if;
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

alter function private.open_geography_round(uuid,integer) rename to open_geography_round_before_flag;
create function private.open_geography_round(p_room_id uuid,p_round integer) returns void language plpgsql set search_path='' as $$
declare formats text[]; solo boolean; country text; first_player uuid;
begin
 select selected_formats,is_solo into formats,solo from private.geography_games where room_id=p_room_id;
 if formats is not null and not ('flag-reveal'=any(formats)) then perform private.open_geography_round_before_flag(p_room_id,p_round);return;end if;
 if random()>=1.0/coalesce(cardinality(formats),6) then
  if formats is not null then update private.geography_games set selected_formats=array_remove(formats,'flag-reveal') where room_id=p_room_id;end if;
  perform private.open_geography_round_before_flag(p_room_id,p_round);
  if formats is not null then update private.geography_games set selected_formats=formats where room_id=p_room_id;end if;return;
 end if;
 select code into strict country from private.flag_countries order by random() limit 1;
 select p.player_id into strict first_player from public.party_players p join private.globe_players g on g.room_id=p.room_id and g.player_id=p.player_id where p.room_id=p_room_id and g.lives>0 order by p.position limit 1;
 insert into private.flag_rounds(room_id,round_number,country,turn_player) values(p_room_id,p_round,country,first_player);
 update private.globe_players set lat=null,lng=null,distance_m=null,lost_life=false where room_id=p_room_id;
 update public.party_games set quiz_type='flag-reveal',phase='guessing',round_number=p_round,deadline=clock_timestamp()+interval '15 seconds',revision=revision+1 where room_id=p_room_id;
end; $$;
alter function public.get_geography_game(uuid) rename to get_geography_game_before_flag;
alter function public.get_geography_game_before_flag(uuid) set schema private;
create function public.get_geography_game(p_room_id uuid) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare game public.party_games%rowtype; rr private.flag_rounds%rowtype;
begin
 if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable';end if;
 select * into game from public.party_games where room_id=p_room_id;
 if not found or game.quiz_type<>'flag-reveal' then return private.get_geography_game_before_flag(p_room_id);end if;
 select * into strict rr from private.flag_rounds where room_id=p_room_id and round_number=game.round_number;
 return jsonb_build_object('type','flag-reveal','phase',game.phase,'round',game.round_number,'deadline',game.deadline,'server_now',clock_timestamp(),'revision',game.revision,'winner_id',game.winner_id,'round_winner',rr.round_winner,'stage',rr.stage,'turn_player',rr.turn_player,'reveals',rr.reveals,'flag_iso',(select iso from private.flag_countries where code=rr.country),'answer',case when game.phase<>'guessing' then (select name_da from private.rare_countries where code=rr.country) end,'players',(select jsonb_agg(jsonb_build_object('id',p.player_id,'name',p.display_name,'lives',g.lives,'lost_life',g.lost_life,'has_guessed',p.player_id=any(rr.guessed)) order by p.position) from public.party_players p join private.globe_players g on g.room_id=p.room_id and g.player_id=p.player_id where p.room_id=p_room_id));
end; $$;
create function private.reveal_flag_circle(p_room uuid,p_round integer,p_x double precision,p_y double precision) returns void language plpgsql set search_path='' as $$
declare radius integer;
begin
 select least(110,45+jsonb_array_length(reveals)*8) into radius from private.flag_rounds where room_id=p_room and round_number=p_round;
 update private.flag_rounds set reveals=reveals||jsonb_build_array(jsonb_build_object('x',p_x,'y',p_y,'r',radius)),stage='countdown',guessed='{}' where room_id=p_room and round_number=p_round;
 update public.party_games set deadline=clock_timestamp()+interval '3 seconds',revision=revision+1 where room_id=p_room;
end; $$;
create function public.reveal_flag_circle(p_room_id uuid,p_round integer,p_x double precision,p_y double precision) returns boolean language plpgsql security definer set search_path='' as $$
declare game public.party_games%rowtype; rr private.flag_rounds%rowtype;
begin
 if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable';end if;
 if p_x is null or p_y is null or p_x not between 0 and 1000 or p_y not between 0 and 600 then raise exception 'globe_bad_coordinates';end if;
 select * into game from public.party_games where room_id=p_room_id for update;
 if not found or game.quiz_type<>'flag-reveal' or game.round_number<>p_round or game.phase<>'guessing' or game.deadline<=clock_timestamp() then raise exception 'globe_round_closed';end if;
 select * into strict rr from private.flag_rounds where room_id=p_room_id and round_number=p_round;
 if rr.stage<>'choose' or rr.turn_player<>auth.uid() then raise exception 'party_turn_changed';end if;
 perform private.reveal_flag_circle(p_room_id,p_round,p_x,p_y);return true;
end; $$;
create function private.next_flag_turn(p_room uuid,p_round integer) returns void language plpgsql set search_path='' as $$
declare player uuid;
begin
 select private.next_quiz_player(p_room,turn_player) into player from private.flag_rounds where room_id=p_room and round_number=p_round;
 update private.flag_rounds set stage='choose',turn_player=player,guessed='{}' where room_id=p_room and round_number=p_round;
 update public.party_games set deadline=clock_timestamp()+interval '15 seconds',revision=revision+1 where room_id=p_room;
end; $$;
-- Accept a single adjacent transposition only when it identifies one country.
create function private.match_flag_answer(p_answer text) returns text language plpgsql stable set search_path='' as $$
declare answer text; value text:=private.rare_normalize(p_answer);
begin
 answer:=case when value in ('sydsudan','southsudan') then 'SSD' else private.match_quiz_answer(p_answer,'country') end;
 if answer is not null or char_length(value)<5 then return answer;end if;
 select min(code) into answer from (
  select distinct c.code from private.rare_countries c cross join lateral unnest(array_prepend(c.name_da,c.aliases)) n(name)
  cross join lateral generate_series(1,char_length(value)-1) i
  where private.rare_normalize(n.name)=substr(value,1,i-1)||substr(value,i+1,1)||substr(value,i,1)||substr(value,i+2)
 ) matches having count(*)=1;
 return answer;
end; $$;
create function public.submit_flag_answer(p_room_id uuid,p_round integer,p_answer text) returns jsonb language plpgsql security definer set search_path='' as $$
declare game public.party_games%rowtype; rr private.flag_rounds%rowtype; answer text; solo boolean; winner uuid;
begin
 if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable';end if;
 if p_answer is null or char_length(btrim(p_answer)) not between 1 and 64 then raise exception 'rare_answer_length';end if;
 select * into game from public.party_games where room_id=p_room_id for update;
 if not found or game.quiz_type<>'flag-reveal' or game.round_number<>p_round or game.phase<>'guessing' or game.deadline<=clock_timestamp() then raise exception 'globe_round_closed';end if;
 select * into strict rr from private.flag_rounds where room_id=p_room_id and round_number=p_round;
 if rr.stage<>'answer' or auth.uid()=any(rr.guessed) then raise exception 'party_turn_changed';end if;
 if not exists(select 1 from private.globe_players where room_id=p_room_id and player_id=auth.uid() and lives>0) then raise exception 'globe_eliminated';end if;
 answer:=private.match_flag_answer(p_answer);
 select is_solo into solo from private.geography_games where room_id=p_room_id;
 if answer=rr.country then
  update private.flag_rounds set round_winner=auth.uid() where room_id=p_room_id and round_number=p_round;
  if not solo then update private.globe_players set lives=lives-1,lost_life=true where room_id=p_room_id and player_id<>auth.uid() and lives>0;end if;
  if not solo and (select count(*) from private.globe_players where room_id=p_room_id and lives>0)=1 then select player_id into winner from private.globe_players where room_id=p_room_id and lives>0;end if;
  update public.party_games set phase=case when winner is null then 'results' else 'finished' end,winner_id=winner,deadline=case when winner is null then clock_timestamp() else null end,revision=revision+1 where room_id=p_room_id;
  return jsonb_build_object('correct',true);
 end if;
 update private.flag_rounds set guessed=array_append(guessed,auth.uid()) where room_id=p_room_id and round_number=p_round returning * into rr;
 if not exists(select 1 from private.globe_players where room_id=p_room_id and lives>0 and not player_id=any(rr.guessed)) then perform private.next_flag_turn(p_room_id,p_round);else update public.party_games set revision=revision+1 where room_id=p_room_id;end if;
 return jsonb_build_object('correct',false);
end; $$;
alter function public.advance_geography_game(uuid,integer,text) rename to advance_geography_game_before_flag;
alter function public.advance_geography_game_before_flag(uuid,integer,text) set schema private;
create function public.advance_geography_game(p_room_id uuid,p_round integer,p_phase text) returns boolean language plpgsql security definer set search_path='' as $$
declare game public.party_games%rowtype; rr private.flag_rounds%rowtype;
begin
 if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable';end if;
 select * into game from public.party_games where room_id=p_room_id for update;
 if not found or game.quiz_type<>'flag-reveal' then return private.advance_geography_game_before_flag(p_room_id,p_round,p_phase);end if;
 if game.round_number<>p_round or game.phase<>p_phase or p_phase<>'guessing' or game.deadline>clock_timestamp() then return false;end if;
 select * into strict rr from private.flag_rounds where room_id=p_room_id and round_number=p_round;
 if rr.stage='choose' then perform private.reveal_flag_circle(p_room_id,p_round,random()*1000,random()*600);
 elsif rr.stage='countdown' then update private.flag_rounds set stage='answer' where room_id=p_room_id and round_number=p_round;update public.party_games set deadline=clock_timestamp()+interval '15 seconds',revision=revision+1 where room_id=p_room_id;
 else perform private.next_flag_turn(p_room_id,p_round);end if;
 return true;
end; $$;
revoke all on function private.open_geography_round_before_flag(uuid,integer),private.open_geography_round(uuid,integer),private.get_geography_game_before_flag(uuid),private.reveal_flag_circle(uuid,integer,double precision,double precision),private.next_flag_turn(uuid,integer),private.match_flag_answer(text),private.advance_geography_game_before_flag(uuid,integer,text),public.get_geography_game(uuid),public.advance_geography_game(uuid,integer,text),public.reveal_flag_circle(uuid,integer,double precision,double precision),public.submit_flag_answer(uuid,integer,text) from public,anon,authenticated;
grant execute on function public.get_geography_game(uuid),public.advance_geography_game(uuid,integer,text),public.reveal_flag_circle(uuid,integer,double precision,double precision),public.submit_flag_answer(uuid,integer,text) to authenticated;
commit;
