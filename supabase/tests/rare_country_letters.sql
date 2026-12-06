begin;
do $$
declare q record; scores jsonb;
begin
  if (select count(*) from private.rare_questions where id like 'bogstav-%') < 40 then
    raise exception 'Expected at least 40 playable letter questions';
  end if;
  if not exists (select 1 from private.rare_options where question_id='bogstav-indeholder-p' and country_code='JPN')
    or not exists (select 1 from private.rare_options where question_id='bogstav-begynder-d' and country_code='DNK')
    or not exists (select 1 from private.rare_options where question_id='bogstav-slutter-n' and country_code='JPN')
    or exists (select 1 from private.rare_options where question_id='bogstav-indeholder-p' and country_code='CHN') then
    raise exception 'Wrong answers for example letter questions';
  end if;
  for q in select id from private.rare_questions where id like 'bogstav-%' loop
    if (select count(*) from private.rare_options where question_id=q.id) < 5 then
      raise exception 'Question % has too few answers', q.id;
    end if;
    scores := private.rare_points(q.id);
    if (select count(*) from jsonb_each_text(scores) where value='100') <> 1 then
      raise exception 'Question % must have exactly one 100-point answer', q.id;
    end if;
  end loop;
end;
$$;
rollback;
