import { partyError, partyRpc } from '../supabase.js';
import './geoconnections.css';

export const connectionsRound = {
  title: 'Geoforbindelser',
  prompt: () => 'Find forbindelserne',
  showPlayer(details, player, guessing, state) {
    const status=document.createElement('span'); status.className='globe-player-status';
    const turn=guessing && state.turn_player===player.id ? 'Har turen · ' : '';
    status.textContent=`${turn}${player.score} ${player.score===1?'gruppe':'grupper'}${player.gave_up?' · Har givet op':''}${player.lost_lives ? ` · Mistede ${player.lost_lives} liv` : ''}`;
    details.append(status);
  },
  penalty: () => 'Rundens liv er opdateret.',
  mount(slot,{roomId,playerId,refresh,gameHeader,solo}) {
    slot.innerHTML=`<div class="connections"><div class="rare-heading"></div><p class="connections-intro">Find fire grupper af fire lande, der hører sammen.</p><div class="connections-progress"><p class="connections-turn" role="status"></p><output class="connections-selection"></output></div><div class="connections-solved"></div><div class="connections-grid" role="group" aria-label="Vælg fire lande"></div><p class="connections-feedback" role="status" aria-live="polite"></p><div class="connections-actions"><button class="button button-primary connections-submit" type="button">Tjek gruppe</button><button class="button button-outline connections-give-up" type="button">Giv op</button></div><p class="connections-hint"></p></div>`;
    slot.querySelector('.rare-heading').append(gameHeader);
    const turn=slot.querySelector('.connections-turn'),solved=slot.querySelector('.connections-solved'),grid=slot.querySelector('.connections-grid'),feedback=slot.querySelector('.connections-feedback'),submit=slot.querySelector('.connections-submit'),giveUp=slot.querySelector('.connections-give-up'),hint=slot.querySelector('.connections-hint');
    const selection = slot.querySelector('.connections-selection');
    let state, selected=new Set(), pending=false;
    function tick() {
      const available=state?.phase==='guessing' && (solo || state.turn_player===playerId) && !pending;
      const me=state?.players.find(p=>p.id===playerId);
      const count = selected.size + ' af 4 valgt';
      selection.hidden = state?.phase !== 'guessing' || (!solo && state.turn_player !== playerId);
      if (selection.textContent !== count) selection.textContent = count;
      submit.disabled=!available || selected.size!==4;
      giveUp.disabled=!available || (!solo && me?.score>0 && state.votes.length===0);
      hint.textContent=!solo && me?.score>0 && state.votes.length===0 && state.phase==='guessing' ? 'Du kan give op, hvis en anden spiller giver op først.' : '';
      grid.querySelectorAll('button').forEach(button=>{button.disabled=!available;});
    }
    function paint() {
      if (!state) return;
      const previousGroups = solved.childElementCount;
      const focused = grid.contains(document.activeElement) ? document.activeElement.textContent : null;
      const done=new Set(state.groups.filter(g=>g.player_id).flatMap(g=>g.countries.map(c=>c.code)));
      const active=state.players.find(p=>p.id===state.turn_player);
      if (state.last_attempt) {
        const attempt=state.last_attempt;
        const name=state.players.find(p=>p.id===attempt.player_id)?.name ?? 'En spiller';
        const result=attempt.correct?'Rigtigt!':attempt.one_away?'Ét land fra':'Det er ikke en gruppe.';
        feedback.textContent=solo || attempt.player_id===playerId ? result : `${name}: ${result}`;
      }
      turn.textContent=state.phase==='guessing' ? (solo ? 'Vælg fire lande, og tjek gruppen.' : state.extra_time ? `${state.turn_player===playerId?'Du har':'Sidste spiller har'} 30 sekunders ekstratid.` : state.turn_player===playerId?'Det er din tur.':`Det er ${active?.name ?? 'en anden spillers'} tur.`) : 'Runden er slut. Her er facit.';
      solved.replaceChildren(...state.groups.map(group=>{
        const box=document.createElement('section');box.className=`connections-group${group.player_id?'':' is-unfound'}`;
        const title=document.createElement('h3');title.textContent=group.title;
        const names=document.createElement('p');names.textContent=group.countries.map(c=>c.name).join(' · ');
        const owner=document.createElement('span');owner.textContent=group.player_id ? (solo?'Fundet af dig':`Fundet af ${state.players.find(p=>p.id===group.player_id)?.name ?? 'en spiller'}`) : 'Ikke fundet';
        box.append(title,names,owner);return box;
      }));
      grid.replaceChildren(...state.cards.filter(card=>!done.has(card.code) && state.phase==='guessing').map(card=>{
        const button=document.createElement('button');button.type='button';button.className='connections-card';button.textContent=card.name;button.setAttribute('aria-pressed',String(selected.has(card.code)));
        button.addEventListener('click', () => {
          if (selected.has(card.code)) selected.delete(card.code);
          else if (selected.size < 4) selected.add(card.code);
          button.setAttribute('aria-pressed', String(selected.has(card.code)));
          tick();
        });
        return button;
      }));
      for (const group of [...solved.children].slice(previousGroups)) group.classList.add('is-new');
      if (focused) [...grid.children].find(button => button.textContent === focused)?.focus({ preventScroll: true });
      submit.hidden=state.phase!=='guessing';giveUp.hidden=state.phase!=='guessing';tick();
    }
    submit.addEventListener('click',async()=>{
      if(submit.disabled)return;pending=true;tick();feedback.textContent='';
      try {const response=await partyRpc('submit_geoconnections',{p_room_id:roomId,p_round:state.round,p_codes:[...selected]});selected.clear();await refresh();feedback.textContent=response.correct?'Rigtigt!':response.one_away?'Ét land fra':'Det er ikke en gruppe. Prøv igen.';}
      catch(error){feedback.textContent=partyError(error);}finally{pending=false;paint();}
    });
    giveUp.addEventListener('click',async()=>{
      if(giveUp.disabled)return;pending=true;tick();feedback.textContent='';
      try{await partyRpc('give_up_geoconnections',{p_room_id:roomId,p_round:state.round});selected.clear();await refresh();}catch(error){feedback.textContent=partyError(error);}finally{pending=false;paint();}
    });
    return {render(next,{changedRound}){if(changedRound){selected.clear();feedback.textContent='';}else if(state?.turn_player!==next.turn_player)selected.clear();state=next;paint();},tick,hide(){state=undefined;selected.clear();}};
  },
};
