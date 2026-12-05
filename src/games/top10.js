import { partyError, partyRpc } from '../supabase.js';
import answerNames from '../data/answer-names.json';
import './rare-answer.css';

const colors = ['#7cbbe4', '#ef917b'];
export const top10Round = {
  title: 'Geografi Top 10',
  prompt: (state) => state.question,
  showPlayer(details, player, guessing, state) {
    const status = document.createElement('span');
    status.className = 'globe-player-status';
    status.textContent = state.solo ? '' : `${guessing && state.turn_player === player.id ? 'Har turen · ' : ''}${player.errors} fejl`;
    details.append(status);
  },
  penalty: (player) => `${player.name} fik tre fejl og mistede ét liv.`,
  mount(slot, { roomId, playerId, refresh, gameHeader, solo }) {
    slot.innerHTML = `<div class="rare-layout"><div class="globe-stage rare-globe-stage"><div class="globe-surface" tabindex="0" role="region" aria-label="Interaktiv globus"></div><p class="globe-loading" role="status">Indlæser globussen …</p></div><div class="card rare-panel"><div class="rare-heading"></div><p class="top10-turn" role="status"></p><form class="rare-form"><label for="top10-answer">Skriv et land</label><div class="rare-input-row"><input id="top10-answer" maxlength="64" autocomplete="off" list="top10-suggestions" required><datalist id="top10-suggestions"></datalist><button class="button button-primary">Indsend</button></div><p class="top10-feedback" role="status"></p></form><button type="button" class="button button-outline top10-reveal" hidden>Vis facit</button><ol class="top10-list"></ol></div></div>`;
    slot.querySelector('.rare-heading').append(gameHeader);
    const surface=slot.querySelector('.globe-surface'), loading=slot.querySelector('.globe-loading'), turn=slot.querySelector('.top10-turn'), form=slot.querySelector('form'), input=slot.querySelector('input'), button=form.querySelector('button'), feedback=slot.querySelector('.top10-feedback'), list=slot.querySelector('.top10-list'), reveal=slot.querySelector('.top10-reveal');
    slot.querySelector('datalist').replaceChildren(...answerNames.countries.map(name => { const option=document.createElement('option'); option.value=name; return option; }));
    let state, map, loadingMap, pending=false, previousCodes=new Set();
    function draw() {
      if (!map || !state) return;
      const entries=state.slots.filter(Boolean).map(entry => ({...entry,color:entry.player_id ? colors[Math.max(0,state.players.findIndex(p=>p.id===entry.player_id)) % colors.length] : '#c87670'}));
      map.showTop10(entries);
      const latest=entries.find(entry=>entry.player_id && !previousCodes.has(entry.code));
      if (latest?.lat != null && latest?.lng != null) map.focusTop10(latest);
      previousCodes=new Set(entries.filter(entry=>entry.player_id).map(entry=>entry.code));
    }
    function tick() { const available=state?.phase==='guessing' && state.turn_player===playerId && !pending; input.readOnly=!available; button.disabled=!available || !input.value.trim(); }
    input.addEventListener('input',tick);
    form.addEventListener('submit',async event=>{ event.preventDefault(); if(button.disabled)return; pending=true; tick(); feedback.textContent=''; try { const response=await partyRpc('submit_top10_answer',{p_room_id:roomId,p_round:state.round,p_answer:input.value.trim()}); feedback.textContent=response.status==='duplicate'?'Allerede fundet':response.status==='correct'?'Rigtigt!':'Landet er ikke på listen. Prøv igen.'; if(response.status==='correct')input.value=''; await refresh(); } catch(error) { feedback.textContent=partyError(error); } finally {pending=false;tick();} });
    reveal.addEventListener('click',async()=>{reveal.disabled=true;try{await partyRpc('reveal_solo_top10',{p_room_id:roomId,p_round:state.round});await refresh();}catch(error){feedback.textContent=partyError(error);}finally{reveal.disabled=false;}});
    return {
      render(next,{changed,changedRound}) {
        const entering=!state; state=next;
        if(entering && map)map.setVisible(true);
        if(!map && !loadingMap) loadingMap=import('./globe-map.js').then(async module=>{map=module.createGlobeMap(surface,await module.loadCountries(),()=>{});loading.hidden=true;if(state)draw();else map.setVisible(false);}).catch(()=>{loading.textContent='Globussen kunne ikke indlæses.';}).finally(()=>{loadingMap=undefined;});
        if(changedRound){input.value='';feedback.textContent='';previousCodes=new Set();}
        if(!changed&&!entering)return;
        const active=next.players.find(p=>p.id===next.turn_player);
        turn.textContent=next.phase==='guessing'?(solo?'Gæt landene i valgfri rækkefølge.':next.turn_player===playerId?'Det er din tur.':`Det er ${active?.name ?? 'modstanderens'} tur.`):'Facit';
        form.hidden=next.phase!=='guessing'; reveal.hidden=!solo||next.phase!=='guessing';
        list.replaceChildren(...next.slots.map((entry,index)=>{const item=document.createElement('li');item.className='top10-entry'; if(!entry){item.textContent='—';} else {const player=next.players.find(p=>p.id===entry.player_id), playerIndex=next.players.findIndex(p=>p.id===entry.player_id); item.textContent=entry.name+(player&&!solo?` · ${player.name}`:!entry.player_id?' · Ikke fundet':'');item.style.borderLeft=`4px solid ${playerIndex>=0?colors[playerIndex%colors.length]:'#c87670'}`;} return item;}));
        draw();tick();
      }, tick, hide(){state=undefined;map?.setVisible(false);}
    };
  }
};
