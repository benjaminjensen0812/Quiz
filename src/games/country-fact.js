import flags from '../data/flag-countries.json';
import capitals from '../data/name-all-capitals.json';
import targets from '../data/answer-targets.json';
import { mapCountryCode } from './map-country-code.js';

const capitalNames = new Map(capitals.map(c => [c.code, c.name]));
const facts = new Map(flags.map(({ code, iso }) => [
  mapCountryCode(code), { iso, capital: capitalNames.get(code) }
]));

// Context returns the Danish name, while Find landet also supplies the map ID.
export function showCountryFact(container, name, code = targets[name]?.code) {
  const fact = name && facts.get(mapCountryCode(code));
  container.hidden = !fact;
  if (!fact) {
    container.replaceChildren();
    return;
  }
  const flag = document.createElement('img');
  flag.src = `/flags/${fact.iso}.svg`;
  flag.alt = `Flag for ${name}`;
  container.replaceChildren(flag, `Hovedstad · ${fact.capital}`);
}
