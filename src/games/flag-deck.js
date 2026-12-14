function shuffle(items) {
  const pool = [...items];
  for (let i = pool.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [pool[i], pool[j]] = [pool[j], pool[i]];
  }
  return pool;
}

export function createFlagDeck(countries) {
  let deck = [], last;
  return () => {
    if (!deck.length) {
      deck = shuffle(countries);
      if (deck.at(-1) === last) {
        const i = Math.floor(Math.random() * (deck.length - 1));
        [deck[i], deck[deck.length - 1]] = [last, deck[i]];
      }
    }
    const country = deck.pop();
    last = country;
    const others = shuffle(countries.filter(item => item !== country)).slice(0, 3);
    return { country, choices: shuffle([country, ...others]), number: countries.length - deck.length };
  };
}
