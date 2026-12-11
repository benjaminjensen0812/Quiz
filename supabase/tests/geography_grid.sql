begin;
do $$
declare
  host uuid:=gen_random_uuid(); guest uuid:=gen_random_uuid(); third uuid:=gen_random_uuid();
  room uuid; invite text; participants uuid[]; player uuid; next_player uuid;
  board_size integer; round_no integer; rev bigint; snap jsonb; board private.geography_grid_rounds%rowtype;
  answer text; line integer[]; sample_line integer[]; pattern integer[]; i integer;
begin
  foreach board_size in array array[3,4] loop
    room:=gen_random_uuid();
    participants:=case board_size when 3 then array[host,guest] else array[host,guest,third] end;
    perform set_config('request.jwt.claim.sub',host::text,true);
    perform public.create_geography_party(room,'Vært',true);
    select invite_code into invite from public.party_rooms where id=room;
    perform public.set_geography_party_formats(room,array['geography-grid']);
    perform set_config('request.jwt.claim.sub',guest::text,true);
    perform public.join_party('geografi',invite,'Gæst');
    if board_size=4 then
      perform set_config('request.jwt.claim.sub',third::text,true);
      perform public.join_party('geografi',invite,'Tredje');
    end if;
    perform set_config('request.jwt.claim.sub',host::text,true);
    perform public.start_geography_game(room);
    snap:=public.get_geography_game(room);
    if snap->>'type'<>'geography-grid' or jsonb_array_length(snap->'rows')<>board_size
      or jsonb_array_length(snap->'columns')<>board_size or snap ? 'countries'
      or snap->'players'->0->>'mark'<>'X' or snap->'players'->1->>'mark'<>'O'
      or (board_size=4 and snap->'players'->2->>'mark'<>'△') then raise exception 'Incorrect board snapshot';end if;

    -- The public state shows category labels and claimed cells, with no answer lists.
    select * into strict board from private.geography_grid_rounds where room_id=room and round_number=1;
    if exists(select 1 from private.geography_grid_categories r cross join private.geography_grid_categories c
      where r.id=any(board.rows) and c.id=any(board.columns) and not (r.countries && c.countries)) then
      raise exception 'Board contains an unsolvable field';
    end if;

    -- Use a known category pair to test an existing alias and country reuse.
    update private.geography_grid_rounds set rows[1]='region-EU',columns[1]='population-high',columns[2]='population-million'
      where room_id=room and round_number=1;
    player:=board.turn_player;
    next_player:=participants[1+array_position(participants,player)%cardinality(participants)];
    rev:=(snap->>'revision')::bigint;
    perform set_config('request.jwt.claim.sub',next_player::text,true);
    begin
      perform public.play_geography_grid(room,1,rev,0,'UK',false);
      raise exception 'An inactive player submitted';
    exception when raise_exception then
      if sqlerrm<>'party_turn_changed' then raise;end if;
    end;
    perform set_config('request.jwt.claim.sub',player::text,true);
    if not public.play_geography_grid(room,1,rev,0,'UK',false) then raise exception 'Valid alias rejected';end if;
    if public.play_geography_grid(room,1,rev,1,'UK',false) then raise exception 'Stale move accepted';end if;
    snap:=public.get_geography_game(room);
    if snap->'cells'->'0'->>'name'<>'Storbritannien' or snap->>'turn_player'<>next_player::text then
      raise exception 'Valid move failed to claim cell or pass turn';
    end if;
    perform set_config('request.jwt.claim.sub',next_player::text,true);
    if not public.play_geography_grid(room,1,(snap->>'revision')::bigint,1,'UK',false) then raise exception 'Country reuse rejected';end if;
    snap:=public.get_geography_game(room);
    perform set_config('request.jwt.claim.sub',snap->>'turn_player',true);
    if not public.play_geography_grid(room,1,(snap->>'revision')::bigint,2,'Ikke et land',false) then raise exception 'Wrong answer not processed';end if;
    if (select turn_player from private.geography_grid_rounds where room_id=room and round_number=1)::text=snap->>'turn_player'
       or exists(select 1 from private.geography_grid_rounds where room_id=room and round_number=1 and cells ? '2') then
      raise exception 'Wrong answer did not pass the turn or leave the cell empty';
    end if;
    snap:=public.get_geography_game(room);
    perform set_config('request.jwt.claim.sub',snap->>'turn_player',true);
    update public.party_games set deadline=clock_timestamp()-interval '1 second' where room_id=room;
    if public.play_geography_grid(room,1,(snap->>'revision')::bigint,2,'UK',false) then raise exception 'Late move accepted';end if;
    if not public.advance_geography_game(room,1,'guessing') then raise exception 'Timeout did not pass turn';end if;
    if public.advance_geography_game(room,1,'guessing') then raise exception 'Timeout applied twice';end if;
    if (select deadline from public.party_games where room_id=room)<clock_timestamp()+interval '29 seconds' then raise exception 'No fresh timer';end if;
    if (public.get_geography_game(room)->>'turn_player')=snap->>'turn_player' then raise exception 'Timeout did not rotate turn';end if;

    for i in 1..cardinality(participants) loop
      snap:=public.get_geography_game(room);
      perform set_config('request.jwt.claim.sub',snap->>'turn_player',true);
      if not public.play_geography_grid(room,1,(snap->>'revision')::bigint,null,null,true) then raise exception 'Vote rejected';end if;
      if i<cardinality(participants) and (public.get_geography_game(room)->>'phase'<>'guessing'
        or (public.get_geography_game(room)->>'turn_player')=snap->>'turn_player') then raise exception 'First vote must pass turn and continue';end if;
    end loop;
    if public.get_geography_game(room)->>'phase'<>'results' or exists(select 1 from private.globe_players where room_id=room and lives<>5) then
      raise exception 'Unanimous votes must draw without losing lives';
    end if;

    -- Seed the positions immediately before the final move on four distinct lines.
    for i in 1..4 loop
      perform set_config('request.jwt.claim.sub',host::text,true);
      if not public.host_next_geography_round(room,i) then raise exception 'Could not start round after results';end if;
      round_no:=i+1;
      sample_line:=array(select case i when 1 then n when 2 then n*board_size
        when 3 then n*(board_size+1) else (n+1)*(board_size-1) end from generate_series(0,board_size-1) n order by n);
      select * into strict board from private.geography_grid_rounds where room_id=room and round_number=round_no;
      player:=board.turn_player;
      next_player:=participants[1+array_position(participants,player)%cardinality(participants)];
      update private.geography_grid_rounds
        set cells=(select jsonb_object_agg(n,jsonb_build_object('player_id',player,'name','Test')) from unnest(sample_line[1:board_size-1]) n)
      where room_id=room and round_number=round_no;
      select c.name_da into strict answer from private.rare_countries c
      join private.geography_grid_categories r on r.id=board.rows[1+sample_line[board_size]/board_size] and c.code=any(r.countries)
      join private.geography_grid_categories f on f.id=board.columns[1+sample_line[board_size]%board_size] and c.code=any(f.countries)
      order by c.code limit 1;
      perform set_config('request.jwt.claim.sub',player::text,true);
      rev:=(public.get_geography_game(room)->>'revision')::bigint;
      if not public.play_geography_grid(room,round_no,rev,sample_line[board_size],answer,false) then raise exception 'Winning move rejected';end if;
      snap:=public.get_geography_game(room);
      line:=array(select value::integer from jsonb_array_elements_text(snap->'winning_line'));
      if snap->>'round_winner'<>player::text or line is distinct from sample_line then raise exception 'Winning line % failed for size %',i,board_size;end if;
      if public.play_geography_grid(room,round_no,rev,sample_line[board_size],answer,false) then raise exception 'Winning move replayed';end if;
      if exists(select 1 from private.globe_players where room_id=room and lives<>case when player_id=player then 5 else 4 end) then
        raise exception 'Incorrect winning penalty';
      end if;
      update private.globe_players set lives=5 where room_id=room;
    end loop;

    perform set_config('request.jwt.claim.sub',host::text,true);
    perform public.host_next_geography_round(room,5);
    select * into strict board from private.geography_grid_rounds where room_id=room and round_number=6;
    pattern:=case board_size when 3 then array[1,1,2,2,2,1,1,2,1] else array[1,1,2,2,2,3,1,3,3,2,2,1,1,3,3,2] end;
    player:=participants[pattern[board_size*board_size]];
    update private.geography_grid_rounds set turn_player=player,
      cells=(select jsonb_object_agg(n,jsonb_build_object('player_id',participants[pattern[n+1]],'name','Test'))
        from generate_series(0,board_size*board_size-2) n)
    where room_id=room and round_number=6;
    select c.name_da into strict answer from private.rare_countries c
    join private.geography_grid_categories r on r.id=board.rows[board_size] and c.code=any(r.countries)
    join private.geography_grid_categories f on f.id=board.columns[board_size] and c.code=any(f.countries)
    order by c.code limit 1;
    perform set_config('request.jwt.claim.sub',player::text,true);
    rev:=(public.get_geography_game(room)->>'revision')::bigint;
    if not public.play_geography_grid(room,6,rev,board_size*board_size-1,answer,false) then
      raise exception 'Last move rejected';
    end if;
    snap:=public.get_geography_game(room);
    if snap->>'phase'<>'results' or snap->>'round_winner' is not null
      or exists(select 1 from private.globe_players where room_id=room and lives<>5) then
      raise exception 'Full board must draw without losing lives (size %, phase %, winner %)',board_size,snap->>'phase',snap->>'round_winner';
    end if;
  end loop;
end;
$$;
rollback;
