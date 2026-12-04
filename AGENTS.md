# AGENTS.md

## Projekt

Dette projekt er en quizplatform med flere kategorier og forskellige quizformater. Den første aktive kategori er Geografi. Generel viden og Sport kan vises som placeholders, indtil de bliver udviklet.

## Arbejdsgang

- Undersøg projektets eksisterende filer, struktur og teknologistak, før du laver ændringer.
- Følg projektets eksisterende mønstre og genbrug eksisterende komponenter, når det giver mening.
- Undgå at ændre uvedkommende funktioner eller tilføje biblioteker uden et konkret behov.
- Hold ændringerne afgrænset til brugerens aktuelle opgave.
- Brug dansk i brugergrænsefladen og i synlige fejlbeskeder.
- Afslut med en kort opsummering af ændringerne og eventuel opsætning, brugeren selv skal udføre.

## Produkt og funktioner

- Forsiden skal fungere som startskærm, hvor brugeren vælger en quizkategori.
- Geografi er den aktive kategori. Andre kategorier, fx Generel viden og Sport, skal tydeligt fremstå som kommende eller utilgængelige, indtil de er implementeret.
- Når brugeren vælger Geografi, skal vedkommende kunne vælge mellem at spille selv og at oprette et party.
- Party-funktionen skal kunne oprette et rum og lade andre deltagere deltage via invitationskode eller link.
- Deltagere skal kunne bruge et visningsnavn og svare på skift.
- Byg løsningen, så nye kategorier og quizformater kan tilføjes uden at skulle omskrive hele platformen.
- Opfind ikke quizindhold eller funktioner, som brugeren ikke har bedt om.
- Knapper og valgmuligheder skal fungere. Hvis en funktion endnu ikke er implementeret eller konfigureret, skal det fremgå tydeligt.

## Design og brugeroplevelse

- Brug Geography Games som inspiration til en tydelig startside med kategorier og spilkort. Kopiér ikke sidens logo, tekst, illustrationer eller konkrete spilkort.
- Prioritér et overskueligt layout med klar visuel forskel mellem aktive kategorier og placeholders.
- Sørg for, at løsningen fungerer på både mobil og desktop.
- Brug semantisk HTML, tydelige fokusmarkeringer, god kontrast og knapper, der er nemme at betjene med tastatur og touch.
- Undgå unødvendig tekst og visuelle elementer, der ikke hjælper brugeren med at vælge eller spille.

## Supabase og sikkerhed

- Quizzen skal bruge sit eget Supabase-projekt.
- Brug projektets eksisterende miljøvariabler og konfiguration, hvis de allerede findes. Ellers dokumentér, hvilke værdier brugeren skal tilføje.
- Læg aldrig en Supabase secret key eller service-role key i frontend-kode, versionsstyring eller offentlige filer.
- Brug kun den offentlige publishable key i klienten, og beskyt data med passende Row Level Security-regler.
- Gem party-rum, deltagere og spilstatus i databasen, når den funktionalitet implementeres.
- Opret eller ændr ikke eksterne Supabase-projekter eller indstillinger automatisk. Beskriv i stedet de nødvendige trin for brugeren.

## Kode og ændringer

- Bevar projektets eksisterende navngivning og filstruktur.
- Hold komponenter og funktioner fokuserede, så quizformater og kategorier kan udvides.
- Håndtér fejl og manglende konfiguration på en forståelig måde.
- Slet eller overskriv ikke brugerens eksisterende kode eller data uden en tydelig grund.
- Opdatér relevant dokumentation, når opsætning eller brug ændres.

