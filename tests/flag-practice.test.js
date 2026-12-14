import test from 'node:test';
import assert from 'node:assert/strict';
import { existsSync } from 'node:fs';
import { createFlagDeck } from '../src/games/flag-deck.js';
import { countryLabel, matchName } from '../src/games/name-match.js';
import countries from '../src/data/name-all-countries.json' with { type: 'json' };
import flags from '../src/data/flag-countries.json' with { type: 'json' };

const entries = countries.map(country => ({ ...country, name: countryLabel(country) }));

test('Alle flag har et entydigt dansk svar og en lokal fil', () => {
  for (const { code, iso } of flags) {
    assert.ok(existsSync(new URL('../public/flags/' + iso + '.svg', import.meta.url)));
    const entry = entries.find(c => c.code === code);
    assert.equal(matchName(entries, entry.name)?.code, code, entry.name);
  }
  for (const alias of ['USA', '  united   STATES ', 'De Forenede Stater']) {
    assert.equal(matchName(entries, alias)?.code, 'USA');
  }
  assert.equal(matchName(entries, 'Danmakr')?.code, 'DNK');
});

test('Hver blanding viser alle flag én gang og fire unikke valg med facit', () => {
  const draw = createFlagDeck(flags);
  let previous;
  for (let cycle = 0; cycle < 3; cycle++) {
    const seen = new Set();
    for (let n = 1; n <= flags.length; n++) {
      const { country, choices, number } = draw();
      assert.equal(number, n);
      assert.notEqual(country.code, previous);
      previous = country.code;
      seen.add(country.code);
      assert.equal(new Set(choices.map(c => c.code)).size, 4);
      assert.ok(choices.includes(country));
    }
    assert.equal(seen.size, flags.length);
  }
});
