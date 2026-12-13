-- Run after all atlas migrations, also on a database with existing answer counts.
begin;
do $$
declare
  c record;
  q record;
  answer text;
  reply jsonb;
  host uuid := gen_random_uuid();
  room uuid := gen_random_uuid();
begin
  if (select count(*) from private.flag_countries) <> 195
     or (select count(*) from private.scrambled_countries) <> 195
     or (select count(*) from private.context_countries) <> 195
     or exists (
       select from private.flag_countries f
       left join private.country_reveal_questions r using(code,iso)
       left join private.scrambled_countries s using(code)
       left join private.context_countries x using(code)
       where r.code is null or s.code is null or x.code is null
     ) then raise exception 'Country sets differ'; end if;

  for c in select code,name_da from private.rare_countries join private.flag_countries using(code) loop
    if private.match_quiz_answer(c.name_da,'country') is distinct from c.code then
      raise exception 'Unresolvable country %',c;
    end if;
  end loop;

  if exists (
    select from private.geography_grid_categories g
    where g.id like 'atlas-%' and (
      not exists(select from private.geography_bingo_categories b where b.id=g.id)
      or cardinality(g.countries) <> (select count(distinct code) from unnest(g.countries) code)
      or exists(select from private.geography_grid_categories o
                where o.id<>g.id and o.countries @> g.countries and g.countries @> o.countries)
    )
  ) then raise exception 'Duplicate or unplayable atlas grid category'; end if;

  if exists (
    with sets as (
      select question_id, array_agg(country_code order by country_code) codes
      from private.rare_options group by question_id
    )
    select from sets a join sets b using(codes)
    where a.question_id like 'atlas-%' and a.question_id<>b.question_id
  ) then raise exception 'Repeated Rare Answer set'; end if;

  if (select count(*) from private.rare_questions where id like 'atlas-%') < 118
    or exists (
      select from private.rare_questions q1 join private.rare_questions q2 on q1.prompt=q2.prompt
      where q1.id like 'atlas-%' and q1.id <> q2.id
    ) then raise exception 'Missing or repeated Rare Answer prompt'; end if;

  if (select count(*) from private.top10_questions where id like 'atlas-%') < 40
    or exists (
      select from private.top10_questions a join private.top10_questions b
        on a.id<>b.id and (a.question=b.question or (a.answers @> b.answers and b.answers @> a.answers))
      where a.id like 'atlas-%'
    ) then raise exception 'Missing or repeated Top 10 list'; end if;
  perform set_config('request.jwt.claim.sub',host::text,true);
  perform public.start_solo_geography_selected(room,array['top10']);
  for q in select * from private.top10_questions where id like 'atlas-%' loop
    if q.data_period <> '2023' or q.source_url not like 'https://%'
       or (select count(distinct e.code) from private.top10_answer_entries e
           where e.question_id=q.id and q.answers[e.display_rank]=e.code and e.value is not null)<>10
      then raise exception 'Invalid rank, value or source for %',q.id; end if;
    update private.top10_rounds set question_id=q.id,found='{}',answers_override=null where room_id=room;
    select name_da into strict answer from private.rare_countries where code=q.answers[1];
    reply:=public.submit_top10_answer(room,1,answer);
    if reply->>'status' is distinct from 'correct' then raise exception 'Top 10 answer rejected %',q.id; end if;
  end loop;
end $$;
rollback;
