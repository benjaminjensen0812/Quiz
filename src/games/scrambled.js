import { partyError, partyRpc } from '../supabase.js';
import answerNames from '../data/answer-names.json';
import { setupAnswerSuggestions } from './answer-suggestions.js';
import './rare-answer.css';
import './scrambled.css';

export const scrambledRound = {
  title: 'Scrambled',
  prompt: () => 'Hvilket land gemmer sig i bogstaverne?',
  showPlayer(details, player, guessing, state) {
    const status = document.createElement('span');
    status.className = 'globe-player-status';
    status.textContent = guessing ? 'Gætter med' : player.id === state.round_winner ? 'Gættede rigtigt' : player.lost_life ? 'Mistede ét liv' : '';
    details.append(status);
  },
  penalty: player => `${player.name} mistede ét liv.`,
  mount(slot, { roomId, playerId, canAnswer, refresh, gameHeader, solo }) {
    slot.innerHTML = `<section class="card scrambled-panel"><div class="rare-heading"></div><p class="scrambled-intro">Sæt bogstaverne sammen, og find landet.</p><div class="scrambled-letters" role="img"></div><form class="rare-form scrambled-form"><label for="scrambled-answer">Dit gæt</label><div class="rare-input-row"><input id="scrambled-answer" list="scrambled-options" maxlength="64" autocomplete="off" placeholder="Skriv et land" required><datalist id="scrambled-options"></datalist><button class="button button-primary" type="submit">Gæt</button></div></form><p class="scrambled-feedback" role="status" aria-live="polite"></p><div class="scrambled-result" hidden><span>Landet var</span><strong></strong><p></p></div></section>`;
    slot.querySelector('.rare-heading').append(gameHeader);
    const letters=slot.querySelector('.scrambled-letters'),form=slot.querySelector('form'),input=slot.querySelector('input'),submit=form.querySelector('button'),feedback=slot.querySelector('.scrambled-feedback'),result=slot.querySelector('.scrambled-result');
    setupAnswerSuggestions(input,answerNames.countries);
    let state, pending=false;
    function tick(){const available=state?.phase==='guessing' && canAnswer() && !pending;input.disabled=!available;submit.disabled=!available || !input.value.trim();}
    input.addEventListener('input',tick);
    form.addEventListener('submit',async event=>{event.preventDefault();if(submit.disabled)return;pending=true;tick();feedback.textContent='';try{const correct=await partyRpc('submit_scrambled_answer',{p_room_id:roomId,p_round:state.round,p_answer:input.value.trim()});if(!correct){feedback.textContent='Prøv igen';input.select();}await refresh();}catch(error){feedback.textContent=partyError(error);}finally{pending=false;tick();}});
    return {
      render(next,{changedRound}){
        state=next;
        if(changedRound){input.value='';input.dispatchEvent(new Event('input',{bubbles:true}));feedback.textContent='';}
        letters.setAttribute('aria-label',`Blandede bogstaver: ${[...next.letters].join(' ')}`);
        if (letters.textContent !== next.letters) letters.replaceChildren(...[...next.letters].map(letter=>{const tile=document.createElement('span');tile.textContent=letter;tile.setAttribute('aria-hidden','true');return tile;}));
        const playing=next.phase==='guessing';form.hidden=!playing;result.hidden=playing;
        if(!playing){feedback.textContent='';result.querySelector('strong').textContent=next.answer ?? '';const winner=next.players.find(p=>p.id===next.round_winner);result.querySelector('p').textContent=winner ? (solo ? 'Du gættede rigtigt!' : `${winner.name} gættede først.`) : 'Ingen gættede landet.';}
        tick();
      },tick,hide(){state=undefined;}
    };
  }
};
