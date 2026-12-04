import './styles.css';
import { categories } from './categories.js';
import { partyError, partyRpc, partySession, readParty, supabase } from './supabase.js';
import { showRoom } from './room.js';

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
          <h3>Spil selv</h3>
          <p>Spil Find landet og Rare Answer i dit eget tempo.</p>
          <span class="card-action">Start spil <span aria-hidden="true">→</span></span>
        </a>
        <a class="card card-active mode-card" href="#opret">
          <h3>Opret party</h3>
          <p>Invitér venner til Find landet og Rare Answer.</p>
          <span class="card-action">Opret et rum <span aria-hidden="true">→</span></span>
        </a>
      </div>
      <p id="solo-start-status" role="status"></p>
    </section>
    <section class="card party-section" id="opret" aria-labelledby="create-title" hidden>
      <h2 id="create-title">Opret et party</h2>
      <form class="party-form" id="create-form">
        <label>Dit navn<input name="display-name" required maxlength="32" autocomplete="nickname" placeholder="Fx Emma"></label>
        <button class="button button-primary" type="submit">Opret rum</button>
      </form>
      <p class="form-status" role="status"></p>
    </section>
    <section class="card party-section" id="deltag" aria-labelledby="join-title">
      <h2 id="join-title">Deltag i et party</h2>
      <form class="party-form" id="join-form">
        <label>Invitationskode<input name="invite-code" required maxlength="24" autocomplete="off" autocapitalize="characters" spellcheck="false" placeholder="AB12-CD34-EF56"></label>
        <label>Dit navn<input name="display-name" required maxlength="32" autocomplete="nickname" placeholder="Fx Emma"></label>
        <button class="button button-primary" type="submit">Deltag</button>
      </form>
      <p class="form-status" role="status"></p>
    </section>
  `;

  const soloLink = document.querySelector('#start-solo');
  const createPanel = document.querySelector('#opret');
  const createLink = document.querySelector('a[href="#opret"]');
  const createForm = document.querySelector('#create-form');
  const joinForm = document.querySelector('#join-form');
  const codeInput = joinForm.elements['invite-code'];
  const hasInvite = params.has('kode');
  let pending = false;
  let createRequestId;

  function openCreatePanel() {
    createPanel.hidden = false;
    createForm.querySelector('input:not(:disabled)')?.focus({ preventScroll: true });
    createPanel.scrollIntoView();
  }

  createLink.addEventListener('click', () => { createPanel.hidden = false; });
  window.addEventListener('hashchange', () => {
    if (location.hash === '#opret') openCreatePanel();
  });

  if (code) codeInput.value = code;
  if (!supabase) {
    content.querySelectorAll('.form-status').forEach((status) => {
      status.textContent = setupMessage;
    });
    content.querySelectorAll('input, button').forEach((control) => {
      control.disabled = true;
    });
  }

  if (hasInvite && location.hash !== '#opret') {
    requestAnimationFrame(() => {
      joinForm.closest('section').scrollIntoView();
      if (supabase) {
        const target = /^[0-9A-F]{12}$/.test(code) ? joinForm.elements['display-name'] : codeInput;
        target.focus({ preventScroll: true });
      }
    });
  }
  if (location.hash === '#opret') requestAnimationFrame(openCreatePanel);
  soloLink.addEventListener('click', startSolo);
  if (!supabase) return;

  const submitButtons = content.querySelectorAll('button[type="submit"]');
  createForm.addEventListener('submit', (event) => submit(event, createForm, false));
  joinForm.addEventListener('submit', (event) => submit(event, joinForm, true));

  async function submit(event, form, join) {
    event.preventDefault();
    if (pending) return;

    const name = form.elements['display-name'].value.trim();
    const invitation = normalizeCode(codeInput.value);
    const status = form.nextElementSibling;
    if (!name) {
      status.dataset.error = 'true';
      status.textContent = 'Indtast et navn på 1–32 tegn.';
      form.elements['display-name'].focus();
      return;
    }
    if (join && !/^[0-9A-F]{12}$/.test(invitation)) {
      status.dataset.error = 'true';
      status.textContent = 'Indtast de 12 tegn fra invitationskoden.';
      codeInput.focus();
      return;
    }

    pending = true;
    submitButtons.forEach((button) => { button.disabled = true; });
    status.dataset.error = 'false';
    status.textContent = join ? 'Deltager i rummet …' : 'Opretter rum …';

    try {
      await partySession({ create: true });
      const args = { p_category: category.id, p_display_name: name };
      if (join) {
        args.p_invite_code = invitation;
      } else {
        createRequestId ??= crypto.randomUUID();
        args.p_room_id = createRequestId;
      }

      const id = await partyRpc(join ? 'join_party' : 'create_party', args);
      if (!join) createRequestId = undefined;
      pending = false;
      status.textContent = '';
      submitButtons.forEach((button) => { button.disabled = false; });
      location.assign(`${category.path}?rum=${id}`);
    } catch (error) {
      status.dataset.error = 'true';
      status.textContent = partyError(error);
      pending = false;
      submitButtons.forEach((button) => { button.disabled = false; });
    }
  }
}

async function startSolo(event) {
  event.preventDefault();
  if (!supabase) {
    content.querySelector('#solo-start-status').textContent = setupMessage;
    return;
  }
  const link = event.currentTarget;
  if (link.dataset.pending) return;
  link.dataset.pending = 'true';
  try {
    await partySession({ create: true });
    const id = await partyRpc('start_solo_geography', { p_room_id: crypto.randomUUID() });
    location.assign(`${category.path}?solo=${id}`);
  } catch (error) {
    content.querySelector('#solo-start-status').textContent = partyError(error);
    delete link.dataset.pending;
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
