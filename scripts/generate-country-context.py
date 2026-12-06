"""Build country context from Natural Earth, CLDR 47 and Beck et al. (2023).

Usage: PYTHONPATH=<offline GIS libraries> python3 scripts/generate-country-context.py
       <natural-earth-countries.geojson> <koppen-1991-2020-0p01.tif> <cldr-supplementalData.xml>

Climate is the share of classified 1 km land pixels in each of Köppen-Geiger's
five main groups, weighted by latitude. Zero-pixel countries are unknown.
"""
import collections
import json
import math
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

import numpy as np
import rasterio
from rasterio.features import geometry_mask
from rasterio.windows import Window, from_bounds, transform as window_transform
from shapely.geometry import box, mapping, shape
from shapely.ops import unary_union

ROOT = Path(__file__).resolve().parents[1]
source, raster_path, cldr_path = sys.argv[1:]
countries = json.loads((ROOT / 'src/data/name-all-countries.json').read_text())
features = json.loads(Path(source).read_text())['features']
shapes = collections.defaultdict(list)
for feature in features:
    code = feature['properties'].get('ISO_A3_EH')
    if code and code != '-99':
        shapes[code].append(shape(feature['geometry']))
cldr = ET.parse(cldr_path).getroot()
zones = ('tropisk', 'tørt', 'tempereret', 'koldt', 'polart')
result = []
with rasterio.open(raster_path) as raster:
    for index, country in enumerate(countries, 1):
        code = country['code']
        territory = cldr.find(".//territoryInfo/territory[@type='%s']" % country['iso'])
        languages = [] if territory is None else sorted({node.get('type').split('_')[0] for node in territory.findall('languagePopulation') if node.get('officialStatus') == 'official'})
        geom = unary_union(shapes[code]) if shapes[code] else None
        sums = np.zeros(5, dtype=np.float64)
        if geom and not geom.is_empty:
            left, bottom, right, top = geom.bounds
            window = from_bounds(max(-180, left), max(-90, bottom), min(180, right), min(90, top), raster.transform).round_offsets().round_lengths()
            row0, col0 = max(0, int(window.row_off)), max(0, int(window.col_off))
            row1 = min(raster.height, int(window.row_off + window.height) + 1)
            col1 = min(raster.width, int(window.col_off + window.width) + 1)
            for row in range(row0, row1, 1024):
                for col in range(col0, col1, 1024):
                    win = Window(col, row, min(1024, col1-col), min(1024, row1-row))
                    transform = window_transform(win, raster.transform)
                    x0, y0 = transform * (0, 0)
                    x1, y1 = transform * (win.width, win.height)
                    if not geom.intersects(box(x0, y1, x1, y0)):
                        continue
                    pixels = raster.read(1, window=win)
                    inside = geometry_mask([mapping(geom)], out_shape=pixels.shape, transform=transform, invert=True)
                    latitudes = 90 - (np.arange(row, row + int(win.height)) + .5) * .01
                    weights = np.cos(np.deg2rad(latitudes))[:, None]
                    for group, (low, high) in enumerate(((1,3),(4,7),(8,16),(17,28),(29,30))):
                        sums[group] += float(np.sum(inside * (pixels >= low) * (pixels <= high) * weights))
        total = float(sums.sum())
        shares = None if not total else {zones[i]: round(float(v / total), 9) for i, v in enumerate(sums)}
        result.append({'code':code,'region':country['region'],'languages':languages,'climate_shares':shares})
        if index % 20 == 0: print(f'{index}/{len(countries)} lande behandlet', flush=True)
output = {'sources': {
    'climate':'Beck et al. (2023), Köppen-Geiger 1991–2020, 0.01°, DOI 10.1038/s41597-023-02549-6',
    'climate_raster_sha256':'c6dc9d74075a41d100f0633bacc1cb21f0af676108b197bf3a75d1222d8b1d7d',
    'boundaries':'Natural Earth Admin 0 Countries 1:10m, commit ca96624a56bd078437bca8184e78163e5039ad19',
    'boundaries_sha256':'239eec57ac17f100a11e2536cffc56752c318b50ae765b0918ff7aab4ce8f255',
    'languages':'Unicode CLDR release 47, supplementalData.xml, officialStatus=official',
    'languages_sha256':'3fb813039e4ab5041afc78c27fe35704b48e114513f008722e3e366473ed10b4',
    'threshold':0.05},'countries':result}
(ROOT / 'src/data/country-context.json').write_text(json.dumps(output,ensure_ascii=False,indent=2)+'\n')
print('Mangler klimadata:', [c['code'] for c in result if c['climate_shares'] is None], flush=True)
print('Ingen registreret nationalt officielt sprog i CLDR:', [c['code'] for c in result if not c['languages']], flush=True)
