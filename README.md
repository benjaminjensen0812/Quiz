# Quiz

Vælg **Geografi → Opret party** for at spille **Find landet**. Gæster deltager med et navn via invitationskode eller link. **Spil selv** vises som **Kommer snart**.

Værten starter, når mindst to er i rummet. I hver runde får alle det samme målland og 30 sekunder til at placere eller flytte en pin. Vælg **Lås svar**, når din pin ligger, hvor du vil have den. På globussen kan du trække med mus eller finger. Med tastatur kan du dreje med piletasterne og placere en pin i midten med Enter, mellemrum eller knappen under globussen.

Hver spiller starter med fem liv. Når alle spillere med liv tilbage har låst deres svar, går timeren på 0, og facit og alle pins vises med det samme. De afsløres også ved timeout. Afstande måles langs jordens overflade og afrundes til hele meter. En manglende pin rangerer som det fjerneste gæt. Kun sidstepladsen mister ét liv. Hvis flere deler sidstepladsen, beholder alle deres liv. Efter otte sekunder starter næste runde. Den sidste spiller med liv vinder.

## Kør lokalt

Brug Node.js 22.12 eller nyere.

```sh
npm ci
npm run dev
```

Åbn den localhost-adresse, som Vite viser. Forsiden og geografisiden fungerer også uden forbindelse til Supabase.

## Opsæt Supabase til party

1. Opret et separat Supabase-projekt til Quiz. Aktivér **Allow anonymous sign-ins** under **Authentication → Sign In / Providers**. [Supabase Auth](https://supabase.com/docs/guides/auth/auth-anonymous)
2. Åbn **SQL Editor**. Kør de manglende migrationer én gang i denne rækkefølge. [Party-rum](supabase/migrations/20261204170000_create_parties.sql), [globusspil](supabase/migrations/20261204180000_create_globe_game.sql), [låste svar](supabase/migrations/20261204190000_lock_globe_guesses.sql). Projektets **Data API** skal være aktiv, og skemaet `public` skal være tilgængeligt via API'et. [Supabase Data API](https://supabase.com/docs/guides/api/securing-your-api)
3. Kopiér `.env.example` til `.env.local`. Hent de to værdier i projektets **Connect**-dialog. Brug **Project URL** til `VITE_SUPABASE_URL` og den offentlige **Publishable key**, der starter med `sb_publishable_`, til `VITE_SUPABASE_PUBLISHABLE_KEY`. Brug kun disse offentlige værdier i Vite. [Supabase API-nøgler](https://supabase.com/docs/guides/getting-started/api-keys)
4. Globus-migrationen tilføjer `public.party_games` og `public.party_players` til `supabase_realtime`, når publikationen findes. Kontrollér tabellerne under **Database → Publications**. Hvis de mangler, skal du åbne `supabase_realtime` og slå begge tabeller til. [Supabase Realtime](https://supabase.com/docs/guides/realtime/postgres-changes)
5. Hvis du har ændret miljøvariablerne, så genstart `npm run dev`. Opret et party i én browser, deltag på en anden enhed eller i et inkognitovindue, og vælg **Start globusquiz** som vært.

Browseren husker den anonyme session. Åbn samme rum i samme browserprofil for at genoptage din plads. Nye spillere kan deltage frem til spilstart. Supabase bruger fælles deadlines, afviser sene pins og beregner resultatet i databasen. Synlige faner beder databasen om at gå videre ved deadline. Hvis alle lukker spillet, afregnes den udløbne fase, næste gang en spiller åbner rummet.

## Produktion

Kør `npm run build` med de to miljøvariabler sat, og servér indholdet af `dist/` over HTTPS. Hostingen skal levere `dist/geografi/index.html` på `/geografi/`. Invitationslinket bruger samme domæne som værten, så de inviterede skal kunne åbne den publicerede adresse.

## Spiltyper og landedata

Kategorierne ligger i `src/categories.js`. Party-rummet finder kategorien og indlæser dens spiltype. Globusspillet ligger i `src/games/`. Globe.GL leverer WebGL-rendering, polygonlag og navigation med mus og touch. Biblioteket indlæses først i party-rummet. [Globe.GL](https://github.com/vasturiano/globe.gl)

`public/world-countries.geojson` indeholder 177 landepolygoner fra Natural Earth 5.1.1 i skala 1:110m. GeoJSON-featurens `id` er kildens stabile `ADM0_A3`-kode. Globus-migrationen samler de 50 danske målnavne og deres referencepunkter i `private.globe_targets`. Flere mållande kan tilføjes i en efterfølgende migration ved at genbruge en kode fra GeoJSON-filen og vælge et punkt inde i landets polygon. [Natural Earth](https://www.naturalearthdata.com/downloads/110m-cultural-vectors/110m-admin-0-countries/)

[Party-testen](supabase/tests/parties.sql), [globus-testen](supabase/tests/globe_game.sql) og [testen af låste svar](supabase/tests/globe_lock.sql) kan køres i SQL Editor efter migrationerne. De ruller deres testdata tilbage.
