import { geoCentroid, geoMercator, geoPath } from 'd3-geo';
import palestine from '../data/pse-outline.json' with { type: 'json' };
import { mapCountryCode } from './map-country-code.js';

export function countryOutline(features, code) {
  // The simplified globe polygon omits Gaza. Use both polygons from
  // Natural Earth 1:10m for the silhouette without changing globe hit testing.
  const shape = code === 'PSE' ? palestine : features.find(f => f.id === mapCountryCode(code));
  if (!shape) throw new Error('Omridset mangler.');

  // Move the seam away from the islands before fitting the entire country.
  const [longitude] = geoCentroid(shape);
  const projection = geoMercator().rotate([-longitude, 0]).fitExtent([[32, 32], [608, 448]], shape);
  const path = geoPath(projection);
  return { d: path(shape), sparse: path.area(shape) < 2500 };
}
