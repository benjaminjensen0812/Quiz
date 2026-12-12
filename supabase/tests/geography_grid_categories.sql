begin;

do $$
declare
  category_id text;
  board_size integer;
  row_ids text[];
  column_ids text[];
begin
  if (select count(*) from private.geography_grid_categories) < 161 then
    raise exception 'Geography grid category pool is incomplete';
  end if;

  if exists (
    select 1
    from private.geography_grid_categories c
    cross join lateral unnest(c.countries) as answer(code)
    left join private.rare_countries rc on rc.code=answer.code
    where rc.code is null
  ) then
    raise exception 'A grid category contains a country the answer field cannot resolve';
  end if;

  if (select countries from private.geography_grid_categories where id='flag-not-rectangular')
       is distinct from array['NPL']
    or (select countries from private.geography_grid_categories where id='border-germany-switzerland')
       is distinct from array['AUT','FRA']
    or (select not (countries && array['SSD','PSE']) and countries @> array['ISL','JPN']
        from private.geography_grid_categories where id='border-none') is distinct from true
    or (select countries @> array['BRA','VNM'] and cardinality(countries)=10
        from private.geography_grid_categories where id='farm-top10-coffee') is distinct from true then
    raise exception 'A category has unexpected answers';
  end if;

  -- Every category must actually be drawable, including one-country categories.
  for category_id in select id from private.geography_grid_categories loop
    for board_size in 3..4 loop
      select b.row_ids,b.column_ids into strict row_ids,column_ids
      from private.pick_geography_grid(board_size,category_id) b;

      if cardinality(row_ids)<>board_size or cardinality(column_ids)<>board_size
        or not (category_id=any(row_ids||column_ids))
        or (select count(distinct id) from unnest(row_ids||column_ids) id)<>2*board_size
        or exists (
          select 1 from private.geography_grid_categories r cross join private.geography_grid_categories c
          where r.id=any(row_ids) and c.id=any(column_ids) and not (r.countries && c.countries)
        )
      then
        raise exception 'Invalid %×% board for category %',board_size,board_size,category_id;
      end if;
    end loop;
  end loop;
end;
$$;

rollback;
