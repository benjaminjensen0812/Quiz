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
  showPlayer(details, player, guessing) {
    const status = document.createElement('span');
    status.className = 'globe-player-status';
    if (guessing) {
      status.textContent = player.locked ? 'Svar låst' : player.has_guess ? 'Pin placeret' : 'Mangler pin';
    } else {
      status.textContent = player.distance_m == null ? 'Ingen pin' : `${distanceFormat.format(player.distance_m / 1000)} km`;
    }
    details.append(status);
  },
  penalty: (player) => `${player.name} mistede ét liv${player.has_guess ? ' ved at gætte længst væk' : ' uden en pin'}.`,
};

function mountGlobeRound(slot, { roomId, playerId, canAnswer, viewer, refresh }) {
  slot.innerHTML = `
    <div class="globe-view">
      <div class="globe-stage">
        <div class="globe-surface" tabindex="0" role="region" aria-label="Interaktiv globus" aria-describedby="globe-controls"></div>
        <p class="globe-loading" role="status">Indlæser globussen …</p>
      </div>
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

  function showPins(reveal) {
    if (!map || !state) return;
    const pins = state.players.flatMap((player, index) => {
      const guess = (player.id === playerId ? optimisticGuess?.point : null) ?? player.guess;
      return guess ? [{ ...guess, number: index + 1 }] : [];
    });
    map.show({ pins, reference: state.reference, countryCode: state.country.code, reveal });
  }

  async function mountMap() {
    try {
      const { module, countries } = await loadMap();
      if (!state) return;
      map = module.createGlobeMap(surface, countries, placePin);
      loading.hidden = true;
      showPins(Boolean(state.reference));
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
      controlHint.textContent = canPlace
        ? 'Træk eller brug piletasterne for at dreje globussen. Tryk på den for at placere eller flytte din pin.'
        : 'Træk eller brug piletasterne for at dreje globussen.';
    }
    if (changed || savedPin || entering) showPins(changedPhase || entering);
  }

  function tick() {
    const player = viewer();
    const canPlace = canGuess();
    centerButton.disabled = !map || !canPlace;
    lockButton.disabled = !canPlace || sending || typeof player?.locked !== 'boolean'
      || !(optimisticGuess?.point ?? player.guess);
    const label = player?.locked ? 'Svar låst' : lockRequest ? 'Låser svar …' : 'Lås svar';
    if (lockButton.textContent !== label) lockButton.textContent = label;
  }

  async function saveGuesses() {
    sending = true;
    while (queuedGuess) {
      const pending = queuedGuess;
      queuedGuess = undefined;
      try {
        pending.revision = await partyRpc('submit_globe_guess', {
          p_room_id: roomId, p_round: pending.round, p_lat: pending.point.lat, p_lng: pending.point.lng,
        });
        if (optimisticGuess === pending) pinStatus.textContent = 'Din pin er gemt.';
      } catch (error) {
        if (optimisticGuess === pending) {
          optimisticGuess = undefined;
          pinStatus.textContent = partyError(error);
          showPins(false);
        }
      }
    }
    sending = false;
    if (state) tick();
    refresh();
  }

  function placePin(point) {
    if (!canGuess()) return;
    queuedGuess = { round: state.round, point };
    optimisticGuess = queuedGuess;
    showPins(false);
    pinStatus.textContent = 'Gemmer din pin …';
    if (!sending) saveGuesses();
    tick();
  }

  lockButton.addEventListener('click', async () => {
    if (lockButton.disabled || !canGuess()) return;
    const point = optimisticGuess?.point ?? viewer().guess;
    const request = { round: state.round };
    lockRequest = request;
    pinStatus.textContent = '';
    tick();

    try {
      await partyRpc('lock_globe_guess', {
        p_room_id: roomId, p_round: request.round, p_lat: point.lat, p_lng: point.lng,
      });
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
