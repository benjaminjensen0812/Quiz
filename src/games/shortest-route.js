import { partyError, partyRpc } from '../supabase.js';
import './rare-answer.css';
import answerNames from '../data/answer-names.json';

const colors = ['#7cbbe4', '#ef917b'];

export const routeRound = {
  title: 'Korteste rute',
  mount: mountRoute,
  prompt: (state) => `${state.steps[0].name} → ${state.destination_name}`,
  showPlayer(details, player, guessing, state) {
    const status = document.createElement('span');
    status.className = 'globe-player-status';
    status.textContent = `${guessing && state.turn_player === player.id ? 'Har turen · ' : ''}${player.errors} fejl`;
    details.append(status);
  },
  penalty: (player) => `${player.name} fik tre fejl og mistede ét liv.`,
};

function mountRoute(slot, { roomId, playerId, refresh, gameHeader, solo }) {
  slot.innerHTML = `
    <div class="rare-layout">
      <div class="globe-stage rare-globe-stage"><div class="globe-surface" tabindex="0" role="region" aria-label="Interaktiv globus"></div><p class="globe-loading" role="status">Indlæser globussen …</p></div>
      <div class="card rare-panel"><div class="rare-heading"></div>
        <p>Forbind landene via landegrænser.</p>
        <p class="route-turn" role="status"></p>
        <form class="rare-form"><label for="route-answer">Næste land</label><div class="rare-input-row"><input id="route-answer" maxlength="64" autocomplete="off" list="route-suggestions" required><datalist id="route-suggestions"></datalist><button class="button button-primary">Indsend</button></div><p class="route-feedback" role="status"></p></form>
        <h3>Ruten</h3><ol class="route-list"></ol><p class="route-result"></p>
      </div>
    </div>`;
  slot.querySelector('.rare-heading').append(gameHeader);
  const surface = slot.querySelector('.globe-surface');
  const loading = slot.querySelector('.globe-loading');
  const turn = slot.querySelector('.route-turn');
  const form = slot.querySelector('form');
  const input = slot.querySelector('input');
  slot.querySelector('#route-suggestions').replaceChildren(...answerNames.countries.map((name) => {
    const option = document.createElement('option');
    option.value = name;
    return option;
  }));
  const button = form.querySelector('button');
  const feedback = slot.querySelector('.route-feedback');
  const list = slot.querySelector('.route-list');
  const result = slot.querySelector('.route-result');
  let state, map, loadingMap, focusedRound, pending = false;

  function draw() {
    if (!map || !state) return;
    const steps = state.steps.map((step) => ({ ...step, color: colors[Math.max(0, state.players.findIndex((player) => player.id === step.player_id)) % colors.length] }));
    map.showRoute(steps, { code: state.destination });
    if (focusedRound !== state.round) {
      map.focusRoute(steps[0], { lat: state.destination_lat, lng: state.destination_lng });
      focusedRound = state.round;
    }
  }
  function tick() {
    const available = state?.phase === 'guessing' && state.turn_player === playerId && !pending;
    input.readOnly = !available;
    button.disabled = !available || !input.value.trim();
  }
  input.addEventListener('input', tick);
  form.addEventListener('submit', async (event) => {
    event.preventDefault();
    if (button.disabled) return;
    pending = true; tick(); feedback.textContent = '';
    try {
      const response = await partyRpc('submit_route_country', { p_room_id: roomId, p_round: state.round, p_answer: input.value.trim() });
      feedback.textContent = response.valid ? '' : solo ? 'Vælg et nyt land, der deler grænse med det seneste land.' : 'Landet kan ikke bruges på en korteste rute. Prøv igen.';
      if (response.valid) input.value = '';
      await refresh();
    } catch (error) { feedback.textContent = partyError(error); }
    finally { pending = false; tick(); }
  });
  return {
    render(next, { changed, changedRound }) {
      const entering = !state;
      state = next;
      if (entering && map) map.setVisible(true);
      if (!map && !loadingMap) {
        loadingMap = import('./globe-map.js').then(async (module) => {
          const countries = await module.loadCountries();
          map = module.createGlobeMap(surface, countries, () => {});
          loading.hidden = true;
          if (state) draw(); else map.setVisible(false);
        }).catch(() => { loading.textContent = 'Globussen kunne ikke indlæses.'; }).finally(() => { loadingMap = undefined; });
      }
      if (changedRound) { input.value = ''; feedback.textContent = ''; }
      if (!changed && !entering) return;
      const active = next.players.find((player) => player.id === next.turn_player);
      turn.textContent = next.phase === 'guessing' ? (next.turn_player === playerId ? 'Det er din tur.' : `Det er ${active?.name ?? 'modstanderens'} tur.`) : '';
      form.hidden = next.phase !== 'guessing';
      list.replaceChildren(...next.steps.map((step) => {
        const item = document.createElement('li');
        const playerIndex = next.players.findIndex((player) => player.id === step.player_id);
        item.textContent = step.player_name ? `${step.name} · ${step.player_name}` : `${step.name} · Start`;
        if (playerIndex >= 0) item.style.borderLeft = `4px solid ${colors[playerIndex % colors.length]}`;
        return item;
      }));
      result.textContent = next.phase === 'guessing' ? '' : `Mellemstop: ${Math.max(0, next.steps.length - 1 - (next.steps.at(-1)?.code === next.destination ? 1 : 0))}. Kortest muligt: ${next.optimal_length}. En korteste rute: ${next.optimal.join(' → ')}.`;
      draw(); tick();
    },
    tick,
    hide() { state = undefined; map?.setVisible(false); },
  };
}
