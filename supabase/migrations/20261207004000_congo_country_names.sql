begin;
update private.rare_countries set name_da='Republikken Congo', aliases=array(select distinct a from unnest(aliases||array['Congo-Brazzaville','Republikken Congo','Republic of the Congo']) a) where code='COG';
update private.rare_countries set name_da='Den Demokratiske Republik Congo', aliases=array(select distinct a from unnest(aliases||array['Congo-Kinshasa','Den Demokratiske Republik Congo','DR Congo','DRC','Democratic Republic of the Congo']) a) where code='COD';
update private.globe_map_countries set name_da=case code when 'COG' then 'Republikken Congo' else 'Den Demokratiske Republik Congo' end where code in ('COG','COD');
update private.globe_targets set name_da=case country_code when 'COG' then 'Republikken Congo' else 'Den Demokratiske Republik Congo' end where country_code in ('COG','COD');
update private.top10_answer_entries set name=case code when 'COG' then 'Republikken Congo' else 'Den Demokratiske Republik Congo' end, aliases=array(select distinct a from unnest(aliases||array[name]) a) where (code='COG' and name='Congo-Brazzaville') or (code='COD' and name='Congo-Kinshasa');
commit;
