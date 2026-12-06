begin;
alter table private.top10_rounds add column answers_override text[];
alter table private.top10_answer_entries add column display_rank integer;
insert into private.top10_questions (id,question,source,source_url,data_period,answers,answer_kind) values ('tenable-2026-6','Hvilke 10 lande uden havkyst har det største samlede areal?','Finepedia – største lande uden havkyst','https://finepedia.com/post/top-10-largest-landlocked-countries','Som angivet i spørgsmålet',array['KAZ','MNG','TCD','NER','MLI','ETH','BOL','ZMB','AFG','SSD']::text[],'country');
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-6','KAZ','Kasakhstan','2.724.910',1);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-6','MNG','Mongoliet','1.564.116',2);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-6','TCD','Tchad','1.284.000',3);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-6','NER','Niger','1.267.000',4);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-6','MLI','Mali','1.240.192',5);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-6','ETH','Etiopien','1.104.300',6);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-6','BOL','Bolivia','1.098.581',7);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-6','ZMB','Zambia','752.618',8);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-6','AFG','Afghanistan','652.230',9);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-6','SSD','Sydsudan','644.329',10);
insert into private.top10_questions (id,question,source,source_url,data_period,answers,answer_kind) values ('tenable-2026-7','Hvilke 10 landepar deler de længste landegrænser ifølge denne opgørelse? Skriv to lande, fx Canada og USA.','Statistics Wiki – længste landegrænser, baseret på CIA','https://statistics.wiki/land-borders#longest-land-borders-between-two-countries','Som angivet i spørgsmålet',array['CAN:USA','KAZ:RUS','ARG:CHL','CHN:MNG','CHN:RUS','BGD:IND','MNG:RUS','BOL:BRA','IND:PAK','MEX:USA']::text[],'pair');
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-7','CAN:USA','Canada + USA','8.890',1);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-7','KAZ:RUS','Kasakhstan + Rusland','7.640',2);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-7','ARG:CHL','Argentina + Chile','6.690',3);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-7','CHN:MNG','Kina + Mongoliet','4.630',4);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-7','CHN:RUS','Kina + Rusland','4.180',5);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-7','BGD:IND','Bangladesh + Indien','4.140',6);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-7','MNG:RUS','Mongoliet + Rusland','3.450',7);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-7','BOL:BRA','Bolivia + Brasilien','3.400',8);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-7','IND:PAK','Indien + Pakistan','3.190',9);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-7','MEX:USA','Mexico + USA','3.150',10);
insert into private.top10_questions (id,question,source,source_url,data_period,answers,answer_kind) values ('tenable-2026-8','Hvilke 10 lande har det højeste naturlige punkt over havets overflade?','Country Atlas – landenes højeste punkter','https://thecountryatlas.com/highest-point-in-each-country/','Som angivet i spørgsmålet',array['CHN','NPL','PAK','IND','BTN','TJK','AFG','KGZ','KAZ','ARG']::text[],'country');
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-8','CHN','Kina','Mount Everest, 8.849 m',1);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-8','NPL','Nepal','Mount Everest, 8.849 m',1);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-8','PAK','Pakistan','K2, 8.611 m',3);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-8','IND','Indien','Kangchenjunga, 8.586 m',4);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-8','BTN','Bhutan','Gangkhar Puensum, 7.570 m',5);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-8','TJK','Tadsjikistan','Ismoil Somoni, 7.495 m',6);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-8','AFG','Afghanistan','Noshaq, 7.492 m',7);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-8','KGZ','Kirgisistan','Jengish Chokusu, 7.439 m',8);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-8','KAZ','Kasakhstan','Khan Tengri, 7.010 m',9);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-8','ARG','Argentina','Aconcagua, 6.962 m',10);
insert into private.top10_questions (id,question,source,source_url,data_period,answers,answer_kind) values ('tenable-2026-9','Hvilke 10 lande med mindst én stjerne i nationalflaget havde flest indbyggere i 2025?','Verdensbanken – befolkningstal','https://data.worldbank.org/indicator/SP.POP.TOTL','Som angivet i spørgsmålet',array['CHN','USA','PAK','BRA','ETH','PHL','COD','VNM','TUR','MMR']::text[],'country');
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-9','CHN','Kina','1.406.585.000',1);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-9','USA','USA','341.784.857',2);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-9','PAK','Pakistan','255.219.554',3);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-9','BRA','Brasilien','212.812.405',4);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-9','ETH','Etiopien','135.472.051',5);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-9','PHL','Filippinerne','116.786.962',6);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-9','COD','Den Demokratiske Republik Congo','112.832.473',7);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-9','VNM','Vietnam','101.598.527',8);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-9','TUR','Tyrkiet','85.878.556',9);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-9','MMR','Myanmar','54.850.648',10);
insert into private.top10_questions (id,question,source,source_url,data_period,answers,answer_kind) values ('tenable-2026-10','Hvilke 10 lande producerede mest elektricitet fra vandkraft i 2024?','Ember – Electricity Data Explorer','https://ember-energy.org/data/electricity-data-explorer/','Som angivet i spørgsmålet',array['CHN','BRA','CAN','USA','RUS','IND','NOR','VNM','JPN','TUR']::text[],'country');
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-10','CHN','Kina','1.354.400',1);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-10','BRA','Brasilien','414.800',2);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-10','CAN','Canada','346.700',3);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-10','USA','USA','236.300',4);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-10','RUS','Rusland','210.400',5);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-10','IND','Indien','156.200',6);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-10','NOR','Norge','138.500',7);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-10','VNM','Vietnam','95.800',8);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-10','JPN','Japan','78.000',9);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-10','TUR','Tyrkiet','74.600',10);
insert into private.top10_questions (id,question,source,source_url,data_period,answers,answer_kind) values ('tenable-2026-11','Hvilke 10 lande havde flest får i 2024?','FAOSTAT – husdyrbestand','https://www.fao.org/faostat/en/#data/QCL','Som angivet i spørgsmålet',array['CHN','IND','AUS','IRN','NGA','TCD','TUR','ETH','SDN','PAK']::text[],'country');
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-11','CHN','Kina','182.939.000',1);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-11','IND','Indien','114.623.765',2);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-11','AUS','Australien','79.330.000',3);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-11','IRN','Iran','53.820.779',4);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-11','NGA','Nigeria','52.136.324',5);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-11','TCD','Tchad','45.168.961',6);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-11','TUR','Tyrkiet','44.080.584',7);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-11','ETH','Etiopien','41.050.910',8);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-11','SDN','Sudan','40.705.303',9);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-11','PAK','Pakistan','32.731.000',10);
insert into private.top10_questions (id,question,source,source_url,data_period,answers,answer_kind) values ('tenable-2026-12','Hvilke 10 lande producerede flest personbiler i 2024 ifølge OICA?','OICA – produktionstal','https://oica.net/production-statistics/','Som angivet i spørgsmålet',array['CHN','JPN','IND','DEU','KOR','ESP','BRA','CZE','USA','IDN']::text[],'country');
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-12','CHN','Kina','27.476.886',1);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-12','JPN','Japan','7.139.188',2);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-12','IND','Indien','4.991.413',3);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-12','DEU','Tyskland','4.069.222',4);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-12','KOR','Sydkorea','3.849.326',5);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-12','ESP','Spanien','1.918.244',6);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-12','BRA','Brasilien','1.895.020',7);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-12','CZE','Tjekkiet','1.452.881',8);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-12','USA','USA','1.432.615',9);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-12','IDN','Indonesien','1.026.976',10);
insert into private.top10_questions (id,question,source,source_url,data_period,answers,answer_kind) values ('tenable-2026-13','Hvilke 10 lande havde størst areal med tropisk primær regnskov i 2020?','Mongabay – tropisk primærskov pr. land, Hansen/WRI-data','https://rainforests.mongabay.com/deforestation/','Som angivet i spørgsmålet',array['BRA','COD','IDN','PER','COL','BOL','VEN','PNG','GAB','COG']::text[],'country');
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-13','BRA','Brasilien','318,7',1);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-13','COD','Den Demokratiske Republik Congo','99,8',2);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-13','IDN','Indonesien','84,4',3);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-13','PER','Peru','67,2',4);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-13','COL','Colombia','53,3',5);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-13','BOL','Bolivia','38,1',6);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-13','VEN','Venezuela','38,1',6);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-13','PNG','Papua Ny Guinea','31,9',8);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-13','GAB','Gabon','22,4',9);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-13','COG','Republikken Congo','20,8',10);
insert into private.top10_questions (id,question,source,source_url,data_period,answers,answer_kind) values ('tenable-2026-14','Nævn 10 lande, der har flest forskellige nabolande med en landegrænse. Flere lande deler en placering; 10 forskellige svar er nok.','Oversigt over landenes landegrænser','https://en.wikipedia.org/wiki/List_of_countries_and_territories_by_number_of_land_borders','Som angivet i spørgsmålet',array['CHN','RUS','FRA','BRA','COD','DEU','SRB','TZA','TUR','AUT']::text[],'country');
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-14','CHN','Kina','14',1);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-14','RUS','Rusland','14',1);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-14','FRA','Frankrig','11',3);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-14','BRA','Brasilien','10',4);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-14','COD','Den Demokratiske Republik Congo','9',5);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-14','DEU','Tyskland','9',5);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-14','SRB','Serbien','8',7);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-14','TZA','Tanzania','8',7);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-14','TUR','Tyrkiet','8',7);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-14','AUT','Østrig','8',7);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-14','ZMB','Zambia','8 nabolande',7);
insert into private.top10_questions (id,question,source,source_url,data_period,answers,answer_kind) values ('tenable-2026-15','Hvilke 10 lande eller markeder havde flest McDonald’s-restauranter ved udgangen af 2024?','McDonald’s – Restaurants by Market 2024','https://corporate.mcdonalds.com/content/dam/sites/corp/nfl/pdf/Restaurants%20by%20Market%202024.pdf','Som angivet i spørgsmålet',array['USA','CHN','JPN','FRA','CAN','GBR','DEU','BRA','AUS','PHL']::text[],'country');
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-15','USA','USA','13.557',1);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-15','CHN','Kina','6.820',2);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-15','JPN','Japan','2.989',3);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-15','FRA','Frankrig','1.589',4);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-15','CAN','Canada','1.489',5);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-15','GBR','Storbritannien','1.470',6);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-15','DEU','Tyskland','1.367',7);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-15','BRA','Brasilien','1.173',8);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-15','AUS','Australien','1.068',9);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-15','PHL','Filippinerne','792',10);
insert into private.top10_questions (id,question,source,source_url,data_period,answers,answer_kind) values ('tenable-2026-16','Hvilke 10 lande eller markeder havde flest Starbucks-caféer i tredje kvartal af regnskabsåret 2026?','Visual Capitalist – Starbucks-butikker i 3. kvartal 2026','https://www.visualcapitalist.com/cp/mapped-how-many-starbucks-stores-are-in-each-country/','Som angivet i spørgsmålet',array['USA','CHN','KOR','JPN','CAN','GBR','MEX','TUR','TWN','IDN']::text[],'country');
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-16','USA','USA','16.933',1);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-16','CHN','Kina','8.103',2);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-16','KOR','Sydkorea','2.174',3);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-16','JPN','Japan','2.138',4);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-16','CAN','Canada','1.438',5);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-16','GBR','Storbritannien','1.377',6);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-16','MEX','Mexico','968',7);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-16','TUR','Tyrkiet','780',8);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-16','TWN','Taiwan','614',9);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-16','IDN','Indonesien','592',10);
insert into private.top10_questions (id,question,source,source_url,data_period,answers,answer_kind) values ('tenable-2026-17','Hvilke 10 lande havde flest IKEA-varehuse i den opgørelse, Visual Capitalist offentliggjorde i januar 2024?','Visual Capitalist – butikstal offentliggjort 13. januar 2024','https://www.visualcapitalist.com/charted-number-of-ikea-stores-by-country/','Som angivet i spørgsmålet',array['DEU','USA','CHN','FRA','ESP','ITA','GBR','SWE','CAN','NLD']::text[],'country');
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-17','DEU','Tyskland','55',1);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-17','USA','USA','52',2);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-17','CHN','Kina','37',3);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-17','FRA','Frankrig','36',4);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-17','ESP','Spanien','30',5);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-17','ITA','Italien','23',6);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-17','GBR','Storbritannien','22',7);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-17','SWE','Sverige','20',8);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-17','CAN','Canada','15',9);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-17','NLD','Nederlandene','13',10);
insert into private.top10_questions (id,question,source,source_url,data_period,answers,answer_kind) values ('tenable-2026-18','Hvilke 10 lande eller markeder havde flest 7-Eleven-butikker omkring udgangen af 2025?','Seven & i Holdings – virksomhedsoversigt med butikstal for 2025','https://www.7andi.com/library/ir/co/2026/file/en/pdf/2026_04_en.pdf','Som angivet i spørgsmålet',array['JPN','THA','USA','KOR','TWN','CHN','PHL','MYS','MEX','AUS']::text[],'country');
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-18','JPN','Japan','21.600',1);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-18','THA','Thailand','15.945',2);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-18','USA','USA','12.400',3);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-18','KOR','Sydkorea','11.040',4);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-18','TWN','Taiwan','7.650',5);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-18','CHN','Kina','5.600',6);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-18','PHL','Filippinerne','4.491',7);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-18','MYS','Malaysia','2.735',8);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-18','MEX','Mexico','2.079',9);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-18','AUS','Australien','765',10);
insert into private.top10_questions (id,question,source,source_url,data_period,answers,answer_kind) values ('tenable-2026-19','I hvilke 10 lande var 19-årige mænd i gennemsnit højest i 2019? Flere lande deler en placering; 10 forskellige svar er nok.','NCD-RisC – højde hos 5–19-årige','https://ncdrisc.org/data-downloads-height.html','Som angivet i spørgsmålet',array['NLD','MNE','EST','BIH','ISL','DNK','CZE','LVA','SVK','SVN']::text[],'country');
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-19','NLD','Nederlandene','183,78',1);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-19','MNE','Montenegro','183,30',2);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-19','EST','Estland','182,79',3);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-19','BIH','Bosnien-Hercegovina','182,47',4);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-19','ISL','Island','182,10',5);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-19','DNK','Danmark','181,89',6);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-19','CZE','Tjekkiet','181,19',7);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-19','LVA','Letland','181,17',8);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-19','SVK','Slovakiet','181,02',9);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-19','SVN','Slovenien','180,98',10);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-19','UKR','Ukraine','180,98 cm',10);
insert into private.top10_questions (id,question,source,source_url,data_period,answers,answer_kind) values ('tenable-2026-20','I hvilke 10 lande var 19-årige kvinder i gennemsnit lavest i 2019?','NCD-RisC – højde hos 5–19-årige','https://ncdrisc.org/data-downloads-height.html','Som angivet i spørgsmålet',array['GTM','BGD','NPL','TLS','MDG','LAO','PHL','MDV','IDN','PER']::text[],'country');
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-20','GTM','Guatemala','150,91',1);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-20','BGD','Bangladesh','152,38',2);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-20','NPL','Nepal','152,39',3);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-20','TLS','Østtimor','152,71',4);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-20','MDG','Madagaskar','153,06',5);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-20','LAO','Laos','153,10',6);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-20','PHL','Filippinerne','154,14',7);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-20','MDV','Maldiverne','154,28',8);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-20','IDN','Indonesien','154,36',9);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-20','PER','Peru','154,39',10);
insert into private.top10_questions (id,question,source,source_url,data_period,answers,answer_kind) values ('tenable-2026-21','Hvilke 10 FN-medlemslande havde det højeste gennemsnitlige BMI blandt voksne i WHO''s opgørelse for 2014?','WHO – indikator for gennemsnitligt BMI','https://www.who.int/data/gho/data/indicators/indicator-details/GHO/NCD_BMI_MEAN','Som angivet i spørgsmålet',array['NRU','TON','WSM','KWT','KNA','KIR','LCA','FSM','PLW','TUV']::text[],'country');
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-21','NRU','Nauru','32,5',1);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-21','TON','Tonga','31,9',2);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-21','WSM','Samoa','31,7',3);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-21','KWT','Kuwait','30,0',4);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-21','KNA','Saint Kitts og Nevis','29,7',5);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-21','KIR','Kiribati','29,6',6);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-21','LCA','Saint Lucia','29,6',6);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-21','FSM','Mikronesiens Forenede Stater','29,4',8);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-21','PLW','Palau','29,4',8);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-21','TUV','Tuvalu','29,3',10);
insert into private.top10_questions (id,question,source,source_url,data_period,answers,answer_kind) values ('tenable-2026-22','Hvilke 10 lande havde i 2019 den største forskel i gennemsnitshøjde mellem 19-årige mænd og kvinder?','NCD-RisC – højde hos 5–19-årige','https://ncdrisc.org/data-downloads-height.html','Som angivet i spørgsmålet',array['BEL','JOR','LBN','MAR','TUN','IRQ','BIH','POL','KWT','TUR']::text[],'country');
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-22','BEL','Belgien','15,69',1);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-22','JOR','Jordan','15,38',2);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-22','LBN','Libanon','15,29',3);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-22','MAR','Marokko','15,17',4);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-22','TUN','Tunesien','15,16',5);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-22','IRQ','Irak','15,04',6);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-22','BIH','Bosnien-Hercegovina','15,00',7);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-22','POL','Polen','14,91',8);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-22','KWT','Kuwait','14,86',9);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-22','TUR','Tyrkiet','14,56',10);
insert into private.top10_questions (id,question,source,source_url,data_period,answers,answer_kind) values ('tenable-2026-23','Hvilke 10 FN-medlemslande havde den højeste forventede levealder ved fødslen i FN''s fremskrivning for 2026?','FN – World Population Prospects','https://population.un.org/wpp/','Som angivet i spørgsmålet',array['MCO','SMR','JPN','KOR','AND','CHE','AUS','ITA','SGP','ESP']::text[],'country');
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-23','MCO','Monaco','86,73',1);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-23','SMR','San Marino','86,03',2);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-23','JPN','Japan','85,15',3);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-23','KOR','Sydkorea','84,64',4);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-23','AND','Andorra','84,46',5);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-23','CHE','Schweiz','84,37',6);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-23','AUS','Australien','84,34',7);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-23','ITA','Italien','84,18',8);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-23','SGP','Singapore','84,13',9);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-23','ESP','Spanien','84,08',10);
insert into private.top10_questions (id,question,source,source_url,data_period,answers,answer_kind) values ('tenable-2026-24','Hvilke 10 lande havde den laveste medianalder ifølge FN''s fremskrivning for 1. juli 2026?','FN – World Population Prospects','https://population.un.org/wpp/','Som angivet i spørgsmålet',array['CAF','SOM','NER','TCD','MLI','COD','BDI','MOZ','AGO','UGA']::text[],'country');
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-24','CAF','Den Centralafrikanske Republik','14,6',1);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-24','SOM','Somalia','15,6',2);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-24','NER','Niger','15,7',3);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-24','TCD','Tchad','15,7',3);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-24','MLI','Mali','15,9',5);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-24','COD','Den Demokratiske Republik Congo','15,9',5);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-24','BDI','Burundi','16,6',7);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-24','MOZ','Mozambique','16,6',7);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-24','AGO','Angola','16,7',9);
insert into private.top10_answer_entries(question_id,code,name,value,display_rank) values ('tenable-2026-24','UGA','Uganda','17,1',10);

-- Fælles danske og engelske alternativer fra facitfilen.
update private.top10_answer_entries e set aliases=e.aliases || a.aliases
from (values
 ('COD',array['DR Congo','DRC','Congo-Kinshasa','Democratic Republic of the Congo']),
 ('COG',array['Congo-Brazzaville','Republic of the Congo']),
 ('CAF',array['Centralafrikanske Republik','Central African Republic','CAR']),
 ('KAZ',array['Kazakhstan']),('KGZ',array['Kyrgyzstan']),
 ('FSM',array['Mikronesien','Federated States of Micronesia','FSM']),
 ('MMR',array['Burma']),('NLD',array['Holland','Netherlands']),
 ('GBR',array['Det Forenede Kongerige','United Kingdom','UK']),
 ('KOR',array['South Korea','Republic of Korea']),('CZE',array['Czechia','Czech Republic']),
 ('TUR',array['Türkiye','Turkey']),('TJK',array['Tajikistan']),
 ('USA',array['United States','United States of America','De Forenede Stater']),
 ('TLS',array['Timor-Leste','East Timor'])
) a(code,aliases) where e.question_id like 'tenable-2026-%' and e.code=a.code;

-- Ekstra svar med delt placering kan indtage en endnu tom plads med samme rang.
create or replace function private.top10_player_score(p_room uuid,p_round integer,p_player uuid)
returns table(points integer,correct_count integer,best_rank integer)
language sql stable set search_path='' as $$
 select coalesce(sum(11-coalesce(e.display_rank,x.n)),0)::integer,count(*)::integer,min(coalesce(e.display_rank,x.n))::integer
 from private.top10_rounds r join private.top10_questions q on q.id=r.question_id
 cross join lateral unnest(coalesce(r.answers_override,q.answers)) with ordinality x(code,n)
 left join private.top10_answer_entries e on e.question_id=q.id and e.code=x.code
 where r.room_id=p_room and r.round_number=p_round and r.found->>x.code=p_player::text;
$$;
create or replace function private.get_geography_game_before_connections(p_room_id uuid) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare game public.party_games%rowtype; rr private.top10_rounds%rowtype; q private.top10_questions%rowtype;
begin
 if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable'; end if;
 select * into game from public.party_games where room_id=p_room_id;
 if not found or game.quiz_type<>'top10' then return private.get_geography_game_before_top10(p_room_id); end if;
 select * into strict rr from private.top10_rounds where room_id=p_room_id and round_number=game.round_number;
 select * into strict q from private.top10_questions where id=rr.question_id;
 return jsonb_build_object('type','top10','phase',game.phase,'round',game.round_number,'deadline',game.deadline,'server_now',clock_timestamp(),'revision',game.revision,'winner_id',game.winner_id,'question',q.question,'answer_kind',q.answer_kind,'turn_player',rr.turn_player,'solo',(select is_solo from private.geography_games where room_id=p_room_id),
 'additional_answers',case when game.phase<>'guessing' then (select coalesce(jsonb_agg(jsonb_build_object('name',e.name,'rank',e.display_rank,'value',e.value) order by e.name),'[]'::jsonb) from private.top10_answer_entries e where e.question_id=q.id and not e.code=any(coalesce(rr.answers_override,q.answers))) else '[]'::jsonb end,
 'slots',(select jsonb_agg(case when rr.found ? x.code or game.phase<>'guessing' then jsonb_build_object('code',x.code,'rank',coalesce(e.display_rank,x.n),'name',coalesce(e.name,c.name_da,rc.name_da,x.code),'value',e.value,'lat',c.lat,'lng',c.lng,'player_id',rr.found->>x.code) else null end order by x.n) from unnest(coalesce(rr.answers_override,q.answers)) with ordinality x(code,n) left join private.top10_answer_entries e on e.question_id=q.id and e.code=x.code left join private.globe_map_countries c on c.code=case when x.code='SSD' then 'SDS' else x.code end left join private.rare_countries rc on rc.code=x.code),
 'players',(select jsonb_agg(jsonb_build_object('id',p.player_id,'name',p.display_name,'lives',g.lives,'lost_life',g.lost_life,'errors',coalesce((rr.errors->>p.player_id::text)::integer,0)) order by p.position) from public.party_players p join private.globe_players g on g.room_id=p.room_id and g.player_id=p.player_id where p.room_id=p_room_id));
end; $$;
create or replace function public.submit_top10_answer(p_room_id uuid,p_round integer,p_answer text) returns jsonb language plpgsql security definer set search_path='' as $$
declare game public.party_games%rowtype; rr private.top10_rounds%rowtype; answer text; solo boolean; next_player uuid; parts text[]; first_code text; second_code text; replacement integer; answer_rank integer;
begin
 if not private.is_party_member(p_room_id) then raise exception 'party_room_unavailable'; end if;
 if p_answer is null or char_length(btrim(p_answer)) not between 1 and 140 then raise exception 'rare_answer_length'; end if;
 select * into game from public.party_games where room_id=p_room_id for update;
 if not found or game.quiz_type<>'top10' or game.round_number<>p_round or game.phase<>'guessing' or game.deadline<=clock_timestamp() then raise exception 'globe_round_closed'; end if;
 select * into strict rr from private.top10_rounds where room_id=p_room_id and round_number=p_round;
 if rr.turn_player<>auth.uid() then raise exception 'party_turn_changed'; end if;
 select is_solo into solo from private.geography_games where room_id=p_room_id;
 if rr.question_id like 'tenable-2026-%' and private.rare_normalize(btrim(p_answer))='congo' then return jsonb_build_object('status','ambiguous'); end if;
 if (select answer_kind from private.top10_questions where id=rr.question_id)='pair' then
  parts:=regexp_split_to_array(btrim(p_answer), '\s+og\s+|\s*[,;+&/]\s*', 'i');
  if cardinality(parts)=2 then
   if private.rare_normalize(parts[1])='congo' or private.rare_normalize(parts[2])='congo' then return jsonb_build_object('status','ambiguous');end if;
   first_code:=private.match_quiz_answer(parts[1],'country'); second_code:=private.match_quiz_answer(parts[2],'country');
   select e.code into answer from private.top10_answer_entries e where e.question_id=rr.question_id and e.code in (first_code||':'||second_code,second_code||':'||first_code) limit 1;
  end if;
 end if;
 -- Match names and aliases within this list first; only accept an unambiguous typo.
 if answer is null then select min(code) into answer from (
   select distinct e.code from private.top10_answer_entries e
   cross join lateral unnest(array_prepend(e.name,e.aliases)) n(name)
   where e.question_id=rr.question_id and private.rare_normalize(n.name)=private.rare_normalize(btrim(p_answer))
 ) exact_matches having count(*)=1; end if;
 if answer is null and (select answer_kind from private.top10_questions where id=rr.question_id)='country' then
   answer:=case when private.rare_normalize(btrim(p_answer)) in ('sydsudan','south sudan') then 'SSD' else private.match_quiz_answer(btrim(p_answer),'country') end;
 end if;
 if answer is null and char_length(private.rare_normalize(p_answer))>=5 then
   select min(code) into answer from (
     select distinct e.code from private.top10_answer_entries e
     cross join lateral unnest(array_prepend(e.name,e.aliases)) n(name)
     where e.question_id=rr.question_id and private.quiz_edit_distance_one(private.rare_normalize(n.name),private.rare_normalize(btrim(p_answer)))
   ) typo_matches having count(*)=1;
 end if;
 if answer is not null and rr.found ? answer then return jsonb_build_object('status','duplicate'); end if;
 if rr.question_id in ('tenable-2026-14','tenable-2026-19') and answer is not null and not exists(select 1 from private.top10_questions where id=rr.question_id and answer=any(coalesce(rr.answers_override,answers))) and exists(select 1 from private.top10_answer_entries where question_id=rr.question_id and code=answer) then
  select display_rank into answer_rank from private.top10_answer_entries where question_id=rr.question_id and code=answer;
  select x.n::integer into replacement from private.top10_questions q cross join lateral unnest(coalesce(rr.answers_override,q.answers)) with ordinality x(code,n)
   join private.top10_answer_entries e on e.question_id=q.id and e.code=x.code
   where q.id=rr.question_id and not (rr.found ? x.code) order by (e.display_rank=answer_rank) desc, x.n desc limit 1;
  if replacement is not null then
   rr.answers_override:=coalesce(rr.answers_override,(select answers from private.top10_questions where id=rr.question_id));
   rr.answers_override[replacement]:=answer;
   update private.top10_rounds set answers_override=rr.answers_override where room_id=p_room_id and round_number=p_round;
  end if;
 end if;
 if answer is null or not exists(select 1 from private.top10_questions where id=rr.question_id and answer=any(coalesce(rr.answers_override,answers))) then
  if not solo then perform private.top10_error(p_room_id,p_round,auth.uid(),false); end if;
  return jsonb_build_object('status','incorrect');
 end if;
 next_player:=private.next_quiz_player(p_room_id,auth.uid());
 update private.top10_rounds t set found=t.found||jsonb_build_object(answer,auth.uid()),turn_player=coalesce(next_player,auth.uid()) where room_id=p_room_id and round_number=p_round returning * into rr;
 if not solo and not (auth.uid()=any(rr.healed_players)) and (select points from private.top10_player_score(p_room_id,p_round,auth.uid()))>30 then
  update private.top10_rounds set healed_players=array_append(healed_players,auth.uid()) where room_id=p_room_id and round_number=p_round;
  update private.globe_players set lives=least(lives+1,5) where room_id=p_room_id and player_id=auth.uid() and lives>0;
 end if;
 if not solo and (select count(*) from jsonb_object_keys(rr.found))=10 then
  perform private.finish_top10_points(p_room_id,p_round);
 else
  update public.party_games set phase=case when (select count(*) from jsonb_object_keys(rr.found))=10 then 'results' else 'guessing' end,deadline=case when (select count(*) from jsonb_object_keys(rr.found))=10 then clock_timestamp() when solo then clock_timestamp()+interval '100 years' else clock_timestamp()+interval '30 seconds' end,revision=revision+1 where room_id=p_room_id;
 end if;
 return jsonb_build_object('status','correct','code',answer);
end; $$;
commit;
