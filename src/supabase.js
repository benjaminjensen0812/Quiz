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
  party_waiting_for_players: 'Vent på, at mindst én anden deltager.',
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
    .select('id, invite_code, host_id, active_player_id, turn_number, players:party_players!party_players_room_id_fkey(player_id, display_name, position)')
    .eq('id', id)
    .eq('category', category)
    .maybeSingle();

  if (error) throw error;
  return data;
}
