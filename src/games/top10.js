import { partyError, partyRpc } from '../supabase.js';
import answerNames from '../data/answer-names.json';
import { setupAnswerSuggestions } from './answer-suggestions.js';
import './rare-answer.css';

const colors = ['#7cbbe4', '#ef917b'];
export const top10Round = {
  title: 'Geografi Top 10',
  prompt: (state) => state.question,
  showPlayer(details, player, guessing, state) {
    const status = document.createElement('span');
    status.className = 'globe-player-status';
    status.textContent = state.solo ? `${player.points ?? 0} point` : `${guessing && state.turn_player === player.id ? 'Har turen · ' : ''}${player.points ?? 0} point · ${player.errors >= 3 ? 'Færdig med runden' : `${player.errors} fejl`}`;
    details.append(status);
  },
  penalty: (player) => `${player.name} mistede ét liv.`,
  mount(slot, { roomId, playerId, refresh, gameHeader, solo, onAnimationChange }) {
    slot.innerHTML = `<div class="rare-layout"><div class="globe-stage rare-globe-stage"><div class="globe-surface" tabindex="0" role="region" aria-label="Interaktiv globus"></div><p class="globe-loading" role="status">Indlæser globussen …</p></div><div class="card rare-panel top10-panel"><button type="button" class="top10-sound" aria-label="Slå lyd fra" title="Slå lyd fra" aria-pressed="true"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M4 13v-1a8 8 0 0 1 16 0v1"/><rect x="3" y="12" width="4" height="7" rx="2"/><rect x="17" y="12" width="4" height="7" rx="2"/><path class="top10-sound-slash" d="M4 4l16 16"/></svg></button><div class="rare-heading"></div><p class="top10-turn" role="status"></p><form class="rare-form"><label for="top10-answer" class="top10-answer-label">Skriv dit svar</label><div class="rare-input-row"><div class="top10-answer-fields"><div class="top10-answer-field"><input id="top10-answer" maxlength="140" autocomplete="off" list="top10-suggestions" required><datalist id="top10-suggestions"></datalist></div><div class="top10-answer-field top10-second-field" hidden><label for="top10-answer-second">Land 2</label><input id="top10-answer-second" maxlength="64" autocomplete="off" list="top10-second-suggestions"><datalist id="top10-second-suggestions"></datalist></div></div><button class="button button-primary">Indsend</button></div></form><p class="top10-feedback" role="status"></p><button type="button" class="button button-outline top10-reveal" hidden>Vis facit</button><ol class="top10-list"></ol><p class="top10-additional" hidden></p></div></div>`;
    slot.querySelector('.rare-heading').append(gameHeader);
    const surface=slot.querySelector('.globe-surface'), loading=slot.querySelector('.globe-loading'), turn=slot.querySelector('.top10-turn'), form=slot.querySelector('form'), input=slot.querySelector('input'), button=form.querySelector('button'), feedback=slot.querySelector('.top10-feedback'), list=slot.querySelector('.top10-list'), reveal=slot.querySelector('.top10-reveal');
    const secondInput=slot.querySelector('#top10-answer-second'), secondField=slot.querySelector('.top10-second-field'), answerLabel=slot.querySelector('.top10-answer-label');
    setupAnswerSuggestions(input, answerNames.countries);
    setupAnswerSuggestions(secondInput, answerNames.countries);
    let state, map, loadingMap, pending=false, previousCodes=new Set();
    let sound, soundEnabled=true, animating=false, animationToken=0;
    const soundButton=slot.querySelector('.top10-sound'), additional=slot.querySelector('.top10-additional');
    function unlockSound() {
      if (!soundEnabled) return;
      try {
        const AudioContext = window.AudioContext || window.webkitAudioContext;
        if (!AudioContext) return;
        sound ??= new AudioContext();
        if (sound.state === 'suspended') sound.resume().catch(() => {});
      } catch { /* Lyd er valgfri, spillet skal stadig kunne bruges. */ }
    }
    slot.addEventListener('pointerdown', unlockSound);
    slot.addEventListener('keydown', unlockSound);
    soundButton.addEventListener('click', () => {
      soundEnabled=!soundEnabled;
      soundButton.setAttribute('aria-label',soundEnabled ? 'Slå lyd fra' : 'Slå lyd til');
      soundButton.title=soundEnabled ? 'Slå lyd fra' : 'Slå lyd til';
      soundButton.setAttribute('aria-pressed',String(soundEnabled));
      if (soundEnabled) unlockSound();
    });
    function tone(frequency, duration, volume=0.05) {
      if (!soundEnabled || !sound || sound.state !== 'running') return;
      const oscillator=sound.createOscillator(), gain=sound.createGain(), now=sound.currentTime;
      oscillator.type='sine'; oscillator.frequency.value=frequency;
      gain.gain.setValueAtTime(volume,now);
      gain.gain.exponentialRampToValueAtTime(0.001,now+duration);
      oscillator.connect(gain); gain.connect(sound.destination);
      oscillator.start(now); oscillator.stop(now+duration);
    }
    const delay = ms => new Promise(resolve => setTimeout(resolve,ms));
    async function animateReveal(rank, token) {
      animating=true; onAnimationChange(true); tick();
      feedback.textContent='Undersøger svaret …';
      const reduced=window.matchMedia('(prefers-reduced-motion: reduce)').matches;
      const end=rank < 0 ? 0 : rank;
      for (let index=9; index>=end; index--) {
        if (token!==animationToken) return;
        const items=list.querySelectorAll('.top10-entry');
        items.forEach(item=>item.classList.remove('is-scanning'));
        items[index]?.classList.add('is-scanning');
        tone(620+((9-index)*24),0.045,0.035);
        await delay(reduced ? 35 : 260);
      }
      if (token!==animationToken) return;
      const item=list.querySelectorAll('.top10-entry')[end];
      item?.classList.remove('is-scanning');
      item?.classList.add(rank<0?'is-wrong':'is-correct');
      if (rank<0) tone(150,0.4,0.07);
      else { tone(660,0.16,0.06); setTimeout(()=>{if(token===animationToken)tone(990,0.25,0.05);},120); }
      feedback.textContent=rank<0?'Svaret er ikke på listen.':`Rigtigt! Nummer ${state?.slots[rank]?.rank ?? rank+1}.`;
      await delay(reduced ? 100 : 600);
      if (token!==animationToken) return;
      animating=false;
      if (state) paint(state);
      onAnimationChange(false);
      tick();
    }
    function cancelAnimation() { animationToken++; animating=false; onAnimationChange(false); }

    function draw() {
      if (!map || !state) return;
      const entries=state.slots.filter(Boolean).map(entry => ({...entry,color:entry.player_id ? colors[Math.max(0,state.players.findIndex(p=>p.id===entry.player_id)) % colors.length] : '#c87670'}));
      map.showTop10(entries);
      const latest=entries.find(entry=>entry.player_id && !previousCodes.has(entry.code));
      if (latest?.lat != null && latest?.lng != null) map.focusTop10(latest);
      previousCodes=new Set(entries.filter(entry=>entry.player_id).map(entry=>entry.code));
    }
    function tick() { const canWrite=state?.phase==='guessing' && !pending; const available=canWrite && state.turn_player===playerId && !animating; input.readOnly=!canWrite; secondInput.readOnly=!canWrite; button.disabled=!available || !input.value.trim() || (state?.answer_kind==='pair' && !secondInput.value.trim()); }
    input.addEventListener('input',tick);
    secondInput.addEventListener('input',tick);
    form.addEventListener('submit',async event=>{ event.preventDefault(); if(button.disabled)return; pending=true; tick(); feedback.textContent=''; try { const response=await partyRpc('submit_top10_answer',{p_room_id:roomId,p_round:state.round,p_answer:state.answer_kind==='pair' ? `${input.value.trim()}, ${secondInput.value.trim()}` : input.value.trim()}); if(response.status==='duplicate') feedback.textContent='Allerede fundet';
      else if(response.status==='ambiguous') feedback.textContent='Præcisér, hvilket Congo du mener.';
      else if(response.status==='incorrect' && solo) animateReveal(-1,++animationToken);
      if(response.status==='correct'){input.value='';secondInput.value='';} await refresh(); } catch(error) { feedback.textContent=partyError(error); } finally {pending=false;tick();} });
    reveal.addEventListener('click',async()=>{reveal.disabled=true;try{await partyRpc('reveal_solo_top10',{p_room_id:roomId,p_round:state.round});await refresh();}catch(error){feedback.textContent=partyError(error);}finally{reveal.disabled=false;}});
    function paint(next) {
      const active=next.players.find(p=>p.id===next.turn_player);
      const isPair=next.answer_kind==='pair';
      secondField.hidden=!isPair; secondInput.disabled=!isPair; secondInput.required=isPair;
      answerLabel.textContent=isPair ? 'Land 1' : 'Skriv dit svar';
      input.toggleAttribute('list',next.answer_kind !== 'place');
      if (next.answer_kind !== 'place') input.setAttribute('list','top10-suggestions');
      turn.textContent=next.phase==='guessing'?(solo?'Gæt svarene i valgfri rækkefølge.':next.turn_player===playerId?'Det er din tur.':`Det er ${active?.name ?? 'modstanderens'} tur.`):'Facit';
      form.hidden=next.phase!=='guessing'; reveal.hidden=!solo||next.phase!=='guessing';
      list.replaceChildren(...next.slots.map((entry,index)=>{const item=document.createElement('li');item.className='top10-entry'; item.value=index+1; if(!entry){item.textContent='—';} else {const player=next.players.find(p=>p.id===entry.player_id), playerIndex=next.players.findIndex(p=>p.id===entry.player_id); item.value=entry.rank ?? index+1; item.textContent=entry.name+(entry.value ? ` · ${entry.value}` : '')+(entry.player_id?` · ${11-item.value} point`:'')+(player&&!solo?` · ${player.name}`:!entry.player_id?' · Ikke fundet':'');item.style.borderLeft=`4px solid ${playerIndex>=0?colors[playerIndex%colors.length]:'#c87670'}`;} return item;}));
      additional.hidden=next.phase==='guessing' || !next.additional_answers?.length;
      additional.textContent=additional.hidden ? '' : `Andre gyldige svar ved delt placering: ${next.additional_answers.map(entry => `${entry.name} (nr. ${entry.rank} · ${entry.value})`).join(', ')}.`;
      draw(); tick();
    }
    return {
      render(next,{changed,changedRound}) {
        const old=state, entering=!old;
        state=next;
        if(entering && map)map.setVisible(true);
        if(!map && !loadingMap) loadingMap=import('./globe-map.js').then(async module=>{map=module.createGlobeMap(surface,await module.loadCountries(),()=>{});loading.hidden=true;if(state && !animating)draw();else if(!state) map.setVisible(false);}).catch(()=>{loading.textContent='Globussen kunne ikke indlæses.';}).finally(()=>{loadingMap=undefined;});
        if(changedRound){cancelAnimation();input.value='';secondInput.value='';feedback.textContent='';previousCodes=new Set();}
        if(!changed&&!entering)return;
        if(animating) return;
        if(old && !changedRound && old.phase==='guessing') {
          const rank=next.slots.findIndex((entry,index)=>entry?.player_id && !old.slots[index]?.player_id);
          const oldErrors=old.players.reduce((sum,p)=>sum+p.errors,0);
          const newErrors=next.players.reduce((sum,p)=>sum+p.errors,0);
          const beforeTimeout=Date.parse(next.server_now)<Date.parse(old.deadline);
          if(rank>=0 || (newErrors>oldErrors && beforeTimeout)) {
            animateReveal(rank,++animationToken); return;
          }
        }
        paint(next);
      }, tick, isAnimating: () => animating, hide(){cancelAnimation();state=undefined;map?.setVisible(false);}

    };
  }
};
