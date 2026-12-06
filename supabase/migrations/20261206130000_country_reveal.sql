begin;
create table private.country_reveal_questions (code text primary key, iso text not null, clues text[] not null check(cardinality(clues)=4));
create table private.country_reveal_rounds (room_id uuid not null references public.party_games(room_id) on delete cascade,round_number integer not null,country text not null references private.country_reveal_questions(code),step integer not null default 0 check(step between 0 and 4),primary key(room_id,round_number));
create table private.country_reveal_guesses (room_id uuid not null,round_number integer not null,step integer not null,player_id uuid not null,answer text not null,correct boolean not null,primary key(room_id,round_number,step,player_id),foreign key(room_id,round_number) references private.country_reveal_rounds(room_id,round_number) on delete cascade);
alter table private.country_reveal_questions enable row level security;
alter table private.country_reveal_rounds enable row level security;
alter table private.country_reveal_guesses enable row level security;
revoke all on private.country_reveal_questions,private.country_reveal_rounds,private.country_reveal_guesses from public,anon,authenticated;
insert into private.country_reveal_questions values ('RUS','ru',array['Ligger i Europa og Asien','Landet strækker sig over flere tidszoner','Har grænse til Norge','Hovedstaden begynder med M']);
insert into private.country_reveal_questions values ('CAN','ca',array['Ligger i Nordamerika','Har store områder med skov og tundra','Har landegrænse til USA','Hovedstaden begynder med O']);
insert into private.country_reveal_questions values ('CHN','cn',array['Ligger i Asien','Landet har store ørkenområder','Har landegrænse til Mongoliet','Hovedstaden begynder med B']);
insert into private.country_reveal_questions values ('USA','us',array['Ligger i Nordamerika','Landet består af 50 delstater','Har landegrænse til Canada','Hovedstaden begynder med W']);
insert into private.country_reveal_questions values ('BRA','br',array['Ligger i Sydamerika','Portugisisk er officielt sprog','Har landegrænse til Colombia','Hovedstaden begynder med B']);
insert into private.country_reveal_questions values ('AUS','au',array['Ligger i Oceanien','Landet er også et kontinent','Har kyst ved Det Indiske Ocean','Hovedstaden begynder med C']);
insert into private.country_reveal_questions values ('IND','in',array['Ligger i Asien','Landet ligger på et stort subkontinent','Har landegrænse til Nepal','Hovedstaden begynder med N']);
insert into private.country_reveal_questions values ('ARG','ar',array['Ligger i Sydamerika','Landet strækker sig langt mod syd','Har landegrænse til Chile','Hovedstaden begynder med B']);
insert into private.country_reveal_questions values ('KAZ','kz',array['Ligger i Centralasien','Landet har ingen kyst til verdenshavene','Har landegrænse til Rusland','Hovedstaden begynder med A']);
insert into private.country_reveal_questions values ('DZA','dz',array['Ligger i Afrika','En stor del af landet ligger i Sahara','Har kyst ved Middelhavet','Hovedstaden begynder med A']);
insert into private.country_reveal_questions values ('COD','cd',array['Ligger i Afrika','Ækvator passerer gennem landet','Har kyst ved Atlanterhavet','Hovedstaden begynder med K']);
insert into private.country_reveal_questions values ('SAU','sa',array['Ligger i Asien','Arabisk er officielt sprog','Har kyst ved Det Røde Hav','Hovedstaden begynder med R']);
insert into private.country_reveal_questions values ('MEX','mx',array['Ligger i Nordamerika','Spansk er hovedsprog','Har landegrænse til USA','Hovedstaden begynder med M']);
insert into private.country_reveal_questions values ('IDN','id',array['Ligger i Asien','Landet består af mange øer','Har landegrænse til Papua Ny Guinea','Hovedstaden begynder med J']);
insert into private.country_reveal_questions values ('SDN','sd',array['Ligger i Afrika','Nilen løber gennem landet','Har kyst ved Det Røde Hav','Hovedstaden begynder med K']);
insert into private.country_reveal_questions values ('LBY','ly',array['Ligger i Afrika','En stor del af landet ligger i Sahara','Har kyst ved Middelhavet','Hovedstaden begynder med T']);
insert into private.country_reveal_questions values ('IRN','ir',array['Ligger i Asien','Persisk er officielt sprog','Har kyst ved Det Kaspiske Hav','Hovedstaden begynder med T']);
insert into private.country_reveal_questions values ('MNG','mn',array['Ligger i Asien','Landet har store steppeområder','Har landegrænse til Kina','Hovedstaden begynder med U']);
insert into private.country_reveal_questions values ('PER','pe',array['Ligger i Sydamerika','Andesbjergene strækker sig gennem landet','Har kyst ved Stillehavet','Hovedstaden begynder med L']);
insert into private.country_reveal_questions values ('TCD','td',array['Ligger i Afrika','Landet har ingen kyst til havet','Har landegrænse til Niger','Hovedstaden begynder med N']);
create or replace function public.set_geography_party_formats(p_room_id uuid,p_formats text[]) returns boolean language plpgsql security definer set search_path='' as $$
begin
 if p_formats is null or cardinality(p_formats)=0 or not p_formats <@ array['globe','rare-answer','shortest-route','top10','geoconnections','flag-reveal','country-reveal']::text[] or cardinality(p_formats)<>(select count(distinct x) from unnest(p_formats) x) then raise exception 'solo_invalid_formats';end if;
 perform 1 from public.party_rooms where id=p_room_id and host_id=auth.uid() and category='geografi' for update;
 if not found then raise exception 'geography_host_required';end if;
 if exists(select 1 from public.party_games where room_id=p_room_id) then raise exception 'globe_game_in_progress';end if;
 update public.party_rooms set selected_formats=p_formats where id=p_room_id;return true;
end; $$;
create or replace function public.start_solo_geography_selected(p_room_id uuid, p_formats text[])
returns uuid language plpgsql security definer set search_path = '' as $$
declare deck text[];
begin
  if p_formats is null or cardinality(p_formats) = 0 or not p_formats <@ array['globe','rare-answer','shortest-route','top10','geoconnections','flag-reveal','country-reveal']::text[] or cardinality(p_formats) <> (select count(distinct x) from unnest(p_formats) x) then raise exception 'solo_invalid_formats'; end if;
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

alter table public.party_rooms alter column selected_formats set default array['globe','rare-answer','shortest-route','top10','geoconnections','flag-reveal','country-reveal'];
alter function private.open_geography_round(uuid,integer) rename to open_geography_round_before_country_reveal;
create function private.open_geography_round(p_room_id uuid,p_round integer) returns void language plpgsql set search_path='' as $$
declare formats text[]; selected_country text;
begin
 select selected_formats into formats from private.geography_games where room_id=p_room_id;
 if formats is not null and not ('country-reveal'=any(formats)) then perform private.open_geography_round_before_country_reveal(p_room_id,p_round);return;end if;
 if random()>=1.0/coalesce(cardinality(formats),7) then
  if formats is not null then update private.geography_games set selected_formats=array_remove(formats,'country-reveal') where room_id=p_room_id;end if;
  perform private.open_geography_round_before_country_reveal(p_room_id,p_round);
  if formats is not null then update private.geography_games set selected_formats=formats where room_id=p_room_id;end if;return;
 end if;
 select code into strict selected_country from private.country_reveal_questions order by random() limit 1;
 insert into private.country_reveal_rounds(room_id,round_number,country) values(p_room_id,p_round,selected_country);
 update private.globe_players set lat=null,lng=null,distance_m=null,lost_life=false where room_id=p_room_id;
 update public.party_games set quiz_type='country-reveal',phase='guessing',round_number=p_round,deadline=clock_timestamp()+interval '30 seconds',revision=revision+1 where room_id=p_room_id;
end; $$;
alter function public.get_geography_game(uuid) rename to get_geography_game_before_country_reveal;
alter function public.get_geography_game_before_country_reveal(uuid) set schema private;
create function public.get_geography_game(p_room_id uuid) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare game public.party_games%rowtype; rr private.country_reveal_rounds%rowtype; question private.country_reveal_questions%rowtype; solo boolean;
begin
 if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable';end if;
 select * into game from public.party_games where room_id=p_room_id;
 if not found or game.quiz_type<>'country-reveal' then return private.get_geography_game_before_country_reveal(p_room_id);end if;
 select * into strict rr from private.country_reveal_rounds where room_id=p_room_id and round_number=game.round_number;
 select * into strict question from private.country_reveal_questions where code=rr.country;
 select is_solo into solo from private.geography_games where room_id=p_room_id;
 return jsonb_build_object('type','country-reveal','phase',game.phase,'round',game.round_number,'deadline',game.deadline,'server_now',clock_timestamp(),'revision',game.revision,'winner_id',game.winner_id,'step',rr.step,'outline_code',rr.country,'clues',to_jsonb(question.clues[1:rr.step]),'solo',solo,
 'answer',case when game.phase<>'guessing' then (select name_da from private.rare_countries where code=rr.country) end,'flag_iso',case when game.phase<>'guessing' then question.iso end,
 'players',(select jsonb_agg(jsonb_build_object('id',p.player_id,'name',p.display_name,'lives',g.lives,'lost_life',g.lost_life,'locked',guess.player_id is not null,'correct',case when game.phase<>'guessing' then coalesce(guess.correct,false) end,'answer',case when game.phase<>'guessing' then guess.answer end) order by p.position) from public.party_players p join private.globe_players g on g.room_id=p.room_id and g.player_id=p.player_id left join private.country_reveal_guesses guess on guess.room_id=p.room_id and guess.round_number=game.round_number and guess.step=rr.step and guess.player_id=p.player_id where p.room_id=p_room_id));
end; $$;
create function private.close_country_reveal_step(p_room uuid,p_round integer) returns void language plpgsql set search_path='' as $$
declare rr private.country_reveal_rounds%rowtype; correct_count integer; solo boolean; winner uuid;
begin
 select * into strict rr from private.country_reveal_rounds where room_id=p_room and round_number=p_round;
 select count(*) into correct_count from private.country_reveal_guesses where room_id=p_room and round_number=p_round and step=rr.step and correct;
 select is_solo into solo from private.geography_games where room_id=p_room;
 if correct_count>0 or rr.step=4 then
  if correct_count>0 and not solo then
   update private.globe_players gp set lives=gp.lives-1,lost_life=true where gp.room_id=p_room and gp.lives>0 and not exists(select 1 from private.country_reveal_guesses g where g.room_id=p_room and g.round_number=p_round and g.step=rr.step and g.player_id=gp.player_id and g.correct);
  end if;
  if not solo and (select count(*) from private.globe_players where room_id=p_room and lives>0)=1 then select player_id into winner from private.globe_players where room_id=p_room and lives>0;end if;
  update public.party_games set phase=case when winner is null then 'results' else 'finished' end,winner_id=winner,deadline=case when winner is null then clock_timestamp() else null end,revision=revision+1 where room_id=p_room;
 else
  update private.country_reveal_rounds set step=step+1 where room_id=p_room and round_number=p_round;
  update public.party_games set deadline=clock_timestamp()+interval '30 seconds',revision=revision+1 where room_id=p_room;
 end if;
end; $$;
create function public.submit_country_reveal_answer(p_room_id uuid,p_round integer,p_step integer,p_answer text) returns boolean language plpgsql security definer set search_path='' as $$
declare game public.party_games%rowtype; rr private.country_reveal_rounds%rowtype; answer text;
begin
 if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable';end if;
 if p_answer is null or char_length(btrim(p_answer)) not between 1 and 64 then raise exception 'rare_answer_length';end if;
 select * into game from public.party_games where room_id=p_room_id for update;
 if not found or game.quiz_type<>'country-reveal' or game.round_number<>p_round or game.phase<>'guessing' or game.deadline<=clock_timestamp() then raise exception 'globe_round_closed';end if;
 select * into strict rr from private.country_reveal_rounds where room_id=p_room_id and round_number=p_round;
 if rr.step<>p_step then raise exception 'globe_round_closed';end if;
 if not exists(select 1 from private.globe_players where room_id=p_room_id and player_id=auth.uid() and lives>0) then raise exception 'globe_eliminated';end if;
 if exists(select 1 from private.country_reveal_guesses where room_id=p_room_id and round_number=p_round and step=p_step and player_id=auth.uid()) then raise exception 'globe_guess_locked';end if;
 answer:=private.match_flag_answer(p_answer);
 insert into private.country_reveal_guesses values(p_room_id,p_round,p_step,auth.uid(),btrim(p_answer),coalesce(answer=rr.country,false));
 if not exists(select 1 from private.globe_players p where p.room_id=p_room_id and p.lives>0 and not exists(select 1 from private.country_reveal_guesses g where g.room_id=p_room_id and g.round_number=p_round and g.step=p_step and g.player_id=p.player_id)) then
  perform private.close_country_reveal_step(p_room_id,p_round);
 else update public.party_games set revision=revision+1 where room_id=p_room_id;end if;
 return true;
end; $$;
alter function public.advance_geography_game(uuid,integer,text) rename to advance_geography_game_before_country_reveal;
alter function public.advance_geography_game_before_country_reveal(uuid,integer,text) set schema private;
create function public.advance_geography_game(p_room_id uuid,p_round integer,p_phase text) returns boolean language plpgsql security definer set search_path='' as $$
declare game public.party_games%rowtype;
begin
 if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable';end if;
 select * into game from public.party_games where room_id=p_room_id for update;
 if not found or game.quiz_type<>'country-reveal' then return private.advance_geography_game_before_country_reveal(p_room_id,p_round,p_phase);end if;
 if game.round_number<>p_round or game.phase<>p_phase or p_phase<>'guessing' or game.deadline>clock_timestamp() then return false;end if;
 perform private.close_country_reveal_step(p_room_id,p_round);return true;
end; $$;
revoke all on function private.open_geography_round_before_country_reveal(uuid,integer),private.open_geography_round(uuid,integer),private.get_geography_game_before_country_reveal(uuid),private.close_country_reveal_step(uuid,integer),private.advance_geography_game_before_country_reveal(uuid,integer,text),public.get_geography_game(uuid),public.advance_geography_game(uuid,integer,text),public.submit_country_reveal_answer(uuid,integer,integer,text) from public,anon,authenticated;
grant execute on function public.get_geography_game(uuid),public.advance_geography_game(uuid,integer,text),public.submit_country_reveal_answer(uuid,integer,integer,text) to authenticated;
commit;
