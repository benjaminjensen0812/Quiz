import { partyError, partyRpc } from '../supabase.js';
import './globe-game.css';

const distanceFormat = new Intl.NumberFormat('da-DK', { maximumFractionDigits: 3 });

export function mountGlobeGame({ slot, roomId, playerId, hostId, onAvailable, onPlaying }) {
  const isHost = playerId === hostId;
  slot.innerHTML = `
    <section class="card globe-lobby" aria-labelledby="globe-lobby-title">
      <div>
        <h2 id="globe-lobby-title">Find landet</h2>
        <p>Placér en pin på globussen. Alle gætter samtidig og starter med fem liv.</p>
        <p id="globe-lobby-status" role="status">Indlæser spillet …</p>
      </div>
      <button class="button button-primary" type="button" id="globe-start" disabled ${isHost ? '' : 'hidden'}>Start globusquiz</button>
    </section>
    <section class="globe-game" aria-labelledby="globe-question" hidden>
      <div class="globe-game-header">
        <div>
          <p class="globe-round"></p>
          <h2 id="globe-question"></h2>
        </div>
        <div class="globe-clock">
          <span class="globe-clock-label">Tid tilbage</span>
          <span class="globe-clock-value"></span>
          <progress aria-label="Rundens nedtælling" max="30" value="30"></progress>
          <span class="globe-next-round" hidden></span>
        </div>
      </div>
      <div class="globe-game-grid">
        <div class="globe-view">
          <div class="globe-stage">
            <div class="globe-surface" tabindex="0" role="region" aria-label="Interaktiv globus" aria-describedby="globe-controls"></div>
            <p class="globe-loading" role="status">Indlæser globussen …</p>
          </div>
          <div class="globe-tools">
            <p id="globe-controls">Træk eller brug piletasterne for at dreje globussen. Tryk på den for at placere eller flytte din pin.</p>
            <div class="globe-actions">
              <button type="button" class="button button-outline" id="globe-center" disabled>Placér pin i midten</button>
              <button type="button" class="button button-primary" id="globe-lock" disabled>Lås svar</button>
            </div>
          </div>
          <p class="globe-lock-setup" hidden>Kør den nye Supabase-migration for at kunne låse svar.</p>
          <p class="globe-pin-status" role="status"></p>
        </div>
        <section class="card globe-scoreboard" aria-labelledby="globe-players-title">
          <h3 id="globe-players-title">Spillere</h3>
          <ol class="globe-players"></ol>
          <p class="globe-result" role="status"></p>
        </section>
      </div>
      <p class="globe-connection" role="status"></p>
    </section>
  `;

  const lobby = slot.querySelector('.globe-lobby');
  const board = slot.querySelector('.globe-game');
  const startButton = slot.querySelector('#globe-start');
  const lobbyStatus = slot.querySelector('#globe-lobby-status');
  const question = slot.querySelector('#globe-question');
  const roundText = slot.querySelector('.globe-round');
  const clock = slot.querySelector('.globe-clock');
  const clockValue = slot.querySelector('.globe-clock-value');
  const nextRound = slot.querySelector('.globe-next-round');
  const clockProgress = slot.querySelector('progress');
  const playerList = slot.querySelector('.globe-players');
  const result = slot.querySelector('.globe-result');
  const connection = slot.querySelector('.globe-connection');
  const surface = slot.querySelector('.globe-surface');
  const loading = slot.querySelector('.globe-loading');
  const controls = slot.querySelector('.globe-tools');
  const controlHint = slot.querySelector('#globe-controls');
  const centerButton = slot.querySelector('#globe-center');
  const lockButton = slot.querySelector('#globe-lock');
  const lockSetup = slot.querySelector('.globe-lock-setup');
  const pinStatus = slot.querySelector('.globe-pin-status');

  let playerCount = 0;
  let ready = false;
  let starting = false;
  let state;
  let clockOffset = 0;
  let nextAdvanceAttempt = 0;
  let mapAssets;
  let map;
  let reading;
  let readAgain = false;
  let advancing = false;
  let sending = false;
  let queuedGuess;
  let optimisticGuess;
  let lockRequest;

  function setText(element, message) {
    if (element.textContent !== message) element.textContent = message;
  }

  function loadMap() {
    mapAssets ??= import('./globe-map.js')
      .then(async (module) => ({ module, countries: await module.loadCountries() }))
      .catch((error) => {
        mapAssets = undefined;
        throw error;
      });
    return mapAssets;
  }

  function updateLobby() {
    startButton.disabled = !ready || starting || playerCount < 2;
    if (!ready || starting) return;

    const message = playerCount < 2
      ? 'Venter på mindst to spillere.'
      : isHost ? 'Klar til at starte.' : 'Værten starter spillet.';
    setText(lobbyStatus, message);
  }

  function remainingSeconds() {
    if (!state?.deadline) return 0;
    return Math.max(0, Math.ceil((Date.parse(state.deadline) - performance.now() - clockOffset) / 1000));
  }

  function myPlayer() {
    return state?.players.find((player) => player.id === playerId);
  }

  function canGuess(player = myPlayer()) {
    return state?.phase === 'guessing' && remainingSeconds() > 0
      && player?.lives > 0 && !player.locked && !lockRequest;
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
      map = module.createGlobeMap(surface, countries, placePin);
      loading.hidden = true;
      showPins(Boolean(state.reference));
    } catch {
      setText(loading, 'Globussen kunne ikke vises. Genindlæs siden, eller prøv en browser med WebGL.');
      controls.hidden = true;
    }
  }

  function render(next) {
    const changedRound = state?.round !== next.round;
    const changedPhase = state?.phase !== next.phase;
    const changed = state?.revision !== next.revision;
    const savedPin = optimisticGuess?.revision != null && next.revision >= optimisticGuess.revision;

    if (changedRound || changedPhase) {
      optimisticGuess = undefined;
      queuedGuess = undefined;
      lockRequest = undefined;
      setText(pinStatus, '');
      nextAdvanceAttempt = 0;
    } else if (savedPin) {
      optimisticGuess = undefined;
    }

    state = next;
    const viewer = myPlayer();
    if (viewer?.locked && lockRequest) {
      lockRequest = undefined;
      setText(pinStatus, '');
    }

    if (board.hidden) {
      lobby.hidden = true;
      board.hidden = false;
      onPlaying();
      mountMap();
    }

    if (changed) {
      const guessing = next.phase === 'guessing';
      setText(roundText, `Runde ${next.round}`);
      setText(question, guessing ? `Find ${next.country.name}` : `Facit: ${next.country.name}`);
      nextRound.hidden = next.phase !== 'results';
      const playing = guessing && viewer?.lives > 0;
      const canPlace = playing && !viewer.locked;
      centerButton.hidden = !canPlace;
      lockButton.hidden = !playing;
      lockSetup.hidden = !playing || typeof viewer.locked === 'boolean';
      setText(controlHint, canPlace
        ? 'Træk eller brug piletasterne for at dreje globussen. Tryk på den for at placere eller flytte din pin.'
        : 'Træk eller brug piletasterne for at dreje globussen.');
      playerList.replaceChildren(...next.players.map((player, index) => playerRow(player, index, guessing, playerId)));
      setText(result, guessing ? '' : resultText(next));
    }

    if (changed || savedPin) showPins(changedPhase);
    tick();
  }

  async function read() {
    try {
      const began = performance.now();
      const next = await partyRpc('get_globe_game', { p_room_id: roomId });
      const now = performance.now();
      const wasReady = ready;
      ready = true;
      setText(connection, '');
      if (!wasReady && !state) onAvailable();
      if (next) {
        clockOffset = Date.parse(next.server_now) + Math.min((now - began) / 2, 1000) - now;
        render(next);
      } else {
        updateLobby();
        if (!wasReady) loadMap().catch(() => {});
      }
    } catch (error) {
      ready = false;
      const message = error?.code === 'PGRST202'
        ? 'Globusquiz kræver den nye Supabase-migration.'
        : partyError(error);
      if (state) {
        setText(connection, message);
      } else {
        startButton.disabled = true;
        setText(lobbyStatus, message);
      }
    }
  }

  function refresh() {
    if (reading) {
      readAgain = true;
      return reading;
    }

    reading = read().finally(() => {
      reading = undefined;
      if (readAgain) {
        readAgain = false;
        refresh();
      }
    });
    return reading;
  }

  async function advance() {
    const { round, phase } = state;
    advancing = true;
    nextAdvanceAttempt = performance.now() + 1200;
    try {
      await partyRpc('advance_globe_game', { p_room_id: roomId, p_round: round, p_phase: phase });
      refresh();
    } catch (error) {
      setText(connection, partyError(error));
    } finally {
      advancing = false;
    }
  }

  function tick() {
    if (!state || document.hidden) return;
    const seconds = remainingSeconds();
    const player = myPlayer();
    const canPlace = canGuess(player);
    centerButton.disabled = !map || !canPlace;
    lockButton.disabled = !canPlace || sending || typeof player?.locked !== 'boolean'
      || !(optimisticGuess?.point ?? player.guess);
    setText(lockButton, player?.locked ? 'Svar låst' : lockRequest ? 'Låser svar …' : 'Lås svar');
    const guessing = state.phase === 'guessing';
    const guessSeconds = guessing ? seconds : 0;
    setText(clockValue, String(guessSeconds));
    clockProgress.value = guessSeconds;
    clock.classList.toggle('is-urgent', guessing && seconds <= 5);
    if (state.phase === 'results') setText(nextRound, `Næste runde om ${seconds} sek.`);

    if (state.phase !== 'finished' && seconds === 0 && !advancing && performance.now() >= nextAdvanceAttempt) advance();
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
        if (optimisticGuess === pending) setText(pinStatus, 'Din pin er gemt.');
      } catch (error) {
        if (optimisticGuess === pending) {
          optimisticGuess = undefined;
          setText(pinStatus, partyError(error));
          showPins(false);
        }
      }
    }
    sending = false;
    tick();
    refresh();
  }

  function placePin(point) {
    if (!canGuess()) return;
    queuedGuess = { round: state.round, point };
    optimisticGuess = queuedGuess;
    showPins(false);
    setText(pinStatus, 'Gemmer din pin …');
    if (!sending) saveGuesses();
    tick();
  }

  lockButton.addEventListener('click', async () => {
    const player = myPlayer();
    if (lockButton.disabled || !canGuess(player)) return;
    const point = optimisticGuess?.point ?? player.guess;
    const request = { round: state.round };
    lockRequest = request;
    setText(pinStatus, '');
    tick();

    try {
      await partyRpc('lock_globe_guess', {
        p_room_id: roomId, p_round: request.round, p_lat: point.lat, p_lng: point.lng,
      });
    } catch (error) {
      if (lockRequest === request) {
        lockRequest = undefined;
        setText(pinStatus, error?.message === 'globe_round_closed'
          ? 'Runden er slut. Dit gemte gæt tæller med.'
          : partyError(error));
      }
    } finally {
      refresh();
      tick();
    }
  });

  startButton.addEventListener('click', async () => {
    if (startButton.disabled) return;
    starting = true;
    updateLobby();
    setText(lobbyStatus, 'Starter globusquizzen …');

    try {
      await loadMap();
      await partyRpc('start_globe_game', { p_room_id: roomId });
      await refresh();
    } catch (error) {
      setText(lobbyStatus, partyError(error));
    } finally {
      starting = false;
      startButton.disabled = !ready || playerCount < 2;
    }
  });

  centerButton.addEventListener('click', () => map?.placeAtCenter());
  const clockInterval = window.setInterval(tick, 200);
  window.addEventListener('pagehide', (event) => {
    if (!event.persisted) window.clearInterval(clockInterval);
  });

  return {
    refresh,
    get started() { return Boolean(state); },
    setPlayerCount(count) {
      playerCount = count;
      updateLobby();
    },
  };
}

function playerRow(player, index, guessing, viewerId) {
  const row = document.createElement('li');
  row.className = 'globe-player';
  const number = document.createElement('span');
  number.className = 'globe-player-number';
  number.textContent = index + 1;

  const details = document.createElement('div');
  details.className = 'globe-player-details';
  const name = document.createElement('span');
  name.className = 'globe-player-name';
  name.textContent = player.id === viewerId ? `${player.name} (dig)` : player.name;
  const status = document.createElement('span');
  status.className = 'globe-player-status';
  if (!player.lives && !player.lost_life) {
    status.textContent = 'Ude af spillet';
  } else if (guessing) {
    status.textContent = player.locked ? 'Svar låst' : player.has_guess ? 'Pin placeret' : 'Mangler pin';
  } else {
    status.textContent = player.distance_m == null ? 'Ingen pin' : `${distanceFormat.format(player.distance_m / 1000)} km`;
  }
  details.append(name, status);

  const lives = document.createElement('span');
  lives.className = 'globe-player-lives';
  lives.textContent = player.lost_life ? `${player.lives} liv (−1)` : `${player.lives} liv`;
  lives.classList.toggle('lost-life', player.lost_life);

  row.append(number, details, lives);
  return row;
}

function resultText(state) {
  const loser = state.players.find((player) => player.lost_life);
  const win = state.players.find((player) => player.id === state.winner_id);
  const penalty = loser
    ? `${loser.name} mistede ét liv${loser.has_guess ? ' ved at gætte længst væk' : ' uden en pin'}.`
    : 'Delt sidsteplads. Ingen mistede et liv.';

  return win ? `${win.name} vinder! ${penalty}` : penalty;
}
