begin;

-- Categories may now appear on either axis. Existing round IDs are preserved.
alter table private.geography_grid_categories drop column if exists axis;

-- Categories are checked on the server against these fixed ISO alpha-3 lists.

-- Befolkning
insert into private.geography_grid_categories (id,label,countries,description) values
  ('population-high', 'Over 10 mio. indbyggere', string_to_array('AFG AGO ARE ARG AUS AZE BDI BEL BEN BFA BGD BOL BRA CAN CHL CHN CIV CMR COD COL CUB CZE DEU DOM DZA ECU EGY ESP ETH FRA GBR GHA GIN GRC GTM HND HTI IDN IND IRN IRQ ITA JOR JPN KAZ KEN KHM KOR LKA MAR MDG MEX MLI MMR MOZ MWI MYS NER NGA NLD NPL PAK PER PHL PNG POL PRK PRT ROU RUS RWA SAU SDN SEN SOM SSD SWE SYR TCD THA TJK TUN TUR TZA UGA UKR USA UZB VEN VNM YEM ZAF ZMB ZWE',' '), 'Verdensbanken, WDI 2023; SP.POP.TOTL. Vatikanstaten fra Vatikanstatens folketal (31.12.2024).'),
  ('population-over-100m', 'Over 100 mio. indbyggere', string_to_array('BGD BRA CHN COD EGY ETH IDN IND JPN MEX NGA PAK PHL RUS USA VNM',' '), 'Verdensbanken, WDI 2023; SP.POP.TOTL. Vatikanstaten fra Vatikanstatens folketal (31.12.2024).'),
  ('population-under-million', 'Under 1 mio. indbyggere', string_to_array('AND ATG BHS BLZ BRB BRN BTN COM CPV DMA FJI FSM GRD GUY ISL KIR KNA LCA LIE LUX MCO MDV MHL MLT MNE NRU PLW SLB SMR STP SUR SYC TON TUV VAT VCT VUT WSM',' '), 'Verdensbanken, WDI 2023; SP.POP.TOTL. Vatikanstaten fra Vatikanstatens folketal (31.12.2024).'),
  ('population-5-to-20m', '5–20 mio. indbyggere', string_to_array('ARE AUT AZE BDI BEL BEN BGR BLR BOL CAF CHE CHL COG CRI CUB CZE DNK DOM ECU FIN GIN GRC GTM HND HTI HUN IRL ISR JOR KGZ KHM LAO LBN LBR LBY MRT NIC NLD NOR NZL OMN PNG PRT PRY PSE ROU RWA SEN SGP SLE SLV SOM SRB SSD SVK SWE TCD TGO TJK TKM TUN ZWE',' '), 'Verdensbanken, WDI 2023; SP.POP.TOTL. Vatikanstaten fra Vatikanstatens folketal (31.12.2024).'),
  ('population-over-denmark', 'Flere indbyggere end Danmark', string_to_array('AFG AGO ARE ARG AUS AUT AZE BDI BEL BEN BFA BGD BGR BLR BOL BRA CAN CHE CHL CHN CIV CMR COD COG COL CUB CZE DEU DOM DZA ECU EGY ESP ETH FRA GBR GHA GIN GRC GTM HND HTI HUN IDN IND IRN IRQ ISR ITA JOR JPN KAZ KEN KGZ KHM KOR LAO LBY LKA MAR MDG MEX MLI MMR MOZ MWI MYS NER NGA NIC NLD NPL PAK PER PHL PNG POL PRK PRT PRY ROU RUS RWA SAU SDN SEN SLE SLV SOM SRB SSD SWE SYR TCD TGO THA TJK TKM TUN TUR TZA UGA UKR USA UZB VEN VNM YEM ZAF ZMB ZWE',' '), 'Verdensbanken, WDI 2023; SP.POP.TOTL. Vatikanstaten fra Vatikanstatens folketal (31.12.2024).'),
  ('population-under-copenhagen', 'Færre indbyggere end København Kommune', string_to_array('AND ATG BHS BLZ BRB BRN CPV DMA FSM GRD ISL KIR KNA LCA LIE MCO MDV MHL MLT MNE NRU PLW SMR STP SUR SYC TON TUV VAT VCT VUT WSM',' '), 'Verdensbanken, WDI 2023; SP.POP.TOTL. Vatikanstaten fra Vatikanstatens folketal (31.12.2024). København Kommune: 659.350 ved udgangen af 2023, Årsrapport 2024.'),
  ('population-world-top10', 'Top 10 i verden efter folketal', string_to_array('BGD BRA CHN IDN IND MEX NGA PAK RUS USA',' '), 'Verdensbanken, WDI 2023; SP.POP.TOTL'),
  ('population-europe-top10', 'Top 10 i Europa efter folketal', string_to_array('DEU ESP FRA GBR ITA NLD POL ROU RUS UKR',' '), 'Verdensbanken, WDI 2023; SP.POP.TOTL. Kontinent som i Quiz.'),
  ('population-density-low', 'Under 25 indb. pr. km²', string_to_array('ARG AUS BLZ BOL BTN BWA CAF CAN COG DZA FIN GAB GUY ISL KAZ LBY MLI MNG MRT NAM NER NOR NZL OMN PNG PRY RUS SAU SSD SUR TCD TKM URY',' '), 'Verdensbanken, WDI 2023; EN.POP.DNST. Suppleret med folketal/areal ved manglende observation.'),
  ('population-density-high', 'Over 200 indb. pr. km²', string_to_array('ATG BDI BEL BGD BHR BRB CHE COM DEU DOM GBR GMB GRD HTI IND ISR JAM JPN KOR KWT LBN LCA LIE LKA LUX MCO MDV MHL MLT MUS MWI NGA NLD NPL NRU PAK PHL PRK PSE QAT RWA SGP SLV SMR STP SYC TTO TUV UGA VAT VCT VNM',' '), 'Verdensbanken, WDI 2023; EN.POP.DNST. Suppleret med folketal/areal ved manglende observation.'),
  ('population-mostly-urban', 'Over 75 % bor i byområder', string_to_array('AND ARE ARG AUS BEL BGR BHR BHS BLR BRA BRN CAN CHL COL CRI CUB DEU DJI DNK DOM DZA ESP FIN FRA GAB GBR GRC IRN ISL ISR JOR JPN KOR KWT LBN LBY LUX MCO MEX MHL MLT MYS NLD NOR NRU NZL OMN PER PLW PSE QAT RUS SAU SGP SLV SMR STP SWE TUR URY USA VAT VEN',' '), 'CIA World Factbook (arkiveret), landeprofiler; urban population (2023).'),
  ('population-young', 'Medianalder under 25 år', string_to_array('AFG AGO BDI BEN BFA BOL BWA CAF CIV CMR COD COG COM DJI EGY ERI ETH FSM GAB GHA GIN GMB GNB GNQ GTM HND HTI IRQ JOR KEN KIR LAO LBR LSO MDG MHL MLI MOZ MRT MWI NAM NER NGA NPL NRU PAK PNG PSE RWA SDN SEN SLB SLE SOM SSD STP SWZ SYR TCD TGO TJK TLS TON TUV TZA UGA VUT WSM YEM ZMB ZWE',' '), 'FN World Population Prospects 2024, estimat for 2023, via Our World in Data.')
on conflict (id) do update set label=excluded.label, countries=excluded.countries, description=excluded.description;

-- Flagets farver
insert into private.geography_grid_categories (id,label,countries,description) values
  ('flag-red-white', 'Rødt og hvidt i flaget', string_to_array('AFG ARE ATG AUS AUT AZE BDI BGR BHR BLR BLZ BOL BRN CAF CAN CHE CHL COM CPV CRI CUB CZE DJI DMA DNK DOM DZA ECU EGY ESP FJI FRA GBR GEO GMB GNQ GTM GUY HRV HTI HUN IDN IRN IRQ ISL ITA JOR JPN KEN KHM KIR KNA KOR KWT LAO LBN LBR LBY LUX LVA MCO MDG MDV MEX MLT MMR MNE MOZ MYS NAM NLD NOR NPL NZL OMN PAN PER PHL PNG POL PRK PRT PRY PSE QAT RUS SDN SGP SRB SSD SUR SVK SVN SWZ SYC SYR TGO THA TJK TKM TLS TON TTO TUN TUR UGA USA UZB VAT VEN WSM YEM ZAF ZWE',' '), 'CIA World Factbook (arkiveret), landeprofiler; beskrevet nationalflag med statsvåben hvor det indgår. Nuancer samles, og guld regnes som gul.'),
  ('flag-blue-yellow-any', 'Blåt og gult i flaget', string_to_array('AND ARG ATG BHS BIH BLZ BOL BRA BRB CAF COD COL COM CPV CRI DOM ECU ERI ESP ETH FJI GAB GNQ GTM HRV HTI KAZ KIR LCA LIE MDA MEX MNE MNG MUS MYS NAM NIC NRU PHL PLW PRT PRY ROU RWA SLB SLV SMR SRB SSD SWE SWZ SYC TCD TUV TZA UKR URY VCT VEN ZAF',' '), 'CIA World Factbook (arkiveret), landeprofiler; beskrevet nationalflag med statsvåben hvor det indgår. Nuancer samles, og guld regnes som gul.'),
  ('flag-green-black', 'Grønt og sort i flaget', string_to_array('AFG ARE BLZ BOL DMA ECU GHA GNB GUY HTI IRQ JAM JOR KEN KNA KWT LBY LSO MDA MEX MNE MOZ MWI NIC PSE SDN SLV SSD STP SYR TZA VUT ZAF ZMB ZWE',' '), 'CIA World Factbook (arkiveret), landeprofiler; beskrevet nationalflag med statsvåben hvor det indgår. Nuancer samles, og guld regnes som gul.'),
  ('flag-orange', 'Orange i flaget', string_to_array('ARM BTN CIV CYP IND IRL LKA MHL NER ZMB',' '), 'CIA World Factbook (arkiveret), landeprofiler; beskrevet nationalflag med statsvåben hvor det indgår. Nuancer samles, og guld regnes som gul. Safran og kobberorange medregnes.'),
  ('flag-purple', 'Lilla i flaget', string_to_array('DMA ESP NIC SLV',' '), 'CIA World Factbook (arkiveret), landeprofiler; beskrevet nationalflag med statsvåben hvor det indgår. Nuancer samles, og guld regnes som gul. Inkl. farve i våbenskjoldet og regnbuer med lilla.'),
  ('flag-no-red-blue', 'Hverken rødt eller blåt i flaget', string_to_array('BTN CIV CYP IRL JAM NER NGA PAK SAU',' '), 'CIA World Factbook (arkiveret), landeprofiler; beskrevet nationalflag med statsvåben hvor det indgår. Nuancer samles, og guld regnes som gul.'),
  ('flag-two-colors', 'Præcis to flagfarver', string_to_array('ALB AUT BGD BHR CAN CHE CHN DNK FIN FSM GEO GRC HND IDN ISR JPN KAZ KGZ LVA MAR MCO MKD NGA PAK PLW POL QAT SAU SGP SOM SWE TON TUN TUR TUV UKR VNM',' '), 'CIA World Factbook (arkiveret), landeprofiler; beskrevet nationalflag med statsvåben hvor det indgår. Nuancer samles, og guld regnes som gul.'),
  ('flag-four-colors', 'Mindst fire flagfarver', string_to_array('AFG ARE ATG AZE BLZ BOL BRA BRN BTN CAF COM CPV CRI DJI DMA DOM ECU EGY ERI ESP ETH FJI GHA GMB GNB GNQ GTM GUY HRV HTI IND IRQ JOR KEN KHM KIR KNA KOR KWT LBY LCA LKA LSO MDA MEX MMR MNE MOZ MUS MYS NAM NIC PHL PNG PRT PRY PSE SDN SLB SLV SMR SRB SSD STP SUR SWZ SYC SYR TGO TJK TLS TZA UGA UZB VAT VEN VUT ZAF ZMB ZWE',' '), 'CIA World Factbook (arkiveret), landeprofiler; beskrevet nationalflag med statsvåben hvor det indgår. Nuancer samles, og guld regnes som gul.'),
  ('flag-vertical-stripes', 'Tre lodrette striber', string_to_array('AND BEL CAN CIV CMR FRA GIN GTM IRL ITA MDA MEX MLI MNG NGA PER ROU SEN TCD VCT',' '), 'CIA World Factbook (arkiveret), landeprofiler; beskrevet nationalflag med statsvåben hvor det indgår. Nuancer samles, og guld regnes som gul. Tre gennemgående lodrette bånd, også med symbol.'),
  ('flag-horizontal-stripes', 'Tre vandrette striber', string_to_array('ARE ARG ARM AUT AZE BGR BHS BOL COL DEU ECU EGY ESP ETH GAB GHA HRV HUN IND IRN IRQ KHM LAO LBN LTU LUX LVA MRT MWI NER NLD PRY PSE RUS SLE SLV SRB SVK SVN SYR TJK VEN YEM',' '), 'CIA World Factbook (arkiveret), landeprofiler; beskrevet nationalflag med statsvåben hvor det indgår. Nuancer samles, og guld regnes som gul. Tre gennemgående vandrette bånd, også med symbol. Flag med trekant eller felt ved stangen tælles med, hvis striberne ellers løber vandret.'),
  ('flag-diagonal-stripe', 'Diagonal stribe i flaget', string_to_array('AUS BRN COD COG FJI GBR KNA MHL NAM NZL SYC TTO TUV TZA',' '), 'CIA World Factbook (arkiveret), landeprofiler; beskrevet nationalflag med statsvåben hvor det indgår. Nuancer samles, og guld regnes som gul. Stribe, der løber skråt gennem dugen. Skillelinjer og trekanter alene tæller ikke.'),
  ('flag-only-red-white-blue', 'Kun rødt, hvidt og blåt i flaget', string_to_array('AUS CHL CUB CZE FRA GBR ISL LAO LBR LUX NLD NOR NPL NZL PAN PRK RUS SVK SVN THA USA WSM',' '), 'CIA World Factbook (arkiveret), landeprofiler; beskrevet nationalflag med statsvåben hvor det indgår. Nuancer samles, og guld regnes som gul.')
on conflict (id) do update set label=excluded.label, countries=excluded.countries, description=excluded.description;

-- Flagets symboler
insert into private.geography_grid_categories (id,label,countries,description) values
  ('flag-star', 'Mindst én stjerne på flaget', string_to_array('AUS AZE BDI BFA BIH BRA CAF CHL CHN CMR COD COM CPV CUB DJI DMA DZA ETH FSM GHA GNB GNQ GRD GTM HND ISR JOR KNA LBR LBY MAR MDA MHL MMR MOZ MRT MYS NRU NZL PAK PAN PHL PNG PRK PRY SEN SGP SLB SOM SSD STP SUR SVN SYR TGO TJK TKM TLS TUN TUR TUV USA UZB VEN VNM WSM ZWE',' '), 'CIA World Factbook (arkiveret), landeprofiler; beskrevet nationalflag med statsvåben hvor det indgår. Nuancer samles, og guld regnes som gul. Inkl. Davidsstjernen og pentagrammer.'),
  ('flag-one-star', 'Præcis én stjerne på flaget', string_to_array('AZE BFA CAF CHL CMR COD CUB DJI DZA ETH GHA GNB ISR JOR LBR LBY MAR MHL MMR MOZ MRT MYS NRU PAK PRK PRY SEN SOM SSD SUR TLS TUN TUR VNM ZWE',' '), 'CIA World Factbook (arkiveret), landeprofiler; beskrevet nationalflag med statsvåben hvor det indgår. Nuancer samles, og guld regnes som gul. Inkl. Davidsstjernen og pentagrammer.'),
  ('flag-crescent', 'Halvmåne på flaget', string_to_array('AZE BRN COM DZA LBY MDA MDV MRT MYS PAK SGP TKM TUN TUR UZB',' '), 'CIA World Factbook (arkiveret), landeprofiler; beskrevet nationalflag med statsvåben hvor det indgår. Nuancer samles, og guld regnes som gul.'),
  ('flag-sun', 'Sol på flaget', string_to_array('ARG ATG BGD ECU JPN KAZ KGZ KIR MKD MNG MWI NAM NPL PHL RWA URY',' '), 'CIA World Factbook (arkiveret), landeprofiler; beskrevet nationalflag med statsvåben hvor det indgår. Nuancer samles, og guld regnes som gul. Inkl. cirkelskiver der forestiller solen.'),
  ('flag-disc', 'Cirkelskive på flaget', string_to_array('BDI BGD BLZ BRA DMA ETH GRD JPN KOR LAO NER PLW PRK TUN',' '), 'CIA World Factbook (arkiveret), landeprofiler; beskrevet nationalflag med statsvåben hvor det indgår. Nuancer samles, og guld regnes som gul. Inkl. cirkelskiver som baggrund for et symbol.'),
  ('flag-cross', 'Kors på flaget', string_to_array('AUS BDI CHE DMA DNK DOM FIN FJI GBR GEO GRC ISL JAM MDA MLT NOR NZL PNG SRB SVK SWE TON TUV WSM',' '), 'CIA World Factbook (arkiveret), landeprofiler; beskrevet nationalflag med statsvåben hvor det indgår. Nuancer samles, og guld regnes som gul. Inkl. heraldiske kors og Union Jack.'),
  ('flag-bird', 'Fugl på flaget', string_to_array('ALB BOL DMA EGY FJI GTM KAZ KIR MDA MEX MNE PNG SRB UGA ZMB ZWE',' '), 'CIA World Factbook (arkiveret), landeprofiler; beskrevet nationalflag med statsvåben hvor det indgår. Nuancer samles, og guld regnes som gul. Fugl, der er tegnet på flaget, også i våbenskjoldet.'),
  ('flag-mythical', 'Mytisk væsen på flaget', string_to_array('BTN MLT',' '), 'CIA World Factbook (arkiveret), landeprofiler; beskrevet nationalflag med statsvåben hvor det indgår. Nuancer samles, og guld regnes som gul. Drage på Bhutans flag og i Maltas Georgskors.'),
  ('flag-plant', 'Plante på flaget', string_to_array('AFG BLZ BOL CAN CYP DOM ERI FJI GNQ GRD GTM HTI LBN LKA MDA MEX PER SLV TKM',' '), 'CIA World Factbook (arkiveret), landeprofiler; beskrevet nationalflag med statsvåben hvor det indgår. Nuancer samles, og guld regnes som gul. Inkl. blade, grene og våbenskjolde.'),
  ('flag-crown', 'Krone på flaget', string_to_array('AND ESP HRV LIE MNE SMR SRB TJK VAT',' '), 'CIA World Factbook (arkiveret), landeprofiler; beskrevet nationalflag med statsvåben hvor det indgår. Nuancer samles, og guld regnes som gul. Inkl. kroner i våbenskjolde og den pavelige tiara.'),
  ('flag-text', 'Tekst på flaget', string_to_array('AFG AND BLZ BRA BRN DOM EGY ESP GNQ GTM HTI IRN IRQ NIC PRY SAU SLV SMR',' '), 'CIA World Factbook (arkiveret), landeprofiler; beskrevet nationalflag med statsvåben hvor det indgår. Nuancer samles, og guld regnes som gul. Synlige bogstaver, ord eller tal, også i våbenskjold.'),
  ('flag-not-rectangular', 'Flaget er ikke rektangulært', string_to_array('NPL',' '), 'CIA World Factbook (arkiveret), landeprofiler; beskrevet nationalflag med statsvåben hvor det indgår. Nuancer samles, og guld regnes som gul. Kvadratiske flag er rektangulære.')
on conflict (id) do update set label=excluded.label, countries=excluded.countries, description=excluded.description;

-- Landegrænser
insert into private.geography_grid_categories (id,label,countries,description) values
  ('border-none', 'Ingen landegrænser', string_to_array('ATG AUS BHR BHS BRB COM CPV CUB CYP DMA FJI FSM GRD ISL JAM JPN KIR KNA LCA MDG MDV MHL MLT MUS NRU NZL PHL PLW SGP SLB STP SYC TON TTO TUV VCT VUT WSM',' '), 'Projektets grænsegraf suppleret med REST Countries, inkl. oversøiske landegrænser mellem spilbare lande.'),
  ('one-border', 'Præcis én landnabo', string_to_array('BRN DOM GBR GMB HTI IRL KOR LKA LSO MCO PNG PRT QAT SMR TLS VAT',' '), 'Projektets grænsegraf suppleret med REST Countries, inkl. oversøiske landegrænser mellem spilbare lande.'),
  ('border-two', 'Præcis to landnaboer', string_to_array('AND ARE BGD BLZ BTN CAN CRI DNK ECU EST GNB GNQ KWT LBN LIE MAR MDA MNG NIC NPL PAN SLE SLV SWE SWZ TUN URY USA YEM',' '), 'Projektets grænsegraf suppleret med REST Countries, inkl. oversøiske landegrænser mellem spilbare lande.'),
  ('border-at-least-five', 'Mindst fem landnaboer', string_to_array('AFG ARG AUT AZE BFA BGR BLR BOL BRA CAF CHE CHN CIV CMR COD COG COL DEU DZA ETH FRA GIN HRV HUN IND IRN IRQ ISR ITA JOR KAZ KEN LAO LBY MLI MMR MOZ NER PER POL ROU RUS SAU SDN SEN SRB SSD SVK SYR TCD TUR TZA UGA UKR UZB ZAF ZMB',' '), 'Projektets grænsegraf suppleret med REST Countries, inkl. oversøiske landegrænser mellem spilbare lande.'),
  ('border-with-deu', 'Grænser til Tyskland', string_to_array('AUT BEL CHE CZE DNK FRA LUX NLD POL',' '), 'Projektets grænsegraf suppleret med REST Countries, inkl. oversøiske landegrænser mellem spilbare lande.'),
  ('border-with-bra', 'Grænser til Brasilien', string_to_array('ARG BOL COL FRA GUY PER PRY SUR URY VEN',' '), 'Projektets grænsegraf suppleret med REST Countries, inkl. oversøiske landegrænser mellem spilbare lande.'),
  ('border-with-chn', 'Grænser til Kina', string_to_array('AFG BTN IND KAZ KGZ LAO MMR MNG NPL PAK PRK RUS TJK VNM',' '), 'Projektets grænsegraf suppleret med REST Countries, inkl. oversøiske landegrænser mellem spilbare lande.'),
  ('border-germany-switzerland', 'Grænser til Tyskland og Schweiz', string_to_array('AUT FRA',' '), 'Projektets grænsegraf suppleret med REST Countries, inkl. oversøiske landegrænser mellem spilbare lande.'),
  ('border-landlocked', 'Grænser til et land uden havkyst', string_to_array('AFG AGO ALB ARG ARM AUT AZE BDI BEL BEN BFA BGR BIH BOL BRA BWA CAF CHE CHL CHN CIV CMR COD COG CZE DEU DJI DZA ERI ESP ETH FRA GEO GHA GIN GRC HRV HUN IND IRN ITA KAZ KEN KGZ KHM LBY LIE LTU LVA MKD MLI MMR MNE MOZ MRT MWI NAM NER NGA PAK PER POL PRY ROU RUS RWA SDN SEN SOM SRB SSD SVK SVN TCD TGO THA TJK TKM TUR TZA UGA UKR UZB VNM ZAF ZMB ZWE',' '), 'Projektets grænsegraf suppleret med REST Countries, inkl. oversøiske landegrænser mellem spilbare lande.; Natural Earth/REST Countries for havkyst.'),
  ('border-bigger', 'Grænser til et større land', string_to_array('AFG AGO ALB AND ARE ARG ARM AUT AZE BDI BEL BEN BFA BGD BGR BIH BLR BLZ BOL BRN BTN BWA CAF CHE CHL CHN CIV CMR COG COL CRI CZE DEU DJI DNK ECU EGY ERI ESP EST ETH FIN FRA GAB GEO GHA GIN GMB GNB GNQ GRC GTM GUY HND HRV HTI HUN IND IRL IRQ ISR ITA JOR KAZ KEN KGZ KHM KOR KWT LAO LBN LBR LBY LIE LKA LSO LTU LUX LVA MAR MCO MDA MEX MKD MLI MMR MNE MNG MOZ MRT MWI MYS NAM NER NGA NLD NOR NPL OMN PAK PAN PER PNG POL PRK PRT PRY PSE QAT ROU RWA SEN SLE SLV SMR SOM SRB SSD SUR SVK SVN SWE SWZ SYR TCD TGO THA TJK TKM TLS TUN TUR TZA UGA UKR URY USA UZB VAT VEN VNM YEM ZMB ZWE',' '), 'Projektets grænsegraf suppleret med REST Countries, inkl. oversøiske landegrænser mellem spilbare lande.; Verdensbanken, WDI 2023 AG.SRF.TOTL.K2 med REST Countries som reserve.'),
  ('border-triangle', 'To af landets naboer grænser til hinanden', string_to_array('AFG AGO ALB AND ARE ARG ARM AUT AZE BDI BEL BEN BFA BGD BGR BIH BLR BLZ BOL BRA BTN BWA CAF CHE CHL CHN CIV CMR COD COG COL CZE DEU DJI DZA ECU EGY ERI ESP EST ETH FIN FRA GAB GEO GHA GIN GNB GNQ GRC GTM GUY HND HRV HUN IND IRN IRQ ISR ITA JOR KAZ KEN KGZ KHM KWT LAO LBN LBR LBY LIE LTU LUX LVA MDA MEX MKD MLI MMR MNE MNG MOZ MRT MWI NAM NER NGA NLD NOR NPL OMN PAK PER POL PRK PRY PSE ROU RUS RWA SAU SDN SEN SLE SLV SOM SRB SSD SUR SVK SVN SWE SWZ SYR TCD TGO THA TJK TKM TUN TUR TZA UGA UKR URY UZB VEN VNM YEM ZAF ZMB ZWE',' '), 'Projektets grænsegraf suppleret med REST Countries, inkl. oversøiske landegrænser mellem spilbare lande.'),
  ('border-over-1000km', 'Landgrænse over 1.000 km med én nabo', string_to_array('AFG AGO ARG BFA BGD BLR BOL BRA BWA CAF CAN CHL CHN CMR COD COG COL DZA ECU EGY ERI ESP ETH FIN GAB GHA GIN GUY IDN IND IRN IRQ KAZ KGZ KHM LAO LBY LSO MAR MDA MEX MLI MMR MNG MOZ MRT MWI MYS NAM NER NGA NOR NPL PAK PER PRK PRT PRY RUS SAU SDN SOM SSD SWE TCD TGO THA TJK TKM TUN UKR URY USA UZB VEN VNM YEM ZAF ZMB ZWE',' '), 'CIA World Factbook (arkiveret), landeprofiler; Land boundaries, inkl. når en angivet del af grænsen er over 1.000 km.')
on conflict (id) do update set label=excluded.label, countries=excluded.countries, description=excluded.description;

-- Kyst og øer
insert into private.geography_grid_categories (id,label,countries,description) values
  ('coast-none', 'Ingen havkyst', string_to_array('AFG AND ARM AUT AZE BDI BFA BLR BOL BTN BWA CAF CHE CZE ETH HUN KAZ KGZ LAO LIE LSO LUX MDA MKD MLI MNG MWI NER NPL PRY RWA SMR SRB SSD SVK SWZ TCD TJK TKM UGA UZB VAT ZMB ZWE',' '), 'Projektets grænsegraf suppleret med REST Countries, inkl. oversøiske landegrænser mellem spilbare lande.; REST Countries, landlocked. Kaspiske Hav er en sø.'),
  ('coast-mediterranean', 'Kyst til Middelhavet', string_to_array('ALB BIH CYP DZA EGY ESP FRA GRC HRV ISR ITA LBN LBY MAR MCO MLT MNE PSE SVN SYR TUN TUR',' '), 'Natural Earth, Admin 0 Countries 1:10m; kystlinjer mod de navngivne have. Landet omfatter indlemmede oversøiske områder.'),
  ('coast-baltic', 'Kyst til Østersøen', string_to_array('DEU DNK EST FIN LTU LVA POL RUS SWE',' '), 'Natural Earth, Admin 0 Countries 1:10m; kystlinjer mod de navngivne have. Landet omfatter indlemmede oversøiske områder. Inkl. Øresund, de danske bælter og Østersøens bugter.'),
  ('coast-black-sea', 'Kyst til Sortehavet', string_to_array('BGR GEO ROU RUS TUR UKR',' '), 'Natural Earth, Admin 0 Countries 1:10m; kystlinjer mod de navngivne have. Landet omfatter indlemmede oversøiske områder.'),
  ('coast-red-sea', 'Kyst til Det Røde Hav', string_to_array('DJI EGY ERI ISR JOR SAU SDN YEM',' '), 'Natural Earth, Admin 0 Countries 1:10m; kystlinjer mod de navngivne have. Landet omfatter indlemmede oversøiske områder. Inkl. Aqababugten.'),
  ('coast-caribbean', 'Kyst til Det Caribiske Hav', string_to_array('ATG BLZ COL CRI CUB DMA DOM FRA GRD GTM HND HTI JAM KNA LCA MEX NIC PAN TTO VCT VEN',' '), 'Natural Earth, Admin 0 Countries 1:10m; kystlinjer mod de navngivne have. Landet omfatter indlemmede oversøiske områder. Inkl. kyster på caribiske øer, der vender mod Det Caribiske Hav.'),
  ('coast-indian', 'Kyst til Det Indiske Ocean', string_to_array('ARE AUS BGD BHR COM DJI EGY ERI FRA IDN IND IRN IRQ ISR JOR KEN KWT LKA MDG MDV MMR MOZ MUS MYS OMN PAK QAT SAU SDN SGP SOM SYC THA TLS TZA YEM ZAF',' '), 'Natural Earth, Admin 0 Countries 1:10m; kystlinjer mod de navngivne have. Landet omfatter indlemmede oversøiske områder. Inkl. randhave som Den Persiske Golf, Det Røde Hav og Andamanhavet.'),
  ('coast-atlantic-pacific', 'Kyst til både Atlanterhavet og Stillehavet', string_to_array('CAN CHL COL CRI FRA GTM HND MEX NIC PAN RUS USA',' '), 'Natural Earth, Admin 0 Countries 1:10m; kystlinjer mod de navngivne have. Landet omfatter indlemmede oversøiske områder. Inkl. randhave. For Frankrig medregnes oversøiske områder under landet.'),
  ('island-one', 'Ligger helt på én ø', string_to_array('BRB CYP DMA NRU',' '), 'Natural Earth, Admin 0 Countries 1:10m; inden for kortets opløsning.'),
  ('island-shared', 'Deler en ø med et andet land', string_to_array('BRN CAN DNK DOM FRA GBR HTI IDN IRL MYS NLD PNG TLS',' '), 'Natural Earth, Admin 0 Countries 1:10m; inkl. Hans Ø og Saint Martin.'),
  ('island-archipelago', 'Flere øer og intet fastland', string_to_array('ATG BHR BHS COM CPV CUB FJI FSM GBR GRD IDN ISL JAM JPN KIR KNA LCA LKA MDV MHL MLT MUS NZL PHL PLW SGP SLB STP SYC TON TTO TUV VCT VUT WSM',' '), 'Natural Earth, Admin 0 Countries 1:10m; hovedlandet består af øer (ikke Australien). Også lande med flere øer og en dominerende hovedø.'),
  ('capital-on-island', 'Hovedstaden ligger på en ø', string_to_array('ARE ATG BHR BHS BRB COM CPV CUB DMA DNK DOM FJI GBR GRD HTI IDN IRL ISL JAM JPN KIR KNA LCA LKA MDG MDV MHL MLT MUS NZL PHL PLW SGP SLB STP SYC TLS TON TTO TUV VCT VUT WSM',' '), 'Natural Earth, Admin 0 Countries 1:10m; hovedstad fra Quiz; også på en ø, som landet kun delvist omfatter.')
on conflict (id) do update set label=excluded.label, countries=excluded.countries, description=excluded.description;

-- Beliggenhed
insert into private.geography_grid_categories (id,label,countries,description) values
  ('region-EU', 'Ligger i Europa', string_to_array('ALB AND AUT BEL BGR BIH BLR CHE CYP CZE DEU DNK ESP EST FIN FRA GBR GRC HRV HUN IRL ISL ITA LIE LTU LUX LVA MCO MDA MKD MLT MNE NLD NOR POL PRT ROU RUS SMR SRB SVK SVN SWE UKR VAT',' '), 'Verdensdele fra Land i kontekst. Ét primært kontinent pr. land.'),
  ('region-AF', 'Ligger i Afrika', string_to_array('AGO BDI BEN BFA BWA CAF CIV CMR COD COG COM CPV DJI DZA EGY ERI ETH GAB GHA GIN GMB GNB GNQ KEN LBR LBY LSO MAR MDG MLI MOZ MRT MUS MWI NAM NER NGA RWA SDN SEN SLE SOM SSD STP SWZ SYC TCD TGO TUN TZA UGA ZAF ZMB ZWE',' '), 'Verdensdele fra Land i kontekst. Ét primært kontinent pr. land.'),
  ('region-AS', 'Ligger i Asien', string_to_array('AFG ARE ARM AZE BGD BHR BRN BTN CHN GEO IDN IND IRN IRQ ISR JOR JPN KAZ KGZ KHM KOR KWT LAO LBN LKA MDV MMR MNG MYS NPL OMN PAK PHL PRK PSE QAT SAU SGP SYR THA TJK TKM TUR UZB VNM YEM',' '), 'Verdensdele fra Land i kontekst. Ét primært kontinent pr. land.'),
  ('region-NA', 'Ligger i Nordamerika', string_to_array('ATG BHS BLZ BRB CAN CRI CUB DMA DOM GRD GTM HND HTI JAM KNA LCA MEX NIC PAN SLV TTO USA VCT',' '), 'Verdensdele fra Land i kontekst. Ét primært kontinent pr. land.'),
  ('region-SA', 'Ligger i Sydamerika', string_to_array('ARG BOL BRA CHL COL ECU GUY PER PRY SUR URY VEN',' '), 'Verdensdele fra Land i kontekst. Ét primært kontinent pr. land.'),
  ('region-OC', 'Ligger i Oceanien', string_to_array('AUS FJI FSM KIR MHL NRU NZL PLW PNG SLB TLS TON TUV VUT WSM',' '), 'Verdensdele fra Land i kontekst. Ét primært kontinent pr. land.'),
  ('region-transcontinental', 'Ligger på flere kontinenter', string_to_array('AZE CHL DNK EGY ESP FRA GEO IDN KAZ NLD RUS TUR USA',' '), 'Natural Earth, Admin 0 Countries 1:10m; Ural/Kaukasus som konvention samt indlemmede landdele i andre verdensdele. Grønland medregnes for Rigsfællesskabet.'),
  ('latitude-equator', 'Krydser ækvator', string_to_array('BRA COD COG COL ECU GAB IDN KEN SOM STP UGA',' '), 'Natural Earth, Admin 0 Countries 1:10m; landjord på linjen.'),
  ('latitude-arctic', 'Krydser den nordlige polarcirkel', string_to_array('CAN DNK FIN ISL NOR RUS SWE USA',' '), 'Natural Earth, Admin 0 Countries 1:10m; landjord på linjen; Rigsfællesskabets Grønland medregnes ved polarcirklen.'),
  ('latitude-north-tropic', 'Krydser den nordlige vendekreds', string_to_array('ARE BGD BHS CHN DZA EGY IND LBY MAR MEX MLI MMR MRT NER OMN SAU TCD',' '), 'Natural Earth, Admin 0 Countries 1:10m; landjord på linjen.'),
  ('latitude-south-tropic', 'Krydser den sydlige vendekreds', string_to_array('ARG AUS BRA BWA CHL MDG MOZ NAM PRY ZAF',' '), 'Natural Earth, Admin 0 Countries 1:10m; landjord på linjen.'),
  ('latitude-only-south', 'Hele landet er syd for ækvator', string_to_array('AGO ARG AUS BDI BOL BWA CHL COM FJI LSO MDG MOZ MUS MWI NAM NRU NZL PER PNG PRY RWA SLB SWZ SYC TLS TON TUV TZA URY VUT WSM ZAF ZMB ZWE',' '), 'Natural Earth, Admin 0 Countries 1:10m; kortlagt landjord, inkl. indlemmede oversøiske områder.'),
  ('longitude-both-sides', 'Land på begge sider af nulmeridianen', string_to_array('BFA DNK DZA ESP FJI FRA GBR GHA KIR MLI NLD NOR NZL RUS TGO USA',' '), 'Natural Earth, Admin 0 Countries 1:10m; kortlagt landjord med både negativ og positiv længdegrad. Indlemmede oversøiske områder medregnes.')
on conflict (id) do update set label=excluded.label, countries=excluded.countries, description=excluded.description;

-- Areal og natur
insert into private.geography_grid_categories (id,label,countries,description) values
  ('area-over-denmark', 'Større areal end Danmark', string_to_array('AFG AGO ARE ARG AUS AUT AZE BEN BFA BGD BGR BIH BLR BOL BRA BWA CAF CAN CHL CHN CIV CMR COD COG COL CRI CUB CZE DEU DOM DZA ECU EGY ERI ESP EST ETH FIN FRA GAB GBR GEO GHA GIN GRC GTM GUY HND HRV HUN IDN IND IRL IRN IRQ ISL ITA JOR JPN KAZ KEN KGZ KHM KOR LAO LBR LBY LKA LTU LVA MAR MDG MEX MLI MMR MNG MOZ MRT MWI MYS NAM NER NGA NIC NOR NPL NZL OMN PAK PAN PER PHL PNG POL PRK PRT PRY ROU RUS SAU SDN SEN SLE SOM SRB SSD SUR SVK SWE SYR TCD TGO THA TJK TKM TUN TUR TZA UGA UKR URY USA UZB VEN VNM YEM ZAF ZMB ZWE',' '), 'Verdensbanken, WDI 2023; AG.SRF.TOTL.K2 (samlet areal), REST Countries for manglende observationer.'),
  ('area-under-zealand', 'Mindre areal end Sjælland', string_to_array('AND ATG BHR BRB BRN COM CPV DMA FSM GRD KIR KNA LCA LIE LUX MCO MDV MHL MLT MUS NRU PLW PSE SGP SMR STP SYC TON TTO TUV VAT VCT WSM',' '), 'Verdensbanken, WDI 2023; AG.SRF.TOTL.K2 (samlet areal), REST Countries for manglende observationer. Sjælland: 7.016 km² (Trap Danmark).'),
  ('area-over-million', 'Over 1 mio. km²', string_to_array('AGO ARG AUS BOL BRA CAN CHN COD COL DZA EGY ETH IDN IND IRN KAZ LBY MEX MLI MNG MRT NER PER RUS SAU SDN TCD USA ZAF',' '), 'Verdensbanken, WDI 2023; AG.SRF.TOTL.K2 (samlet areal), REST Countries for manglende observationer.'),
  ('area-world-top10', 'Top 10 i verden efter areal', string_to_array('ARG AUS BRA CAN CHN DZA IND KAZ RUS USA',' '), 'Verdensbanken, WDI 2023; AG.SRF.TOTL.K2 (samlet areal), REST Countries for manglende observationer.'),
  ('elevation-high', 'Højeste punkt over 4.000 m', string_to_array('AFG ARG ARM AZE BOL BTN CAN CHE CHL CHN CMR COD COL ETH GEO GTM IDN IND IRN ITA KAZ KEN KGZ MAR MEX MMR MNG MYS NPL PAK PER PNG RUS RWA TJK TUR TZA UGA USA UZB VEN',' '), 'CIA World Factbook (arkiveret), landeprofiler; Elevation: highest point.'),
  ('elevation-low', 'Højeste punkt under 1.000 m', string_to_array('ATG BEL BEN BFA BHR BHS BLR BRB DNK EST FSM GHA GMB GNB GRD KIR KWT LCA LTU LUX LVA MCO MDA MDV MHL MLT MRT MUS NLD NRU PLW PRY QAT SEN SGP SMR SYC TGO TTO TUV URY VAT',' '), 'CIA World Factbook (arkiveret), landeprofiler; Elevation: highest point.'),
  ('nature-volcano', 'Har en aktiv vulkan', string_to_array('ARG ARM AUS AZE BOL CAN CHL CHN CMR COD COL COM CPV CRI DEU DJI DMA DZA ECU ERI ESP ETH FJI FRA GBR GEO GNQ GRC GRD GTM HND IDN IND IRN ISL ITA JOR JPN KEN KNA KOR LCA MEX MMR MNG NER NIC NLD NOR NZL PAN PER PHL PNG PRK PRT RUS RWA SAU SDN SLB SLV SYR TCD TON TUR TZA UGA USA VCT VNM VUT WSM YEM ZAF',' '), 'Smithsonian Global Volcanism Program; vulkanisme i Holocæn (ca. sidste 12.000 år), inkl. oversøiske områder og havvulkaner i territorialfarvande/EEZ.'),
  ('nature-glacier', 'Har naturlige gletsjere', string_to_array('ARG AUT BOL BTN CAN CHE CHL CHN COL DEU ECU ESP FRA GEO IDN IND ISL ITA JPN KAZ KEN KGZ MEX MMR MNG NOR NPL NZL PAK PER RUS SWE TJK TUR TZA UGA USA UZB',' '), 'Randolph Glacier Inventory (RGI), med nyere observationer for tropiske og små gletsjere. Kun gletsjeris, ikke permanente snefelter.'),
  ('nature-rainforest', 'Har tropisk regnskov', string_to_array('AGO AUS BDI BGD BLZ BOL BRA BRN BTN CAF CHN CIV CMR COD COG COL COM CRI CUB DMA DOM ECU FJI FRA FSM GAB GHA GIN GNQ GRD GTM GUY HND HTI IDN IND JAM KEN KHM KNA LBR LCA LKA MDG MEX MMR MYS NGA NIC PAN PER PHL PNG RWA SGP SLB SLE SLV STP SUR SYC TGO THA TLS TTO TZA UGA VCT VEN VNM VUT',' '), 'WWF Terrestrial Ecoregions; naturlig fugtig tropisk skov, også små tilbageværende områder.'),
  ('nature-sahara', 'Har en del af Sahara', string_to_array('DZA EGY LBY MAR MLI MRT NER SDN TCD TUN',' '), 'WWF Terrestrial Ecoregions; Sahara nord for Sahel. Kun spilbare lande.'),
  ('nature-shared-lake', 'Kyst til en sø delt med mindst to lande', string_to_array('AUT AZE BDI CHE CMR COD DEU IRN KAZ KEN MOZ MWI NER NGA RUS TCD TKM TZA UGA ZMB',' '), 'Natural Earth, Admin 0 Countries 1:10m; Kaspiske Hav, Bodensøen, Tchadsøen, Victoriasøen, Tanganyikasøen og Malawisøen.'),
  ('nature-mostly-forest', 'Over halvdelen af landarealet er skov', string_to_array('AGO BHS BLZ BOL BRA BRN BTN CAF COD COG COL CRI DMA EST FIN FJI FSM GAB GNB GNQ GRD GUY HND IDN JAM JPN KOR LAO LBR LCA LVA MHL MNE MYS PAN PER PLW PNG PRK RUS SLB STP SUR SVN SWE SYC TLS TZA VCT VEN VUT WSM ZMB',' '), 'CIA World Factbook (arkiveret), landeprofiler; Land use: forest (2022–2023).')
on conflict (id) do update set label=excluded.label, countries=excluded.countries, description=excluded.description;

-- Hovedstæder
insert into private.geography_grid_categories (id,label,countries,description) values
  ('capital-a', 'Hovedstaden starter med A', string_to_array('AND ARE DZA ERI ETH GHA GRC JOR KAZ MDG NGA NLD PRY TKM TUR WSM',' '), 'Projektets danske hovedstadsliste (ét navn pr. land); bogstaver tælles uden tegn og mellemrum.'),
  ('capital-b', 'Hovedstaden starter med B', string_to_array('ARG AZE BEL BLZ BRA BRB BRN CAF CHE CHN COG COL DEU GMB GNB HUN IRQ KGZ KNA LBN MLI ROU SRB SVK THA',' '), 'Projektets danske hovedstadsliste (ét navn pr. land); bogstaver tælles uden tegn og mellemrum.'),
  ('capital-k', 'Hovedstaden starter med K', string_to_array('AFG COD DNK JAM KWT MYS NPL RWA SDN UGA UKR VCT',' '), 'Projektets danske hovedstadsliste (ét navn pr. land); bogstaver tælles uden tegn og mellemrum.'),
  ('capital-m', 'Hovedstaden starter med M', string_to_array('BHR BLR COM ESP LBR LSO MCO MDV MEX MHL MOZ NIC OMN PHL RUS SOM SWZ URY',' '), 'Projektets danske hovedstadsliste (ét navn pr. land); bogstaver tælles uden tegn og mellemrum.'),
  ('capital-s', 'Hovedstaden starter med S', string_to_array('ATG BGR BIH BOL CHL CRI DOM FJI GRD KOR LKA MKD SGP SLV SMR STP SWE YEM',' '), 'Projektets danske hovedstadsliste (ét navn pr. land); bogstaver tælles uden tegn og mellemrum.'),
  ('capital-short', 'Hovedstad med højst fem bogstaver', string_to_array('AFG AUT AZE BGD BGR BLR BOL CHE CPV CZE ECU EGY FJI FRA GHA GRC ITA JOR JPN KOR LIE LVA MAR MDV NGA NOR NRU PER QAT SEN SSD TGO TLS TUN UKR VNM WSM YEM',' '), 'Projektets danske hovedstadsliste (ét navn pr. land); bogstaver tælles uden tegn og mellemrum.'),
  ('capital-long', 'Hovedstad med mindst ti bogstaver', string_to_array('AND ARG BFA BRB BRN CIV COG DOM ETH GAB GNQ GTM GUY HND HTI KNA KWT LKA LUX MDG MEX MNG MRT MYS NZL PAN PNG PSE SLV SUR SVK TTO URY USA VAT',' '), 'Projektets danske hovedstadsliste (ét navn pr. land); bogstaver tælles uden tegn og mellemrum.'),
  ('capital-several-words', 'Hovedstaden har flere ord', string_to_array('AND ARE ARG ATG BRN CRI DOM ETH GNQ GRD GTM IND KHM KWT LKA MEX MMR MUS MYS PAN PNG SLV SMR STP TTO USA VUT',' '), 'Projektets danske hovedstadsliste (ét navn pr. land); bogstaver tælles uden tegn og mellemrum.'),
  ('capital-same-initial', 'Land og hovedstad starter med samme bogstav', string_to_array('AND BEL BLZ BRA BRB BRN DJI DZA GTM GUY KOR KWT LKA LUX MCO MDV MEX MHL MOZ NER PAN PNG SGP SMR STP SWE TUN VAT',' '), 'Projektets danske hovedstadsliste (ét navn pr. land); bogstaver tælles uden tegn og mellemrum.'),
  ('capital-smaller-than-largest', 'Hovedstaden er mindre end landets største by', string_to_array('ARE AUS BDI BEN BLZ BOL BRA CAN CHE CHN CIV CMR ECU FSM GMB GNQ IND ISR KAZ LIE LKA MAR MHL MLT MMR MNE MYS NGA NZL PAK PHL PLW POL PSE SDN SMR SSD SWZ SYR TTO TUR TZA USA VNM ZAF',' '), 'Natural Earth, Populated Places POP_MAX samt landeprofiler for hovedstæder, der er flyttet. Folketal i byområdet.'),
  ('capital-seaside', 'Hovedstaden ligger ved havet', string_to_array('AGO ARE ARG ATG AZE BEN BHR BHS BRB BRN COM CPV DJI DMA DNK DOM EST FIN FJI GAB GHA GIN GMB GNB GRC GUY HTI IDN IRL ISL JAM JPN KIR KWT LBN LBR LBY LVA MAR MCO MDV MHL MLT MOZ MRT MUS NOR NRU NZL OMN PAN PER PHL PNG PRT QAT SEN SGP SLB SLE SOM STP SWE SYC TLS TON TTO TUN TUV URY VUT WSM',' '), 'Natural Earth, Admin 0 Countries 1:10m; hovedstad fra Quiz med kyst til hav, bugt eller bred havfjord, inkl. kystnære estuarier.'),
  ('capital-river', 'Hovedstaden ligger ved en flod', string_to_array('AFG AGO ARG ARM AUT BDI BEL BEN BFA BGD BGR BLR BRA BRN BTN CAF CAN CHE CHL CHN COD COG CRI CZE DEU ECU EGY ESP ETH FRA GBR GEO GHA GTM GUY HRV HUN IND IRL IRN IRQ ITA JPN KAZ KEN KGZ KHM KOR LAO LBR LIE LTU LUX LVA MDA MKD MMR MNE MNG NER NIC NLD NOR NPL PAK PER PHL POL PRK PRT PRY ROU RUS RWA SAU SDN SGP SRB SVK SVN SWE SYR TCD TGO THA TJK TUN TUR UKR USA UZB VNM ZMB ZWE',' '), 'Natural Earth, Admin 0 Countries 1:10m; flod gennem eller langs den hovedstad, der bruges i Quiz. Kanaler alene tæller ikke.'),
  ('capital-elevation', 'Hovedstaden ligger over 1.000 m', string_to_array('AFG AND ARM BDI BOL BTN BWA COL CRI ECU ERI ETH GTM IRN KEN LSO MDG MEX MNG NAM NPL RWA SWZ UGA YEM ZAF ZMB ZWE',' '), 'CIA World Factbook og GeoNames; centrum af Projektets hovedstad målt i meter over havet.'),
  ('capital-northernmost', 'Nordligste hovedstad på sit kontinent', string_to_array('CAN ISL KAZ PLW TUN VEN',' '), 'Natural Earth, Populated Places (breddegrad); Projektets opdeling i kontinenter.'),
  ('capital-multiple', 'Flere officielle hovedstæder', string_to_array('BOL LKA SWZ ZAF',' '), 'CIA World Factbook og officielle nationale kilder; særskilte byer udpeget som hovedstad for forskellige funktioner.')
on conflict (id) do update set label=excluded.label, countries=excluded.countries, description=excluded.description;

-- Landenavne og bogstaver
insert into private.geography_grid_categories (id,label,countries,description) values
  ('name-start-s', 'Dansk landenavn starter med S', string_to_array('CHE ESP GBR KNA KOR LCA LKA SAU SDN SEN SGP SLB SLE SMR SOM SRB SSD STP SUR SVK SVN SWE SYC SYR VCT WSM ZAF',' '), 'Projektets primære danske landenavne; bogstaver tælles uden tegn og mellemrum'),
  ('name-end-a', 'Dansk landenavn slutter på A', string_to_array('AGO AND ARG ATG BIH BOL BWA CAN CHN COL CRI CUB DMA ERI GHA GIN GMB GNQ GRD GTM GUY JAM KEN KHM KOR LBR LCA LKA MDA MLT MMR MYS NAM NGA NIC PAN PNG PRK PSE RWA SOM TON UGA USA VEN WSM ZAF ZMB',' '), 'Projektets primære danske landenavne; bogstaver tælles uden tegn og mellemrum'),
  ('name-end-land', 'Dansk landenavn slutter på -land', string_to_array('DEU EST FIN GRC IRL ISL LVA NZL RUS THA',' '), 'Projektets primære danske landenavne; bogstaver tælles uden tegn og mellemrum'),
  ('name-end-stan', 'Dansk landenavn slutter på -stan', string_to_array('AFG KAZ KGZ PAK TJK TKM UZB',' '), 'Projektets primære danske landenavne; bogstaver tælles uden tegn og mellemrum'),
  ('name-four', 'Dansk landenavn med fire bogstaver', string_to_array('CHN CUB FJI IRN IRQ LAO MLI OMN PER TGO',' '), 'Projektets primære danske landenavne; bogstaver tælles uden tegn og mellemrum'),
  ('name-long', 'Dansk landenavn med mindst ti bogstaver', string_to_array('AFG ARE ATG AUS AZE BFA BGD BIH CAF CIV COD COG DOM FSM GBR GNB GNQ GRC IDN KAZ KGZ KNA LCA LIE LUX MDG MDV MHL MKD MMR MNE MOZ MRT NLD NZL PHL PNG SAU SLB SLE SLV STP SYC TJK TKM TTO TZA UZB VAT VCT',' '), 'Projektets primære danske landenavne; bogstaver tælles uden tegn og mellemrum'),
  ('name-multiple-words', 'Dansk landenavn har flere ord', string_to_array('ARE ATG BFA CAF COD COG CPV CRI DOM KNA LCA LKA MMR NZL PNG SLE SLV SMR STP TTO TZA VCT',' '), 'Projektets primære danske landenavne; bogstaver tælles uden tegn og mellemrum Navn med flere ord indeholder mellemrum.'),
  ('name-z', 'Dansk landenavn med Z', string_to_array('BLZ CHE MOZ NZL TZA VEN ZMB ZWE',' '), 'Projektets primære danske landenavne; bogstaver tælles uden tegn og mellemrum'),
  ('name-danish-letters', 'Dansk landenavn med Æ, Ø eller Å', string_to_array('AUT GNQ GRC MHL PSE ROU SLB TLS',' '), 'Projektets primære danske landenavne; bogstaver tælles uden tegn og mellemrum'),
  ('name-same-ends', 'Dansk landenavn starter og slutter ens', string_to_array('AGO AND ARG ATG CZE KNA MKD TUR',' '), 'Projektets primære danske landenavne; bogstaver tælles uden tegn og mellemrum'),
  ('name-double', 'Dansk landenavn med to ens nabobogstaver', string_to_array('AND COG CZE GBR GNB KNA MAR MHL PHL SLE SYC TLS',' '), 'Projektets primære danske landenavne; bogstaver tælles uden tegn og mellemrum'),
  ('name-direction', 'Dansk landenavn med en verdensretning', string_to_array('AUT KOR MKD PRK SSD TLS ZAF',' '), 'Projektets primære danske landenavne; bogstaver tælles uden tegn og mellemrum')
on conflict (id) do update set label=excluded.label, countries=excluded.countries, description=excluded.description;

-- Sprog, valuta og landekoder
insert into private.geography_grid_categories (id,label,countries,description) values
  ('language-es', 'Officielt sprog: spansk', string_to_array('ARG BOL CHL COL CRI CUB DOM ECU ESP GNQ GTM HND NIC PAN PER PRY SLV URY VEN',' '), 'Unicode CLDR 47; status official på landsplan (som Land i kontekst). Lokale sprog og working languages tæller ikke.'),
  ('language-fr', 'Officielt sprog: fransk', string_to_array('BDI BEL BEN CAF CAN CHE CIV CMR COD COG COM DJI DZA FRA GAB GIN GNQ HTI LUX MCO MDG MUS RWA SEN SYC TCD TGO TUN VUT',' '), 'Unicode CLDR 47; status official på landsplan (som Land i kontekst). Lokale sprog og working languages tæller ikke.'),
  ('language-en', 'Officielt sprog: engelsk', string_to_array('ATG BDI BHS BLZ BRB BWA CAN CMR DMA ERI FJI FSM GBR GHA GMB GRD GUY IND IRL JAM KEN KIR KNA LBR LCA LSO MDG MHL MLT MUS MWI NAM NGA NRU PAK PHL PLW PNG RWA SDN SGP SLB SLE SSD SWZ SYC TON TTO TUV TZA UGA VCT VUT WSM ZAF ZMB ZWE',' '), 'Unicode CLDR 47; status official på landsplan (som Land i kontekst). Lokale sprog og working languages tæller ikke.'),
  ('language-ar', 'Officielt sprog: arabisk', string_to_array('ARE BHR COM DJI DZA EGY ERI IRQ ISR JOR KWT LBN LBY MAR MRT OMN PSE QAT SAU SDN SOM SYR TCD TUN YEM',' '), 'Unicode CLDR 47; status official på landsplan (som Land i kontekst). Lokale sprog og working languages tæller ikke.'),
  ('language-pt', 'Officielt sprog: portugisisk', string_to_array('AGO BRA CPV GNB GNQ MOZ PRT STP TLS',' '), 'Unicode CLDR 47; status official på landsplan (som Land i kontekst). Lokale sprog og working languages tæller ikke.'),
  ('language-three', 'Mindst tre officielle sprog', string_to_array('BDI BEL BIH BOL CHE COM FJI GNQ LUX MDG NOR PNG RWA SGP VUT ZWE',' '), 'Unicode CLDR 47; status official på landsplan (som Land i kontekst). Lokale sprog og working languages tæller ikke.'),
  ('currency-euro', 'Euro som officiel valuta', string_to_array('AND AUT BEL BGR CYP DEU ESP EST FIN FRA GRC HRV IRL ITA LTU LUX LVA MCO MLT MNE NLD PRT SMR SVK SVN VAT',' '), 'ISO 4217, ITU og IANA via REST Countries; territorier uden for Projektets landeliste tælles ikke. Inkl. Bulgarien fra januar 2026. Betalingsmuligheder i et multivalutasystem tæller ikke.'),
  ('currency-dollar', 'Valuta med dollar i navnet', string_to_array('ATG AUS BHS BLZ BRB BRN CAN DMA ECU FJI GRD GUY JAM KHM KIR KNA LBR LCA MHL NAM NRU NZL PAN PLW SGP SLB SLV SUR TLS TTO TUV USA VCT ZWE',' '), 'ISO 4217, ITU og IANA via REST Countries; territorier uden for Projektets landeliste tælles ikke. Navnet på landets registrerede valuta.'),
  ('currency-peso', 'Valuta med peso i navnet', string_to_array('ARG CHL COL CUB DOM MEX PHL URY',' '), 'ISO 4217, ITU og IANA via REST Countries; territorier uden for Projektets landeliste tælles ikke. Navnet på landets registrerede valuta.'),
  ('country-phone-plus-two', 'Telefonkode starter med +2', string_to_array('AGO BDI BEN BFA BWA CAF CIV CMR COD COG COM CPV DJI DZA EGY ERI ETH GAB GHA GIN GMB GNB GNQ KEN LBR LBY LSO MAR MDG MLI MOZ MRT MUS MWI NAM NER NGA RWA SDN SEN SLE SOM SSD STP SWZ SYC TCD TGO TUN TZA UGA ZAF ZMB ZWE',' '), 'ISO 4217, ITU og IANA via REST Countries; territorier uden for Projektets landeliste tælles ikke.'),
  ('country-domain-initial', 'Internetdomæne og dansk navn starter ens', string_to_array('AFG AGO ALB AND ARG ARM ATG AUS AZE BDI BEL BEN BFA BGD BGR BHR BHS BIH BLR BLZ BOL BRA BRB BRN BTN BWA CAN CHL CMR COL CRI CUB CYP DJI DMA DNK DOM ECU EGY ERI EST ETH FIN FJI FRA GAB GEO GHA GIN GMB GNB GRC GRD GTM GUY HND HTI IDN IND IRL IRN IRQ ISL ISR ITA JAM JOR JPN KAZ KEN KGZ KIR KWT LAO LBN LBR LBY LIE LSO LTU LUX LVA MAR MCO MDA MDG MDV MEX MHL MLI MLT MMR MNE MNG MOZ MRT MUS MWI MYS NAM NER NGA NIC NLD NOR NPL NRU NZL OMN PAK PAN PER PLW PNG POL PRT PRY PSE QAT ROU RUS RWA SAU SDN SEN SGP SLB SLE SMR SOM SSD STP SUR SVK SVN SWE SYC SYR TCD TGO THA TJK TKM TON TTO TUN TUR TUV UGA UKR URY USA UZB VAT VEN VNM VUT YEM ZMB ZWE',' '), 'ISO 4217, ITU og IANA via REST Countries; territorier uden for Projektets landeliste tælles ikke. Brug ASCII-domænet uden indledende punktum.'),
  ('country-iso-prefix', 'ISO-koden er dansk navns første to bogstaver', string_to_array('AFG ALB ARG AUS BEL BOL BRA CAN COL CUB CYP DJI ECU EGY ERI ETH FIN FRA GAB GEO GHA GRC IND IRN ISL ITA JOR KEN KIR LAO LIE LUX MAR NAM NIC NOR OMN PAN PER QAT RUS RWA SAU SOM SYR THA TON UGA USA VAT VEN YEM',' '), 'ISO 4217, ITU og IANA via REST Countries; territorier uden for Projektets landeliste tælles ikke. ISO 3166-1 alpha-2.')
on conflict (id) do update set label=excluded.label, countries=excluded.countries, description=excluded.description;

-- Landbrug, mad og energi
insert into private.geography_grid_categories (id,label,countries,description) values
  ('farm-more-sheep', 'Flere får end mennesker', string_to_array('AUS LBY MNG MRT NZL SSD TCD TKM URY',' '), 'FAOSTAT, Crops and Livestock Products (QCL), 2023; selvstændige lande med data. Bestand (Stocks), sammenholdt med WDI-folketal.'),
  ('farm-top10-coffee', 'Top 10 i kaffeproduktion', string_to_array('BRA CAF COL ETH HND IDN IND PER UGA VNM',' '), 'FAOSTAT, Crops and Livestock Products (QCL), 2023; selvstændige lande med data. Produktion i ton; grønne kaffebønner.'),
  ('farm-top10-cocoa', 'Top 10 i kakaoproduktion', string_to_array('BRA CIV CMR COL DOM ECU GHA IDN NGA PER',' '), 'FAOSTAT, Crops and Livestock Products (QCL), 2023; selvstændige lande med data. Produktion i ton; kakaobønner.'),
  ('farm-top10-tea', 'Top 10 i teproduktion', string_to_array('ARG BGD CHN IDN IND KEN LKA TUR UGA VNM',' '), 'FAOSTAT, Crops and Livestock Products (QCL), 2023; selvstændige lande med data. Produktion i ton; teblade.'),
  ('farm-top10-banana', 'Top 10 i bananproduktion', string_to_array('AGO BRA CHN ECU GTM IDN IND NGA PHL TZA',' '), 'FAOSTAT, Crops and Livestock Products (QCL), 2023; selvstændige lande med data. Produktion i ton; bananer (ekskl. plantain).'),
  ('farm-top10-rice', 'Top 10 i risproduktion', string_to_array('BGD CHN IDN IND KHM MMR PAK PHL THA VNM',' '), 'FAOSTAT, Crops and Livestock Products (QCL), 2023; selvstændige lande med data. Produktion i ton; uafskallet ris.'),
  ('farm-top10-wine', 'Top 10 i vinproduktion', string_to_array('ARG AUS CHL CHN ESP FRA ITA PRT USA ZAF',' '), 'FAOSTAT, Crops and Livestock Products (QCL), 2023; selvstændige lande med data. Produktion i ton; vin.'),
  ('farm-top10-cheese', 'Top 10 i osteproduktion', string_to_array('CAN DEU EGY FRA ITA NLD POL RUS TUR USA',' '), 'FAOSTAT, Crops and Livestock Products (QCL), 2023; selvstændige lande med data. Produktion i ton; ost, alle typer.'),
  ('energy-top10-oil', 'Top 10 i olieproduktion', string_to_array('ARE BRA CAN CHN IRN IRQ KWT RUS SAU USA',' '), 'Energy Institute, Statistical Review of World Energy 2024, 2023-tal via Our World in Data. Olie målt som energi.'),
  ('energy-top10-hydro', 'Top 10 i vandkraftproduktion', string_to_array('BRA CAN CHN IND JPN NOR RUS SWE USA VNM',' '), 'Ember, Yearly Electricity Data, 2023. Elproduktion i landet, ekskl. import. Total TWh.'),
  ('energy-majority-hydro', 'Over halvdelen af strømmen fra vandkraft', string_to_array('AFG AGO ALB AUT BDI BLZ BRA BTN CAF CAN CHE CMR COD COL CRI ECU ETH FJI GEO GIN ISL KGZ LAO LBR LVA MNE MOZ MWI NAM NOR NPL NZL PRK PRY SDN SLE SUR SWZ TJK UGA VEN ZMB ZWE',' '), 'Ember, Yearly Electricity Data, 2023. Elproduktion i landet, ekskl. import. Andel af egen elproduktion.'),
  ('energy-nuclear', 'Producerer strøm fra atomkraft', string_to_array('ARE ARG ARM BEL BGR BLR BRA CAN CHE CHN CZE ESP FIN FRA GBR HUN IND IRN JPN KOR MEX NLD PAK ROU RUS SVK SVN SWE UKR USA ZAF',' '), 'Ember, Yearly Electricity Data, 2025, suppleret med IAEA PRIS for Ukraine. Elproduktion i landet.')
on conflict (id) do update set label=excluded.label, countries=excluded.countries, description=excluded.description;

-- Sport, kultur og rejser
insert into private.geography_grid_categories (id,label,countries,description) values
  ('sport-world-cup-winner', 'Har vundet VM i herrefodbold', string_to_array('ARG BRA DEU ESP FRA GBR ITA URY',' '), 'FIFA, resultater gennem VM 2026. England regnes som Storbritannien.'),
  ('sport-world-cup-host', 'Har været vært for VM i herrefodbold', string_to_array('ARG BRA CAN CHE CHL DEU ESP FRA GBR ITA JPN KOR MEX QAT RUS SWE URY USA ZAF',' '), 'FIFA, resultater gennem VM 2026 for mænd og VM 2023 for kvinder; tidligere resultater under samme FIFA-forbund. Værter og medværter; England regnes som Storbritannien.'),
  ('sport-world-cups-both', 'Har spillet VM i herre- og kvindefodbold', string_to_array('ARG AUS BRA CAN CHE CHL CHN CIV CMR COL CRI DEU DNK ECU ESP FRA GBR GHA HTI IRL ITA JAM JPN KOR MAR MEX NGA NLD NOR NZL PAN PRK PRT RUS SWE USA ZAF',' '), 'FIFA, resultater gennem VM 2026 for mænd og VM 2023 for kvinder; tidligere resultater under samme FIFA-forbund. England og Skotland regnes som Storbritannien.'),
  ('sport-summer-olympics', 'Har været vært for sommer-OL', string_to_array('AUS BEL BRA CAN CHN DEU ESP FIN FRA GBR GRC ITA JPN KOR MEX NLD RUS SWE USA',' '), 'IOC, historiske OL-værter; sommer-OL gennem Paris 2024 og vinter-OL gennem Milano Cortina 2026; værtslandet for den aktuelle by.'),
  ('sport-winter-olympics', 'Har været vært for vinter-OL', string_to_array('AUT BIH CAN CHE CHN DEU FRA ITA JPN KOR NOR RUS USA',' '), 'IOC, historiske OL-værter; sommer-OL gennem Paris 2024 og vinter-OL gennem Milano Cortina 2026; værtslandet for den aktuelle by.'),
  ('culture-eurovision-winner', 'Har vundet Eurovision', string_to_array('AUT AZE BEL CHE DEU DNK ESP EST FIN FRA GBR GRC IRL ISR ITA LUX LVA MCO NLD NOR PRT RUS SRB SWE TUR UKR',' '), 'EBU, Eurovision Song Contest, resultater gennem 2025; afholdte konkurrencer; Tyskland inkluderer Vesttyskland.'),
  ('culture-eurovision-host', 'Har været vært for Eurovision', string_to_array('AUT AZE BEL CHE DEU DNK ESP EST FIN FRA GBR GRC HRV IRL ISR ITA LUX LVA NLD NOR PRT RUS SRB SWE TUR UKR',' '), 'EBU, Eurovision Song Contest, resultater gennem 2025; afholdte konkurrencer; Tyskland inkluderer Vesttyskland.'),
  ('culture-unesco-10', 'Mindst 10 UNESCO-verdensarvssteder', string_to_array('ARG AUS AUT BEL BGR BRA CAN CHE CHN CZE DEU DNK ESP ETH FRA GBR GRC HRV IDN IND IRN ITA JPN KOR MEX NLD PER POL PRT ROU RUS SWE TUR USA ZAF',' '), 'UNESCO World Heritage List via UNESCO DataHub, aktive steder indskrevet t.o.m. 2025.'),
  ('culture-unesco-shared', 'Deler UNESCO-verdensarv med et andet land', string_to_array('ALB ARG AUT AZE BEL BEN BFA BGR BIH BLR BOL BRA CAF CAN CHE CHL CHN CIV CMR COG COL CRI CZE DEU DNK ECU ESP EST FIN FRA GBR GIN GMB HRV HUN IND IRN ITA JPN KAZ KGZ LAO LSO LTU LVA MDA MKD MNE MNG MOZ NER NLD NOR PAN PER POL PRT ROU RUS SEN SRB SVK SVN SWE TGO TJK TKM UKR USA UZB VAT VNM ZAF ZMB ZWE',' '), 'UNESCO World Heritage List via UNESCO DataHub, 2025; UNESCO-markerede grænseoverskridende steder.'),
  ('travel-legoland', 'Har en LEGOLAND-forlystelsespark', string_to_array('ARE CHN DEU DNK GBR JPN KOR MYS USA',' '), 'LEGOLAND Parks hjemmeside, inkl. Shanghai fra 2025 og ekskl. Discovery Centres.'),
  ('travel-ikea', 'Har et IKEA-varehus', string_to_array('ARE AUS AUT BEL BGR BHR CAN CHE CHL CHN COL CYP CZE DEU DNK DOM EGY ESP EST FIN FRA GBR GRC HRV HUN IDN IND IRL ISL ISR ITA JOR JPN KOR KWT LTU LVA MAR MEX MYS NLD NOR NZL OMN PHL POL PRT QAT ROU SAU SGP SRB SVK SVN SWE THA TUR UKR USA',' '), 'Inter IKEA, IKEA Markets og lokale varehuslister, 2026; butik/varehus, ekskl. rene udleveringssteder.'),
  ('travel-mcdonalds', 'Har en McDonald’s-restaurant', string_to_array('AND ARE ARG AUS AUT AZE BEL BGR BHR BHS BRA BRN CAN CHE CHL CHN COL CRI CYP CZE DEU DNK DOM ECU EGY ESP EST FIN FJI FRA GBR GEO GRC GTM HND HRV HUN IDN IND ISR ITA JOR JPN KOR KWT LBN LIE LTU LUX LVA MAR MCO MDA MEX MLT MUS MYS NIC NLD NOR NZL OMN PAK PAN PER PHL POL PRT PRY QAT ROU SAU SGP SLV SRB SUR SVK SVN SWE THA TTO TUR UKR URY USA VEN VNM WSM ZAF',' '), 'McDonald’s, Restaurants by Market, ved udgangen af 2024; inkl. selvstændige lande, som noterne samler med andre markeder. Militærbaser er undtaget.')
on conflict (id) do update set label=excluded.label, countries=excluded.countries, description=excluded.description;

-- Ekstra kategorier
insert into private.geography_grid_categories (id,label,countries,description) values
  ('population-1-to-5m', '1–5 mio. indbyggere', string_to_array('ALB ARM BHR BIH BWA CYP DJI ERI EST GAB GEO GMB GNB GNQ HRV JAM KWT LSO LTU LVA MDA MKD MNG MUS NAM PAN QAT SVN SWZ TLS TTO URY',' '), 'Verdensbanken, WDI 2023; SP.POP.TOTL.'),
  ('border-three', 'Præcis tre landnaboer', string_to_array('BDI BIH CHL DJI ERI FIN GAB GHA GUY HND IDN KHM LBR LUX MEX MRT MWI MYS NLD NOR OMN PRK PRY PSE SOM SUR TGO VEN VNM',' '), 'Projektets grænsegraf suppleret med REST Countries, inkl. oversøiske landegrænser mellem spilbare lande.'),
  ('capital-end-a', 'Hovedstaden slutter på A', string_to_array('AGO ALB AND AUS BDI BGD BGR BHR BRA CAN COD COL CPV CUB CYP ERI ETH FJI GHA HND IDN KAZ KIR LBR LVA MLT MNE NGA NIC PER PHL POL QAT RUS SLB SSD SVK SVN SYC TCD TON TUR TZA UGA VUT WSM YEM ZAF ZMB',' '), 'Projektets danske hovedstadsliste (ét navn pr. land)'),
  ('name-end-ia', 'Dansk landenavn slutter på -ia', string_to_array('BOL COL GMB LBR LCA MYS NAM NGA SOM ZMB',' '), 'Projektets primære danske landenavne; bogstaver tælles uden tegn og mellemrum'),
  ('name-with-y', 'Dansk landenavn med Y', string_to_array('CIV CYP DEU EGY GUY KEN KOR LBY MMR MYS PNG PRY SSD SYC SYR TUR URY YEM ZAF',' '), 'Projektets primære danske landenavne; bogstaver tælles uden tegn og mellemrum'),
  ('flag-black-white', 'Sort og hvidt i flaget', string_to_array('AFG ARE ATG BLZ BOL BRN BTN BWA DMA ECU EGY EST GUY HTI IRQ JOR KEN KHM KNA KOR KWT LBY LCA LSO MEX MNE MOZ NIC PNG PSE SDN SLV SSD SWZ SYR TLS TTO UGA YEM ZAF ZWE',' '), 'CIA World Factbook (arkiveret), landeprofiler; beskrevet nationalflag med statsvåben hvor det indgår. Nuancer samles, og guld regnes som gul.'),
  ('flag-moon-sun', 'Både sol og måne på flaget', string_to_array('MNG NPL',' '), 'CIA World Factbook (arkiveret), landeprofiler; beskrevet nationalflag med statsvåben hvor det indgår. Nuancer samles, og guld regnes som gul.'),
  ('coast-caspian', 'Kyst til Det Kaspiske Hav', string_to_array('AZE IRN KAZ RUS TKM',' '), 'Natural Earth, Admin 0 Countries 1:10m; kystlinjer mod de navngivne have. Landet omfatter indlemmede oversøiske områder.'),
  ('language-de', 'Officielt sprog: tysk', string_to_array('AUT BEL CHE DEU LIE LUX',' '), 'Unicode CLDR 47; status official på landsplan (som Land i kontekst). Lokale sprog og working languages tæller ikke.'),
  ('energy-solar-over-10', 'Over 10 % af strømmen fra sol', string_to_array('AFG AUS BEN BFA BRB CAF CHL CYP DEU DJI DNK ERI ESP EST GRC HTI HUN ISR ITA JOR KIR LBN LSO LTU LUX MDG MLT MWI NAM NER NLD NRU PRT PSE SEN SLB SLE SLV SOM TCD TGO TON VNM VUT WSM YEM',' '), 'Ember, Yearly Electricity Data, 2023. Elproduktion i landet, ekskl. import.')
on conflict (id) do update set label=excluded.label, countries=excluded.countries, description=excluded.description;

-- Pick a random anchor, then keep only columns which match every selected row.
-- Each attempt chooses at most four rows; it does not enumerate all boards.
create or replace function private.pick_geography_grid(p_size integer,p_anchor text)
returns table(row_ids text[],column_ids text[])
language plpgsql set search_path='' as $$
declare
  anchor_countries text[];
  matching_columns text[];
  candidate_row text;
begin
  select c.countries into strict anchor_countries
  from private.geography_grid_categories c where c.id=p_anchor;

  for attempt in 1..4 loop
    row_ids:=array[p_anchor];
    column_ids:=array(
      select c.id from private.geography_grid_categories c
      where c.id<>p_anchor and c.countries && anchor_countries
    );

    while cardinality(row_ids)<p_size loop
      select r.id, compatible.ids into candidate_row,matching_columns
      from private.geography_grid_categories r
      cross join lateral (
        select array(
          select c.id from private.geography_grid_categories c
          where c.id=any(column_ids) and c.id<>r.id and c.countries && r.countries
        ) as ids
      ) compatible
      where not (r.id=any(row_ids)) and cardinality(compatible.ids)>=p_size
      order by random() limit 1;

      exit when candidate_row is null;
      row_ids:=array_append(row_ids,candidate_row);
      column_ids:=matching_columns;
    end loop;

    if cardinality(row_ids)=p_size then
      column_ids:=array(select id from unnest(column_ids) id order by random() limit p_size);
      exit;
    end if;
  end loop;

  -- A country from the anchor can guarantee a board for very narrow categories.
  -- All seeded categories have at least one such country for a 4×4 board.
  if cardinality(row_ids)<p_size then
    select array(
      select c.id from private.geography_grid_categories c
      where c.id<>p_anchor and witness.code=any(c.countries)
      order by random() limit 2*p_size-1
    )
    into strict matching_columns
    from unnest(anchor_countries) witness(code)
    where (select count(*) from private.geography_grid_categories c where witness.code=any(c.countries))>=2*p_size
    order by random() limit 1;

    row_ids:=array[p_anchor]||matching_columns[1:p_size-1];
    column_ids:=matching_columns[p_size:2*p_size-1];
  end if;

  row_ids:=array(select id from unnest(row_ids) id order by random());
  if random()<0.5 then
    matching_columns:=column_ids;
    column_ids:=row_ids;
    row_ids:=matching_columns;
  end if;
  return next;
end;
$$;

revoke all on function private.pick_geography_grid(integer,text) from public,anon,authenticated;

create or replace function private.open_geography_grid(p_room_id uuid,p_round integer)
returns void language plpgsql set search_path='' as $$
declare
  players uuid[];
  board_size integer;
  row_ids text[];
  column_ids text[];
  anchor_id text;
  first_player uuid;
begin
  select array_agg(p.player_id order by p.position) into players
  from public.party_players p join private.globe_players g using(room_id,player_id)
  where p.room_id=p_room_id and g.lives>0;
  board_size:=cardinality(players)+1;

  select id into strict anchor_id from private.geography_grid_categories order by random() limit 1;
  select board.row_ids,board.column_ids into strict row_ids,column_ids
  from private.pick_geography_grid(board_size,anchor_id) board;

  first_player:=players[1+floor(random()*cardinality(players))::integer];
  insert into private.geography_grid_rounds(room_id,round_number,rows,columns,players,turn_player)
  values(p_room_id,p_round,row_ids,column_ids,players,first_player);
  update private.globe_players set lat=null,lng=null,distance_m=null,lost_life=false where room_id=p_room_id;
  update public.party_games set quiz_type='geography-grid',phase='guessing',round_number=p_round,
    deadline=clock_timestamp()+interval '30 seconds',revision=revision+1 where room_id=p_room_id;
end;
$$;

commit;
