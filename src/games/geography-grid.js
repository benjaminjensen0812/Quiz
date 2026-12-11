import { partyError, partyRpc } from '../supabase.js';
import answerNames from '../data/answer-names.json';
import { setupAnswerSuggestions } from './answer-suggestions.js';
import './geography-grid.css';

const actionText = {
  correct: 'tog feltet.',
  incorrect: 'gav et forkert svar.',
  vote: 'stemte for at give op.',
  timeout: 'løb tør for tid.',
};

export const geographyGridRound = {
  title: 'Geografi Kryds og Bolle',
  prompt: () => 'Geografi Kryds og Bolle',
  showPlayer(details, player, guessing, state) {
    const status = document.createElement('span');
    status.className = 'globe-player-status';
    status.textContent = [
      player.mark,
      guessing && state.turn_player === player.id && 'Har turen',
      state.votes.includes(player.id) && 'Vil give op',
    ].filter(Boolean).join(' · ');
    details.append(status);
  },

  mount(slot, { roomId, playerId, refresh, gameHeader, canAnswer }) {
    slot.innerHTML = `
      <section class="geography-grid">
        <div class="rare-heading"></div>
        <p class="grid-turn" role="status"></p>
        <table class="grid-board" aria-label="Kryds og bolle-bræt"></table>
        <form class="rare-form grid-form">
          <label for="grid-answer"></label>
          <div class="rare-input-row">
            <input id="grid-answer" list="grid-countries" maxlength="64" autocomplete="off" placeholder="Skriv et land" required>
            <datalist id="grid-countries"></datalist>
            <button type="submit" class="button button-primary">Indsend</button>
          </div>
        </form>
        <div class="grid-actions">
          <p class="grid-feedback" role="status"></p>
          <button type="button" class="button button-outline grid-give-up">Giv op</button>
        </div>
      </section>
    `;
    slot.querySelector('.rare-heading').append(gameHeader);
    const table = slot.querySelector('table');
    const form = slot.querySelector('form');
    const label = form.querySelector('label');
    const input = form.querySelector('input');
    const submit = form.querySelector('button');
    const giveUp = slot.querySelector('.grid-give-up');
    const turn = slot.querySelector('.grid-turn');
    const feedback = slot.querySelector('.grid-feedback');
    setupAnswerSuggestions(input, answerNames.countries);
    let state, selected, pending = false;
    let cells = [];

    function tick() {
      if (!state) return;
      const available = canAnswer() && state.turn_player === playerId && !pending;
      for (const [index, cell] of cells.entries()) {
        cell.disabled = !available || Boolean(state.cells[index]);
        cell.setAttribute('aria-pressed', String(index === selected));
      }
      input.disabled = !available || selected == null;
      submit.disabled = input.disabled || !input.value.trim();
      giveUp.disabled = !available || state.votes.includes(playerId);
    }

    function categoryLabel(index) {
      const size = state.rows.length;
      return `${state.rows[Math.floor(index / size)]} · ${state.columns[index % size]}`;
    }

    function selectCell(index) {
      selected = index;
      label.textContent = categoryLabel(index);
      tick();
      input.focus();
    }

    function paint() {
      const guessing = state.phase === 'guessing';
      const active = state.players.find(player => player.id === state.turn_player);
      turn.textContent = guessing
        ? (active.id === playerId ? `Din tur (${active.mark})` : `${active.name} har turen (${active.mark})`)
        : 'Runden er slut';
      form.hidden = giveUp.hidden = !guessing;
      const hasVoted = state.votes.includes(playerId);
      giveUp.textContent = hasVoted ? 'Du har stemt' : 'Giv op';
      if (state.last_action) {
        const actor = state.players.find(player => player.id === state.last_action.player_id);
        feedback.textContent = `${actor?.name ?? 'En spiller'} ${actionText[state.last_action.kind]}`;
      } else {
        feedback.textContent = '';
      }

      table.style.setProperty('--board-size', state.rows.length);
      const head = document.createElement('thead');
      const header = head.insertRow();
      const corner = document.createElement('td');
      corner.className = 'grid-corner';
      header.append(corner);
      for (const column of state.columns) {
        const th = document.createElement('th');
        th.scope = 'col';
        th.textContent = column;
        header.append(th);
      }
      const body = document.createElement('tbody');
      cells = [];
      for (const [rowIndex, row] of state.rows.entries()) {
        const tr = body.insertRow();
        const th = document.createElement('th');
        th.scope = 'row';
        th.textContent = row.replace('amerika', '\u00adamerika');
        tr.append(th);
        for (const [columnIndex] of state.columns.entries()) {
          const index = rowIndex * state.rows.length + columnIndex;
          const cell = tr.insertCell();
          const move = state.cells[index];
          const button = document.createElement('button');
          button.type = 'button';
          button.className = 'grid-cell';
          if (move) {
            const owner = state.players.find(player => player.id === move.player_id);
            const mark = document.createElement('strong');
            const name = document.createElement('span');
            mark.textContent = owner.mark;
            name.textContent = move.name;
            button.append(mark, name);
            button.dataset.mark = owner.mark;
            button.setAttribute('aria-label', `${categoryLabel(index)}. ${owner.mark}, ${move.name}`);
            if (state.winning_line?.includes(index)) button.classList.add('is-winning');
          } else {
            button.textContent = '+';
            button.setAttribute('aria-label', categoryLabel(index));
          }
          button.addEventListener('click', () => selectCell(index));
          cell.append(button);
          cells.push(button);
        }
      }
      table.replaceChildren(head, body);
      tick();
    }

    async function play(vote) {
      pending = true;
      tick();
      try {
        const accepted = await partyRpc('play_geography_grid', {
          p_room_id: roomId,
          p_round: state.round,
          p_revision: state.revision,
          p_cell: vote ? null : selected,
          p_answer: vote ? null : input.value.trim(),
          p_give_up: vote,
        });
        await refresh();
        if (!accepted) feedback.textContent = 'Turen er allerede skiftet.';
      } catch (error) {
        feedback.textContent = partyError(error);
      } finally {
        pending = false;
        tick();
      }
    }

    input.addEventListener('input', tick);
    form.addEventListener('submit', event => {
      event.preventDefault();
      if (!submit.disabled) play(false);
    });
    giveUp.addEventListener('click', () => {
      if (!giveUp.disabled) play(true);
    });
    return {
      render(next, { changed }) {
        const previous = state;
        state = next;
        if (!changed && previous) return;
        selected = undefined;
        input.value = '';
        input.dispatchEvent(new Event('input'));
        label.textContent = 'Vælg et felt, og skriv et land, der passer til begge kategorier.';
        paint();
      },
      tick,
      hide() { state = undefined; },
    };
  },
};
