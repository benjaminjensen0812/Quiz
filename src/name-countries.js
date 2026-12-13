import './styles.css';
import './name-countries.css';
import { geoNaturalEarth1, geoPath } from 'd3-geo';
import countries from './data/name-all-countries.json';
import capitals from './data/name-all-capitals.json';

const regions = { EU: 'Europa', AF: 'Afrika', AS: 'Asien', NA: 'Nordamerika', SA: 'Sydamerika', OC: 'Oceanien' };
const displayNames = new Intl.DisplayNames(['da'], { type: 'region' });
const isCapitals = document.body.dataset.game === 'capitals';
const capitalByCountry = new Map(capitals.map(capital => [capital.code, capital]));
const entries = countries.map(country => {
  const countryName = ['COG', 'COD'].includes(country.code) ? country.aliases[0] : displayNames.of(country.iso) || country.aliases[0];
  const capital = capitalByCountry.get(country.code);
  return isCapitals ? { ...country, countryName, name: capital.name, aliases: capital.aliases } : { ...country, name: countryName };
});
const $ = selector => document.querySelector(selector);
const options = $('#region-options'), regionsField = $('#regions'), guess = $('#guess'), form = $('#guess-form'), submit = form.querySelector('button'), status = $('#status'), score = $('#score'), elapsed = $('#elapsed'), start = $('#start'), giveUp = $('#give-up'), groups = $('#country-groups'), description = $('#results-description'), map = $('#world-map'), message = $('#map-message');
let selected = [], found = new Set(), active = false, resultsRevealed = false, startedAt = 0, timer, paths = new Map(), projection, mapLayer, scale = 1, translate = [0, 0], messageTimer;

for (const [code, name] of Object.entries(regions)) {
  const label = document.createElement('label');
  const checkbox = document.createElement('input'); checkbox.type = 'checkbox'; checkbox.value = code; checkbox.checked = true;
  label.append(checkbox, document.createTextNode(name)); options.append(label);
}
function normalize(value) {
  return value.toLocaleLowerCase('da').normalize('NFKD').replace(/[\u0300-\u036f]/g, '').replace(/æ/g, 'ae').replace(/ø/g, 'oe').replace(/å/g, 'aa').replace(/[^a-z0-9]/g, '');
}
function distance(a, b) {
  const rows = Array.from({ length: a.length + 1 }, () => Array(b.length + 1).fill(0));
  for (let i=0;i<=a.length;i++) rows[i][0]=i;
  for (let j=0;j<=b.length;j++) rows[0][j]=j;
  for (let i=1;i<=a.length;i++) for (let j=1;j<=b.length;j++) {
    rows[i][j]=Math.min(rows[i-1][j]+1,rows[i][j-1]+1,rows[i-1][j-1]+(a[i-1]===b[j-1]?0:1));
    if (i>1 && j>1 && a[i-1]===b[j-2] && a[i-2]===b[j-1]) rows[i][j]=Math.min(rows[i][j],rows[i-2][j-2]+1);
  }
  return rows[a.length][b.length];
}
function match(value) {
  const input = normalize(value); if (!input) return null;
  const exact = entries.filter(c => [c.name, ...c.aliases].some(name => normalize(name)===input));
  if (exact.length===1) return exact[0];
  if (exact.length || input.length<5) return null;
  const similar = entries.filter(c => [c.name,...c.aliases].some(name => distance(normalize(name),input)===1));
  return similar.length===1 ? similar[0] : null;
}
function timeText(seconds) { return `${String(Math.floor(seconds/60)).padStart(2,'0')}:${String(seconds%60).padStart(2,'0')}`; }
function drawTime() { if (active) elapsed.textContent=timeText(Math.floor((Date.now()-startedAt)/1000)); }
function chosenRegions() { return [...options.querySelectorAll('input:checked')].map(input=>input.value); }
function setTransform() { mapLayer?.setAttribute('transform',`translate(${translate[0]} ${translate[1]}) scale(${scale})`); }
function resetView() { scale=1; translate=[0,0]; setTransform(); }
function showMessage(text) { message.textContent=text; message.classList.remove('show'); void message.offsetWidth; message.classList.add('show'); clearTimeout(messageTimer); messageTimer=setTimeout(()=>message.classList.remove('show'),2200); }
function focusCountry(country) {
  const node=paths.get(country.code);
  if (!node) return;
  const box=node.getBBox(); const x=box.x+box.width/2, y=box.y+box.height/2;
  scale=2.2; translate=[480-x*scale,250-y*scale]; setTransform();
}
function updateMap() {
  for (const [code,path] of paths) {
    path.classList.toggle('is-found',found.has(code));
    path.classList.toggle('is-missed',resultsRevealed && selected.some(c=>c.code===code) && !found.has(code));
  }
}
function updateResults(reveal=false) {
  resultsRevealed=reveal;
  groups.replaceChildren();
  groups.style.setProperty('--country-columns', Math.max(1, chosenRegions().length));
  for (const [code,name] of Object.entries(regions)) {
    const regionCountries=selected.filter(c=>c.region===code); if (!regionCountries.length) continue;
    const group=document.createElement('section'), heading=document.createElement('h3'), list=document.createElement('ul');
    const remaining=regionCountries.filter(c=>!found.has(c.code)).length;
    heading.textContent=`${name} · ${remaining} mangler`;
    for (const country of regionCountries.toSorted((a,b)=>a.name.localeCompare(b.name,'da'))) {
      const item=document.createElement('li'); item.className=found.has(country.code)?'is-found':reveal?'is-missed':'is-hidden';
      if (found.has(country.code)||reveal) item.textContent=isCapitals ? `${country.name} · ${country.countryName}` : country.name;
      else item.setAttribute('aria-label',isCapitals ? 'Hovedstad ikke fundet endnu' : 'Land ikke fundet endnu');
      list.append(item);
    }
    group.append(heading,list); groups.append(group);
  }
  score.textContent=`${found.size} / ${selected.length}`;
  description.textContent=reveal ? (isCapitals ? 'De grønne hovedstæder fandt du. De røde nåede du ikke.' : 'De grønne lande fandt du. De røde nåede du ikke.') : (isCapitals ? 'Hver tom plads er en hovedstad, du mangler at finde.' : 'Hver tom plads er et land, du mangler at finde.');
  updateMap();
}
function finish(completed=false) {
  if (!active) return; drawTime(); active=false; clearInterval(timer); guess.disabled=true; submit.disabled=true; regionsField.disabled=false; start.hidden=false; start.textContent='Nyt spil'; giveUp.hidden=true;
  status.textContent=completed ? `Flot! Du fandt alle ${selected.length} ${isCapitals ? 'hovedstæder' : 'lande'}.` : `Du fandt ${found.size} af ${selected.length} ${isCapitals ? 'hovedstæder' : 'lande'}.`; updateResults(true);
}
options.addEventListener('change',()=>{
  if (active) return;
  selected=entries.filter(c=>chosenRegions().includes(c.region));
  found=new Set(); elapsed.textContent='00:00'; guess.value='';
  status.textContent=selected.length ? 'Vælg verdensdele og start spillet.' : 'Vælg mindst én verdensdel.';
  resetView(); updateResults();
});
selected=entries.filter(c=>chosenRegions().includes(c.region));
updateResults();
start.addEventListener('click',()=>{
  const chosen=chosenRegions(); if (!chosen.length) {status.textContent='Vælg mindst én verdensdel.';return;}
  selected=entries.filter(c=>chosen.includes(c.region)); found=new Set(); active=true; startedAt=Date.now(); elapsed.textContent='00:00'; regionsField.disabled=true; start.hidden=true; giveUp.hidden=false; guess.disabled=false; submit.disabled=false; guess.value=''; status.textContent=isCapitals ? 'Spillet er i gang. Skriv en hovedstad og tryk Enter.' : 'Spillet er i gang. Skriv et land og tryk Enter.'; resetView(); updateResults(); guess.focus(); clearInterval(timer); timer=setInterval(drawTime,1000);
});
giveUp.addEventListener('click',()=>finish());
form.addEventListener('submit',event=>{
  event.preventDefault(); if (!active) return; const text=guess.value.trim(); if (!text) return;
  const country=match(text);
  if (!country) {status.textContent=isCapitals ? 'Hovedstaden blev ikke genkendt. Prøv igen.' : 'Landet blev ikke genkendt. Prøv igen.';return;}
  if (!selected.some(c=>c.code===country.code)) {status.textContent=`${country.name} er ikke i de valgte verdensdele.`;return;}
  if (found.has(country.code)) {status.textContent=`${country.name} har du allerede fundet.`;return;}
  found.add(country.code); guess.value=''; status.textContent=`Rigtigt: ${country.name}!`; showMessage(country.name); updateResults(); focusCountry(country); if (found.size===selected.length) finish(true);
});
$('#zoom-in').addEventListener('click',()=>{scale=Math.min(5,scale*1.35);translate=[480-480*scale,250-250*scale];setTransform();});
$('#zoom-out').addEventListener('click',()=>{scale=Math.max(1,scale/1.35);translate=[480-480*scale,250-250*scale];setTransform();});
$('#zoom-reset').addEventListener('click',resetView);
fetch('/world-countries.geojson').then(response=>{if(!response.ok)throw Error();return response.json();}).then(data=>{
  projection=geoNaturalEarth1().fitExtent([[12,12],[948,488]],data); const path=geoPath(projection); const ns='http://www.w3.org/2000/svg'; mapLayer=document.createElementNS(ns,'g');
  for (const feature of data.features) {const node=document.createElementNS(ns,'path'); let code=feature.id==='SDS'?'SSD':feature.id==='PSX'?'PSE':feature.id==='GRL'?'DNK':feature.id; node.setAttribute('d',path(feature)); node.classList.add('country-shape'); node.dataset.code=code; mapLayer.append(node); if (!paths.has(code)||feature.id!=='GRL') paths.set(code,node);}
  map.append(mapLayer); updateMap();
}).catch(()=>{message.textContent='Kortet kunne ikke indlæses. Du kan stadig spille.';message.classList.add('show');});
