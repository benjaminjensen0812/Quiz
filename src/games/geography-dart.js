import { partyError, partyRpc } from '../supabase.js';
import answerNames from '../data/answer-names.json';
import { setupAnswerSuggestions } from './answer-suggestions.js';
import './rare-answer.css';
import './geography-dart.css';

const regions = { WORLD: 'hele verden', AF: 'Afrika', AS: 'Asien', EU: 'Europa', NA: 'Nordamerika', SA: 'Sydamerika', OC: 'Oceanien' };
const number = new Intl.NumberFormat('da-DK');

export const geographyDartRound = {
  title: 'Geografidart',
  prompt: state => `Ram ${number.format(state.target)} indbyggere med lande fra ${regions[state.region]}.`,
  showPlayer(details, player, guessing) {
    const status = document.createElement('span'); status.className = 'globe-player-status';
    status.textContent = guessing ? (player.locked ? 'Færdig' : 'Vælger lande') : player.bust ? 'Over målet' : player.picks?.length ? `${number.format(player.sum)} indbyggere` : 'Intet svar';
    details.append(status);
  },
  penalty: player => `${player.name} mistede ét liv.`,
  mount(slot, { roomId, playerId, refresh, gameHeader }) {
    slot.innerHTML = `<section class="card dart-panel"><div class="rare-heading"></div><p class="dart-mode"></p><p class="dart-instructions">Vælg lande, og kom så tæt på målet som muligt uden at gå over.</p><form class="rare-form dart-form"><label for="dart-answer">Tilføj et land</label><div class="rare-input-row"><input id="dart-answer" list="dart-names" autocomplete="off" maxlength="64" required><datalist id="dart-names"></datalist><button class="button button-primary">Tilføj</button></div></form><p class="dart-feedback" role="status" aria-live="polite"></p><div class="dart-own"></div><button type="button" class="button button-primary dart-lock">Lås svar</button><div class="dart-results"></div><section class="dart-progress" aria-label="Din afstand til målet" hidden><div class="dart-progress-heading"><span>Din fremgang</span><strong class="dart-progress-remaining"></strong></div><div class="dart-progress-track" role="progressbar" aria-label="Indbyggere mod målet" aria-valuemin="0"><div class="dart-progress-fill"></div><span class="dart-progress-marker" aria-hidden="true"></span></div><div class="dart-progress-labels"><span class="dart-progress-current"></span><span class="dart-progress-target"></span></div></section></section>`;
    slot.querySelector('.rare-heading').append(gameHeader);
    const form=slot.querySelector('form'), input=slot.querySelector('input'), add=form.querySelector('button'), lock=slot.querySelector('.dart-lock'), feedback=slot.querySelector('.dart-feedback'), own=slot.querySelector('.dart-own'), results=slot.querySelector('.dart-results');
    const progress=slot.querySelector('.dart-progress'), track=slot.querySelector('.dart-progress-track'), fill=slot.querySelector('.dart-progress-fill'), remaining=slot.querySelector('.dart-progress-remaining'), current=slot.querySelector('.dart-progress-current'), target=slot.querySelector('.dart-progress-target');
    setupAnswerSuggestions(input, answerNames.countries);
    let state, pending=false;
    const me=()=>state?.players.find(p=>p.id===playerId);
    function tick(){const available=state?.phase==='guessing' && me()?.lives>0 && !me()?.locked && !pending;input.disabled=!available;add.disabled=!available||!input.value.trim();lock.disabled=!available;}
    input.addEventListener('input',tick);
    async function action(p_action,p_answer=null){pending=true;tick();feedback.textContent='';try{await partyRpc('change_geography_dart',{p_room_id:roomId,p_round:state.round,p_action,p_answer});if(p_action==='add')input.value='';await refresh();}catch(error){feedback.textContent=partyError(error);}finally{pending=false;tick();}}
    form.addEventListener('submit',event=>{event.preventDefault();if(!add.disabled)action('add',input.value.trim());});
    lock.addEventListener('click',()=>{if(!lock.disabled)action('lock');});
    function makePicks(player, editable){const ul=document.createElement('ul');ul.className='dart-picks';for(const pick of player.picks ?? []){const li=document.createElement('li');const name=document.createElement('span');name.textContent=pick.name+(pick.population!=null?` · ${number.format(pick.population)} indbyggere`:'');li.append(name);if(editable){const button=document.createElement('button');button.type='button';button.className='button button-outline';button.textContent='Fjern';button.addEventListener('click',()=>action('remove',pick.name));li.append(button);}ul.append(li);}return ul;}
    return {render(next,{changedRound}){state=next;if(changedRound){input.value='';feedback.textContent='';}const player=me(), playing=next.phase==='guessing';slot.querySelector('.dart-mode').textContent=next.blind?'Blind dart':'Åben dart';form.hidden=!playing||!player||player.locked;lock.hidden=!playing||!player||player.locked;own.replaceChildren();results.replaceChildren();
      if(playing && player){const label=document.createElement('h3');label.textContent='Dine lande';own.append(label,makePicks(player,!player.locked));const summary=document.createElement('p');summary.className='dart-summary';summary.textContent=player.bust?'Over målet':player.locked?'Dit svar er låst.':'';own.append(summary);}
      if(!playing){for(const p of next.players){if(!p.picks)continue;const section=document.createElement('section'),title=document.createElement('h3'),summary=document.createElement('p');title.textContent=p.name;summary.textContent=p.bust?`Over målet · ${number.format(p.sum)} indbyggere · ${number.format(p.sum-next.target)} over`:p.picks.length?`${number.format(p.sum)} indbyggere · ${number.format(next.target-p.sum)} fra målet`:'Intet svar';section.append(title,summary,makePicks(p,false));results.append(section);}}
      progress.hidden = !player || (playing && (next.blind || player.bust)) || player.sum == null;
      if(!progress.hidden){const sum=player.sum, difference=next.target-sum, pct=Math.min(100,Math.max(0,100*sum/next.target));progress.classList.toggle('is-over',difference<0);remaining.textContent=difference<0?`${number.format(-difference)} over målet`:difference===0?'Målet er ramt!':`${number.format(difference)} mangler`;current.textContent=`${number.format(sum)} indbyggere`;target.textContent=`Mål: ${number.format(next.target)}`;track.setAttribute('aria-valuemax',String(next.target));track.setAttribute('aria-valuenow',String(Math.min(sum,next.target)));track.setAttribute('aria-valuetext',`${number.format(sum)} indbyggere. ${remaining.textContent}`);fill.style.width=`${pct}%`;}
      tick();},tick,hide(){state=undefined;}};
  }
};
