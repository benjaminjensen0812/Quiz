import { partyError, partyRpc, partySession, readParty, supabase } from './supabase.js';
import { mountGeographyGame } from './games/geography-game.js';
import { playFormatSound } from './format-sound.js';

const partyGames = { geography: mountGeographyGame };
const geographyFormats = [
  ['globe', 'Find landet'], ['rare-answer', 'Rare Answer'],
  ['shortest-route', 'Korteste rute'], ['top10', 'Geografi Top 10'],
  ['geoconnections', 'Geoforbindelser'], ['flag-reveal', 'Gæt flaget'],
  ['country-reveal', 'Landet afsløres'],
  ['geography-dart', 'Geografidart'],
  ['scrambled', 'Scrambled'],
  ['country-context', 'Land i kontekst'],
  ['geography-grid', 'Geografi Kryds og Bolle'],
  ['geography-bingo', 'Geografi-bingo (1v1)'],
];

export async function showRoom({ content, category, roomId, setupMessage }) {
  content.innerHTML = `
    <div class="room-header">
      <div><h1>Geografiparty</h1><p id="room-summary" role="status">Indlæser rum …</p></div>
      <a class="button button-outline" href="${category.path}">Tilbage til ${category.title.toLowerCase()}</a>
    </div>
    <div id="room-game"></div>
    <div class="card room-grid" hidden>
      <section class="party-formats" aria-labelledby="party-formats-title">
        <div class="party-formats-heading"><div><h2 id="party-formats-title">Vælg spil</h2><p id="party-formats-help"></p></div><span id="party-formats-count"></span></div>
        <fieldset id="party-formats-options" aria-describedby="party-formats-help"><legend class="visually-hidden">Spiltyper i dette party</legend>${geographyFormats.map(([id,name])=>`<label class="party-format"><input type="checkbox" value="${id}"><svg class="format-icon" aria-hidden="true"><use href="/quiz-symbols.svg#${id}"/></svg><span>${name}</span></label>`).join('')}</fieldset>
        <p id="party-formats-status" class="room-status" role="status"></p>
        <div class="room-lives"><label for="starting-lives">Liv pr. spiller</label><select id="starting-lives" aria-describedby="starting-lives-status">${[1,2,3,4,5].map(n=>`<option value="${n}">${n} liv</option>`).join('')}</select><p id="starting-lives-status" class="room-status" role="status"></p></div>
      </section>
      <div class="room-details">
      <section class="room-invite" aria-labelledby="invite-title">
        <h2 id="invite-title">Invitér deltagere</h2>
        <div class="invite-code"></div>
        <div class="invite-actions">
          <button type="button" class="button button-outline" id="copy-code">Kopiér kode</button>
          <button type="button" class="button button-outline" id="copy-invite">Kopiér invitationslink</button>
        </div>
        <label class="invite-link" hidden>Invitationslink<input id="invite-link" readonly></label>
        <p id="copy-status" class="room-status" role="status"></p>
      </section>
      <section class="room-players" aria-labelledby="players-title">
        <h2 id="players-title">Deltagere</h2>
        <ul class="player-list"></ul>
      </section>
      <section id="room-turn" aria-labelledby="turn-title">
        <h2 id="turn-title">Hvem har turen?</h2>
        <p class="turn-text" role="status"></p>
        <button type="button" class="button button-primary turn-button" disabled>Giv turen videre</button>
        <p id="turn-result" class="room-status" role="status"></p>
      </section>
      </div>
    </div>
    <p id="room-connection" class="room-status" role="status" data-error="true"></p>
    <div class="invite-actions" id="room-recovery" hidden>
      <a class="button button-primary" href="${category.path}#deltag">Deltag med kode</a>
      <button type="button" class="button button-outline">Prøv igen</button>
    </div>
  `;

  const summary = content.querySelector('#room-summary');
  const recovery = content.querySelector('#room-recovery');
  recovery.querySelector('button').addEventListener('click', () => location.reload());

  function unavailable(message) {
    summary.textContent = message;
    recovery.hidden = false;
  }

  if (!supabase) {
    unavailable(setupMessage);
    return;
  }

  const missingRoom = 'Du har ikke adgang til dette rum. Deltag med invitationskoden.';
  if (!/^[\da-f]{8}(-[\da-f]{4}){3}-[\da-f]{12}$/i.test(roomId)) {
    unavailable(missingRoom);
    return;
  }

  let session;
  let room;
  try {
    session = await partySession();
    if (session) room = await readParty(roomId, category.id);
  } catch (error) {
    unavailable(partyError(error));
    return;
  }

  if (!room) {
    unavailable(missingRoom);
    return;
  }

  const playerId = session.user.id;
  const roomGrid = content.querySelector('.room-grid');
  const game = partyGames[category.quizType]?.({
    slot: content.querySelector('#room-game'),
    roomId,
    playerId,
    hostId: room.host_id,
    onAvailable() {
      content.querySelector('#room-turn').hidden = true;
      summary.textContent = 'Invitér venner, og start geografiquizzen, når I er klar.';
    },
    onLobby() {
      renderFormats(room);
      roomGrid.hidden = false;
      summary.hidden = false;
      summary.textContent = 'Du kan vende tilbage til spillet herfra.';
      summary.closest('.room-header').classList.remove('is-playing');
    },
    onReset() {
      roomGrid.hidden = false;
      summary.hidden = false;
      summary.textContent = 'I er tilbage i lobbyen og kan starte et nyt spil.';
      summary.closest('.room-header').classList.remove('is-playing');
      refresh();
    },
    onPlaying() {
      roomGrid.hidden = true;
      summary.hidden = true;
      summary.closest('.room-header').classList.add('is-playing');
    },
  });
  if (game) roomGrid.prepend(content.querySelector('.globe-lobby'));
  const formatsOptions = content.querySelector('#party-formats-options');
  const formatsStatus = content.querySelector('#party-formats-status');
  const formatsHelp = content.querySelector('#party-formats-help');
  const formatsCount = content.querySelector('#party-formats-count');
  const isHost = playerId === room.host_id;
  let formatsPending = false;
  const livesSelect=content.querySelector('#starting-lives'), livesStatus=content.querySelector('#starting-lives-status');
  let livesPending=false;
  livesSelect.addEventListener('change',async()=>{
    if (!isHost || livesPending) return;
    livesPending=true; livesSelect.disabled=true; game?.setConfigurationPending(true);
    try { await partyRpc('set_geography_starting_lives',{p_room_id:roomId,p_lives:Number(livesSelect.value)}); livesStatus.textContent='Antal liv er gemt.'; await refresh(); }
    catch(error) { livesStatus.textContent=partyError(error); livesSelect.value=String(room.starting_lives ?? 5); }
    finally { livesPending=false; livesSelect.disabled=!isHost || Boolean(game?.started); game?.setConfigurationPending(false); }
  });
  function renderFormats(nextRoom) {
    if (formatsPending) return;
    const chosen = nextRoom.selected_formats ?? geographyFormats.map(([id])=>id);
    const hasThreePlayers = nextRoom.players.length > 2;
    formatsHelp.textContent = hasThreePlayers
      ? 'Geografi-bingo kan spilles, når der er to aktive spillere.'
      : isHost ? 'Vælg hvilke spil der kan komme i dette party' : 'Værten vælger spil til dette party';
    formatsOptions.querySelectorAll('input').forEach(input => {
      input.checked = chosen.includes(input.value);
      input.disabled = !isHost || Boolean(game?.started) || (input.value === 'geography-bingo' && hasThreePlayers);
    });
    formatsCount.textContent = `${chosen.length} af ${geographyFormats.length} valgt`;
  }
  formatsOptions.addEventListener('change', async (event) => {
    if (!isHost || formatsPending) return;
    const chosen = [...formatsOptions.querySelectorAll('input:checked')].map(input=>input.value);
    if (!chosen.length) { formatsStatus.textContent='Vælg mindst ét spil.'; renderFormats(room); return; }
    playFormatSound(event.target.checked);
    formatsPending=true; game?.setConfigurationPending(true); formatsOptions.disabled=true; formatsStatus.textContent='Gemmer …';
    try {
      await partyRpc('set_geography_party_formats',{p_room_id:roomId,p_formats:chosen});
      room.selected_formats=chosen; formatsStatus.textContent='Valget er gemt';
    } catch (error) { formatsStatus.textContent=partyError(error); }
    finally { formatsPending=false; formatsOptions.disabled=false; renderFormats(room); game?.setConfigurationPending(false); refresh(); }
  });
  const playersList = content.querySelector('.player-list');
  const turnText = content.querySelector('.turn-text');
  const turnButton = content.querySelector('.turn-button');
  const turnResult = content.querySelector('#turn-result');
  const connectionStatus = content.querySelector('#room-connection');
  const inviteDisplay = content.querySelector('.invite-code');
  const inviteLinkInput = content.querySelector('#invite-link');
  const copyStatus = content.querySelector('#copy-status');
  const invite = new URL(category.path, location.origin);
  invite.searchParams.set('kode', room.invite_code);
  invite.hash = 'deltag';
  inviteDisplay.textContent = room.invite_code.match(/.{4}/g).join('-');
  inviteLinkInput.value = invite.href;
  let readPending;
  let writePending = false;
  let connectionLost = false;

  content.querySelector('#copy-code').addEventListener('click', async () => {
    try {
      await navigator.clipboard.writeText(room.invite_code);
      copyStatus.textContent = 'Invitationskode kopieret.';
    } catch {
      copyStatus.textContent = `Kopiér koden ${room.invite_code} fra skærmen.`;
    }
  });

  content.querySelector('#copy-invite').addEventListener('click', async () => {
    try {
      await navigator.clipboard.writeText(invite.href);
      copyStatus.textContent = 'Invitationslink kopieret.';
    } catch {
      inviteLinkInput.closest('label').hidden = false;
      inviteLinkInput.select();
      copyStatus.textContent = 'Du kan kopiere det markerede link.';
    }
  });

  function render(nextRoom) {
    renderFormats(nextRoom);
    if (!livesPending) livesSelect.value=String(nextRoom.starting_lives ?? 5);
    livesSelect.disabled=!isHost || Boolean(game?.started) || livesPending;
    game?.setStartingLives(nextRoom.starting_lives ?? 5);
    const players = nextRoom.players.toSorted((a, b) => a.position - b.position);
    game?.setPlayerCount(players.length);
    const changed = room !== nextRoom && (
      room.turn_number !== nextRoom.turn_number || room.players.length !== players.length
    );

    if (playersList.childElementCount === 0 || changed) {
      playersList.replaceChildren(...players.map((player) => playerRow(player, nextRoom, playerId, !game)));
      if (game && players.length < 2) {
        const waiting = document.createElement('li');
        waiting.className = 'player-waiting';
        waiting.textContent = 'Venter på en spiller';
        playersList.append(waiting);
      }
    }

    const active = players.find(({ player_id: id }) => id === nextRoom.active_player_id);
    const myTurn = active?.player_id === playerId;
    const message = players.length < 2
      ? 'Venter på mindst én anden deltager.'
      : myTurn ? 'Det er din tur.' : `${active.display_name} har turen.`;

    if (turnText.textContent !== message) turnText.textContent = message;
    turnButton.disabled = writePending || connectionLost || !myTurn || players.length < 2;
    room = nextRoom;
  }

  function refresh() {
    readPending ??= (async () => {
      try {
        const updated = await readParty(roomId, category.id);
        if (!updated) throw new Error('party_room_unavailable');

        connectionLost = false;
        connectionStatus.textContent = '';
        render(updated);
      } catch (error) {
        connectionLost = true;
        turnButton.disabled = true;
        const message = partyError(error);
        if (connectionStatus.textContent !== message) connectionStatus.textContent = message;
      }
    })().finally(() => { readPending = undefined; });
    return readPending;
  }

  turnButton.addEventListener('click', async () => {
    if (turnButton.disabled) return;
    const turn = room.turn_number;
    writePending = true;
    turnButton.disabled = true;
    turnResult.textContent = '';

    try {
      await partyRpc('pass_party_turn', { p_room_id: roomId, p_expected_turn: turn });
    } catch (error) {
      turnResult.dataset.error = 'true';
      turnResult.textContent = partyError(error);
    } finally {
      await readPending;
      writePending = false;
      await refresh();
    }
  });

  const poll = () => {
    if (document.hidden) return;
    if (!writePending && !game?.started) refresh();
    game?.refresh();
  };

  render(room);
  summary.textContent = 'Spillerne får tur efter rækkefølgen, de deltager i.';
  roomGrid.hidden = false;
  if (game) {
    const filter = `room_id=eq.${roomId}`;
    const channel = supabase.channel(`party:${roomId}`)
      .on('postgres_changes', { event: '*', schema: 'public', table: 'party_games', filter }, () => game.refresh())
      .on('postgres_changes', { event: 'UPDATE', schema: 'public', table: 'party_rooms', filter: `id=eq.${roomId}` }, () => {
        game.refresh();
        refresh();
      })
      .on('postgres_changes', { event: '*', schema: 'public', table: 'party_players', filter }, () => {
        if (!game.started) refresh();
      })
      .subscribe((status) => {
        if (status === 'SUBSCRIBED') poll();
      });

    window.addEventListener('pagehide', (event) => {
      if (!event.persisted) supabase.removeChannel(channel);
    });
    game.refresh();
  }

  // Under en kamp begrænses forsinkelsen, hvis en Realtime-opdatering mangler.
  let lastLobbyPoll = 0;
  window.setInterval(() => {
    if (game?.started || performance.now() - lastLobbyPoll >= 3000) {
      poll();
      if (!game?.started) lastLobbyPoll = performance.now();
    }
  }, 1000);
  document.addEventListener('visibilitychange', poll);
  window.addEventListener('online', poll);
}

function playerRow(player, room, currentPlayerId, showTurn) {
  const item = document.createElement('li');
  const name = document.createElement('span');
  name.textContent = player.display_name;
  name.className = 'player-name';
  item.append(name);

  const badges = document.createElement('span');
  badges.className = 'player-roles';
  const labels = [
    [player.player_id === currentPlayerId, 'Dig'],
    [player.player_id === room.host_id, 'Vært'],
    [showTurn && player.player_id === room.active_player_id, 'Har tur', 'turn-badge'],
  ];

  for (const [visible, label, style] of labels) {
    if (!visible) continue;
    const badge = document.createElement('span');
    badge.className = style ? `player-role ${style}` : 'player-role';
    badge.textContent = label;
    badges.append(badge);
  }
  item.append(badges);
  return item;
}
