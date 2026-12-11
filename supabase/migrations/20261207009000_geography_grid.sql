begin;

create table private.geography_grid_categories (
  id text primary key,
  label text not null,
  axis text not null check (axis in ('row', 'column')),
  countries text[] not null check (cardinality(countries) > 0),
  description text not null
);

insert into private.geography_grid_categories
select 'region-' || r.code, r.label, 'row', array_agg(c.code order by c.code), 'Verdensdele fra Land i kontekst'
from (values ('EU','Europa'), ('AF','Afrika'), ('AS','Asien'), ('NA','Nordamerika'), ('SA','Sydamerika'), ('OC','Oceanien')) r(code,label)
join private.context_countries c on c.region=r.code
group by r.code,r.label;

insert into private.geography_grid_categories
select p.id, p.label, 'column', array_agg(d.code order by d.code), 'Verdensbanken, SP.POP.TOTL, 2023 (samme data som Geografidart)'
from (values ('population-high','Over 10 mio. indbyggere',10000001,2147483647),
             ('population-low','Under 10 mio. indbyggere',1,9999999),
             ('population-million','Over 1 mio. indbyggere',1000001,2147483647)) p(id,label,minimum,maximum)
join private.dart_countries d on d.population between p.minimum and p.maximum
group by p.id,p.label;

insert into private.geography_grid_categories
select 'flag-blue-yellow', 'Blåt og gult, evt. sort/hvid', 'column', array_agg(country_code order by country_code), q.prompt
from private.rare_questions q join private.rare_options o on o.question_id=q.id
where q.id='onsket-geografi-30'
group by q.prompt;

-- Match the border convention used by Landet afsløres, including overseas
-- borders and microstates. SDS and PSX are the globe's aliases for SSD and PSE.
with edges as (
  select first_country a, second_country b from private.route_borders
  union values ('AUT','LIE'),('CHE','LIE'),('FRA','AND'),('FRA','MCO'),('FRA','NLD'),
               ('ESP','AND'),('ITA','SMR'),('ITA','VAT'),('CAN','DNK')
), neighbours as (
  select a as code,b as neighbour from edges
  union
  select b,a from edges
), one_border as (
  select case code when 'SDS' then 'SSD' when 'PSX' then 'PSE' else code end as code
  from neighbours group by code having count(*)=1
)
insert into private.geography_grid_categories
select 'one-border','Præcis én landnabo','column',array_agg(c.code order by c.code),
  'Landgrænser fra projektets grænsegraf, inkl. mikrostater og oversøiske grænser'
from one_border b join private.context_countries c on c.code=b.code;

insert into private.geography_grid_categories values
  ('capital-a','Hovedstad starter med A','column',array['DZA', 'AND', 'ERI', 'ETH', 'GHA', 'GRC', 'JOR', 'KAZ', 'MDG', 'NLD', 'NGA', 'PRY', 'WSM', 'TUR', 'TKM', 'ARE'], 'Projektets danske hovedstadsliste'),
  ('capital-b','Hovedstad starter med B','column',array['ARG', 'AZE', 'BRB', 'BEL', 'BLZ', 'BRA', 'BRN', 'CAF', 'CHN', 'COL', 'COG', 'GMB', 'DEU', 'GNB', 'HUN', 'IRQ', 'KGZ', 'LBN', 'MLI', 'ROU', 'KNA', 'SRB', 'SVK', 'CHE', 'THA'], 'Projektets danske hovedstadsliste'),
  ('capital-k','Hovedstad starter med K','column',array['AFG', 'COD', 'DNK', 'JAM', 'KWT', 'MYS', 'NPL', 'RWA', 'VCT', 'SDN', 'UGA', 'UKR'], 'Projektets danske hovedstadsliste'),
  ('capital-m','Hovedstad starter med M','column',array['BHR', 'BLR', 'COM', 'SWZ', 'LSO', 'LBR', 'MDV', 'MHL', 'MEX', 'MCO', 'MOZ', 'NIC', 'OMN', 'PHL', 'RUS', 'SOM', 'ESP', 'URY'], 'Projektets danske hovedstadsliste'),
  ('capital-s','Hovedstad starter med S','column',array['ATG', 'BOL', 'BIH', 'BGR', 'CHL', 'CRI', 'DOM', 'SLV', 'FJI', 'GRD', 'MKD', 'KOR', 'SMR', 'STP', 'SGP', 'LKA', 'SWE', 'YEM'], 'Projektets danske hovedstadsliste');

create table private.geography_grid_rounds (
  room_id uuid not null references public.party_games(room_id) on delete cascade,
  round_number integer not null,
  rows text[] not null check (cardinality(rows) in (3,4)),
  columns text[] not null check (cardinality(columns)=cardinality(rows)),
  players uuid[] not null check (cardinality(players)=cardinality(rows)-1),
  turn_player uuid not null,
  cells jsonb not null default '{}',
  votes uuid[] not null default '{}',
  round_winner uuid,
  winning_line integer[],
  last_action jsonb,
  primary key (room_id,round_number)
);

alter table private.geography_grid_categories enable row level security;
alter table private.geography_grid_rounds enable row level security;
revoke all on private.geography_grid_categories,private.geography_grid_rounds from public,anon,authenticated;

create function private.open_geography_grid(p_room_id uuid,p_round integer)
returns void language plpgsql set search_path='' as $$
declare
  players uuid[];
  board_size integer;
  row_ids text[];
  column_ids text[];
  first_player uuid;
begin
  select array_agg(p.player_id order by p.position) into players
  from public.party_players p join private.globe_players g using(room_id,player_id)
  where p.room_id=p_room_id and g.lives>0;
  board_size:=cardinality(players)+1;

  -- Carry only columns that intersect every row chosen so far. The pool is
  -- small and each unordered row combination is visited at most once.
  with recursive row_choices(rows,columns) as (
    select '{}'::text[],array(select id from private.geography_grid_categories where axis='column')
    union all
    select c.rows||r.id, viable.ids
    from row_choices c
    join private.geography_grid_categories r on r.axis='row' and (cardinality(c.rows)=0 or r.id>c.rows[cardinality(c.rows)])
    cross join lateral (
      select array(select f.id from private.geography_grid_categories f
        where f.id=any(c.columns) and f.countries && r.countries) ids
    ) viable
    where cardinality(c.rows)<board_size and cardinality(viable.ids)>=board_size
  )
  select rows,columns into strict row_ids,column_ids from row_choices
  where cardinality(rows)=board_size order by random() limit 1;

  row_ids:=array(select id from unnest(row_ids) id order by random());
  column_ids:=array(select id from unnest(column_ids) id order by random() limit board_size);
  first_player:=players[1+floor(random()*cardinality(players))::integer];
  insert into private.geography_grid_rounds(room_id,round_number,rows,columns,players,turn_player)
  values(p_room_id,p_round,row_ids,column_ids,players,first_player);
  update private.globe_players set lat=null,lng=null,distance_m=null,lost_life=false where room_id=p_room_id;
  update public.party_games set quiz_type='geography-grid',phase='guessing',round_number=p_round,
    deadline=clock_timestamp()+interval '30 seconds',revision=revision+1 where room_id=p_room_id;
end;
$$;

-- Keep the existing format deck, so this format also appears only once per cycle.
create or replace function private.open_geography_round(p_room_id uuid,p_round integer)
returns void language plpgsql set search_path='' as $$
declare formats text[]; solo boolean; chosen text;
begin
  select selected_formats,is_solo into formats,solo from private.geography_games where room_id=p_room_id;
  if solo or formats is null or cardinality(formats)=0 then
    perform private.open_geography_round_before_format_deck(p_room_id,p_round);
    return;
  end if;
  chosen:=private.draw_question(p_room_id,'multiplayer-format',formats);
  if chosen='geography-grid' then
    perform private.open_geography_grid(p_room_id,p_round);
    return;
  end if;
  update private.geography_games set selected_formats=array[chosen] where room_id=p_room_id;
  perform private.open_geography_round_before_format_deck(p_room_id,p_round);
  update private.geography_games set selected_formats=formats where room_id=p_room_id;
end;
$$;

create function private.geography_grid_winning_line(p_cells jsonb,p_size integer,p_player uuid)
returns integer[] language sql immutable set search_path='' as $$
  with lines as (
    select array(select line*p_size+i from generate_series(0,p_size-1) i order by i) as cells
    from generate_series(0,p_size-1) line
    union all
    select array(select i*p_size+line from generate_series(0,p_size-1) i order by i)
    from generate_series(0,p_size-1) line
    union all select array(select i*(p_size+1) from generate_series(0,p_size-1) i order by i)
    union all select array(select (i+1)*(p_size-1) from generate_series(0,p_size-1) i order by i)
  )
  select cells from lines where not exists (
    select 1 from unnest(cells) i where p_cells->i::text->>'player_id' is distinct from p_player::text
  ) limit 1;
$$;

-- Callers hold the party_games row lock and have checked round, phase and deadline.
create function private.next_geography_grid_turn(p_room_id uuid,p_round integer,p_action jsonb)
returns void language plpgsql set search_path='' as $$
begin
  update private.geography_grid_rounds r
  set turn_player=r.players[1+array_position(r.players,r.turn_player)%cardinality(r.players)],last_action=p_action
  where room_id=p_room_id and round_number=p_round;
  update public.party_games set deadline=clock_timestamp()+interval '30 seconds',revision=revision+1
  where room_id=p_room_id;
end;
$$;

create function private.finish_geography_grid(p_room_id uuid,p_round integer,p_winner uuid,p_line integer[],p_action jsonb)
returns void language plpgsql set search_path='' as $$
declare match_winner uuid;
begin
  if p_winner is not null then
    update private.globe_players g set lives=g.lives-1,lost_life=true
    where room_id=p_room_id and player_id<>p_winner and lives>0;
    if (select count(*) from private.globe_players where room_id=p_room_id and lives>0)=1 then
      match_winner:=p_winner;
    end if;
  end if;
  update private.geography_grid_rounds set round_winner=p_winner,winning_line=p_line,last_action=p_action
  where room_id=p_room_id and round_number=p_round;
  update public.party_games set phase=case when match_winner is null then 'results' else 'finished' end,
    winner_id=match_winner,deadline=case when match_winner is null then clock_timestamp() end,revision=revision+1
  where room_id=p_room_id;
end;
$$;

create function public.play_geography_grid(p_room_id uuid,p_round integer,p_revision bigint,p_cell integer,p_answer text,p_give_up boolean)
returns boolean language plpgsql security definer set search_path='' as $$
declare
  game public.party_games%rowtype;
  board private.geography_grid_rounds%rowtype;
  player uuid:=auth.uid();
  country_code text;
  country_name text;
  board_size integer;
  line integer[];
  action jsonb;
begin
  if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable';end if;
  select * into game from public.party_games where room_id=p_room_id for update;
  if not found or game.quiz_type<>'geography-grid' or game.phase<>'guessing'
    or game.round_number is distinct from p_round or game.revision is distinct from p_revision
    or game.deadline<=clock_timestamp() then return false;end if;
  select * into strict board from private.geography_grid_rounds where room_id=p_room_id and round_number=p_round;
  if board.turn_player is distinct from player then raise exception 'party_turn_changed';end if;

  if p_give_up is true then
    if player=any(board.votes) then return false;end if;
    board.votes:=array_append(board.votes,player);
    update private.geography_grid_rounds set votes=board.votes where room_id=p_room_id and round_number=p_round;
    action:=jsonb_build_object('kind','vote','player_id',player);
    if cardinality(board.votes)=cardinality(board.players) then
      perform private.finish_geography_grid(p_room_id,p_round,null,null,action);
    else
      perform private.next_geography_grid_turn(p_room_id,p_round,action);
    end if;
    return true;
  end if;

  board_size:=cardinality(board.rows);
  if p_cell is null or p_cell not between 0 and board_size*board_size-1 or board.cells ? p_cell::text then return false;end if;
  if p_answer is null or char_length(btrim(p_answer)) not between 1 and 64 then raise exception 'rare_answer_length';end if;
  country_code:=private.match_flag_answer(p_answer);
  select c.name_da into country_name
  from private.rare_countries c
  join private.geography_grid_categories r on r.id=board.rows[1+p_cell/board_size] and c.code=any(r.countries)
  join private.geography_grid_categories f on f.id=board.columns[1+p_cell%board_size] and c.code=any(f.countries)
  where c.code=country_code;

  action:=jsonb_build_object('kind',case when country_name is null then 'incorrect' else 'correct' end,'player_id',player);
  if country_name is not null then
    board.cells:=board.cells||jsonb_build_object(p_cell::text,jsonb_build_object('player_id',player,'name',country_name));
    update private.geography_grid_rounds set cells=board.cells where room_id=p_room_id and round_number=p_round;
    line:=private.geography_grid_winning_line(board.cells,board_size,player);
    if line is not null or (select count(*) from jsonb_object_keys(board.cells))=board_size*board_size then
      perform private.finish_geography_grid(p_room_id,p_round,case when line is not null then player end,line,action);
      return true;
    end if;
  end if;

  perform private.next_geography_grid_turn(p_room_id,p_round,action);
  return true;
end;
$$;

alter function public.advance_geography_game(uuid,integer,text) rename to advance_geography_game_before_grid;
alter function public.advance_geography_game_before_grid(uuid,integer,text) set schema private;

create function public.advance_geography_game(p_room_id uuid,p_round integer,p_phase text)
returns boolean language plpgsql security definer set search_path='' as $$
declare game public.party_games%rowtype; player uuid;
begin
  if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable';end if;
  select * into game from public.party_games where room_id=p_room_id for update;
  if not found or game.quiz_type<>'geography-grid' then
    return private.advance_geography_game_before_grid(p_room_id,p_round,p_phase);
  end if;
  if game.phase<>'guessing' or p_phase is distinct from 'guessing' or game.round_number is distinct from p_round
    or game.deadline>clock_timestamp() then return false;end if;
  select turn_player into strict player from private.geography_grid_rounds where room_id=p_room_id and round_number=p_round;
  perform private.next_geography_grid_turn(p_room_id,p_round,jsonb_build_object('kind','timeout','player_id',player));
  return true;
end;
$$;

alter function public.get_geography_game(uuid) rename to get_geography_game_before_grid;
alter function public.get_geography_game_before_grid(uuid) set schema private;

create function public.get_geography_game(p_room_id uuid)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare game public.party_games%rowtype; board private.geography_grid_rounds%rowtype;
begin
  if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable';end if;
  select * into game from public.party_games where room_id=p_room_id;
  if not found or game.quiz_type<>'geography-grid' then return private.get_geography_game_before_grid(p_room_id);end if;
  select * into strict board from private.geography_grid_rounds where room_id=p_room_id and round_number=game.round_number;
  return jsonb_build_object(
    'type',game.quiz_type,'phase',game.phase,'round',game.round_number,'revision',game.revision,
    'deadline',game.deadline,'server_now',clock_timestamp(),'winner_id',game.winner_id,
    'round_winner',board.round_winner,'winning_line',board.winning_line,'turn_player',board.turn_player,
    'cells',board.cells,'votes',board.votes,'last_action',board.last_action,
    'rows',(select jsonb_agg(c.label order by x.n) from unnest(board.rows) with ordinality x(id,n) join private.geography_grid_categories c using(id)),
    'columns',(select jsonb_agg(c.label order by x.n) from unnest(board.columns) with ordinality x(id,n) join private.geography_grid_categories c using(id)),
    'players',(select jsonb_agg(jsonb_build_object('id',p.player_id,'name',p.display_name,'lives',g.lives,
      'lost_life',g.lost_life,'mark',(array['X','O','△'])[array_position(board.players,p.player_id)]) order by p.position)
      from public.party_players p join private.globe_players g using(room_id,player_id) where p.room_id=p_room_id)
  );
end;
$$;

revoke all on function private.open_geography_grid(uuid,integer),
  private.geography_grid_winning_line(jsonb,integer,uuid),private.next_geography_grid_turn(uuid,integer,jsonb),
  private.finish_geography_grid(uuid,integer,uuid,integer[],jsonb),
  private.advance_geography_game_before_grid(uuid,integer,text),private.get_geography_game_before_grid(uuid),
  public.play_geography_grid(uuid,integer,bigint,integer,text,boolean),
  public.advance_geography_game(uuid,integer,text),public.get_geography_game(uuid) from public,anon,authenticated;
grant execute on function public.play_geography_grid(uuid,integer,bigint,integer,text,boolean),
  public.advance_geography_game(uuid,integer,text),public.get_geography_game(uuid) to authenticated;

create or replace function public.set_geography_party_formats(p_room_id uuid,p_formats text[]) returns boolean language plpgsql security definer set search_path='' as $$
begin
 if p_formats is null or cardinality(p_formats)=0 or not p_formats <@ array['globe','rare-answer','shortest-route','top10','geoconnections','flag-reveal','country-reveal','geography-dart','scrambled','country-context','geography-grid']::text[] or cardinality(p_formats)<>(select count(distinct x) from unnest(p_formats) x) then raise exception 'solo_invalid_formats';end if;
 perform 1 from public.party_rooms where id=p_room_id and host_id=auth.uid() and category='geografi' for update;
 if not found then raise exception 'geography_host_required';end if;
 if exists(select 1 from public.party_games where room_id=p_room_id) then raise exception 'globe_game_in_progress';end if;
 update public.party_rooms set selected_formats=p_formats where id=p_room_id;return true;
end; $$;

alter table public.party_rooms alter column selected_formats set default array['globe','rare-answer','shortest-route','top10','geoconnections','flag-reveal','country-reveal','geography-dart','scrambled','country-context','geography-grid'];

commit;
