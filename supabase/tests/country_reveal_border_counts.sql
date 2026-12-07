begin;
do $$ begin
 if not exists(select 1 from private.country_reveal_questions where code='AUT' and 'Har landegrænse til 8 andre lande'=any(clues)) then raise exception 'Austria must include Liechtenstein';end if;
 if not exists(select 1 from private.country_reveal_questions where code='FRA' and 'Har landegrænse til 11 andre lande'=any(clues)) then raise exception 'France must include overseas borders and microstates';end if;
 if not exists(select 1 from private.country_reveal_questions where code='AFG' and 'Har landegrænse til 6 andre lande'=any(clues)) then raise exception 'Afghanistan border count incorrect';end if;
 if exists(select 1 from private.country_reveal_questions q cross join unnest(q.clues) clue where clue like 'Har landegrænse til mindst %') then raise exception 'Non-exact border clue remains';end if;
end $$;
rollback;
