import flags from '../data/flag-countries.json';
import countries from '../data/name-all-countries.json';
import { countryLabel, matchName } from './name-match.js';
import { setupAnswerSuggestions } from './answer-suggestions.js';
import { createFlagDeck } from './flag-deck.js';
import './rare-answer.css';
import './flag-practice.css';

const byCode = new Map(countries.map(country => [country.code, country]));
const entries = flags.map(({ code, iso }) => {
  const country = byCode.get(code);
  return { code, iso, name: countryLabel(country), aliases: country.aliases };
});

export function showFlagPractice(content) {
  content.innerHTML = `
    <section class="flag-practice" aria-labelledby="practice-title">
      <div class="practice-heading"><h1 id="practice-title">Lær flagene</h1>
        <span id="flag-count"></span>
      </div>
      <div class="practice-modes" role="group" aria-label="Vælg træningsform">
        <button type="button" aria-pressed="true">Med svarmuligheder</button>
        <button type="button" aria-pressed="false">Uden svarmuligheder</button>
      </div>
      <div class="practice-stage"><img alt="Gæt landet ud fra flaget"></div>
      <p class="practice-question" id="flag-question">Hvilket land har dette flag?</p>
      <div class="practice-choices" role="group" aria-labelledby="flag-question"></div>
      <form hidden>
        <div><input aria-labelledby="flag-question" placeholder="Skriv landets navn" required
          autocomplete="off" maxlength="64" list="practice-names"><datalist id="practice-names"></datalist></div>
        <button class="button button-primary">Gæt</button>
      </form>
      <p class="practice-message" role="status"></p>
      <button class="button button-outline" id="show-answer">Vis svar</button>
      <button class="button button-primary" id="next-flag" hidden>Næste flag</button>
    </section>`;
  const find = selector => content.querySelector(selector);
  const modes = content.querySelectorAll('.practice-modes button');
  const image = find('img'), choices = find('.practice-choices'), message = find('.practice-message');
  const form = find('form'), input = find('input'), reveal = find('#show-answer'), next = find('#next-flag');
  const draw = createFlagDeck(entries);
  let current, written = false, done = false;
  setupAnswerSuggestions(input, entries.map(item => item.name).sort((a,b) => a.localeCompare(b,'da')));

  function displayMode() {
    modes.forEach((button, i) => button.setAttribute('aria-pressed', String(Boolean(i) === written)));
    form.hidden = done || !written;
    choices.hidden = done || written;
    reveal.hidden = done;
    next.hidden = !done;
    find('#flag-question').hidden = done;
    if (done) next.focus();
    else if (written) input.focus();
  }

  function answer(guess, show = false) {
    if (done) return;
    done = show || guess?.code === current.code;
    message.classList.toggle('wrong', !done);
    if (!done) {
      message.textContent = 'Prøv igen';
      if (written) { input.focus(); input.select(); }
      return;
    }
    message.textContent = show ? current.name : `Rigtigt! Det er ${current.name}.`;
    image.alt = `Flag for ${current.name}`;
    displayMode();
  }

  function advance() {
    const round = draw();
    current = round.country;
    done = false;
    message.textContent = '';
    input.value = '';
    input.dispatchEvent(new Event('input'));
    find('#flag-count').textContent = `Flag ${round.number} af ${entries.length}`;
    image.alt = 'Gæt landet ud fra flaget';
    image.src = `/flags/${current.iso}.svg`;
    choices.replaceChildren(...round.choices.map(item => {
      const button = document.createElement('button');
      button.className = 'button button-outline';
      button.textContent = item.name;
      button.onclick = () => answer(item);
      return button;
    }));
    displayMode();
  }

  modes.forEach((button, i) => button.onclick = () => {
    written = Boolean(i);
    if (!done) message.textContent = '';
    displayMode();
  });
  form.onsubmit = event => {
    event.preventDefault();
    answer(matchName(entries, input.value));
  };
  reveal.onclick = () => answer(null, true);
  next.onclick = () => {
    advance();
    if (!written) choices.firstElementChild.focus();
  };
  advance();
}
