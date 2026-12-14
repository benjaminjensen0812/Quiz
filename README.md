# Quiz

Vælg **Geografi → Opret party**. Gæster deltager med navn via invitationskode eller link. **Spil selv** lader dig vælge én eller flere spørgsmålstyper og starter et frit spil uden liv og fast antal runder. Brug **Spring spørgsmål over** for at gå videre uden at svare. Vælg **Næste runde** efter resultatet, eller **Stop spil** for at vende tilbage.

Værten vælger **Start geografiquiz**, når mindst to er i rummet. Hver runde trækker tilfældigt mellem **Find landet**, **Rare Answer** og **Korteste rute**. Begge kan komme flere gange i træk. Spillerne får samme spørgsmål. Find landet og Rare Answer har op til 30 sekunder. Når alle aktive spillere har låst deres svar, går timeren på 0, og resultatet vises. Værten vælger Næste runde, når alle er klar til at fortsætte. Alle starter med fem liv, og den sidste spiller med liv vinder.

- **Find landet.** Træk med mus, finger eller piletaster for at dreje globussen. Tryk på et land for at markere hele området. Med Enter eller mellemrum kan du markere landet i midten. Bekræft med **Lås svar**. Et rigtigt land tæller som 0 km. Ved forkerte valg sammenlignes afstandene mellem landenes referencepunkter. Et manglende gæt rangerer sidst.
- **Rare Answer.** Skriv landet eller hovedstaden, der passer til ledetråden. Du får straks besked om et forkert svar og kan prøve igen. Første gyldige svar låses. Når runden slutter, vises alle spilleres svar, point, liv og fordelingen af svarene. Under **Bedste svar** kan du åbne pointkategorierne og se alle lande, der ville have givet den score. Gyldige svar giver 10 (**Almen viden**), 20 (**Medium**), 50 (**Rare**), 70 (**Ultra rare**) eller 100 point (**1 af 1**). Et forkert eller manglende svar giver 0 point.

I begge typer mister spilleren på den entydige sidsteplads ét liv. Ved delt sidsteplads beholder alle deres liv.

## Kør lokalt

Brug Node.js 22.12 eller nyere.

```sh
npm ci
npm run dev
```

Åbn den localhost-adresse, som Vite viser. Forsiden og geografisiden fungerer også uden forbindelse til Supabase.

## Opsæt Supabase til party

1. Opret et separat Supabase-projekt til Quiz. Aktivér **Allow anonymous sign-ins** under **Authentication → Sign In / Providers**. [Supabase Auth](https://supabase.com/docs/guides/auth/auth-anonymous)
2. Åbn **SQL Editor**. Kør de manglende migrationer én gang i denne rækkefølge. [Party-rum](supabase/migrations/20261204170000_create_parties.sql), [globusspil](supabase/migrations/20261204180000_create_globe_game.sql), [låste svar](supabase/migrations/20261204190000_lock_globe_guesses.sql), [Rare Answer](supabase/migrations/20261204200000_add_rare_answer.sql), [landemarkering og tidlig afsløring](supabase/migrations/20261204210000_select_globe_countries.sql), [flere spørgsmål og svarkategorier](supabase/migrations/20261204220000_expand_rare_answer.sql), [hovedstæder i Europa og lande i Asien](supabase/migrations/20261204230000_rare_capitals_and_asia.sql), [værten starter næste runde](supabase/migrations/20261205000000_host_next_round.sql), [singleplayer](supabase/migrations/20261205010000_singleplayer.sql). Projektets **Data API** skal være aktiv, og skemaet `public` skal være tilgængeligt via API'et. [Supabase Data API](https://supabase.com/docs/guides/api/securing-your-api)
3. Kopiér `.env.example` til `.env.local`. Hent de to værdier i projektets **Connect**-dialog. Brug **Project URL** til `VITE_SUPABASE_URL` og den offentlige **Publishable key**, der starter med `sb_publishable_`, til `VITE_SUPABASE_PUBLISHABLE_KEY`. Brug kun disse offentlige værdier i Vite. [Supabase API-nøgler](https://supabase.com/docs/guides/getting-started/api-keys)
4. Globus-migrationen tilføjer `public.party_games` og `public.party_players` til `supabase_realtime`, når publikationen findes. Kontrollér tabellerne under **Database → Publications**. Hvis de mangler, skal du åbne `supabase_realtime` og slå begge tabeller til. [Supabase Realtime](https://supabase.com/docs/guides/realtime/postgres-changes)
5. Hvis du har ændret miljøvariablerne, så genstart `npm run dev`. Opret et party i én browser, deltag i et inkognitovindue eller med en anden browserprofil, og vælg **Start geografiquiz** som vært. Spil videre, til overskriften **Rare Answer** vises.

Hvis migrationen med hovedstæder og lande i Asien fejler, fordi `LIE` mangler i `rare_countries`, så kør hele [20261204220000_expand_rare_answer.sql](supabase/migrations/20261204220000_expand_rare_answer.sql) og derefter hele [20261204230000_rare_capitals_and_asia.sql](supabase/migrations/20261204230000_rare_capitals_and_asia.sql). Begge kan køres igen i den rækkefølge uden at nulstille svarhistorikken.

Hvis et nyt party stadig bruger pins, og Supabase mangler `submit_globe_country`, så kør [landemarkeringsmigrationen](supabase/migrations/20261204210000_select_globe_countries.sql). Kør derefter [hovedstadsmigrationen](supabase/migrations/20261204230000_rare_capitals_and_asia.sql) igen, hvis den allerede var installeret, så Rare Answer fortsat genkender hovedstæder. Start et nyt party for at prøve landemarkeringen fra første globusrunde.

Browseren husker den anonyme session. Åbn samme rum i samme browserprofil for at genoptage din plads. Nye spillere kan deltage frem til spilstart. Supabase bruger fælles deadlines, afviser sene pins og beregner resultatet i databasen. Synlige faner beder databasen om at gå videre ved deadline. Hvis alle lukker spillet, afregnes den udløbne fase, næste gang en spiller åbner rummet.

## Produktion

Kør `npm run build` med de to miljøvariabler sat, og servér indholdet af `dist/` over HTTPS. Hostingen skal levere `dist/geografi/index.html` på `/geografi/`. Invitationslinket bruger samme domæne som værten, så de inviterede skal kunne åbne den publicerede adresse.

[GitHub-workflowet](.github/workflows/deploy-simply.yml) udgiver ved push til `main`. I Simply skal domænealiaset `quizzonen.dk` pege på `/public_html/quizzonen/`, som er workflowets uploadmappe. Hvis en anden side udgives til `/public_html/`, skal dens udgivelse bevare undermappen `quizzonen/`.

## Spiltyper og landedata

Kategorierne ligger i `src/categories.js`. Party-rummet finder kategorien og indlæser dens spiltype. Globusspillet ligger i `src/games/`. Globe.GL leverer WebGL-rendering, polygonlag og navigation med mus og touch. Biblioteket indlæses først i party-rummet. [Globe.GL](https://github.com/vasturiano/globe.gl)

`public/world-countries.geojson` indeholder 177 landepolygoner fra Natural Earth 5.1.1 i skala 1:110m. GeoJSON-featurens `id` er kildens stabile `ADM0_A3`-kode. Globus-migrationen samler de 50 danske mållande i `private.globe_targets`. Landemarkeringsmigrationen registrerer de valgbare områder og deres referencepunkter i `private.globe_map_countries`. [Natural Earth](https://www.naturalearthdata.com/downloads/110m-cultural-vectors/110m-admin-0-countries/)

`src/games/geography-game.js` kobler visningerne for de to spørgsmålstyper til den fælles timer og spillerliste. Rare Answer-migrationerne samler de 18 danske spørgsmål, svarlister, ISO-landekoder og aliaser. Ét land pr. spørgsmål har niveauet **1 af 1** i hver runde. Alle spillere, der vælger det land, får 100 point. Startvægtene tæller som 30 historiske svar pr. spørgsmål. Gyldige svar fra afsluttede runder får gradvist mere vægt, efterhånden som antallet vokser. Pointniveauerne fryses ved rundens start. [FN’s M49-regioner](https://unstats.un.org/unsd/methodology/m49/overview/) · [Frankrigs indenrigsministerium](https://www.immigration.interieur.gouv.fr/sites/dgef/files/medias/documents/2026-07/LIVRET%20DU%20CITOYEN%202026_0.pdf#page=49) · [Tysklands udenlandsrepræsentation](https://www.germany.info/resource/blob/2067342/099a50c60e097787786f51726dc9d33e/dykg-en-data.pdf#page=4) · [Brasiliens landegrænser](https://www.gov.br/mcti/pt-br/acompanhe-o-mcti/sirene/publicacoes/relatorios-bienais-de-transparencia-btrs/BRA_BTR1_2024_ENG.pdf#page=17)

De nye spørgsmål dækker blandt andet floder, kyster, bjergområder, valuta og regionalt samarbejde. [Donaukommissionen](https://www.danubecommission.org/dc/en/2025/12/19/104th-session-of-the-danube-commission/) · [Østersøen](https://stateofthebalticsea.helcom.fi/findings/activities/economic-impacts/) · [Alpekonventionen](https://www.alpconv.org/en/home/organisation/contracting-parties/) · [FN’s indlandslande](https://www.un.org/en/landlocked/about-landlocked-developing-countries) · [FN’s østater](https://www.un.org/ohrlls/content/list-sids) · [Euroområdet](https://www.consilium.europa.eu/en/policies/the-euro-facts-and-figures/) · [Arktisk Råd](https://arctic-council.org/about/states/) · [Amazonas-samarbejdet](https://otca.org/en/who-we-are/)

Spørgsmålene om hovedstæder i Europa og lande i Asien bruger FN’s geografiske regioner og omfatter FN-medlemslande samt observatørstater. Godkendte hovedstæder gemmes med samme landekode som landet, og danske og engelske navne kan bruges som svar. Amsterdam er med som Nederlandenes hovedstad og Bern som Schweiz’ de facto-hovedstad. [FN’s M49-regioner](https://unstats.un.org/unsd/methodology/m49/overview/) · [FN’s observatørstater](https://www.un.org/en/about-us/non-member-states) · [UNdata om Amsterdam](https://data.un.org/legacy/en/iso/nl.html) · [Schweiz’ officielle beskrivelse af Bern](https://www.aboutswitzerland.eda.admin.ch/en/political-system)

[Party-testen](supabase/tests/parties.sql), [globus-testen](supabase/tests/globe_game.sql), [testen af låste svar](supabase/tests/globe_lock.sql), [Rare Answer-testen](supabase/tests/rare_answer.sql) og [testen af landemarkering](supabase/tests/globe_countries.sql) kan køres i SQL Editor efter migrationerne. De ruller deres testdata tilbage.

De ekstra Rare Answer-spørgsmål om grænser og placering tilføjes med `20261205020000_more_rare_geography.sql`. Skandinavien omfatter Danmark, Norge og Sverige. Asiens indlandslande følger FN's M49-inddeling og FN's definition af manglende adgang til verdenshavene, der omfatter landene ved Det Kaspiske Hav. Grænsespørgsmålene om Frankrig gælder det europæiske Frankrig. Spørgsmålene med korte svarlister bruger de samme sjældenhedspoint som resten af spillet. [FN's kort over indlandslande](https://www.un.org/geospatial/sites/default/files/files/documents/2024/Oct/4650.2_lldc_ohrlls_most_vulnerable_states_36x24_oct_2024.pdf) · [FN's M49-inddeling](https://unstats.un.org/unsd/methodology/m49/overview/) · [FN om Sydamerikas indlandslande](https://www.un.org/ohrlls/node/2619) · [EU om Sortehavet](https://www.eeas.europa.eu/node/46708_en)

[Spørgsmål under kildekontrol](docs/rare-answer-kladder.md) er ikke spilbare. De øvrige kladdespørgsmål kræver færdige svarlister, før de kan aktiveres.

Spørgsmålet om Det Kaspiske Hav bruger de fem kystlande i FN’s miljøprograms Teherankonvention. Det eksisterende spørgsmål om selvstændige østater i FN’s region Caribien dækker de 13 lande i den ønskede kategori. Kør `20261205030000_caspian_rare_answer.sql` efter de tidligere migrationer. [UNEP om Det Kaspiske Hav](https://www.unep.org/en/tehran-convention) · [FN om Caribiens lande](https://www.un.org/depts/los/LEGISLATIONANDTREATIES/caribbean_states.htm)

Åbne partier kræver `20261205040000_open_parties.sql` i Supabase SQL Editor. Vælg **Opret party** under Geografi, skriv et navn og vælg, om rummet skal være åbent eller privat. Værten kan kopiere kode eller invitationslink fra lobbyen. Åbne rum med en ledig plads vises på partysiden og opdateres automatisk.

Kør også [migrationen til udløb af ventende partier](supabase/migrations/20261206160000_expire_waiting_parties.sql). Ventende partier udløber én time efter oprettelsen: de forsvinder fra listen og tager ikke imod nye spillere. Allerede startede spil afbrydes ikke, og eksisterende deltagere kan vende tilbage. Udløbne rum slettes ikke automatisk fra databasen.

For at lade værten sende alle tilbage til samme lobby efter et afsluttet spil skal [lobby-migrationen](supabase/migrations/20261206190000_host_return_to_lobby.sql) køres i SQL Editor efter de tidligere migrationer. Deltagerne og invitationskoden bevares, og værten kan starte et nyt spil.

Landegrafen i `src/data/land-borders.json` bruges til Korteste rute. Den indeholder lande med polygoner på globussen. Grønlands landegrænser registreres under Danmark og Fransk Guyanas under Frankrig, herunder grænserne Danmark–Canada, Frankrig–Brasilien og Frankrig–Surinam. Datasættet er afledt af [GeoDataSource Country Borders](https://www.geodatasource.com) under CC BY-SA 4.0, med landekoder fra [DataHub Country Codes](https://github.com/datasets/country-codes).

Korteste rute kræver migrationerne `20261205060000_route_graph.sql` og `20261205070000_shortest_route_game.sql` i denne rækkefølge. Runderne trækkes automatisk i både singleplayer og party. I party skiftes spillerne til at indtaste nabolande, og tre fejl fra samme spiller afslutter runden med ét mistet liv. Singleplayer fortsætter uden livstab. Ruter beregnes blandt de lande, som findes på globussen.

Syv Rare Answer-spørgsmål om befolkning, samlet areal og befolkningstæthed bruger Verdensbankens World Development Indicators for 2023, hentet 5. december 2026. Tætheden beregnes pr. km² landareal. Listen omfatter lande med tilgængelige 2023-værdier. Vatikanstaten og Taiwan mangler i de hentede serier. Den indledende sjældenhed bruger befolkningens størrelse som et groft udgangspunkt og justeres efter spillerhistorik. Kør `20261205080000_rare_world_bank.sql` for at tilføje spørgsmålene. [Befolkning](https://data.worldbank.org/indicator/SP.POP.TOTL) · [Areal](https://data.worldbank.org/indicator/AG.SRF.TOTL.K2) · [Befolkningstæthed](https://data.worldbank.org/indicator/EN.POP.DNST)

Middelhavsspørgsmålet følger FN’s liste over kyststater og omfatter Storbritannien via Gibraltar og Palæstina. Spørgsmålet om Oceanien følger FN’s M49-region og omfatter selvstændige stater. Kør `20261205090000_rare_oceania_mediterranean.sql` for at tilføje dem. [FN om Middelhavets kyststater](https://www.un.org/depts/los/LEGISLATIONANDTREATIES/mediterranean_sea.htm) · [FN M49](https://unstats.un.org/unsd/methodology/m49/overview/)

Valg af singleplayer-typer og spring over kræver `20261205100000_solo_formats_and_skip.sql` i Supabase SQL Editor efter de tidligere migrationer.

Små stavefejl i land- og hovedstadssvar kan rettes i Rare Answer og Korteste rute. Eksakte svar har forrang. Ved mindst fem normaliserede tegn accepteres én tilføjelse, udeladelse eller udskiftning, når kun ét land eller én hovedstad passer. Kør `20261205110000_answer_spelling.sql` i Supabase SQL Editor efter de tidligere migrationer.

De 30 ønskede Rare Answer-spørgsmål tilføjes eller opdateres af `20261205120000_requested_rare_geography.sql`. De bruger de angivne pointkategorier som udgangspunkt. Efter 30 registrerede svar på et spørgsmål bruges den eksisterende historikbaserede rangordning til senere runder. Kosovo har koden XKX og Wales den lokale kode WLS. Spørgsmålene trækkes i både singleplayer og party.


### Geografi Top 10

Kør [Top 10-migrationen](supabase/migrations/20261205140000_geography_top10.sql) i Supabase SQL Editor efter alle tidligere migrationer. Singleplayer: vælg Geografi Top 10 under Spil selv. I party trækkes typen sammen med de øvrige typer. Værten starter næste runde.

Kør også [migrationen til turskifte ved fejl](supabase/migrations/20261206200000_pass_turn_on_wrong_answer.sql). I multiplayer går turen videre efter et forkert svar i både Top 10 og Korteste rute. I Top 10 får den næste spiller 30 sekunder; et svar, der allerede er fundet, koster stadig ingen fejl og skifter ikke tur. Tre fejl fra samme spiller koster ét liv.

Kør derefter [migrationen til Top 10-point og heling](supabase/migrations/20261206210000_top10_points_and_healing.sql). Plads 1 giver 10 point og plads 10 giver 1 point. Ved over 30 point får en spiller straks ét liv, højst én gang pr. runde og højst fem liv. Når alle svar er fundet, taber spilleren med færrest point ét liv; pointlighed afgøres af flest rigtige svar og derefter det højeste svar. Ved fuldstændig lighed mister ingen liv. Tre fejl afslutter stadig runden med ét mistet liv. Singleplayer viser point uden liv eller heling.

De otte lister, deres kilder, år og ISO-landekoder ligger i [top10-questions.json](src/data/top10-questions.json). Ø-listen tæller registrerede enkeltøer i GeoNames under hver landekode, ikke alle eksisterende øer. Kystlisten benytter landene i kildeopgørelsen uden at lægge særskilt registrerede territorier til. For at tilføje en liste til et eksisterende Supabase-projekt: tilføj et objekt i JSON-filen og en ny migration med et `insert` i `private.top10_questions` med samme id, spørgsmål, kilde, kilde-URL, periode og præcis ti landekoder i rækkefølge. Kør migrationen i SQL Editor.

Databasetesten [top10.sql](supabase/tests/top10.sql) opretter midlertidige rum og ruller ændringerne tilbage.

Tilfældige geografispørgsmål kræver [migrationen til tilfældige træk](supabase/migrations/20261205150000_random_geography_questions.sql) efter de øvrige migrationer. Hver runde trækker blandt de valgte typer og den aktuelle spørgsmålspulje, så et spørgsmål også kan dukke op igen kort efter.

De 20 ekstra Top 10-lister med lande, byer, naturområder og anlæg kræver [migrationen til de ekstra lister](supabase/migrations/20261205160000_extra_top10_questions.sql), efter de foregående migrationer. Kilder, facit og aliaser findes i [top10-extra-questions.json](src/data/top10-extra-questions.json). Listerne indgår automatisk i den eksisterende tilfældige Top 10-pulje i singleplayer og party. Steder, som ikke er lande, vises som tekstsvar uden markering på globussen.

### Name all countries

Landespillet åbnes fra Name alle og kører lokalt i browseren uden Supabase. Verdensdelsinddelingen i `src/data/name-all-countries.json` følger FN's M49-regioner for de 193 FN-medlemslande samt Vatikanstaten og Palæstina; områder, der går på tværs af verdensdele, er kun med i én region. Data bygger på DataHubs landekoder, og eksisterende danske navne og aliaser genbruges. Kortpolygonerne kommer fra projektets eksisterende GeoJSON; meget små lande kan mangle en synlig polygon, men tæller stadig i spillet.

### Name all capitals

Hovedstadsspillet bruger samme verdensdele og kort som landespillet og kører lokalt uden Supabase. Svarene ligger i `src/data/name-all-capitals.json`: hovedstæder fra DataHubs landekodedatasæt, danske navne og aliaser fra projektets eksisterende hovedstadsspørgsmål samt enkelte præciseringer. Der er ét svar pr. land; alternative regeringssæder accepteres for lande med flere hovedstæder. Yaren bruges som Naurus administrative centrum. Palæstina vises med Østjerusalem, og Ramallah accepteres også.

### Geoforbindelser

Kør [Geoforbindelser-migrationen](supabase/migrations/20261205170000_geoconnections.sql) i Supabase SQL Editor efter de tidligere migrationer. Spørgsmålstypen kan vælges under singleplayer og indgår i party sammen med de andre geografispil. Party kan have to eller tre deltagere.

De 210 grupper og 44 startbrætter ligger i [geoconnections.json](src/data/geoconnections.json). De aktive data ligger også i Supabase-tabellerne `private.geoconnection_groups` og `private.geoconnection_boards`, som oprettes af migrationen. For at tilføje flere grupper eller brætter skal du tilføje dem i JSON-filen og lave en ny SQL-migration, der indsætter tilsvarende rækker. Et bræt skal bestå af fire grupper med 16 forskellige landekoder; kontrollér også, at ingen andre lande på brættet opfylder hver gruppes kategori. Der udtrækkes kun blandt de brætter, der findes i databasen. Testene i [geoconnections.sql](supabase/tests/geoconnections.sql) kontrollerer blandt andet de fire startbrætter, turskifte og livsfradrag.

### Lær flagene

Vælg Lær flagene på forsiden (`/geografi/?flag=1`). Træningen kører lokalt uden login, timer eller liv. Vælg mellem fire svar eller skriv selv. Efter tre bogstaver kan du vælge et forslag med piletaster og Tab. Enter sender svaret. Du kan skifte træningsform på samme flag.

Hvert gennemløb blander `src/data/flag-countries.json` og viser hvert flag én gang. Landekoden forbinder filen i `public/flags` med aliaserne i `src/data/name-all-countries.json`. Kør `node --test` for at kontrollere puljen.

### Gæt flaget

Kør [flagspillets migration](supabase/migrations/20261206100000_flag_reveal.sql) efter de øvrige migrationer i Supabase SQL Editor. Vælg “Gæt flaget” i singleplayer; i party blandes typen med de øvrige. Flagpuljen i [flag-countries.json](src/data/flag-countries.json) følger de 195 lande i Name alle. Flagene i `public/flags/` kommer fra Flagcdn/Flagpedia og [flag-icons 7.3.2](https://github.com/lipis/flag-icons/tree/v7.3.2) med [MIT-licens](public/flags/LICENSE-flag-icons.txt). Spillet validerer gæt på serveren. Flagfilens landekode findes i browserens netværkstrafik, så løsningen beskytter ikke mod deltagere, der bevidst undersøger browserens udviklerværktøjer.

Giv op i flagspillet kræver også [migrationen til Giv op](supabase/migrations/20261206110000_flag_give_up.sql). I singleplayer vises facit med det samme. I party forlader en spiller den aktuelle flagrunde ved at stemme; de øvrige spiller videre. Når alle har stemt, vises facit, og ingen mister liv.

Værten kan vælge partyets geografispiltyper i lobbyen, før spillet starter. Det kræver [migrationen til valg af partyspil](supabase/migrations/20261206120000_party_format_selection.sql) efter de øvrige migrationer; alle deltagere ser værtens valg, og mindst én type skal være valgt.

### Rare Answer: bogstaver i landenavne

Kør [bogstavmigrationen](supabase/migrations/20261206170000_rare_country_letters.sql) efter de øvrige migrationer i Supabase SQL Editor. Den tilføjer spørgsmål om, hvilke bogstaver danske landenavne indeholder, begynder eller slutter med. Svarlisten bygger på landenes danske navne i `private.rare_countries`; eksisterende aliaser genkendes, når man svarer. Spørgsmålene bruges i både singleplayer og party.

### Geografidart

Kør [Geografidart-migrationen](supabase/migrations/20261206180000_geography_dart.sql) efter de øvrige migrationer i Supabase SQL Editor. Vælg Geografidart i singleplayer eller i partyets spilvalg. Landenes befolkningstal er heltal fra [Verdensbankens SP.POP.TOTL for 2023](https://api.worldbank.org/v2/country/all/indicator/SP.POP.TOTL?date=2023&format=json&per_page=500), gemt sammen med projektets verdensdele i [geography-dart-data.json](src/data/geography-dart-data.json). Lande uden et 2023-tal i kilden er udeladt.

Målene genereres på forhånd af [generate-geography-dart-targets.py](scripts/generate-geography-dart-targets.py): `REGIONS`, `MIN_TARGET` og `MAX_TARGET` styrer områder og spænd, og hvert mål bygger på en kombination af mindst to forskellige lande. Kør scriptet efter ændringer, og opdatér derefter `private.dart_targets` i en SQL-migration. Spændet for de to varianter ved udtræk (10–300 millioner for Blind og 10 millioner–4 milliarder for Åben) står i `private.open_geography_round` i Geografidart-migrationen. Ændringer skal også indlæses i Supabase via SQL Editor.

### Scrambled

Kør [Scrambled-migrationen](supabase/migrations/20261206220000_scrambled.sql) efter de øvrige migrationer i Supabase SQL Editor. Vælg Scrambled i singleplayer eller party. Serveren vælger og blander et dansk landenavn, skjuler facit og afgør, hvem der svarer først. Landenavne og eksisterende aliaser bruges til svarvalidering, og tvetydige bogstavkombinationer udelades. De ti seneste Scrambled-lande i rummet undgås ved nye træk.

### Land i kontekst

Kør [Land i kontekst-migrationen](supabase/migrations/20261206230000_country_context.sql) efter de øvrige migrationer i Supabase SQL Editor. Spillet kan vælges i singleplayer og party. Ranglisterne beregnes i databasen; en kopi fastlåses ved rundens start, så alle ser samme placeringer, selv hvis vægtene ændres imens.

Startvægtene er 25 for samme verdensdel, 35 for fælles landegrænse, 25 for mindst ét fælles officielt sprog og 15 for mindst én fælles klimagruppe. For at ændre dem til fremtidige runder skal en databaseadministrator køre følgende i SQL Editor:

```sql
update private.context_weights
set region = 25, border = 35, language = 25, climate = 15
where id = true;
select private.rebuild_context_rankings();
```

Datagrundlaget ligger i [country-context.json](src/data/country-context.json) og kan genskabes med [generate-country-context.py](scripts/generate-country-context.py), som kræver Python-pakkerne `numpy`, `rasterio` og `shapely` samt de tre kildefiler angivet i scriptet. Ændringer i data skal også indlæses i databasen med en ny SQL-migration og efterfølges af `private.rebuild_context_rankings()`. Verdensdele og landegrænser følger projektets eksisterende data. Sprog kommer fra [Unicode CLDR 47](https://github.com/unicode-org/cldr/blob/release-47/common/supplemental/supplementalData.xml); kun nationalt registreret `official` tæller. CLDR angiver ikke et sådant sprog for Australien, Vatikanstaten, Mexico og USA i den anvendte udgave, så sprogsammenligningen markeres som ufuldstændig for dem.

Klima er de fem hovedgrupper i [Beck m.fl. (2023), Köppen-Geiger 1991–2020](https://doi.org/10.1038/s41597-023-02549-6), beregnet på 0,01°-kortet med [Natural Earths landepolygoner](https://github.com/nvkelso/natural-earth-vector/tree/ca96624a56bd078437bca8184e78163e5039ad19) og arealvægtede celler. En gruppe medregnes ved mindst 5 % af det klassificerede landareal. Grænser og 1 km-opløsning gør tallene til estimater. Vatikanstaten, Maldiverne, Marshalløerne og Tuvalu mangler klassificerede celler og vises derfor med manglende klimadata. Klimakortet er tilgængeligt under CC BY 4.0; Unicode-data følger Unicode License, og Natural Earth er public domain.

### Landet afsløres

Kør [migrationen til Landet afsløres](supabase/migrations/20261206130000_country_reveal.sql) efter de øvrige migrationer i Supabase SQL Editor. Vælg typen i singleplayer eller lad værten vælge den i party-lobbyen. Den vises automatisk som valgt i nye partyer; i et allerede oprettet party kan værten aktivere den i lobbyen.

De 195 lande og deres fire ledetråde ligger i [country-reveal-questions.json](src/data/country-reveal-questions.json); den aktive version ligger i `private.country_reveal_questions` i Supabase. Kør også [migrationen med de 100 nye lande](supabase/migrations/20261206150000_country_reveal_100.sql) efter de tidligere migrationer. De første tre ledetråde blandes for hver ny runde; hovedstadens forbogstav er altid sidst. Når ledetråde ændres, opdatér JSON-filen og lav en ny SQL-migration med `update private.country_reveal_questions set clues = array[...] where code = '...'`, og kør migrationen i SQL Editor. De oprindelige 20 lande følger [Worldometers arealopgørelse](https://www.worldometers.info/geography/largest-countries-in-the-world/); de øvrige lande og deres ledetråde bygger på projektets eksisterende lande-, hovedstads- og grænsedata. Eksisterende GeoJSON leverer omridsene.

Korteste rute vælger start- og målland fra samme verdensdel i både singleplayer og party efter den samme regionsinddeling som Name all countries. For at aktivere det skal [migrationen til samme verdensdel](supabase/migrations/20261206140000_route_same_continent.sql) køres efter de tidligere migrationer i Supabase SQL Editor. Det eksisterende filter for oversøiske ruter i singleplayer er bevaret.

### Geografi Kryds og Bolle

Kør [migrationen til Geografi Kryds og Bolle](supabase/migrations/20261207009000_geography_grid.sql) efter de tidligere migrationer, og vælg spiltypen i party-lobbyen. Det er muligt at fravælge alle andre typer for kun at spille Kryds og Bolle. To aktive spillere får et 3×3-bræt, og tre aktive spillere får et 4×4-bræt.

Kør derefter [migrationen med kategoripuljen](supabase/migrations/20261207010000_geography_grid_categories.sql) i Supabase. Kategorier kan stå på begge akser. Serveren trækker uden gentagelser på samme bræt og kontrollerer, at alle felter kan besvares.

Facit ligger i `private.geography_grid_categories` som lister med ISO alpha-3-koder fra projektets landeliste. Migrationen angiver kilde, skæringsdato og afgrænsning for hver kategori. Landenavne og hovedstæder følger projektets danske navne, og landegrænser omfatter også oversøiske grænser mellem spilbare lande. Flagets farver grupperes efter nuance, så guld eksempelvis tæller som gul. Nøgletal for befolkning og produktion er hovedsageligt fra 2023.

- Befolkning, areal, flag og grænser bygger på [Verdensbanken](https://data.worldbank.org/), [FN's befolkningsfremskrivninger](https://population.un.org/wpp/), [CIA World Factbook (arkiv)](https://www.thefactbook.org/), [Natural Earth](https://www.naturalearthdata.com/) og [REST Countries' landeliste](https://github.com/mledoze/countries).
- Landbrug og energi bygger på [FAOSTAT](https://www.fao.org/faostat/en/#data/QCL), [Ember](https://ember-energy.org/data/yearly-electricity-data/) og [Energy Institute](https://www.energyinst.org/statistical-review).
- Kultur og sport bygger bl.a. på [UNESCO](https://whc.unesco.org/en/list/), [FIFA](https://www.fifa.com/en/tournaments/mens/worldcup), [IOC](https://www.olympics.com/en/olympic-games/olympic-results) og [Eurovision](https://eurovision.tv/events).

Tilføj en kategori med en ny migration, der gemmer `id`, `label`, `countries` og `description`. Giv den en kort dansk titel og angiv datakilden i beskrivelsen. Kør [testen af kategoripuljen](supabase/tests/geography_grid_categories.sql), som prøver hver kategori på både 3×3- og 4×4-brætter.

### Geografi-bingo

Kør [Geografi-bingo-migrationen](supabase/migrations/20261207011000_geography_bingo.sql) i Supabase SQL Editor efter [Kryds og Bolle-kategoripuljen](supabase/migrations/20261207010000_geography_grid_categories.sql). Invitér en anden spiller, og vælg **Geografi-bingo (1v1)** i lobbyen. Vælg kun Bingo for at starte med det, eller lad det indgå i puljen sammen med andre spil. Bingo kan trækkes, når der er to aktive spillere.

Begge får de samme 16 kategorier og 32 lande. Hver spiller har sin egen timer og kan trykke på en ledig kategori eller vælge **Spring over**. Pladen viser facit, når begge er færdige. Hvert rigtigt felt giver ét rundepoint. Taberen mister ét liv, og ved uafgjort beholder begge deres liv.

Kør også [singleplayer-migrationen](supabase/migrations/20261207012000_solo_geography_bingo.sql), og vælg **Geografi-bingo** under **Spil selv**. Du ser din egen score, når brættet er fyldt, eller alle 32 lande er behandlet. Du kan fortsætte med nye runder uden liv eller et fast antal runder.

Kør [timermigrationen](supabase/migrations/20261207013000_geography_bingo_15_seconds.sql) efter singleplayer-migrationen. Den giver 15 sekunder pr. land i singleplayer og party.

Kategorierne og de danske landenavne genbruges fra projektets eksisterende data. Ved rundestart udvælger serveren 16 forskellige lande, der passer til hver deres felt, tilføjer 16 andre lande og blander rækkefølgen. Begge spilleres tidsfrister og fremskridt gemmes separat. [SQL-testen](supabase/tests/geography_bingo.sql) dækker, at pladen kan løses, at landene behandles én gang, og at facit først bliver delt til sidst.

## Atlasudvidelsen til Geografi

Udgiv den opdaterede frontend med alle flag og omrids. Kør derefter de manglende filer i Supabase SQL Editor i rækkefølgen nedenfor efter [Bingo med 15 sekunder](supabase/migrations/20261207013000_geography_bingo_15_seconds.sql). Spring allerede kørte filer over. Hvis du har kørt de første fem, fortsætter du med nr. 6.

1. [20261212100000_flag_pool.sql](supabase/migrations/20261212100000_flag_pool.sql) – Flag til alle 195 lande
2. [20261212101000_regional_top10.sql](supabase/migrations/20261212101000_regional_top10.sql) – Regionale Top 10-lister
3. [20261212102000_dart_pairs.sql](supabase/migrations/20261212102000_dart_pairs.sql) – Flere mål i Geografidart
4. [20261212103000_atlas_categories.sql](supabase/migrations/20261212103000_atlas_categories.sql) – Kategorier til Kryds og Bolle, Bingo og Rare Answer
5. [20261212104000_connections.sql](supabase/migrations/20261212104000_connections.sql) – Nye brætter til Geoforbindelser
6. [20261212105000_atlas_outlines.sql](supabase/migrations/20261212105000_atlas_outlines.sql) – Omrids og ledetråde til Landet afsløres
7. [20261212110000_atlas_country_ids.sql](supabase/migrations/20261212110000_atlas_country_ids.sql) – Grænser, Sydsudan og Scrambled
8. [20261212111000_atlas_names.sql](supabase/migrations/20261212111000_atlas_names.sql) – Alternative landenavne og rettet ordlyd
9. [20261212112000_atlas_themes.sql](supabase/migrations/20261212112000_atlas_themes.sql) – Energilister og temaspørgsmål
10. [20261212113000_atlas_connections.sql](supabase/migrations/20261212113000_atlas_connections.sql) – Flere brætter med de nye kategorier

### Kilder og vedligeholdelse

- De 32 regionale Top 10-lister bruger Verdensbankens [befolkning](https://data.worldbank.org/indicator/SP.POP.TOTL), [samlede areal](https://data.worldbank.org/indicator/AG.SRF.TOTL.K2) og [befolkningstæthed](https://data.worldbank.org/indicator/EN.POP.DNST) fra 2023. De otte ellister bruger [Ember Yearly Electricity Data](https://ember-energy.org/data/yearly-electricity-data/) fra 2023 i TWh. Rangeringen følger de uafrundede tal. Hver liste gemmer kilde og år i databasen.
- [Geografidart](src/data/geography-dart-data.json) bruger 194 lande med befolkningstal for 2023. Vatikanstaten mangler tal i dette udtræk. De nye mål kan nås til 95–100 % med to forskellige lande. Se [generatoren](scripts/generate-geography-dart-targets.py). Regionsinddelingen placerer Cypern og Rusland i Europa og Tyrkiet i Asien.
- Kategorierne i `private.geography_grid_categories` gemmer afgrænsning og kilde i `description`. Bingo bruger samme pulje gennem `private.geography_bingo_categories`. De nye Rare Answer-spørgsmål har id'er, der begynder med `atlas-`. Opdatér både facit og tilhørende spørgsmål, hvis en kategori ændres.
- De nye spor bygger på projektets flag, hovedstæder, landegrænser og [World Factbook-arkivet](https://github.com/factbook/factbook.json). [Natural Earth](https://www.naturalearthdata.com/) leverer kortdata, herunder [det særskilte omrids af Palæstina](src/data/pse-outline.json) med både Gaza og Vestbredden. De alternative navne bygger på [mledoze/countries](https://github.com/mledoze/countries), Natural Earth og danske stavemåder.

Kør `node --test` for at kontrollere bl.a. lokale flag, omrids, ruter, brætter og dartmål. Kør [atlas_bank.sql](supabase/tests/atlas_bank.sql) i en testdatabase efter migrationerne for at tjekke landekoder, dubletter, gyldige svar og brætter. Testen ruller sine ændringer tilbage.
