import { showCountryFact } from './country-fact.js';
import { partyError, partyRpc } from '../supabase.js';

const distanceFormat = new Intl.NumberFormat('da-DK', { maximumFractionDigits: 3 });
let mapAssets;

function loadMap() {
  mapAssets ??= import('./globe-map.js')
    .then(async (module) => ({ module, countries: await module.loadCountries() }))
    .catch((error) => {
      mapAssets = undefined;
      throw error;
    });
  return mapAssets;
}

export const globeRound = {
  title: 'Find landet',
  preload: loadMap,
  mount: mountGlobeRound,
  prompt: (state, guessing) => guessing ? `Find ${state.country.name}` : `Facit: ${state.country.name}`,
  showPlayer(details, player, guessing, state) {
    const status = document.createElement('span');
    status.className = 'globe-player-status';
    if (guessing) {
      const saved = state.country_selection ? 'Land markeret' : 'Pin placeret';
      status.textContent = player.locked ? 'Svar låst' : player.has_guess ? saved : 'Mangler gæt';
    } else if (player.selection) {
      status.textContent = player.selection.correct
        ? `${player.selection.name} · Rigtigt`
        : `${player.selection.name} · ${distanceFormat.format(player.distance_m / 1000)} km`;
    } else {
      status.textContent = player.distance_m == null ? 'Intet gæt' : `${distanceFormat.format(player.distance_m / 1000)} km`;
    }
    details.append(status);
  },
  penalty: (player) => `${player.name} mistede ét liv${player.has_guess ? ' ved at gætte længst væk' : ' uden et gæt'}.`,
};

function mountGlobeRound(slot, { roomId, playerId, canAnswer, viewer, refresh }) {
  slot.innerHTML = `
    <div class="globe-view">
      <div class="globe-stage">
        <div class="globe-surface" tabindex="0" role="region" aria-label="Interaktiv globus" aria-describedby="globe-controls"></div>
        <p class="globe-loading" role="status">Indlæser globussen …</p>
      </div>
      <div class="country-fact" hidden></div>
      <div class="globe-tools">
        <p id="globe-controls"></p>
        <div class="globe-actions">
          <button type="button" class="button button-outline" id="globe-center" disabled>Placér pin i midten</button>
          <button type="button" class="button button-primary" id="globe-lock" disabled>Lås svar</button>
        </div>
      </div>
      <p class="globe-lock-setup" hidden>Kør migrationen til låste svar for at kunne låse din pin.</p>
      <p class="globe-pin-status" role="status"></p>
    </div>
  `;

  const surface = slot.querySelector('.globe-surface');
  const loading = slot.querySelector('.globe-loading');
  const controls = slot.querySelector('.globe-tools');
  const controlHint = slot.querySelector('#globe-controls');
  const centerButton = slot.querySelector('#globe-center');
  const lockButton = slot.querySelector('#globe-lock');
  const lockSetup = slot.querySelector('.globe-lock-setup');
  const pinStatus = slot.querySelector('.globe-pin-status');

  let state;
  let map;
  let mounting;
  let sending = false;
  let queuedGuess;
  let optimisticGuess;
  let lockRequest;

  function canGuess() {
    return state && canAnswer() && !viewer()?.locked && !lockRequest;
  }

  function ownGuess() {
    return optimisticGuess?.value ?? (state?.country_selection ? viewer()?.selection : viewer()?.guess);
  }

  function showGuesses(reveal) {
    if (!map || !state) return;
    const pins = state.players.flatMap((player, index) => {
      const guess = player.id === playerId && !state.country_selection ? ownGuess() : player.guess;
      return guess ? [{ ...guess, number: index + 1 }] : [];
    });
    const selected = state.country_selection ? ownGuess() : null;
    const incorrect = state.phase === 'guessing' ? [] : state.players
      .filter((player) => player.selection && !player.selection.correct).map((player) => player.selection.code);
    map.show({
      pins, reference: state.reference, countryCode: state.country.code, reveal,
      countrySelection: state.country_selection, selected: selected?.code, incorrect,
    });
  }

  async function mountMap() {
    try {
      const { module, countries } = await loadMap();
      if (!state) return;
      map = module.createGlobeMap(surface, countries, placeGuess);
      loading.hidden = true;
      showGuesses(Boolean(state.reference));
    } catch {
      loading.textContent = 'Globussen kunne ikke vises. Genindlæs siden, eller prøv en browser med WebGL.';
      controls.hidden = true;
    }
  }

  function render(next, { changed, changedRound, changedPhase }) {
    const entering = !state;
    const savedPin = optimisticGuess?.revision != null && next.revision >= optimisticGuess.revision;
    if (changedRound || changedPhase || entering) {
      optimisticGuess = undefined;
      queuedGuess = undefined;
      lockRequest = undefined;
      pinStatus.textContent = '';
      showCountryFact(slot.querySelector('.country-fact'), next.phase === 'guessing' ? null : next.country.name, next.country.code);
    } else if (savedPin) {
      optimisticGuess = undefined;
    }

    state = next;
    const player = viewer();
    if (player?.locked && lockRequest) {
      lockRequest = undefined;
      pinStatus.textContent = '';
    }

    if (entering) {
      if (map) {
        map.setVisible(true);
      } else {
        mounting ??= mountMap().finally(() => { mounting = undefined; });
      }
    }

    if (changed || entering) {
      const playing = next.phase === 'guessing' && player?.lives > 0;
      const canPlace = playing && !player.locked;
      centerButton.hidden = !canPlace;
      lockButton.hidden = !playing;
      lockSetup.hidden = !playing || typeof player.locked === 'boolean';
      centerButton.textContent = next.country_selection ? 'Markér landet i midten' : 'Placér pin i midten';
      surface.classList.toggle('is-country-selection', Boolean(next.country_selection));
      const instruction = next.country_selection
        ? 'Tryk på et land for at markere det.'
        : 'Tryk på globussen for at placere eller flytte din pin.';
      controlHint.textContent = canPlace
        ? `Træk eller brug piletasterne for at dreje globussen. ${instruction}`
        : 'Træk eller brug piletasterne for at dreje globussen.';
    }
    if (changed || savedPin || entering) showGuesses(changedPhase || entering);
  }

  function tick() {
    const player = viewer();
    const canPlace = canGuess();
    centerButton.disabled = !map || !canPlace;
    lockButton.disabled = !canPlace || sending || typeof player?.locked !== 'boolean' || !ownGuess();
    const label = player?.locked ? 'Svar låst' : lockRequest ? 'Låser svar …' : 'Lås svar';
    if (lockButton.textContent !== label) lockButton.textContent = label;
  }

  async function saveGuesses() {
    sending = true;
    while (queuedGuess) {
      const pending = queuedGuess;
      queuedGuess = undefined;
      try {
        const args = guessArgs(pending);
        pending.revision = await partyRpc(pending.country ? 'submit_globe_country' : 'submit_globe_guess', args);
        if (optimisticGuess === pending) pinStatus.textContent = pending.country ? 'Din markering er gemt.' : 'Din pin er gemt.';
      } catch (error) {
        if (optimisticGuess === pending) {
          optimisticGuess = undefined;
          pinStatus.textContent = partyError(error);
          showGuesses(false);
        }
      }
    }
    sending = false;
    if (state) tick();
    refresh();
  }

  function guessArgs(request) {
    return {
      p_room_id: roomId,
      p_round: request.round,
      ...(request.country ? { p_country_code: request.value.code } : { p_lat: request.value.lat, p_lng: request.value.lng }),
    };
  }

  function placeGuess(value) {
    if (!canGuess()) return;
    queuedGuess = { round: state.round, value, country: state.country_selection };
    optimisticGuess = queuedGuess;
    showGuesses(false);
    pinStatus.textContent = state.country_selection ? 'Gemmer din markering …' : 'Gemmer din pin …';
    if (!sending) saveGuesses();
    tick();
  }

  lockButton.addEventListener('click', async () => {
    if (lockButton.disabled || !canGuess()) return;
    const request = { round: state.round, value: ownGuess(), country: state.country_selection };
    lockRequest = request;
    pinStatus.textContent = '';
    tick();

    try {
      await partyRpc(request.country ? 'lock_globe_country' : 'lock_globe_guess', guessArgs(request));
    } catch (error) {
      if (lockRequest === request) {
        lockRequest = undefined;
        pinStatus.textContent = error?.message === 'globe_round_closed'
          ? 'Runden er slut. Dit gemte gæt tæller med.'
          : partyError(error);
      }
    } finally {
      refresh();
      if (state) tick();
    }
  });

  centerButton.addEventListener('click', () => map?.placeAtCenter());

  return {
    render, tick,
    hide() {
      state = undefined;
      queuedGuess = undefined;
      optimisticGuess = undefined;
      lockRequest = undefined;
      map?.setVisible(false);
    },
  };
}
