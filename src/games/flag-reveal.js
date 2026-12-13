import { partyError, partyRpc } from '../supabase.js';
import answerNames from '../data/answer-names.json';
import { setupAnswerSuggestions } from './answer-suggestions.js';
import './rare-answer.css';
import './flag-reveal.css';

export const flagRevealRound = {
  title:'Gæt flaget',
  prompt:()=> 'Hvilket land tilhører flaget?',
  showPlayer(details,player,guessing,state) {
    const status=document.createElement('span');status.className='globe-player-status';
    status.textContent=guessing ? (player.gave_up ? 'Har givet op' : state.stage==='choose' && state.turn_player===player.id ? 'Vælger et område' : player.has_guessed ? 'Har gættet' : '') : state.round_winner===player.id ? 'Gættede flaget' : player.lost_life ? 'Mistede ét liv' : '';
    details.append(status);
  },
  penalty:player=>`${player.name} mistede ét liv.`,
  mount(slot,{roomId,playerId,refresh,gameHeader,solo}) {
    slot.innerHTML=`<div class="flag-game"><div class="rare-heading"></div><p class="flag-instruction" role="status"></p><button class="flag-board" type="button" aria-label="Afslør et område af flaget. Tryk Enter for at afsløre midten."><svg viewBox="0 0 1000 600" role="img" aria-label="Skjult flag"><defs>
          <pattern id="flag-atlas-grid" width="100" height="100" patternUnits="userSpaceOnUse">
            <rect width="100" height="100" fill="#203637"/>
            <path d="M0 0H100V100" stroke="#92cfbf" stroke-opacity=".18" stroke-width="2" fill="none"/>
            <path d="M43 50H57M50 43V57" stroke="#a9dcce" stroke-opacity=".38" stroke-width="2"/>
          </pattern>
          <mask id="flag-cover-mask"><rect width="1000" height="600" fill="white"/><g class="flag-holes"></g></mask></defs><image class="flag-image" width="1000" height="600" preserveAspectRatio="none"/><g class="flag-cover" mask="url(#flag-cover-mask)">
          <rect width="1000" height="600" fill="#203637"/>
          <rect width="1000" height="600" fill="url(#flag-atlas-grid)"/>
        </g></svg></button><form class="flag-answer"><label for="flag-answer-input">Hvilket land?</label><div><input id="flag-answer-input" maxlength="64" autocomplete="off" list="flag-answer-options" placeholder="Skriv et land"><datalist id="flag-answer-options"></datalist><button class="button button-primary">Gæt</button></div></form><p class="flag-feedback" role="status" aria-live="polite"></p><button class="button button-outline flag-give-up" type="button">Giv op</button></div>`;
    slot.querySelector('.rare-heading').append(gameHeader);
    const board=slot.querySelector('.flag-board'),svg=slot.querySelector('svg'),image=slot.querySelector('.flag-image'),holes=slot.querySelector('.flag-holes'),cover=slot.querySelector('.flag-cover'),instruction=slot.querySelector('.flag-instruction'),form=slot.querySelector('form'),input=slot.querySelector('input'),submit=form.querySelector('button'),feedback=slot.querySelector('.flag-feedback'),giveUp=slot.querySelector('.flag-give-up');
    setupAnswerSuggestions(input, answerNames.countries);
    let state,pending=false,lastReveal=-1;
    function tick() {
      if(!state)return;
      const me=state.players.find(p=>p.id===playerId);
      const playing=state.phase==='guessing' && me?.lives>0 && !me.gave_up && !pending;
      giveUp.disabled=!playing; giveUp.hidden=state.phase!=='guessing';
      board.disabled=!playing || state.stage!=='choose' || state.turn_player!==playerId;
      input.disabled=!playing || !['countdown','answer'].includes(state.stage) || me.has_guessed;
      submit.disabled=!playing || state.stage!=='answer' || me.has_guessed || !input.value.trim();
    }
    input.addEventListener('input',tick);
    board.addEventListener('click',async event=>{
      if(board.disabled)return;
      const rect=svg.getBoundingClientRect();const x=event.detail===0?500:Math.max(0,Math.min(1000,(event.clientX-rect.left)/rect.width*1000));const y=event.detail===0?300:Math.max(0,Math.min(600,(event.clientY-rect.top)/rect.height*600));
      pending=true;tick();try{await partyRpc('reveal_flag_circle',{p_room_id:roomId,p_round:state.round,p_x:x,p_y:y});await refresh();}catch(error){feedback.textContent=partyError(error);}finally{pending=false;tick();}
    });
    giveUp.addEventListener('click',async()=>{if(giveUp.disabled)return;pending=true;tick();try{await partyRpc('give_up_flag_round',{p_room_id:roomId,p_round:state.round});await refresh();}catch(error){feedback.textContent=partyError(error);}finally{pending=false;tick();}});
    form.addEventListener('submit',async event=>{event.preventDefault();if(submit.disabled)return;pending=true;tick();try{const result=await partyRpc('submit_flag_answer',{p_room_id:roomId,p_round:state.round,p_answer:input.value.trim()});await refresh();feedback.textContent=result.correct?'Rigtigt!':'Forkert svar. Vent på næste afsløring.';}catch(error){feedback.textContent=partyError(error);}finally{pending=false;tick();}});
    return {
      render(next,{changedRound}) {
        state=next;
        if(changedRound || next.reveals.length!==lastReveal){input.value='';input.dispatchEvent(new Event('input',{bubbles:true}));feedback.textContent='';lastReveal=next.reveals.length;}
        image.setAttribute('href',`/flags/${next.flag_iso}.svg`);
        holes.replaceChildren(...next.reveals.map(point=>{const circle=document.createElementNS('http://www.w3.org/2000/svg','circle');circle.setAttribute('cx',point.x);circle.setAttribute('cy',point.y);circle.setAttribute('r',point.r);circle.setAttribute('fill','black');return circle;}));
        cover.hidden=next.phase!=='guessing';
        if(next.phase!=='guessing'){cover.setAttribute('visibility','hidden');const winner=next.players.find(p=>p.id===next.round_winner);instruction.textContent=winner ? `${next.answer ?? 'Flaget'} · ${solo?'Du gættede rigtigt':`${winner.name} gættede rigtigt`}` : `${next.answer ?? 'Flaget'} · ${solo?'Du gav op':'Alle gav op'}`;}
        else {cover.removeAttribute('visibility');const current=next.players.find(p=>p.id===next.turn_player);instruction.textContent=next.stage==='choose'?(next.turn_player===playerId?'Vælg en lille cirkel på flaget':`${current?.name ?? 'En spiller'} vælger et område`):next.stage==='countdown'?'Gør dig klar til at gætte':'Alle kan gætte nu · Ét gæt hver';}
        form.hidden=next.phase!=='guessing';tick();
      },tick,hide(){state=undefined;}
    };
  }
};
