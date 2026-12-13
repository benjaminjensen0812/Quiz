import { countryOutline } from './country-outline.js';
import { partyError, partyRpc } from '../supabase.js';
import answerNames from '../data/answer-names.json';
import { setupAnswerSuggestions } from './answer-suggestions.js';
import './rare-answer.css';
import './country-reveal.css';

let featuresPromise;
function loadFeatures() {
  featuresPromise ??= fetch('/world-countries.geojson').then(response=>{if(!response.ok)throw Error('map');return response.json();}).then(data=>data.features).catch(error=>{featuresPromise=undefined;throw error;});
  return featuresPromise;
}
export const countryRevealRound={
  title:'Landet afsløres',
  prompt:()=> 'Hvilket land er det?',
  showPlayer(details,player,guessing){const status=document.createElement('span');status.className='globe-player-status';status.textContent=guessing?(player.locked?'Svar låst':'Afventer svar'):player.correct?`${player.answer} · Rigtigt`:player.answer?`${player.answer} · Forkert`:'Intet svar';details.append(status);},
  penalty:player=>`${player.name} mistede ét liv.`,
  mount(slot,{roomId,playerId,refresh,gameHeader}){
    slot.innerHTML=`<div class="rare-layout country-reveal-layout"><div class="country-outline-stage"><svg viewBox="0 0 640 480" role="img" aria-label="Omrids af et ukendt land"><path></path></svg><p class="country-outline-loading" role="status">Indlæser omridset …</p></div><div class="card rare-panel"><div class="rare-heading"></div><p class="country-reveal-step"></p><ol class="country-reveal-clues"></ol><form class="rare-form country-reveal-form"><label for="country-reveal-answer">Skriv et land</label><div class="rare-input-row"><input id="country-reveal-answer" maxlength="64" autocomplete="off" list="country-reveal-options" required><datalist id="country-reveal-options"></datalist><button class="button button-primary">Indsend svar</button></div></form><p class="country-reveal-feedback" role="status" aria-live="polite"></p><div class="country-reveal-result" hidden><img alt="" width="96" height="64"><strong></strong></div></div></div>`;
    slot.querySelector('.rare-heading').append(gameHeader);
    const path=slot.querySelector('path'),loading=slot.querySelector('.country-outline-loading'),step=slot.querySelector('.country-reveal-step'),clues=slot.querySelector('.country-reveal-clues'),form=slot.querySelector('form'),input=slot.querySelector('input'),submit=form.querySelector('button'),feedback=slot.querySelector('.country-reveal-feedback'),result=slot.querySelector('.country-reveal-result'),flag=result.querySelector('img');
    setupAnswerSuggestions(input, answerNames.countries);
    let state,pending=false,renderedCode;
    function tick(){const me=state?.players.find(p=>p.id===playerId);const available=state?.phase==='guessing' && me?.lives>0 && !me.locked && !pending;input.disabled=!available;submit.disabled=!available || !input.value.trim();}
    input.addEventListener('input',tick);
    form.addEventListener('submit',async event=>{event.preventDefault();if(submit.disabled)return;pending=true;tick();try{await partyRpc('submit_country_reveal_answer',{p_room_id:roomId,p_round:state.round,p_step:state.step,p_answer:input.value.trim()});await refresh();}catch(error){feedback.textContent=partyError(error);}finally{pending=false;tick();}});
    return {render(next,{changedRound}){
      const previous=state;state=next;
      if(changedRound || previous?.step!==next.step){input.value='';feedback.textContent='';}
      if (renderedCode !== next.outline_code) {
        const expected = next.outline_code;
        renderedCode = expected;
        path.removeAttribute('d');
        loading.textContent = 'Indlæser omridset …';
        loading.hidden = false;
        loadFeatures().then(features => {
          if (state?.outline_code !== expected) return;
          const outline = countryOutline(features, expected);
          path.classList.toggle('is-archipelago', outline.sparse);
          path.setAttribute('d', outline.d);
          loading.hidden = true;
        }).catch(() => {
          if (state?.outline_code === expected) loading.textContent = 'Omridset kunne ikke indlæses.';
        });
      }
      step.textContent=next.phase==='guessing' ? (next.step===0?'Kun omridset · 30 sekunder':`Spor ${next.step} af 4 · 30 sekunder`) : 'Runden er slut';
      if (changedRound) clues.replaceChildren();
      for (const [index, text] of next.clues.entries()) {
        const item = clues.children[index] ?? document.createElement('li');
        if (item.textContent !== text) {
          item.textContent = text;
          item.setAttribute('aria-label', `Spor ${index + 1}: ${text}`);
        }
        if (!item.parentElement) clues.append(item);
      }
      if (next.phase !== 'guessing') feedback.textContent = '';
      else if(next.step===0)feedback.textContent='Se på omridset, før det første spor afsløres.';
      else if(next.phase==='guessing' && next.players.find(p=>p.id===playerId)?.locked)feedback.textContent='Dit svar er låst. Venter på de øvrige spillere.';
      else if(next.phase==='guessing')feedback.textContent='';
      form.hidden=next.phase!=='guessing';result.hidden=next.phase==='guessing';
      if(!result.hidden){flag.src=`/flags/${next.flag_iso}.svg`;flag.alt=`${next.answer}s flag`;result.querySelector('strong').textContent=next.answer ?? 'Landet';}
      tick();
    },tick,hide(){state=undefined;}};
  }
};
