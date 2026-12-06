begin;
alter table private.flag_rounds add column give_up_votes uuid[] not null default '{}';
create or replace function public.get_geography_game(p_room_id uuid) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare game public.party_games%rowtype; rr private.flag_rounds%rowtype;
begin
 if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable';end if;
 select * into game from public.party_games where room_id=p_room_id;
 if not found or game.quiz_type<>'flag-reveal' then return private.get_geography_game_before_flag(p_room_id);end if;
 select * into strict rr from private.flag_rounds where room_id=p_room_id and round_number=game.round_number;
 return jsonb_build_object('type','flag-reveal','phase',game.phase,'round',game.round_number,'deadline',game.deadline,'server_now',clock_timestamp(),'revision',game.revision,'winner_id',game.winner_id,'round_winner',rr.round_winner,'give_up_votes',to_jsonb(rr.give_up_votes),'stage',rr.stage,'turn_player',rr.turn_player,'reveals',rr.reveals,'flag_iso',(select iso from private.flag_countries where code=rr.country),'answer',case when game.phase<>'guessing' then (select name_da from private.rare_countries where code=rr.country) end,'players',(select jsonb_agg(jsonb_build_object('id',p.player_id,'name',p.display_name,'lives',g.lives,'lost_life',g.lost_life,'has_guessed',p.player_id=any(rr.guessed),'gave_up',p.player_id=any(rr.give_up_votes)) order by p.position) from public.party_players p join private.globe_players g on g.room_id=p.room_id and g.player_id=p.player_id where p.room_id=p_room_id));
end; $$;
create or replace function private.next_flag_turn(p_room uuid,p_round integer) returns void language plpgsql set search_path='' as $$
declare player uuid;
begin
 select private.next_quiz_player(p_room,turn_player,give_up_votes) into player from private.flag_rounds where room_id=p_room and round_number=p_round;
 update private.flag_rounds set stage='choose',turn_player=player,guessed='{}' where room_id=p_room and round_number=p_round;
 update public.party_games set deadline=clock_timestamp()+interval '15 seconds',revision=revision+1 where room_id=p_room;
end; $$;
create or replace function public.submit_flag_answer(p_room_id uuid,p_round integer,p_answer text) returns jsonb language plpgsql security definer set search_path='' as $$
declare game public.party_games%rowtype; rr private.flag_rounds%rowtype; answer text; solo boolean; winner uuid;
begin
 if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable';end if;
 if p_answer is null or char_length(btrim(p_answer)) not between 1 and 64 then raise exception 'rare_answer_length';end if;
 select * into game from public.party_games where room_id=p_room_id for update;
 if not found or game.quiz_type<>'flag-reveal' or game.round_number<>p_round or game.phase<>'guessing' or game.deadline<=clock_timestamp() then raise exception 'globe_round_closed';end if;
 select * into strict rr from private.flag_rounds where room_id=p_room_id and round_number=p_round;
 if rr.stage<>'answer' or auth.uid()=any(rr.guessed) or auth.uid()=any(rr.give_up_votes) then raise exception 'party_turn_changed';end if;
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
 if not exists(select 1 from private.globe_players where room_id=p_room_id and lives>0 and not player_id=any(rr.guessed) and not player_id=any(rr.give_up_votes)) then perform private.next_flag_turn(p_room_id,p_round);else update public.party_games set revision=revision+1 where room_id=p_room_id;end if;
 return jsonb_build_object('correct',false);
end; $$;
create function public.give_up_flag_round(p_room_id uuid,p_round integer) returns boolean language plpgsql security definer set search_path='' as $$
declare game public.party_games%rowtype; rr private.flag_rounds%rowtype; remaining integer; other uuid;
begin
 if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable';end if;
 select * into game from public.party_games where room_id=p_room_id for update;
 if not found or game.quiz_type<>'flag-reveal' or game.round_number<>p_round or game.phase<>'guessing' then raise exception 'globe_round_closed';end if;
 if not exists(select 1 from private.globe_players where room_id=p_room_id and player_id=auth.uid() and lives>0) then raise exception 'globe_eliminated';end if;
 select * into strict rr from private.flag_rounds where room_id=p_room_id and round_number=p_round;
 if auth.uid()=any(rr.give_up_votes) then return false;end if;
 update private.flag_rounds set give_up_votes=array_append(give_up_votes,auth.uid()) where room_id=p_room_id and round_number=p_round returning * into rr;
 select count(*) into remaining from private.globe_players where room_id=p_room_id and lives>0 and not player_id=any(rr.give_up_votes);
 if remaining=0 then
  update public.party_games set phase='results',deadline=clock_timestamp(),revision=revision+1 where room_id=p_room_id;return true;
 end if;
 if rr.stage='choose' and rr.turn_player=auth.uid() then
  other:=private.next_quiz_player(p_room_id,rr.turn_player,rr.give_up_votes);
  update private.flag_rounds set turn_player=other where room_id=p_room_id and round_number=p_round;
  update public.party_games set deadline=clock_timestamp()+interval '15 seconds',revision=revision+1 where room_id=p_room_id;
 elsif rr.stage='answer' and not exists(select 1 from private.globe_players where room_id=p_room_id and lives>0 and not player_id=any(rr.guessed) and not player_id=any(rr.give_up_votes)) then
  perform private.next_flag_turn(p_room_id,p_round);
 else update public.party_games set revision=revision+1 where room_id=p_room_id;end if;
 return true;
end; $$;
revoke all on function public.give_up_flag_round(uuid,integer) from public,anon,authenticated;
grant execute on function public.give_up_flag_round(uuid,integer) to authenticated;
commit;
