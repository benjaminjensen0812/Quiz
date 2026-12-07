import { partyError, partyRpc } from '../supabase.js';
import './rare-answer.css';
import answerNames from '../data/answer-names.json';
import answerTargets from '../data/answer-targets.json';

const tiers = {
  10: ['Almen viden', 'common'],
  20: ['Medium', 'medium'],
  50: ['Rare', 'rare'],
  70: ['Ultra rare', 'ultra'],
  100: ['1 af 1', 'gold'],
};

export const rareRound = {
  title: 'Rare Answer',
  mount: mountRareRound,
  prompt: (state) => state.prompt,
  showPlayer(details, player, guessing) {
    const status = document.createElement('span');
    status.className = 'globe-player-status';
    if (guessing) {
      status.textContent = player.locked ? 'Svar låst' : 'Afventer svar';
      details.append(status);
      return;
    }
    status.textContent = player.valid ? `${player.answer} · Gyldigt`
      : player.answer ? `${player.answer} · Forkert` : 'Intet svar';
    details.append(status, pointsBadge(player.points));
  },
  penalty: (player) => `${player.name} havde færrest point og mistede ét liv.`,
};

function mountRareRound(slot, { roomId, canAnswer, viewer, refresh, gameHeader }) {
  slot.innerHTML = `
    <div class="rare-layout">
      <div class="globe-stage rare-globe-stage">
        <div class="globe-surface rare-globe" tabindex="0" role="region" aria-label="Interaktiv globus. Træk eller brug piletasterne for at dreje."></div>
        <p class="globe-loading" role="status">Indlæser globussen …</p>
      </div>
      <div class="card rare-panel">
      <div class="rare-heading"></div>
      <form class="rare-form">
        <p>Et sjældent, korrekt svar giver flest point.</p>
        <label for="rare-country">Skriv et land</label>
        <div class="rare-input-row">
          <input id="rare-country" name="answer" type="text" maxlength="64" required
            spellcheck="false" autocomplete="off" role="combobox" aria-autocomplete="list" aria-expanded="false" aria-controls="rare-suggestions" aria-describedby="rare-status">
          <div class="answer-suggestions" id="rare-suggestions" role="listbox" hidden></div>
          <button class="button button-primary" type="submit">Indsend svar</button>
        </div>
        <p id="rare-status" role="status"></p>
      </form>
      <section class="rare-reveal" aria-labelledby="rare-reveal-title" hidden>
        <h3 id="rare-reveal-title">Svarfordeling</h3>
        <ul class="rare-distribution"></ul>
        <section class="rare-tier-guide" aria-labelledby="rare-tier-title" hidden>
          <h3 id="rare-tier-title">Bedste svar</h3>
          <div class="rare-tier-list"></div>
        </section>
      </section>
      </div>
    </div>
  `;

  slot.querySelector('.rare-heading').append(gameHeader);
  const globeSurface = slot.querySelector('.rare-globe');
  const globeLoading = slot.querySelector('.globe-loading');
  const form = slot.querySelector('form');
  const input = slot.querySelector('input');
  const label = slot.querySelector('label');
  const suggestions = slot.querySelector('#rare-suggestions');
  const button = form.querySelector('button');
  const status = slot.querySelector('#rare-status');
  const reveal = slot.querySelector('.rare-reveal');
  const distribution = slot.querySelector('.rare-distribution');
  const tierGuide = slot.querySelector('.rare-tier-guide');
  const tierList = slot.querySelector('.rare-tier-list');
  let state;
  let pending;
  let focusTarget;
  let names = [];
  let selectedIndex = 0;
  let options = [];
  let globe;
  let globeLoadingPromise;

  function showGlobe() {
    if (globe) {
      globe.setVisible(true);
      return;
    }
    globeLoadingPromise ??= import('./globe-map.js').then(async (module) => {
      const countries = await module.loadCountries();
      globe = module.createGlobeMap(globeSurface, countries, () => {});
      globeLoading.hidden = true;
      if (!state) globe.setVisible(false);
      else if (focusTarget) globe.focusAnswer(focusTarget);
    }).catch(() => {
      globeLoading.textContent = 'Globussen kunne ikke indlæses.';
      globeLoadingPromise = undefined;
    });
  }

  function feedback(message = '', error = false) {
    status.dataset.error = String(error);
    status.textContent = message;
  }

  function wrongAnswer() {
    feedback(state?.answer_kind === 'capital'
      ? 'Forkert svar. Prøv en anden hovedstad.'
      : 'Forkert svar. Prøv et andet land.', true);
  }

  function tick() {
    const player = viewer();
    const editable = canAnswer() && !pending && !player?.locked;
    input.readOnly = !editable;
    button.disabled = !editable || !input.value.trim();
  }

  function showSuggestions() {
    const value = input.value.trim().toLocaleLowerCase('da');
    const isStartingLetterQuestion = /(?:begynder|starter)\s+(?:med|på)\s+(?:bogstav(?:et)?\s+)?["'“]?[\p{L}](?=["'”.!?,\s]|$)/iu.test(state?.prompt ?? '');
    const enoughLetters = (value.match(/\p{L}/gu) ?? []).length >= 3;
    options = enoughLetters && !isStartingLetterQuestion ? names.filter((name) => name.toLocaleLowerCase('da').includes(value)).slice(0, 8) : [];
    selectedIndex = 0;
    suggestions.replaceChildren(...options.map((name, index) => {
      const option = document.createElement('button');
      option.type = 'button'; option.className = 'answer-suggestion';
      option.setAttribute('role', 'option'); option.textContent = name;
      option.setAttribute('aria-selected', String(index === selectedIndex));
      option.addEventListener('click', () => choose(index));
      return option;
    }));
    suggestions.hidden = options.length === 0;
    input.setAttribute('aria-expanded', String(options.length > 0));
  }
  function choose(index, submit = true) {
    input.value = options[index];
    suggestions.hidden = true;
    input.setAttribute('aria-expanded', 'false');
    tick();
    if (submit) form.requestSubmit();
  }
  input.addEventListener('keydown', (event) => {
    if (suggestions.hidden) return;
    if (event.key === 'ArrowDown' || event.key === 'ArrowUp') {
      event.preventDefault();
      selectedIndex = (selectedIndex + (event.key === 'ArrowDown' ? 1 : -1) + options.length) % options.length;
      [...suggestions.children].forEach((option, index) => option.setAttribute('aria-selected', String(index === selectedIndex)));
    } else if (event.key === 'Enter' || (event.key === 'Tab' && !event.shiftKey)) {
      event.preventDefault(); choose(selectedIndex, event.key === 'Enter');
    } else if (event.key === 'Escape') {
      suggestions.hidden = true; input.setAttribute('aria-expanded', 'false');
    }
  });

  form.addEventListener('input', () => {
    showSuggestions();
    if (status.dataset.error === 'true') feedback();
    tick();
  });

  form.addEventListener('submit', async (event) => {
    event.preventDefault();
    if (button.disabled || !canAnswer() || viewer()?.locked) return;

    const request = { round: state.round, answer: input.value.trim() };
    pending = request;
    feedback('Tjekker dit svar …');
    tick();

    try {
      const reply = await partyRpc('submit_rare_answer', {
        p_room_id: roomId, p_round: request.round, p_answer: request.answer,
      });
      if (pending !== request) return;
      if (reply.valid) {
        input.value = reply.answer;
        feedback('Gyldigt svar. Dit svar er låst.');
        focusTarget = answerTargets[reply.answer];
        if (focusTarget) globe?.focusAnswer(focusTarget);
      } else {
        pending = undefined;
        wrongAnswer();
        tick();
        input.focus();
        input.select();
      }
    } catch (error) {
      if (pending === request) {
        pending = undefined;
        feedback(partyError(error), true);
      }
    } finally {
      refresh();
      if (state) tick();
    }
  });

  return {
    render(next, { changed, changedRound, changedPhase }) {
      const entering = !state;
      state = next;
      if (entering) showGlobe();
      if (!changed && !entering) return;
      const player = viewer();
      if (changedRound || entering) {
        pending = undefined;
        focusTarget = undefined;
        globe?.clearAnswer();
        label.textContent = next.answer_kind === 'capital' ? 'Skriv en hovedstad' : 'Skriv et land';
        names = next.answer_kind === 'capital' ? answerNames.capitals : answerNames.countries;
        suggestions.hidden = true;
        input.setAttribute('aria-expanded', 'false');
        input.value = player?.answer ?? '';
        if (player?.valid === false) wrongAnswer();
        else feedback();
      }
      const guessing = next.phase === 'guessing';
      form.hidden = !guessing;
      reveal.hidden = guessing;
      if (!guessing) {
        pending = undefined;
        distribution.replaceChildren(...distributionRows(next.players));
        if (entering || changedRound || changedPhase) {
          tierGuide.hidden = !next.answer_options?.length;
          tierList.replaceChildren(...answerTiers(next.answer_options ?? [], next.answer_kind));
        }
      } else if (player?.locked) {
        pending = undefined;
        input.value = player.answer ?? '';
        feedback('Gyldigt svar. Dit svar er låst.');
      } else if (!player?.lives) {
        feedback('Du kan følge runden fra sidelinjen.');
      }
    },
    tick,
    hide() { state = undefined; pending = undefined; globe?.setVisible(false); },
  };
}

function answerTiers(options, kind) {
  const groups = new Map();
  for (const option of options) {
    if (!groups.has(option.points)) groups.set(option.points, []);
    groups.get(option.points).push(option);
  }
  const [singular, plural] = kind === 'capital' ? ['hovedstad', 'hovedstæder'] : ['land', 'lande'];
  return [...groups].sort(([a], [b]) => b - a).map(([points, answers]) => {
    const category = document.createElement('details');
    category.className = 'rare-tier';
    category.name = 'rare-answer-tiers';
    category.open = points === 100;

    const label = document.createElement('summary');
    const count = document.createElement('span');
    count.className = 'rare-count';
    count.textContent = `${answers.length} ${answers.length === 1 ? singular : plural}`;
    label.append(pointsBadge(points), count);

    const list = document.createElement('ul');
    for (const { name } of answers.toSorted((a, b) => a.name.localeCompare(b.name, 'da'))) {
      const item = document.createElement('li');
      item.textContent = name;
      list.append(item);
    }

    category.append(label, list);
    return category;
  });
}

function pointsBadge(points) {
  const badge = document.createElement('span');
  const [label, tier] = tiers[points] ?? ['', 'zero'];
  badge.className = `rare-points rare-points-${tier}`;
  badge.textContent = label ? `${label} · ${points} point` : '0 point';
  return badge;
}

function distributionRows(players) {
  const answers = new Map();
  for (const player of players) {
    if (player.points == null) continue;
    const key = player.code ?? (player.answer ? 'wrong' : 'missing');
    const entry = answers.get(key) ?? {
      label: player.valid ? player.answer : player.answer ? 'Forkerte svar' : 'Intet svar',
      total: 0,
      points: player.points,
    };
    entry.total += 1;
    answers.set(key, entry);
  }

  return [...answers.values()].sort((a, b) => b.total - a.total || b.points - a.points).map((entry) => {
    const row = document.createElement('li');
    const title = document.createElement('span');
    title.textContent = entry.label;
    const count = document.createElement('span');
    count.className = 'rare-count';
    count.textContent = entry.total === 1 ? '1 spiller' : `${entry.total} spillere`;
    row.append(title, count, pointsBadge(entry.points));
    return row;
  });
}
