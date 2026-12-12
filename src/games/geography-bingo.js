import { partyError, partyRpc } from '../supabase.js';
import './geography-bingo.css';

const countrySeconds = 15;

function createBoard(onSelect) {
  const tileList = document.createElement('ol');
  tileList.className = 'bingo-board';
  tileList.setAttribute('aria-label', 'Bingoplade med 16 kategorier');
  const tiles = Array.from({ length: 16 }, (_, index) => {
    const item = document.createElement('li');
    const tile = document.createElement(onSelect ? 'button' : 'div');
    if (onSelect) {
      tile.type = 'button';
      tile.addEventListener('click', () => onSelect(index + 1));
    } else {
      tile.setAttribute('role', 'group');
    }
    const category = document.createElement('span');
    category.className = 'bingo-category';
    const name = document.createElement('strong');
    name.className = 'bingo-placement';
    const verdict = document.createElement('span');
    verdict.className = 'bingo-verdict';
    verdict.setAttribute('aria-hidden', 'true');
    tile.className = 'bingo-tile';
    tile.style.setProperty('--reveal-row', Math.floor(index / 4));
    tile.append(category, name, verdict);
    item.append(tile);
    tileList.append(item);
    return { tile, category, name, verdict };
  });

  return {
    element: tileList,
    paint(categories, placements, reveal) {
      tiles.forEach(({ tile, category, name, verdict }, index) => {
        const cell = placements?.[index];
        const stamp = !reveal && tile.dataset.state === 'empty' && Boolean(cell);
        const tileState = cell ? (reveal ? (cell.correct ? 'correct' : 'incorrect') : 'locked') : 'empty';
        if (stamp) tile.classList.add('is-stamped');
        if (reveal || tileState === 'empty') tile.classList.remove('is-stamped');
        tile.dataset.state = tileState;
        category.textContent = categories[index];
        name.textContent = cell?.name ?? '';
        verdict.hidden = !reveal || !cell;
        const result = reveal && cell ? (cell.correct ? ' · Rigtigt' : ' · Forkert') : '';
        const contents = cell ? `${categories[index]} · ${cell.name}${result}` : categories[index];
        tile.setAttribute('aria-label', contents);
      });
    },
    setPlayable(playable) {
      if (!onSelect) return;
      for (const { tile } of tiles) {
        const open = tile.dataset.state === 'empty';
        tile.setAttribute('aria-disabled', String(!playable || !open));
        tile.tabIndex = open && playable ? 0 : -1;
      }
    },
  };
}

export const geographyBingoRound = {
  title: 'Geografi-bingo',
  prompt: () => 'Geografi-bingo',
  showPlayer() {},

  mount(slot, { roomId, playerId, refresh, gameHeader, remainingTime, receiveBingoMove }) {
    slot.innerHTML = `
      <section class="geography-bingo">
        <div class="bingo-atlas">
          <div class="rare-heading"></div>
          <div class="bingo-draw">
            <p class="bingo-country" role="status" aria-atomic="true"></p>
            <div class="bingo-countdown">
              <progress max="${countrySeconds}" value="${countrySeconds}" aria-label="Tid tilbage til at placere landet"></progress>
              <span class="bingo-seconds" aria-hidden="true"></span>
            </div>
            <div class="bingo-draw-actions">
              <p class="bingo-position"></p>
              <button type="button" class="button button-outline bingo-skip">Spring over</button>
            </div>
          </div>
          <p class="bingo-result" role="status" hidden></p>
        </div>
        <div class="bingo-boards">
          <section class="bingo-own">
            <div class="bingo-board-heading" hidden><h3>Dit bræt</h3><strong class="bingo-score"></strong></div>
          </section>
          <section class="bingo-opponent" hidden>
            <div class="bingo-board-heading"><h3></h3><strong class="bingo-score"></strong></div>
          </section>
        </div>
        <p class="bingo-feedback" role="status"></p>
      </section>
    `;
    const bingo = slot.querySelector('.geography-bingo');
    slot.querySelector('.rare-heading').append(gameHeader);
    const draw = slot.querySelector('.bingo-draw');
    const country = slot.querySelector('.bingo-country');
    const countdown = slot.querySelector('.bingo-countdown');
    const progress = countdown.querySelector('progress');
    const seconds = slot.querySelector('.bingo-seconds');
    const drawActions = slot.querySelector('.bingo-draw-actions');
    const skip = slot.querySelector('.bingo-skip');
    const position = slot.querySelector('.bingo-position');
    const ownSection = slot.querySelector('.bingo-own');
    const opponentSection = slot.querySelector('.bingo-opponent');
    const ownHeading = ownSection.querySelector('.bingo-board-heading');
    const ownScore = ownSection.querySelector('.bingo-score');
    const opponentName = opponentSection.querySelector('h3');
    const opponentScore = opponentSection.querySelector('.bingo-score');
    const result = slot.querySelector('.bingo-result');
    const feedback = slot.querySelector('.bingo-feedback');
    const ownBoard = createBoard(play);
    const opponentBoard = createBoard();
    ownSection.append(ownBoard.element);
    opponentSection.append(opponentBoard.element);

    let state;
    let pending = false;
    let lastPlayable;

    function tick() {
      if (!state || state.phase !== 'guessing') return;
      const left = Math.min(countrySeconds, remainingTime(state.bingo_deadline) / 1000);
      if (state.bingo_deadline) {
        progress.value = left;
        seconds.textContent = `${Math.ceil(left)} sek.`;
        countdown.dataset.urgent = String(left <= 3);
        if (!left && country.textContent !== 'Næste land …') country.textContent = 'Næste land …';
      }

      const playable = left > 0 && !pending;
      if (playable === lastPlayable) return;
      lastPlayable = playable;
      skip.setAttribute('aria-disabled', String(!playable));
      ownBoard.setPlayable(playable);
    }

    async function play(cell) {
      if (state?.phase !== 'guessing' || pending || !remainingTime(state.bingo_deadline)
          || (cell !== null && state.placements[cell - 1])) return;
      pending = true;
      feedback.textContent = '';
      tick();
      try {
        const began = performance.now();
        const next = await partyRpc('play_geography_bingo', {
          p_room_id: roomId, p_round: state.round, p_country_index: state.country_index, p_cell: cell,
        });
        if (next) receiveBingoMove(next, began);
        else await refresh();
      } catch (error) {
        feedback.textContent = partyError(error);
        await refresh();
      } finally {
        pending = false;
        tick();
      }
    }

    skip.addEventListener('click', () => play(null));

    function renderResults() {
      const own = state.boards.find(board => board.player_id === playerId);
      const first = own ?? state.boards[0];
      const other = state.boards.find(board => board.player_id !== first.player_id);
      ownHeading.querySelector('h3').textContent = own ? 'Dit bræt' : state.players.find(player => player.id === first.player_id).name;
      ownScore.textContent = `${first.score}/16`;
      ownScore.setAttribute('aria-label', `${first.score} rigtige af 16`);
      ownSection.dataset.winner = String(first.player_id === state.round_winner);
      ownBoard.paint(state.categories, first.cells, true);
      ownBoard.setPlayable(false);
      opponentSection.hidden = !other;
      if (!other) {
        result.textContent = `Du fik ${first.score} af 16 rigtige.`;
        return;
      }

      opponentName.textContent = state.players.find(player => player.id === other.player_id).name;
      opponentScore.textContent = `${other.score}/16`;
      opponentScore.setAttribute('aria-label', `${other.score} rigtige af 16`);
      opponentSection.dataset.winner = String(other.player_id === state.round_winner);
      opponentBoard.paint(state.categories, other.cells, true);

      const winner = state.players.find(player => player.id === state.round_winner);
      if (!winner) result.textContent = 'Uafgjort. Begge beholder deres liv.';
      else if (state.winner_id) result.textContent = winner.id === playerId ? 'Du vandt kampen!' : `${winner.name} vandt kampen!`;
      else result.textContent = winner.id === playerId ? 'Du vandt runden!' : `${winner.name} vandt runden!`;
    }

    return {
      render(next) {
        const previous = state;
        const newRound = previous?.round !== next.round;
        state = next;
        const reveal = state.phase !== 'guessing';
        if (newRound || previous.phase !== state.phase) {
          bingo.classList.toggle('is-revealing', reveal && !newRound && previous.phase === 'guessing');
          draw.hidden = reveal;
          ownHeading.hidden = result.hidden = !reveal;
          if (!reveal) opponentSection.hidden = true;
          feedback.textContent = '';
          if (reveal) renderResults();
        }

        if (reveal) return;
        const newCountry = newRound || previous.country_index !== state.country_index
          || previous.bingo_deadline !== state.bingo_deadline;
        if (newCountry) {
          country.textContent = state.country ?? (state.placements ? 'Venter på modspilleren' : 'Du følger runden');
          countdown.hidden = drawActions.hidden = !state.country;
          if (state.country) position.textContent = `Land ${state.country_index} af ${state.country_total}`;
          country.classList.remove('is-new-country');
          if (!newRound && state.country) {
            // Restart the short text transition even after two quick moves.
            void country.offsetWidth;
            country.classList.add('is-new-country');
          }
          ownBoard.paint(state.categories, state.placements, false);
          lastPlayable = undefined;
        }
        tick();
      },
      tick,
      hide() { state = undefined; lastPlayable = undefined; },
    };
  },
};
