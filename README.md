# Quiz

Vælg Geografi på forsiden, opret et party eller deltag med et navn og en invitationskode. Spil selv vises som **Kommer snart**.

## Kør lokalt

Brug Node.js 22.12 eller nyere.

```sh
npm ci
npm run dev
```

Åbn den localhost-adresse, som Vite viser. Forsiden og geografisiden fungerer også uden forbindelse til Supabase.

## Opsæt Supabase til party

1. Opret et separat Supabase-projekt til Quiz. Aktivér **Allow anonymous sign-ins** under **Authentication → Sign In / Providers**. [Supabase Auth](https://supabase.com/docs/guides/auth/auth-anonymous)
2. Åbn **SQL Editor**, indsæt hele [SQL-migrationen](supabase/migrations/20261204170000_create_parties.sql), og kør den én gang. Den opretter rum, deltagere, turstatus og adgangsregler. Projektets **Data API** skal være aktiv, og skemaet `public` skal være tilgængeligt via API'et. [Supabase Data API](https://supabase.com/docs/guides/api/securing-your-api)
3. Kopiér `.env.example` til `.env.local`. Hent de to værdier i projektets **Connect**-dialog. Brug **Project URL** til `VITE_SUPABASE_URL` og den offentlige **Publishable key**, der starter med `sb_publishable_`, til `VITE_SUPABASE_PUBLISHABLE_KEY`. Brug kun disse offentlige værdier i Vite. [Supabase API-nøgler](https://supabase.com/docs/guides/getting-started/api-keys)
4. Genstart `npm run dev` efter ændringerne. Opret et party i én browser, og deltag i et separat browservindue med inkognitotilstand eller en anden browserprofil. Værten får første tur. Brug **Giv turen videre** og se, at status skifter i begge vinduer inden for få sekunder.

Browseren husker den anonyme session. Åbn samme rum i samme browserprofil for at genoptage din plads. Rummet og deltagerne opdateres hvert tredje sekund, mens fanen er synlig.

## Produktion

Kør `npm run build` med de to miljøvariabler sat, og servér indholdet af `dist/` over HTTPS. Hostingen skal levere `dist/geografi/index.html` på `/geografi/`. Invitationslinket bruger samme domæne som værten, så de inviterede skal kunne åbne den publicerede adresse.

Kategorierne ligger i `src/categories.js`. Geografisiden bruger de fælles stilarter og et party-flow, hvor en kategori identificeres med sit id. Databasens regler for deltagelse og turorden er de samme for alle kategorier. [SQL-testen](supabase/tests/parties.sql) kan køres i SQL Editor efter migrationen og ruller sine testdata tilbage.
