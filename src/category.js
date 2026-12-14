import './styles.css';
import { categories } from './categories.js';
import { partyError, partyRpc, partySession, readParty, supabase } from './supabase.js';
import { showRoom } from './room.js';
import { playFormatSound } from './format-sound.js';

const category = categories.find(({ id }) => id === document.body.dataset.category);
const content = document.querySelector('#category-content');
const params = new URLSearchParams(location.search);
const roomId = params.get('rum');
const soloId = params.get('solo');
const code = normalizeCode(params.get('kode') ?? '');
const setupMessage = 'Online party kræver, at Supabase er konfigureret.';
const crumb = document.querySelector('#category-crumb');

if (soloId) {
  document.title = `Spil selv · ${category.title} · Quiz`;
  showSolo();
} else if (roomId) {
  crumb.href = category.path;
  crumb.removeAttribute('aria-current');
  document.title = `Party · ${category.title} · Quiz`;
  showRoom({ content, category, roomId, setupMessage });
} else if (params.has('party') || params.has('kode') || location.hash === '#deltag' || location.hash === '#opret') {
  showPartyPage();
} else if (params.has('flag')) {
  crumb.textContent = 'Lær flagene';
  document.title = 'Lær flagene · Quiz';
  const { showFlagPractice } = await import('./games/flag-practice.js');
  showFlagPractice(content);
} else {
  showCategory();
}

function normalizeCode(value) {
  return value.trim().replace(/[\s-]/g, '').toUpperCase();
}

function showCategory() {
  content.innerHTML = `
    <section class="category-heading" aria-labelledby="category-title">
      <h1 id="category-title">${category.title}</h1>
      <p>${category.description}</p>
    </section>
    <section class="categories" aria-labelledby="play-title">
      <h2 id="play-title">Vælg hvordan du vil spille</h2>
      <div class="mode-grid">
        <a class="card card-active mode-card" href="#spil-selv" id="start-solo">
          <svg class="mode-icon" aria-hidden="true"><use href="/quiz-symbols.svg#solo"/></svg>
          <h3>Spil selv</h3>
          <p>Vælg dine spil, og øv dig i dit eget tempo.</p>
          <span class="card-action">Start spil <span aria-hidden="true">→</span></span>
        </a>
        <a class="card card-active mode-card" href="?party=1">
          <svg class="mode-icon" aria-hidden="true"><use href="/quiz-symbols.svg#party"/></svg>
          <h3>Opret party</h3>
          <p>Invitér venner, vælg spil og dyst om sejren.</p>
          <span class="card-action">Opret et rum <span aria-hidden="true">→</span></span>
        </a>
      </div>
      <section class="card solo-setup" id="solo-setup" hidden>
        <div class="party-formats-heading"><div><h2>Vælg spørgsmålstyper</h2><p>Vælg de spil, du vil have med. De blandes undervejs.</p></div><span id="solo-formats-count" aria-live="polite"></span></div>
        <form id="solo-setup-form">
          <fieldset class="solo-formats">
            <legend class="visually-hidden">Vælg én eller flere spørgsmålstyper</legend>
            <label class="party-format"><input type="checkbox" name="format" value="globe" checked><svg class="format-icon" aria-hidden="true"><use href="/quiz-symbols.svg#globe"/></svg><span>Find landet</span></label>
            <label class="party-format"><input type="checkbox" name="format" value="rare-answer" checked><svg class="format-icon" aria-hidden="true"><use href="/quiz-symbols.svg#rare-answer"/></svg><span>Rare Answer</span></label>
            <label class="party-format"><input type="checkbox" name="format" value="shortest-route" checked><svg class="format-icon" aria-hidden="true"><use href="/quiz-symbols.svg#shortest-route"/></svg><span>Korteste rute</span></label>
            <label class="party-format"><input type="checkbox" name="format" value="top10" checked><svg class="format-icon" aria-hidden="true"><use href="/quiz-symbols.svg#top10"/></svg><span>Geografi Top 10</span></label>
            <label class="party-format"><input type="checkbox" name="format" value="geoconnections" checked><svg class="format-icon" aria-hidden="true"><use href="/quiz-symbols.svg#geoconnections"/></svg><span>Geoforbindelser</span></label>
            <label class="party-format"><input type="checkbox" name="format" value="flag-reveal" checked><svg class="format-icon" aria-hidden="true"><use href="/quiz-symbols.svg#flag-reveal"/></svg><span>Gæt flaget</span></label>
            <label class="party-format"><input type="checkbox" name="format" value="country-reveal" checked><svg class="format-icon" aria-hidden="true"><use href="/quiz-symbols.svg#country-reveal"/></svg><span>Landet afsløres</span></label>
            <label class="party-format"><input type="checkbox" name="format" value="geography-dart" checked><svg class="format-icon" aria-hidden="true"><use href="/quiz-symbols.svg#geography-dart"/></svg><span>Geografidart</span></label>
            <label class="party-format"><input type="checkbox" name="format" value="scrambled" checked><svg class="format-icon" aria-hidden="true"><use href="/quiz-symbols.svg#scrambled"/></svg><span>Scrambled</span></label>
            <label class="party-format"><input type="checkbox" name="format" value="country-context" checked><svg class="format-icon" aria-hidden="true"><use href="/quiz-symbols.svg#country-context"/></svg><span>Land i kontekst</span></label>
            <label class="party-format"><input type="checkbox" name="format" value="geography-bingo" checked><svg class="format-icon" aria-hidden="true"><use href="/quiz-symbols.svg#geography-bingo"/></svg><span>Geografi-bingo</span></label>
          </fieldset>
          <button type="submit" class="button button-primary">Start singleplayer</button>
          <p id="solo-start-status" role="status"></p>
        </form>
      </section>
    </section>
  `;

  const soloLink = document.querySelector('#start-solo');
  soloLink.addEventListener('click', (event) => {
    event.preventDefault();
    const setup = content.querySelector('#solo-setup');
    setup.hidden = false;
    setup.scrollIntoView({ behavior: matchMedia('(prefers-reduced-motion: reduce)').matches ? 'instant' : 'smooth', block: 'nearest' });
    setup.querySelector('input').focus({ preventScroll: true });
  });
  const soloForm = content.querySelector('#solo-setup-form');
  const updateSoloCount = () => {
    const inputs = soloForm.querySelectorAll('input[name="format"]');
    content.querySelector('#solo-formats-count').textContent = `${soloForm.querySelectorAll('input[name="format"]:checked').length} af ${inputs.length} valgt`;
  };
  soloForm.addEventListener('change', (event) => {
    if (event.target.name === 'format') playFormatSound(event.target.checked);
    updateSoloCount();
  });
  soloForm.addEventListener('submit', startSolo);
  updateSoloCount();
}

async function showPartyPage() {
  crumb.href = category.path;
  crumb.removeAttribute('aria-current');
  content.innerHTML = `
    <section class="party-entry">
      
      <h1>Spil sammen</h1>
      <p class="party-entry-intro">Saml dine venner til en quiz, eller find et åbent party.</p>
      <section class="card party-entry-card">
        <div class="party-section-heading"><div><h2>Opret et party</h2><p>Vælg et navn og bestem, hvem der kan være med.</p></div></div>
        <label class="party-name-label" for="party-name">Dit navn</label>
        <div class="party-name-row"><input id="party-name" maxlength="32" autocomplete="nickname" required><button type="button" class="button button-outline" id="random-name" aria-label="Generér et nyt navn" title="Generér et nyt navn"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" aria-hidden="true"><rect x="3" y="3" width="18" height="18" rx="4"/><circle cx="8" cy="8" r=".9" fill="currentColor"/><circle cx="16" cy="8" r=".9" fill="currentColor"/><circle cx="12" cy="12" r=".9" fill="currentColor"/><circle cx="8" cy="16" r=".9" fill="currentColor"/><circle cx="16" cy="16" r=".9" fill="currentColor"/></svg></button></div>
        <fieldset class="party-visibility"><legend>Hvem kan deltage?</legend>
          <label class="party-visibility-option"><input type="radio" name="visibility" value="private" checked><span class="party-visibility-icon" aria-hidden="true"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"><rect x="5" y="10" width="14" height="10" rx="2"/><path d="M8 10V7a4 4 0 0 1 8 0v3M12 14v2"/></svg></span><span class="party-visibility-copy"><strong>Privat</strong><small>Kun med kode eller link</small></span></label>
          <label class="party-visibility-option"><input type="radio" name="visibility" value="public"><span class="party-visibility-icon" aria-hidden="true"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3c3 2.5 4 5.5 4 9s-1 6.5-4 9c-3-2.5-4-5.5-4-9s1-6.5 4-9Z"/></svg></span><span class="party-visibility-copy"><strong>Åbent</strong><small>Synligt for alle på listen</small></span></label>
        </fieldset>
        <button type="button" class="button button-primary party-create" id="party-create">Opret party <span aria-hidden="true">→</span></button>
        <p>Du kan altid invitere med kode eller link.</p>
      </section>
      <form class="card party-join" id="party-join"><div class="party-join-copy"><label for="party-code">Deltag med kode</label><p>Har du fået en invitation?</p></div><input id="party-code" maxlength="24" autocomplete="off" autocapitalize="characters" spellcheck="false" placeholder="AB12-CD34-EF56" required><button class="button button-outline" type="submit">Deltag</button></form>
      <p class="party-entry-status" role="status"></p>
      <section class="open-parties"><h2>Åbne partier</h2><p class="open-parties-status" role="status">Indlæser åbne partier …</p><ul class="open-parties-list"></ul></section>
    </section>`;
  const name = content.querySelector('#party-name');
  const status = content.querySelector('.party-entry-status');
  const list = content.querySelector('.open-parties-list');
  const listStatus = content.querySelector('.open-parties-status');
  const codeInput = content.querySelector('#party-code');
  const create = content.querySelector('#party-create');
  const join = content.querySelector('#party-join');
  const adjectives = ['Glad', 'Nysgerrig', 'Modig', 'Kvik', 'Lun', 'Rolig', 'Lystig', 'Venlig'];
  const animals = ['Panda', 'Odder', 'Ræv', 'Koala', 'Delfin', 'Ugle', 'Pingvin', 'Gepard'];
  function randomName() {
    const values = crypto.getRandomValues(new Uint32Array(2));
    name.value = `${adjectives[values[0] % adjectives.length]} ${animals[values[1] % animals.length]}`;
  }
  randomName();
  content.querySelector('#random-name').addEventListener('click', randomName);
  codeInput.value = code;
  let busy = false;
  let requestId;
  content.querySelectorAll('[name="visibility"]').forEach((input) => input.addEventListener('change', () => { requestId = undefined; }));
  async function act(kind, room) {
    if (busy) return;
    const displayName = name.value.trim();
    if (!displayName) { status.textContent = 'Skriv dit navn først.'; name.focus(); return; }
    const invite = normalizeCode(codeInput.value);
    if (kind === 'code' && !/^[0-9A-F]{12}$/.test(invite)) { status.textContent = 'Indtast de 12 tegn fra invitationskoden.'; codeInput.focus(); return; }
    busy = true;
    create.disabled = true;
    status.textContent = kind === 'create' ? 'Opretter party …' : 'Deltager i party …';
    try {
      await partySession({ create: true });
      let id;
      if (kind === 'create') {
        requestId ??= crypto.randomUUID();
        id = await partyRpc('create_geography_party', { p_room_id: requestId, p_display_name: displayName, p_public: content.querySelector('[name="visibility"]:checked').value === 'public' });
      } else if (kind === 'code') {
        id = await partyRpc('join_party', { p_category: category.id, p_invite_code: invite, p_display_name: displayName });
      } else {
        id = await partyRpc('join_open_geography_party', { p_room_id: room, p_display_name: displayName });
      }
      location.assign(`${category.path}?rum=${id}`);
    } catch (error) {
      status.textContent = partyError(error);
      busy = false;
      create.disabled = false;
      loadOpen();
    }
  }
  create.addEventListener('click', () => act('create'));
  join.addEventListener('submit', (event) => { event.preventDefault(); act('code'); });
  async function loadOpen() {
    if (!supabase) { listStatus.textContent = setupMessage; return; }
    try {
      await partySession({ create: true });
      const rooms = await partyRpc('list_open_geography_parties', {});
      list.replaceChildren(...rooms.map((room) => {
        const item = document.createElement('li');
        const host = document.createElement('span');
        host.textContent = `${room.host_name}s party`;
        const button = document.createElement('button');
        button.type = 'button'; button.className = 'button button-outline'; button.textContent = 'Deltag';
        button.addEventListener('click', () => act('open', room.room_id));
        item.append(host, button); return item;
      }));
      listStatus.textContent = rooms.length ? '' : 'Der er ingen åbne partier lige nu.';
    } catch (error) { listStatus.textContent = partyError(error); }
  }
  loadOpen();
  const interval = window.setInterval(() => { if (!document.hidden) loadOpen(); }, 5000);
  window.addEventListener('pagehide', () => clearInterval(interval), { once: true });
  window.addEventListener('online', loadOpen);
}

async function startSolo(event) {
  event.preventDefault();
  if (!supabase) {
    content.querySelector('#solo-start-status').textContent = setupMessage;
    return;
  }
  const form = event.currentTarget;
  if (form.dataset.pending) return;
  const formats = [...form.querySelectorAll('input[name="format"]:checked')].map((input) => input.value);
  if (!formats.length) {
    content.querySelector('#solo-start-status').textContent = 'Vælg mindst én spørgsmålstype.';
    return;
  }
  form.dataset.pending = 'true';
  form.querySelector('button').disabled = true;
  try {
    await partySession({ create: true });
    const id = await partyRpc('start_solo_geography_selected', { p_room_id: crypto.randomUUID(), p_formats: formats });
    location.assign(`${category.path}?solo=${id}`);
  } catch (error) {
    content.querySelector('#solo-start-status').textContent = partyError(error);
    delete form.dataset.pending;
    form.querySelector('button').disabled = false;
  }
}

async function showSolo() {
  content.innerHTML = `<div class="room-header"><h1>Spil selv</h1><a class="button button-outline" href="${category.path}">Stop spil</a></div><div id="solo-game"></div><p id="solo-error" role="status"></p>`;
  try {
    if (!supabase) throw new Error('solo_config');
    const session = await partySession();
    const room = session && await readParty(soloId, category.id);
    if (!room || room.host_id !== session.user.id) throw new Error('party_room_unavailable');
    const { mountGeographyGame } = await import('./games/geography-game.js');
    const game = mountGeographyGame({ slot: content.querySelector('#solo-game'), roomId: soloId,
      playerId: session.user.id, hostId: room.host_id, solo: true,
      onAvailable() {}, onPlaying() {}, onLobby() {} });
    game.setPlayerCount(1);
    game.refresh();
    const poll = () => { if (!document.hidden) game.refresh(); };
    const interval = window.setInterval(poll, 3000);
    window.addEventListener('pagehide', () => clearInterval(interval), { once: true });
    document.addEventListener('visibilitychange', poll);
    window.addEventListener('online', poll);
  } catch (error) {
    content.querySelector('#solo-error').textContent = error.message === 'solo_config' ? setupMessage : partyError(error);
  }
}
