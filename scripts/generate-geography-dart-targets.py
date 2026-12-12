"""Regenerate Geografidart targets from the checked-in 2023 population snapshot.

Each target is rounded upwards from a witnessed sum of at least two countries;
therefore every output has a solution between 95% and 100% of the target.
"""
from itertools import combinations
import json
import random
from pathlib import Path

DATA = Path(__file__).resolve().parents[1] / 'src/data/geography-dart-data.json'
REGIONS = ('WORLD', 'AF', 'AS', 'EU', 'NA', 'SA', 'OC')
MIN_TARGET, MAX_TARGET = 10_000_000, 4_000_000_000


def main():
    data = json.loads(DATA.read_text())
    rng = random.Random(61026)
    results = []
    for region in REGIONS:
        group = [c for c in data['countries'] if region == 'WORLD' or c['region'] == region]
        goals = set()
        for _ in range(16_000):
            selection = rng.sample(group, rng.randint(2, min(len(group), 16)))
            total = sum(country['population'] for country in selection)
            if total < 9_500_000 or total > MAX_TARGET:
                continue
            step = 1_000_000 if total < 100_000_000 else 5_000_000 if total < 500_000_000 else 50_000_000
            target = ((total + step - 1) // step) * step
            if MIN_TARGET <= target <= MAX_TARGET and total * 100 >= target * 95:
                goals.add(target)
        largest = sorted(group, key=lambda country: -country['population'])
        for size in range(2, len(group) + 1):
            total = sum(country['population'] for country in largest[:size])
            target = ((total + 49_999_999) // 50_000_000) * 50_000_000
            if MIN_TARGET <= target <= MAX_TARGET and total * 100 >= target * 95:
                goals.add(target)
        # Additional round millions between the original 5/50-million steps.
        # Every new target has a concrete pair, also in smaller regions.
        for first, second in combinations(group, 2):
            total = first['population'] + second['population']
            step = 1_000_000 if total < 300_000_000 else 10_000_000
            target = ((total + step - 1) // step) * step
            if MIN_TARGET <= target <= MAX_TARGET and total * 100 >= target * 95:
                goals.add(target)
        results.extend({'region': region, 'target': target} for target in sorted(goals))
    data['goals'] = results
    DATA.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n')
    print(f'{len(results)} mål genereret; opdatér derefter migrationens dart_targets.')


if __name__ == '__main__':
    main()
