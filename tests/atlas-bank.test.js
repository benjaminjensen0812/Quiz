import { strict as assert } from 'node:assert';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import { countryOutline } from '../src/games/country-outline.js';
import { mapCountryCode } from '../src/games/map-country-code.js';
import { shortestPath } from '../src/games/shortest-path.js';

const read = file => readFileSync(new URL('../' + file, import.meta.url), 'utf8');
const data = name => JSON.parse(read('src/data/' + name + '.json'));
const countries = data('name-all-countries');

test('Alle 195 lande har et flag, et læsbart omrids og fire spor', () => {
  const { features } = JSON.parse(read('public/world-countries.geojson'));
  const flags = data('flag-countries');
  const questions = data('country-reveal-questions').countries;
  const capitals = data('name-all-capitals');
  const targets = data('answer-targets');
  const targetCodes = new Set(Object.values(targets).map(t => mapCountryCode(t.code)));
  assert.equal(new Set(countries.map(c => c.code)).size, 195);
  assert.equal(questions.length, 195);
  assert.equal(flags.length, 195);
  for (const { code, iso } of countries) {
    const question = questions.find(c => c.code === code);
    assert.equal(question.iso, iso.toLowerCase(), code);
    assert.equal(flags.find(f => f.code === code).iso, question.iso);
    assert.match(read('public/flags/' + question.iso + '.svg'), /<svg\b/);
    assert.equal(question.clues.length, 4);
    assert.equal(new Set(question.clues).size, 4);
    assert.ok(targetCodes.has(mapCountryCode(code)), code);
    const outline = countryOutline(features, code);
    assert.match(outline.d, /^M/, code);
    assert.doesNotMatch(outline.d, /NaN|Infinity/, code);
    if (code === 'FJI') assert.equal(outline.sparse, false);
    if (code === 'KIR') assert.equal(outline.sparse, true);
    if (questions.indexOf(question) >= 120) {
      assert.equal(question.clues[3].at(-1), capitals.find(c => c.code === code).name[0]);
    }
  }
});

test('Hvert bræt har fire forskellige grupper og 16 forskellige lande', () => {
  const { groups, boards } = data('geoconnections');
  const known = new Set(countries.map(c => c.code));
  assert.equal(new Set(groups.map(g => g.id)).size, groups.length);
  assert.equal(new Set(boards.map(b => b.toSorted().join())).size, boards.length);
  for (const board of boards) {
    assert.equal(board.length, 4);
    const codes = board.flatMap(id => {
      const group = groups.find(g => g.id === id);
      assert.equal(group.countries.length, 4);
      return group.countries.map(c => c.code);
    });
    assert.equal(new Set(codes).size, 16);
    for (const code of codes) assert.ok(known.has(code), code);
  }
});

test('Nye ruter fra Europas mikrostater bruger kun landegrænser', () => {
  for (const [from, to, via] of [
    ['AND', 'PRT', 'ESP'], ['LIE', 'HUN', 'AUT'], ['MCO', 'BEL', 'FRA'],
    ['SMR', 'SVN', 'ITA'], ['VAT', 'CHE', 'ITA']
  ]) assert.deepEqual(shortestPath(from, to), [from, via, to]);
});

test('Hvert nyt dartmål kan nås til 95–100 % med to lande i området', () => {
  const { countries, goals } = data('geography-dart-data');
  const ids = new Set(goals.map(g => g.region + ':' + g.target));
  assert.equal(ids.size, goals.length);
  const sql = read('supabase/migrations/20261212102000_dart_pairs.sql');
  const added = [...sql.matchAll(/\('([A-Z]+)',(\d+)\)/g)];
  assert.equal(added.length, 424);
  for (const [, region, target] of added) {
    const allowed = countries.filter(c => region === 'WORLD' || c.region === region);
    assert.ok(ids.has(region + ':' + target));
    assert.ok(allowed.some(a => allowed.some(b => {
      const sum = a.population + b.population;
      return a.code !== b.code && sum <= Number(target) && sum * 100 >= Number(target) * 95;
    })), region + ':' + target);
  }
});
