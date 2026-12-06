begin;
-- Vælg først en verdensdel, så store regionale puljer ikke dominerer.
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
 with recent as (
  select country from private.country_reveal_rounds where room_id=p_room_id order by round_number desc limit 10
 ), eligible as (
  select q.code,c.region from private.country_reveal_questions q
  join private.context_countries c on c.code=q.code
  where not exists(select 1 from recent where country=q.code)
 ), regions as (
  select distinct region from eligible
 ), chosen_region as (
  select region from regions order by random() limit 1
 )
 select code into selected_country from eligible where region=(select region from chosen_region) order by random() limit 1;
 -- Hvis hele puljen en dag er mindre end historikken, kan alle lande igen trækkes.
 if selected_country is null then
  select code into strict selected_country from private.country_reveal_questions order by random() limit 1;
 end if;
 insert into private.country_reveal_rounds(room_id,round_number,country) values(p_room_id,p_round,selected_country);
 update private.globe_players set lat=null,lng=null,distance_m=null,lost_life=false where room_id=p_room_id;
 update public.party_games set quiz_type='country-reveal',phase='guessing',round_number=p_round,deadline=clock_timestamp()+interval '30 seconds',revision=revision+1 where room_id=p_room_id;
end; $$;
commit;
