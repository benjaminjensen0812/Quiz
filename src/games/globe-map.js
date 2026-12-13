import { mapCountryCode } from './map-country-code.js';
import Globe from 'globe.gl';
import { geoContains, geoDistance, geoInterpolate } from 'd3-geo';

let countriesPromise;

export function loadCountries() {
  countriesPromise ??= fetch('/world-countries.geojson').then(async (response) => {
    if (!response.ok) throw new Error('globe_map_unavailable');
    const data = await response.json();
    return data.features;
  }).catch((error) => {
    countriesPromise = undefined;
    throw error;
  });
  return countriesPromise;
}

export function createGlobeMap(container, countries, onGuess) {
  const globe = new Globe(container, { animateIn: false, waitForGlobeReady: false })
    .backgroundColor('rgba(0,0,0,0)')
    .atmosphereColor('#5bace0')
    .atmosphereAltitude(0.1)
    .showGraticules(true)
    .polygonsData(countries)
    .polygonCapCurvatureResolution(2.5)
    .polygonAltitude(0.01)
    .polygonSideColor(() => '#264d3e')
    .polygonStrokeColor(() => '#143b36')
    .polygonsTransitionDuration(0)
    .polygonCapColor(countryColor)
    .arcsData([])
    .arcStartLat('startLat').arcStartLng('startLng')
    .arcEndLat('endLat').arcEndLng('endLng')
    .arcColor('color').arcStroke(0.7).arcAltitude(0.04)
    .arcsTransitionDuration(0)
    .htmlElementsData([])
    .htmlElement(markerElement)
    .htmlAltitude(0.022)
    .htmlTransitionDuration(0);

  globe.globeMaterial().color.set('#2777ad');
  globe.globeMaterial().emissive.set('#0d2b4a');
  const controls = globe.controls();
  controls.enablePan = false;
  controls.minDistance = 150;
  controls.maxDistance = 410;
  controls.rotateSpeed = 0.55;

  const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)');
  const narrow = () => container.clientWidth < 500;
  const initialView = { lat: 18, lng: 8, altitude: narrow() ? 1.85 : 1.95 };
  globe.pointOfView(initialView);
  const resize = new ResizeObserver(() => {
    if (container.clientWidth > 0) globe.width(container.clientWidth).height(container.clientHeight);
  });
  resize.observe(container);

  let highlighted;
  let pointer;
  let useCountries = false;

  function guessAt(x, y) {
    const point = globe.toGlobeCoords(x, y);
    if (!point) return;
    if (!useCountries) {
      onGuess(point);
      return;
    }

    const country = countries.find((feature) => geoContains(feature, [point.lng, point.lat]));
    if (country) onGuess({ code: country.id });
  }

  container.addEventListener('pointerdown', (event) => {
    pointer = event.isPrimary && event.button === 0
      ? { id: event.pointerId, x: event.clientX, y: event.clientY }
      : null;
  });
  container.addEventListener('pointermove', (event) => {
    if (pointer && Math.hypot(event.clientX - pointer.x, event.clientY - pointer.y) > 7) pointer = null;
  });
  container.addEventListener('pointercancel', () => { pointer = null; });
  container.addEventListener('pointerup', (event) => {
    if (pointer?.id !== event.pointerId) return;
    pointer = null;
    const rect = container.getBoundingClientRect();
    guessAt(event.clientX - rect.left, event.clientY - rect.top);
  });

  function placeAtCenter() {
    guessAt(container.clientWidth / 2, container.clientHeight / 2);
  }

  container.addEventListener('keydown', (event) => {
    if (event.key === 'Enter' || event.key === ' ') {
      event.preventDefault();
      placeAtCenter();
      return;
    }

    const directions = {
      ArrowLeft: [0, -10], ArrowRight: [0, 10], ArrowUp: [10, 0], ArrowDown: [-10, 0],
    };
    const delta = directions[event.key];
    if (!Array.isArray(delta)) return;

    event.preventDefault();
    const view = globe.pointOfView();
    globe.pointOfView({
      lat: Math.max(-85, Math.min(85, view.lat + delta[0])),
      lng: view.lng + delta[1],
      altitude: view.altitude,
    }, 140);
  });

  return {
    placeAtCenter,
    focusAnswer(target) {
      globe.polygonCapColor((country) =>
        country.id === mapCountryCode(target.code) || (target.code === 'DNK' && country.id === 'GRL')
          ? '#f2ca74' : countryColor(country));
      globe.pointOfView({ lat: target.lat, lng: target.lng, altitude: 1.6 }, reducedMotion.matches ? 0 : 900);
    },
    clearAnswer() {
      globe.polygonCapColor(countryColor);
    },
    focusTop10(target) {
      globe.pointOfView({ lat: target.lat, lng: target.lng, altitude: 1.6 }, reducedMotion.matches ? 0 : 900);
    },
    showTop10(entries) {
      const colors = new Map(entries.map(entry => [mapCountryCode(entry.code), entry.color]));
      if (colors.has('DNK')) colors.set('GRL', colors.get('DNK'));
      globe.polygonCapColor(country => colors.get(country.id) ?? countryColor(country));
    },
    focusRoute(start, destination) {
      const from = [start.lng, start.lat];
      const to = [destination.lng, destination.lat];
      const [lng, lat] = geoInterpolate(from, to)(0.5);
      const distance = geoDistance(from, to);
      const altitude = Math.min(3.05, Math.max(1.8, 1.3 + distance));
      globe.pointOfView({ lat, lng, altitude }, reducedMotion.matches ? 0 : 900);
    },
    showRoute(steps, destination) {
      const colors = new Map(steps.map((step) => [step.code, step.color]));
      colors.set(destination.code, '#f2ca74');
      colors.set(steps[0].code, '#83cf9d');
      if (colors.has('DNK')) colors.set('GRL', colors.get('DNK'));
      globe.polygonCapColor((country) => colors.get(country.id) ?? countryColor(country));
      globe.arcsData(steps.slice(1).map((step, index) => ({
        startLat: steps[index].lat, startLng: steps[index].lng,
        endLat: step.lat, endLng: step.lng, color: step.color,
      })));
    },
    setVisible(visible) {
      if (visible) globe.resumeAnimation();
      else globe.pauseAnimation();
    },
    show({ pins, reference, countryCode, reveal, countrySelection, selected, incorrect = [] }) {
      useCountries = Boolean(countrySelection);
      globe.htmlElementsData(useCountries ? [] : reference ? [...pins, { ...reference, answer: true }] : pins);
      const current = reference ? countryCode : undefined;
      const signature = [current, selected, ...incorrect].join('/');
      if (signature !== highlighted) {
        highlighted = signature;
        globe.polygonCapColor((country) => {
          if (country.id === current) return '#a4d48a';
          if (country.id === selected) return '#f2ca74';
          if (incorrect.includes(country.id)) return '#cc8280';
          return countryColor(country);
        });
      }
      if (reference && reveal) globe.pointOfView({ ...reference, altitude: globe.pointOfView().altitude }, reducedMotion.matches ? 0 : 750);
    },
  };
}

function countryColor(country) {
  const greens = ['#569763', '#609f6b', '#64a36e', '#599869', '#6aa671'];
  return greens[(country.id.charCodeAt(0) + country.id.charCodeAt(1) + country.id.charCodeAt(2)) % greens.length];
}

function markerElement(marker) {
  const markerEl = document.createElement('span');
  markerEl.className = marker.answer ? 'globe-answer-pin' : 'globe-guess-pin';
  markerEl.style.pointerEvents = 'none';
  markerEl.setAttribute('aria-hidden', 'true');
  const label = document.createElement('span');
  label.textContent = marker.answer ? 'Facit' : marker.number;
  markerEl.append(label);
  return markerEl;
}
