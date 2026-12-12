import { partyError, partyRpc } from '../supabase.js';
import { globeRound } from './globe-game.js';
import { rareRound } from './rare-answer.js';
import { routeRound } from './shortest-route.js';
import { top10Round } from './top10.js';
import { connectionsRound } from './geoconnections.js';
import { flagRevealRound } from './flag-reveal.js';
import { countryRevealRound } from './country-reveal.js';
import { geographyDartRound } from './geography-dart.js';
import { scrambledRound } from './scrambled.js';
import { countryContextRound } from './country-context.js';
import { geographyGridRound } from './geography-grid.js';
import { geographyBingoRound } from './geography-bingo.js';
import './globe-game.css';

const formats = { globe: globeRound, 'rare-answer': rareRound, 'shortest-route': routeRound, top10: top10Round, geoconnections: connectionsRound, 'flag-reveal': flagRevealRound, 'country-reveal': countryRevealRound, 'geography-dart': geographyDartRound, scrambled: scrambledRound, 'country-context': countryContextRound, 'geography-grid': geographyGridRound, 'geography-bingo': geographyBingoRound };

export function mountGeographyGame({ slot, roomId, playerId, hostId, onAvailable, onPlaying, onLobby, onReset = () => {}, solo = false }) {
  const isHost = playerId === hostId;
  slot.innerHTML = `
    <section class="card globe-lobby" aria-labelledby="geography-lobby-title">
      <div>
        <h2 id="geography-lobby-title">Geografiquiz</h2>
        <p>Geografispil · Værten vælger antal liv i lobbyen.</p>
        <p id="geography-lobby-status" role="status">Indlæser spillet …</p>
        <p id="geography-setup" role="status" hidden>Kør migrationen til Rare Answer for at spille med begge typer.</p>
      </div>
      <button class="button button-primary" type="button" id="geography-start" disabled ${isHost ? '' : 'hidden'}>Start geografiquiz</button>
    </section>
    <button class="button button-primary" type="button" id="geography-return-game" hidden>Tilbage til spillet</button>
    <section class="globe-game" aria-labelledby="geography-question" hidden>
      <div class="globe-game-header">
        <div>
          <p class="globe-round"></p>
          <h2 id="geography-question"></h2>
          <button class="button button-primary" type="button" id="geography-return-lobby" hidden>Tilbage til party</button>
          <button class="button button-primary" type="button" id="geography-return-all" hidden>Send alle tilbage til lobbyen</button>
        </div>
        <div class="globe-clock">
          <span class="globe-clock-label">Tid tilbage</span>
          <span class="globe-clock-value"></span>
          <progress aria-label="Rundens nedtælling" max="30" value="30"></progress>
          <button type="button" class="button button-outline" id="host-skip" hidden>Spring spørgsmål over</button>
          <button type="button" class="button button-outline" id="solo-skip" hidden>Spring spørgsmål over</button>
          <button type="button" class="button button-primary globe-next-round" hidden>Næste runde</button><span class="globe-wait-host" hidden>Venter på, at værten starter næste runde.</span>
        </div>
      </div>
      <section class="card globe-scoreboard" aria-labelledby="geography-players-title">
        <h3 id="geography-players-title">Spillere</h3>
        <ol class="globe-players"></ol>
        <p class="globe-result" role="status"></p>
      </section>
      <div class="globe-game-grid">
        <div id="geography-round-content"></div>
      </div>
      <p class="globe-connection" role="status"></p>
    </section>
  `;

  const lobby = slot.querySelector('.globe-lobby');
  const gameHeader = slot.querySelector('.globe-game-header');
  const scoreboard = slot.querySelector('.globe-scoreboard');
  if (solo) scoreboard.querySelector('h3').textContent = 'Dit svar';
  const returnLobby = slot.querySelector('#geography-return-lobby');
  const returnAll = slot.querySelector('#geography-return-all');
  const returnGame = slot.querySelector('#geography-return-game');
  let viewingLobby = false;
  const board = slot.querySelector('.globe-game');
  const startButton = slot.querySelector('#geography-start');
  const lobbyStatus = slot.querySelector('#geography-lobby-status');
  const setup = slot.querySelector('#geography-setup');
  const question = slot.querySelector('#geography-question');
  const roundText = slot.querySelector('.globe-round');
  const clock = slot.querySelector('.globe-clock');
  const clockValue = slot.querySelector('.globe-clock-value');
  const nextRound = slot.querySelector('.globe-next-round');
  const soloSkip = slot.querySelector('#solo-skip');
  const hostSkip = slot.querySelector('#host-skip');
  let startingLives = 5;
  const waitHost = slot.querySelector('.globe-wait-host');
  const clockProgress = slot.querySelector('progress');
  const playerList = slot.querySelector('.globe-players');
  const result = slot.querySelector('.globe-result');
  const connection = slot.querySelector('.globe-connection');
  const roundContent = slot.querySelector('#geography-round-content');

  let playerCount = 0;
  let ready = false;
  let starting = false;
  let configurationPending = false;
  let legacy = false;
  let state;
  let clockOffset = 0;
  let nextAdvanceAttempt = 0;
  let reading;
  let readAgain = false;
  let advancing = false;
  let active;
  let pendingHealing = [];
  const views = new Map();

  function updateLobby() {
    startButton.disabled = !ready || starting || configurationPending || playerCount < 2;
    if (!ready || starting) return;

    setup.hidden = !legacy;
    setText(startButton, legacy ? 'Start globusquiz' : 'Start geografiquiz');
    setText(lobbyStatus, playerCount < 2
      ? 'Venter på mindst to spillere.'
      : isHost ? 'Klar til at starte.' : 'Værten starter spillet.');
  }

  function remainingTime(deadline) {
    return deadline ? Math.max(0, Date.parse(deadline) - performance.now() - clockOffset) : 0;
  }

  function remainingSeconds() {
    return Math.ceil(remainingTime(state?.deadline) / 1000);
  }

  function viewer() {
    return state?.players.find((player) => player.id === playerId);
  }

  function canAnswer() {
    const deadline = state?.type === 'geography-bingo' ? state.bingo_deadline : state?.deadline;
    return state?.phase === 'guessing' && remainingTime(deadline) > 0 && viewer()?.lives > 0;
  }

  function render(next) {
    const format = formats[next.type];
    if (!format) throw new Error('geography_unknown_format');

    const previous = state;
    const changedRound = state?.round !== next.round;
    const changedPhase = state?.phase !== next.phase;
    const changed = changedRound || changedPhase || state?.revision !== next.revision;
    if (changedRound || changedPhase) nextAdvanceAttempt = 0;
    if (changedRound || next.type !== 'top10') pendingHealing = [];
    if (!solo && next.type === 'top10' && previous?.type === 'top10' && !changedRound) {
      for (const player of next.players) {
        const oldPlayer = previous.players.find(item => item.id === player.id);
        if (oldPlayer && player.lives > oldPlayer.lives) {
          const rank = next.slots.findIndex((entry, index) => entry?.player_id === player.id && !previous.slots[index]?.player_id);
          pendingHealing.push({ playerId: player.id, rank, lives: oldPlayer.lives });
        }
      }
    }
    if (changedPhase || changedRound) {
      board.dataset.phase = next.phase;
      board.dataset.format = next.type;
    }
    state = next;

    if (board.hidden && !viewingLobby) {
      lobby.hidden = true;
      board.hidden = false;
      onPlaying();
    }

    if (active?.type !== next.type) {
      if (active) {
        active.view.hide?.();
        active.el.hidden = true;
      }
      if (next.type === 'globe') board.insertBefore(gameHeader, scoreboard);
      active = views.get(next.type);
      if (!active) {
        const el = document.createElement('div');
        roundContent.append(el);
        const view = format.mount(el, { roomId, playerId, canAnswer, viewer, refresh, gameHeader, solo,
          remainingTime, receiveBingoMove,
          onAnimationChange: (animating) => {
            if (state?.type === 'top10') {
              nextRound.hidden = animating || state.phase !== 'results' || !isHost;
              result.hidden = animating;
              if (!animating) showPendingHealing();
            }
          } });
        active = { el, view, type: next.type };
        views.set(next.type, active);
      }
      active.el.hidden = false;
      if (next.type !== 'globe') active.el.querySelector('.rare-heading').append(gameHeader);
    }

    returnLobby.hidden = solo || (isHost && next.phase === 'finished') || (next.phase !== 'finished' && viewer()?.lives > 0);
    returnAll.hidden = solo || !isHost || next.phase !== 'finished';
    if (next.type !== 'top10') result.hidden = next.type === 'geography-bingo';

    if (changed) {
      const guessing = next.phase === 'guessing';
      const bingo = next.type === 'geography-bingo';
      setText(roundText, bingo || next.type === 'geography-grid' ? `Runde ${next.round}` : `Runde ${next.round} · ${format.title}`);
      const hideClock = bingo || next.type === 'shortest-route' || (solo && ['top10','geoconnections','country-context'].includes(next.type));
      clock.querySelector('.globe-clock-label').hidden = clockValue.hidden = clockProgress.hidden = hideClock;
      setText(question, format.prompt(next, guessing));
      clockProgress.max = next.type === 'geography-dart' ? 60 : ['flag-reveal','country-context'].includes(next.type) ? 15 : 30;
      clock.querySelector('.globe-clock-label').textContent = next.type === 'country-context' ? 'Tid på turen' : next.type === 'flag-reveal' && next.stage === 'countdown' ? 'Klar om' : 'Tid tilbage';
      nextRound.hidden = next.phase !== 'results' || !isHost;
      soloSkip.hidden = !solo || next.phase !== 'guessing';
      hostSkip.hidden = solo || !isHost || !['guessing','results'].includes(next.phase);
      const skipLabel = bingo ? 'Spring hele runden over' : 'Spring spørgsmål over';
      setText(hostSkip, skipLabel);
      setText(soloSkip, skipLabel);
      soloSkip.disabled = false;
      waitHost.hidden = next.phase !== 'results' || isHost;
      nextRound.disabled = false;
      playerList.replaceChildren(...next.players.map((player, index) => {
        const pending = pendingHealing.find(item => item.playerId === player.id);
        return playerRow(pending ? { ...player, lives: pending.lives } : player, index, guessing, playerId, format, next, solo, startingLives);
      }));
      setText(result, guessing || solo || bingo ? '' : resultText(next, format));
    }

    active.view.render(next, { changed, changedRound, changedPhase });
    if (next.type === 'top10' && active.view.isAnimating()) nextRound.hidden = true;
    if (next.type === 'top10' && !active.view.isAnimating()) showPendingHealing();
    tick();
  }

  function showPendingHealing() {
    if (!pendingHealing.length || state?.type !== 'top10') return;
    const healing = pendingHealing;
    pendingHealing = [];
    playerList.replaceChildren(...state.players.map((player, index) => playerRow(player, index, state.phase === 'guessing', playerId, formats.top10, state, solo, startingLives)));
    for (const { playerId: healedPlayer, rank } of healing) {
      requestAnimationFrame(() => animateHealing(slot, healedPlayer, rank));
    }
  }

  async function getSnapshot() {
    if (!legacy) {
      try {
        return await partyRpc('get_geography_game', { p_room_id: roomId });
      } catch (error) {
        if (error?.code !== 'PGRST202') throw error;
        legacy = true;
      }
    }
    const next = await partyRpc('get_globe_game', { p_room_id: roomId });
    return next && { ...next, type: 'globe' };
  }

  function applySnapshot(next, began) {
    const now = performance.now();
    clockOffset = Date.parse(next.server_now) + Math.min((now - began) / 2, 1000) - now;
    render(next);
  }

  function receiveBingoMove(next, began) {
    if (state?.type !== 'geography-bingo' || next.round !== state.round || next.revision < state.revision) return;
    setText(connection, '');
    applySnapshot(next, began);
  }

  async function read() {
    try {
      const began = performance.now();
      const previous = state;
      const next = await getSnapshot();
      // A Bingo move can return while an earlier Realtime-triggered read is in flight.
      if (next && previous !== state && state && next.revision < state.revision) return;
      const wasReady = ready;
      ready = true;
      setText(connection, '');
      if (!wasReady && !state) onAvailable();
      if (next) {
        applySnapshot(next, began);
      } else {
        if (state) {
          state = undefined;
          active?.view.hide?.();
          if (active) active.el.hidden = true;
          active = undefined;
          viewingLobby = false;
          board.hidden = true;
          returnGame.hidden = true;
          lobby.hidden = false;
          onReset();
        }
        updateLobby();
        if (!wasReady) globeRound.preload().catch(() => {});
      }
    } catch (error) {
      ready = false;
      const message = error?.code === 'PGRST202'
        ? 'Geografiquiz kræver Supabase-migrationerne.'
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
    reading = (async () => {
      do {
        readAgain = false;
        await read();
      } while (readAgain);
    })().finally(() => { reading = undefined; });
    return reading;
  }

  async function advance() {
    const { round, phase } = state;
    advancing = true;
    nextAdvanceAttempt = performance.now() + (state.type === 'geography-bingo' ? 250 : 1200);
    try {
      const rpc = legacy ? 'advance_globe_game' : 'advance_geography_game';
      await partyRpc(rpc, { p_room_id: roomId, p_round: round, p_phase: phase });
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
    const guessing = state.phase === 'guessing';
    active.view.tick();
    const guessSeconds = guessing ? seconds : 0;
    setText(clockValue, String(guessSeconds));
    clockProgress.value = guessSeconds;
    clock.classList.toggle('is-urgent', guessing && seconds <= 5);

    if (state.phase === 'guessing' && seconds === 0 && !advancing && performance.now() >= nextAdvanceAttempt) advance();
  }

  soloSkip.addEventListener('click', async () => {
    if (!solo || state?.phase !== 'guessing' || soloSkip.disabled) return;
    soloSkip.disabled = true;
    try {
      await partyRpc('skip_solo_round', { p_room_id: roomId, p_round: state.round });
      await refresh();
    } catch (error) {
      setText(connection, partyError(error));
      soloSkip.disabled = false;
    }
  });

  hostSkip.addEventListener('click', async () => {
    if (!isHost || solo || !state || hostSkip.disabled) return;
    hostSkip.disabled=true;
    try {
      const skipped=await partyRpc('host_skip_geography_round',{p_room_id:roomId,p_round:state.round});
      await refresh();
      if (!skipped) setText(connection,'Spørgsmålet kunne ikke springes over. Prøv igen.');
    } catch(error) { setText(connection,partyError(error)); }
    finally { hostSkip.disabled=false; }
  });

  nextRound.addEventListener('click', async () => {
    if (!isHost || state?.phase !== 'results' || nextRound.disabled) return;
    nextRound.disabled = true;
    try {
      await partyRpc('host_next_geography_round', { p_room_id: roomId, p_round: state.round });
      await refresh();
    } catch (error) {
      setText(connection, partyError(error));
      nextRound.disabled = false;
    }
  });

  returnLobby.addEventListener('click', () => {
    viewingLobby = true;
    board.hidden = true;
    returnGame.hidden = false;
    onLobby();
  });

  returnAll.addEventListener('click', async () => {
    if (!isHost || solo || state?.phase !== 'finished' || returnAll.disabled) return;
    returnAll.disabled = true;
    try {
      const returned = await partyRpc('host_return_geography_lobby', { p_room_id: roomId, p_round: state.round });
      await refresh();
      if (!returned && state) setText(connection, 'Kunne ikke sende alle til lobbyen. Prøv igen.');
    } catch (error) {
      setText(connection, partyError(error));
    } finally {
      returnAll.disabled = false;
    }
  });

  returnGame.addEventListener('click', () => {
    viewingLobby = false;
    returnGame.hidden = true;
    board.hidden = false;
    onPlaying();
  });

  startButton.addEventListener('click', async () => {
    if (startButton.disabled) return;
    starting = true;
    updateLobby();
    setText(lobbyStatus, 'Starter geografiquizzen …');

    try {
      if (legacy) await globeRound.preload();
      const rpc = legacy ? 'start_globe_game' : 'start_geography_game';
      await partyRpc(rpc, { p_room_id: roomId });
      await refresh();
    } catch (error) {
      setText(lobbyStatus, partyError(error));
    } finally {
      starting = false;
      startButton.disabled = !ready || playerCount < 2;
    }
  });

  const clockInterval = window.setInterval(tick, 200);
  window.addEventListener('pagehide', (event) => {
    if (!event.persisted) window.clearInterval(clockInterval);
  });

  return {
    refresh,
    get started() { return Boolean(state); },
    setStartingLives(value) { startingLives = value; },
    setConfigurationPending(value) { configurationPending = value; updateLobby(); },
    setPlayerCount(count) {
      playerCount = count;
      updateLobby();
    },
  };
}

function setText(element, message) {
  if (element.textContent !== message) element.textContent = message;
}

function playerRow(player, index, guessing, viewerId, format, state, solo, startingLives) {
  const row = document.createElement('li');
  row.className = 'globe-player';
  row.dataset.playerId = player.id;
  const number = document.createElement('span');
  number.className = 'globe-player-number';
  number.textContent = index + 1;

  const details = document.createElement('div');
  details.className = 'globe-player-details';
  const name = document.createElement('span');
  name.className = 'globe-player-name';
  name.textContent = solo ? 'Dit svar' : player.id === viewerId ? `${player.name} (dig)` : player.name;
  details.append(name);

  if (!player.lives && !player.lost_life) {
    const status = document.createElement('span');
    status.className = 'globe-player-status';
    status.textContent = 'Ude af spillet';
    details.append(status);
  } else {
    format.showPlayer(details, player, guessing, state);
  }

  const lives = document.createElement('span');
  lives.className = 'globe-player-lives';
  lives.setAttribute('aria-label', `${player.lives} af ${startingLives} liv${player.lost_life ? `, mistede ${player.lost_lives ?? 1} liv` : ''}`);
  for (let position = 0; position < startingLives; position += 1) {
    const heart = document.createElement('span');
    heart.className = position < player.lives ? 'heart' : 'heart heart-lost';
    heart.setAttribute('aria-hidden', 'true');
    heart.textContent = '♥';
    lives.append(heart);
  }
  if (solo) row.append(details);
  else row.append(number, details, lives);
  return row;
}

function animateHealing(slot, playerId, rank) {
  const row = [...slot.querySelectorAll('.globe-player')].find(item => item.dataset.playerId === playerId);
  const destination = row?.querySelector('.globe-player-lives');
  if (!destination) return;
  destination.classList.remove('healing-pulse');
  void destination.offsetWidth;
  destination.classList.add('healing-pulse');
  destination.addEventListener('animationend', () => destination.classList.remove('healing-pulse'), { once: true });
  if (matchMedia('(prefers-reduced-motion: reduce)').matches) return;
  const source = slot.querySelectorAll('.top10-entry')[rank] ?? slot.querySelector('.top10-list');
  if (!source) return;
  const from = source.getBoundingClientRect(), to = destination.getBoundingClientRect();
  const heart = document.createElement('span');
  heart.className = 'healing-heart'; heart.setAttribute('aria-hidden', 'true'); heart.textContent = '♥';
  heart.style.left = `${from.left + from.width / 2}px`; heart.style.top = `${from.top + from.height / 2}px`;
  document.body.append(heart);
  const animation = heart.animate([
    { transform: 'translate(-50%, -50%) scale(.6)', opacity: 0 },
    { transform: 'translate(-50%, -50%) scale(1.3)', opacity: 1, offset: .2 },
    { transform: `translate(${to.left + to.width / 2 - from.left - from.width / 2}px, ${to.top + to.height / 2 - from.top - from.height / 2}px) scale(.5)`, opacity: 0 },
  ], { duration: 1100, easing: 'ease-in-out' });
  animation.finished.catch(() => {}).finally(() => heart.remove());
}

function resultText(state, format) {
  if (state.type === 'geography-grid') {
    const winner = state.players.find(player => player.id === state.round_winner);
    if (!winner) return 'Runden er uafgjort. Ingen mistede liv.';
    const losers = state.players.filter(player => player.lost_life).map(player => player.name);
    const result = state.winner_id ? `${winner.name} vinder spillet!` : `${winner.name} vandt runden.`;
    return `${result} ${losers.join(' og ')} mistede ét liv.`;
  }

  if (state.type === 'country-context') {
    const roundWinner = state.players.find(player => player.id === state.round_winner);
    const winner = state.players.find(player => player.id === state.winner_id);
    const losers = state.players.filter(player => player.lost_life);
    const round = roundWinner ? `${roundWinner.name} vandt runden.${losers.length ? ` ${losers.map(player => player.name).join(' og ')} mistede ét liv.` : ''}` : 'Runden er uafgjort. Ingen mistede liv.';
    return winner ? `${winner.name} vinder spillet! ${round}` : round;
  }
  if (state.type === 'scrambled') {
    const roundWinner = state.players.find(player => player.id === state.round_winner);
    const winner = state.players.find(player => player.id === state.winner_id);
    const losers = state.players.filter(player => player.lost_life);
    const round = roundWinner ? `${roundWinner.name} gættede først.${losers.length ? ` ${losers.map(player => player.name).join(' og ')} mistede ét liv.` : ''}` : 'Ingen gættede landet. Ingen mistede liv.';
    return winner ? `${winner.name} vinder spillet! ${round}` : round;
  }
  if (state.type === 'top10') {
    const losers = state.players.filter(player => player.lost_life);
    const winner = state.players.find(player => player.id === state.winner_id);
    const ranked = state.players.filter(player => player.lives > 0 || player.lost_life).sort((a, b) => b.points - a.points || (a.best_rank ?? 11) - (b.best_rank ?? 11));
    const first = ranked[0], second = ranked[1];
    const tied = second && first.points === second.points && first.best_rank === second.best_rank;
    const round = first && !tied ? `${first.name} vandt runden.` : 'Runden er uafgjort.';
    const message = `${round} ${losers.length ? `${losers.map(player => player.name).join(' og ')} mistede ét liv.` : 'Ingen mistede liv.'}`;
    return winner ? `${winner.name} vinder spillet! ${message}` : message;
  }
  if (state.type === 'geography-dart') {
    const losers = state.players.filter(player => player.lost_life);
    const winner = state.players.find(player => player.id === state.winner_id);
    const valid = state.players.filter(player => !player.bust && player.picks?.length);
    const best = valid.length ? Math.max(...valid.map(player => player.sum)) : null;
    const roundWinners = valid.filter(player => player.sum === best);
    const outcome = roundWinners.length === 1 ? `${roundWinners[0].name} vandt runden.` : 'Runden er uafgjort.';
    const round = `${outcome} ${losers.length ? `${losers.map(player => player.name).join(' og ')} mistede ét liv.` : 'Ingen mistede liv.'}`;
    return winner ? `${winner.name} vinder spillet! ${round}` : state.phase === 'finished' ? `Spillet er uafgjort. ${round}` : round;
  }
  if (state.type === 'country-reveal') {
    const correct=state.players.filter(player=>player.correct);
    const winner=state.players.find(player=>player.id===state.winner_id);
    const message=correct.length ? `${correct.map(player=>player.name).join(' og ')} gættede rigtigt.` : 'Ingen gættede rigtigt. Ingen mistede liv.';
    return winner ? `${winner.name} vinder spillet! ${message}` : message;
  }
  if (state.type === 'flag-reveal') {
    const roundWinner=state.players.find(player=>player.id===state.round_winner);
    const winner=state.players.find(player=>player.id===state.winner_id);
    return `${roundWinner ? `${roundWinner.name} gættede flaget.` : 'Alle gav op. Ingen mistede liv.'}${winner ? ` ${winner.name} vinder spillet!` : ''}`;
  }
  if (state.type === 'geoconnections') {
    const winner = state.players.find(player => player.id === state.winner_id);
    const max = Math.max(...state.players.map(player => player.score));
    const roundWinners = state.players.filter(player => player.score === max);
    const allGaveUp = state.players.filter(player => player.lives > 0 || player.lost_life).every(player => player.gave_up);
    const round = allGaveUp ? 'Alle gav op. Ingen mistede liv.' : roundWinners.length > 1 ? 'Delt førsteplads.' : `${roundWinners[0].name} vandt runden.`;
    return winner ? `${winner.name} vinder spillet! ${round}` : round;
  }

  const loser = state.players.find((player) => player.lost_life);
  const win = state.players.find((player) => player.id === state.winner_id);
  const penalty = loser ? format.penalty(loser) : ['shortest-route', 'top10'].includes(state.type) ? 'Runden er slut. Ingen mistede et liv.' : 'Delt sidsteplads. Ingen mistede et liv.';
  return win ? `${win.name} vinder! ${penalty}` : penalty;
}
