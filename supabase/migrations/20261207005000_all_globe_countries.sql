begin;
-- Natural Earth 5.1.1 Admin 0 (1:10m), small countries.
insert into private.globe_map_countries(code,name_da,lat,lng) values
('AND','Andorra',42.54131526617202,1.560736954539731),
('ATG','Antigua og Barbuda',17.074792878034057,-61.789598094125715),
('BHR','Bahrain',26.035340787981873,50.56360951589301),
('BRB','Barbados',13.18104123500366,-59.561201750702224),
('CPV','Kap Verde',14.854185849173827,-24.717710651277315),
('COM','Comorerne',-12.314739975986996,43.72839160560239),
('DMA','Dominica',15.436395973549626,-61.35689050089027),
('GRD','Grenada',12.153327099254161,-61.656746175048816),
('VAT','Vatikanstaten',41.90331134251304,12.453419354646451),
('KIR','Kiribati',1.362889751129218,173.11518473718823),
('LIE','Liechtenstein',47.13815799878563,9.540921650548562),
('MDV','Maldiverne',-0.6861437096332916,73.16660540488081),
('MLT','Malta',35.92099876724839,14.403898432967697),
('MHL','Marshalløerne',5.614244,168.127615),
('MUS','Mauritius',-20.2792463394969,57.56962491017517),
('FSM','Mikronesien',5.3188610385440835,162.98453854061114),
('MCO','Monaco',43.73984587512598,7.398972064454213),
('NRU','Nauru',-0.5207827911648647,166.9331320748649),
('PLW','Palau',7.031386783675112,134.26018526917935),
('KNA','Saint Kitts og Nevis',17.149642653805074,-62.58068026040942),
('LCA','Saint Lucia',13.90264000475256,-60.97032792376147),
('VCT','Saint Vincent og Grenadinerne',13.216140531794437,-61.20339476109219),
('WSM','Samoa',-13.630557239721304,-172.4382658803025),
('SMR','San Marino',43.93646180900458,12.442216243181779),
('STP','São Tomé og Príncipe',0.23556432771848848,6.607635018087994),
('SYC','Seychellerne',-9.73814378182313,46.493732239858325),
('SGP','Singapore',1.3589218429557801,103.81346754321596),
('TON','Tonga',-18.62170491751205,-173.9890108682603),
('TUV','Tuvalu',-8.504067158780813,179.2050070814144)
on conflict(code) do nothing;
insert into private.globe_targets(country_code,name_da,lat,lng)
 select m.code,m.name_da,m.lat,m.lng from private.globe_map_countries m
 join private.rare_countries r on r.code=case m.code when 'SDS' then 'SSD' when 'PSX' then 'PSE' else m.code end
 on conflict(country_code) do nothing;
commit;
