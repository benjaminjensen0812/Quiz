import borders from '../data/land-borders.json' with { type: 'json' };

const neighbours = new Map();
for (const [first, second] of borders) {
  if (!neighbours.has(first)) neighbours.set(first, []);
  if (!neighbours.has(second)) neighbours.set(second, []);
  neighbours.get(first).push(second);
  neighbours.get(second).push(first);
}

export function shortestPath(start, destination) {
  if (!neighbours.has(start) || !neighbours.has(destination)) return null;
  const previous = new Map([[start, null]]);
  const queue = [start];
  for (let position = 0; position < queue.length; position += 1) {
    const country = queue[position];
    if (country === destination) {
      const route = [];
      for (let step = destination; step !== null; step = previous.get(step)) route.push(step);
      return route.reverse();
    }
    for (const neighbour of neighbours.get(country)) {
      if (!previous.has(neighbour)) {
        previous.set(neighbour, country);
        queue.push(neighbour);
      }
    }
  }
  return null;
}

export function bordersCountry(first, second) {
  return neighbours.get(first)?.includes(second) ?? false;
}

export function isShortestRouteStep(route, candidate, destination) {
  if (!route.length || route.includes(candidate)) return false;
  if (!bordersCountry(route[route.length - 1], candidate)) return false;

  const optimal = shortestPath(route[0], destination);
  const remaining = shortestPath(candidate, destination);
  return Boolean(optimal && remaining && route.length + remaining.length === optimal.length);
}
