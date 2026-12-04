import Globe from 'globe.gl';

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

  const narrow = () => container.clientWidth < 500;
  const initialView = { lat: 18, lng: 8, altitude: narrow() ? 1.85 : 1.95 };
  globe.pointOfView(initialView);
  const resize = new ResizeObserver(() => {
    if (container.clientWidth > 0) globe.width(container.clientWidth).height(container.clientHeight);
  });
  resize.observe(container);

  let highlighted;
  let pointer;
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
    const point = globe.toGlobeCoords(event.clientX - rect.left, event.clientY - rect.top);
    if (point) onGuess(point);
  });

  function placeAtCenter() {
    const point = globe.toGlobeCoords(container.clientWidth / 2, container.clientHeight / 2);
    if (point) onGuess(point);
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
    setVisible(visible) {
      if (visible) globe.resumeAnimation();
      else globe.pauseAnimation();
    },
    show({ pins, reference, countryCode, reveal }) {
      globe.htmlElementsData(reference ? [...pins, { ...reference, answer: true }] : pins);
      const current = reference ? countryCode : undefined;
      if (current !== highlighted) {
        highlighted = current;
        globe.polygonCapColor((country) => country.id === current ? '#a4d48a' : countryColor(country));
      }
      if (reference && reveal) globe.pointOfView({ ...reference, altitude: globe.pointOfView().altitude }, 750);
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
