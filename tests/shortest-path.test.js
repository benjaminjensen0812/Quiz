import { strict as assert } from 'node:assert';
import { test } from 'node:test';
import { bordersCountry, isShortestRouteStep, shortestPath } from '../src/games/shortest-path.js';

test('oversøiske landegrænser tæller og havet forbinder ikke lande', () => {
  assert.deepEqual(shortestPath('DNK', 'CAN'), ['DNK', 'CAN']);
  assert.deepEqual(shortestPath('FRA', 'BRA'), ['FRA', 'BRA']);
  assert.deepEqual(shortestPath('FRA', 'SUR'), ['FRA', 'SUR']);
  assert.equal(bordersCountry('DNK', 'SWE'), false);
  assert.equal(shortestPath('DNK', 'JPN'), null);
});

test('alle optimale næste lande accepteres, men omveje og gentagelser afvises', () => {
  assert.equal(isShortestRouteStep(['FRA'], 'BEL', 'NLD'), true);
  assert.equal(isShortestRouteStep(['FRA'], 'DEU', 'NLD'), true);
  assert.equal(isShortestRouteStep(['FRA'], 'ESP', 'NLD'), false);
  assert.equal(isShortestRouteStep(['FRA', 'BEL'], 'FRA', 'NLD'), false);
  assert.equal(isShortestRouteStep(['FRA'], 'DNK', 'NLD'), false);
  assert.equal(isShortestRouteStep([], 'BEL', 'DEU'), false);
});
