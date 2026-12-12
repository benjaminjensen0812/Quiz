import { createClient } from '@supabase/supabase-js';

const url = import.meta.env.VITE_SUPABASE_URL?.trim();
const key = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY?.trim();

const projectUrl = URL.canParse(url ?? '') ? new URL(url) : null;

export const supabase = projectUrl && ['https:', 'http:'].includes(projectUrl.protocol) && /^sb_publishable_[\w-]+$/.test(key ?? '')
  ? createClient(url, key)
  : null;

const messages = {
  anonymous_provider_disabled: 'Anonym deltagelse skal aktiveres i Supabase.',
  captcha_failed: 'Supabase kunne ikke godkende sikkerhedskontrollen. Kontakt den, der har sat Quiz op.',
  party_auth_required: 'Din session er udløbet. Genindlæs siden, og prøv igen.',
  party_invalid_name: 'Indtast et navn på 1–32 tegn.',
  party_invalid_code: 'Koden passer ikke til et geografiparty. Kontrollér koden, og prøv igen.',
  party_room_unavailable: 'Du har ikke adgang til dette rum. Deltag med invitationskoden.',
  party_turn_changed: 'Turen er allerede skiftet.',
  party_full: 'Dette party er fyldt. Vælg et andet party.',
  party_expired: 'Dette party er udløbet efter én time. Opret et nyt party.',
  dart_invalid_country: 'Landet er ikke med i rundens område eller i befolkningstallene.',
  dart_duplicate: 'Du har allerede valgt dette land.',
  party_waiting_for_players: 'Vent på, at mindst én anden deltager.',
  globe_map_unavailable: 'Kortet kunne ikke indlæses. Prøv igen.',
  globe_host_required: 'Det er værten, der kan starte globusquizzen.',
  globe_game_in_progress: 'Spillet i dette rum er allerede i gang.',
  globe_game_finished: 'Spillet i dette rum er afsluttet. Opret et nyt party for at spille.',
  globe_bad_coordinates: 'Placér pinnen på globussen.',
  globe_round_closed: 'Runden er slut. Pinnen blev ikke gemt.',
  globe_eliminated: 'Du har ingen liv tilbage og kan følge resten af spillet.',
  globe_guess_locked: 'Dit svar er allerede låst.',
  globe_guess_required: 'Placér en pin, før du låser dit svar.',
  globe_guess_changed: 'Din gemte pin er blevet flyttet. Tjek den, og prøv igen.',
  globe_country_required: 'Markér et land på globussen først.',
  globe_country_changed: 'Dit gemte land har ændret sig. Tjek det, og prøv igen.',
  geography_invalid_lives: 'Vælg mellem 1 og 5 liv.',
  bingo_requires_two_players: 'Geografi-bingo kræver to aktive spillere. Vælg også en spiltype til tre spillere.',
  geography_host_required: 'Det er værten, der kan starte geografiquizzen.',
  geoconnections_invalid_selection: 'Vælg fire forskellige lande på brættet.',
  geoconnections_cannot_give_up: 'Du kan give op, når en anden spiller har givet op først.',
  solo_invalid_formats: 'Vælg mindst én spiltype.',
  geography_unknown_format: 'Denne spiltype kræver en nyere version af Quiz.',
  rare_answer_length: 'Skriv et svar på 1–64 tegn.',
  rare_round_closed: 'Runden er slut. Du kan svare igen i næste runde.',
  PGRST202: 'Party-databasen er ikke sat op. Kør SQL-migrationen i Supabase.',
  PGRST205: 'Party-databasen er ikke sat op. Kør SQL-migrationen i Supabase.',
  '42P01': 'Party-databasen er ikke sat op. Kør SQL-migrationen i Supabase.',
};

export function partyError(error) {
  return messages[error?.code] ?? messages[error?.message] ?? 'Forbindelsen til party kunne ikke gennemføres. Prøv igen.';
}

export async function partySession({ create = false } = {}) {
  const { data, error } = await supabase.auth.getSession();
  if (error) throw error;
  if (data.session || !create) return data.session;

  const result = await supabase.auth.signInAnonymously();
  if (result.error) throw result.error;
  return result.data.session;
}

export async function partyRpc(name, args) {
  const { data, error } = await supabase.rpc(name, args);
  if (error) throw error;
  return data;
}

export async function readParty(id, category) {
  const { data, error } = await supabase.from('party_rooms')
    .select('id, invite_code, host_id, active_player_id, turn_number, selected_formats, starting_lives, players:party_players!party_players_room_id_fkey(player_id, display_name, position)')
    .eq('id', id)
    .eq('category', category)
    .maybeSingle();

  if (error) throw error;
  return data;
}
