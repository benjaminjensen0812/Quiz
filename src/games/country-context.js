import { showCountryFact } from './country-fact.js';
import { partyError, partyRpc } from '../supabase.js';
import answerNames from '../data/answer-names.json';
import { setupAnswerSuggestions } from './answer-suggestions.js';
import './rare-answer.css';
import './country-context.css';

const languageNames = new Intl.DisplayNames(['da'], { type: 'language', fallback: 'code' });
function explain(signals) {
  if (!signals) return '';
  const parts = [];
  if (signals.border) parts.push('Fælles landegrænse');
  if (signals.region) parts.push('Samme verdensdel');
  if (signals.languages?.length) parts.push(`Fælles officielt sprog: ${signals.languages.map(code => { try { return languageNames.of(code) ?? code; } catch { return code; } }).join(', ')}`);
  if (signals.climates?.length) parts.push(`Fælles klimagruppe: ${signals.climates.join(', ')}`);
  if (!signals.language_known) parts.push('Sprogdata er ufuldstændige');
  if (!signals.climate_known) parts.push('Klimadata mangler');
  return parts.length ? parts.join(' · ') : 'Ingen af de valgte fællestræk';
}

export const countryContextRound = {
  title: 'Land i kontekst',
  prompt: (_, guessing) => guessing ? 'Hvilket land leder vi efter?' : 'Rundens resultat',
  showPlayer(details, player, guessing, state) {
    const status = document.createElement('span'); status.className = 'globe-player-status';
    const guesses = state.history.filter(item => item.player_id === player.id);
    const best = guesses.length ? Math.min(...guesses.map(item => item.rank)) : null;
    status.textContent = `${guessing && state.turn_player === player.id && !state.solo ? 'Har turen · ' : ''}${best ? `Bedste gæt: nr. ${best}` : 'Intet gæt endnu'}`;
    details.append(status);
  },
  penalty: player => `${player.name} mistede ét liv.`,
  mount(slot, { roomId, playerId, canAnswer, refresh, gameHeader, solo }) {
    slot.innerHTML = `<section class="card context-panel"><div class="rare-heading"></div><p class="context-intro">Gæt et land. Jo lavere placering, jo flere geografiske fællestræk med facit.</p><div class="context-meta"><p class="context-turn" role="status"></p><p class="context-round-clock" aria-live="off"></p></div><form class="rare-form context-form"><label for="context-answer">Gæt et land</label><div class="rare-input-row"><input id="context-answer" list="context-options" maxlength="64" autocomplete="off" placeholder="Skriv et land" required><datalist id="context-options"></datalist><button class="button button-primary" type="submit">Gæt</button></div></form><p class="context-feedback" role="status" aria-live="polite"></p><button class="button button-outline context-reveal" type="button" hidden>Vis facit</button><div class="context-result" hidden><span>Landet var</span><strong></strong><div class="country-fact" hidden></div><p></p></div><section class="context-history-section"><div class="context-history-heading"><h3>Gættede lande</h3><span>Nr. 1 er facit</span></div><p class="context-empty">Ingen gæt endnu.</p><ol class="context-history"></ol></section></section>`;
    slot.querySelector('.rare-heading').append(gameHeader);
    const form=slot.querySelector('form'),input=slot.querySelector('input'),submit=form.querySelector('button'),feedback=slot.querySelector('.context-feedback'),turn=slot.querySelector('.context-turn'),clock=slot.querySelector('.context-round-clock'),history=slot.querySelector('.context-history'),empty=slot.querySelector('.context-empty'),reveal=slot.querySelector('.context-reveal'),result=slot.querySelector('.context-result');
    setupAnswerSuggestions(input,answerNames.countries);
    let state, pending=false, clockOffset=0;
    function tick(){
      const available=state?.phase==='guessing' && canAnswer() && state.turn_player===playerId && !pending;
      input.disabled=!available; submit.disabled=!available || !input.value.trim();
      reveal.disabled=!solo || state?.phase!=='guessing' || pending;
      if(state && !solo && state.phase==='guessing') clock.textContent=`Runden: ${Math.max(0,Math.ceil((Date.parse(state.round_deadline)-(performance.now()+clockOffset))/1000))} sek.`;
    }
    input.addEventListener('input',tick);
    form.addEventListener('submit',async event=>{
      event.preventDefault();if(submit.disabled)return;pending=true;tick();feedback.textContent='';
      try{const response=await partyRpc('submit_country_context',{p_room_id:roomId,p_round:state.round,p_answer:input.value.trim()});
        if(response.status==='unknown') feedback.textContent='Landet blev ikke genkendt. Prøv igen.';
        else if(response.status==='duplicate') feedback.textContent='Landet er allerede gættet. Prøv et andet.';
        else {input.value='';input.dispatchEvent(new Event('input',{bubbles:true}));}
        await refresh();
      }catch(error){feedback.textContent=partyError(error);}finally{pending=false;tick();}
    });
    reveal.addEventListener('click',async()=>{if(reveal.disabled)return;pending=true;tick();try{await partyRpc('reveal_solo_country_context',{p_room_id:roomId,p_round:state.round});await refresh();}catch(error){feedback.textContent=partyError(error);}finally{pending=false;tick();}});
    return {
      render(next,{changed,changedRound}){
        const previous=state,entering=!previous;state=next;clockOffset=Date.parse(next.server_now)-performance.now();
        if(changedRound || (!solo && previous && previous.turn_player!==next.turn_player)){input.value='';input.dispatchEvent(new Event('input',{bubbles:true}));feedback.textContent='';}
        if(changed || entering){
          const playing=next.phase==='guessing',active=next.players.find(p=>p.id===next.turn_player);
          turn.textContent=playing?(solo?'Gæt i dit eget tempo.':next.turn_player===playerId?'Din tur til at gætte':`${active?.name ?? 'En spiller'} gætter`):'';
          clock.hidden=solo || !playing;form.hidden=!playing;reveal.hidden=!solo || !playing;result.hidden=playing;
          if (entering || changedRound || previous.phase !== next.phase) {
            showCountryFact(result.querySelector('.country-fact'), playing ? null : next.answer);
          }
          slot.querySelector('.context-intro').hidden = !playing;
          slot.querySelector('.context-meta').hidden = !playing;
          slot.querySelector('.context-history-section').hidden = !playing && !next.history.length;
          feedback.hidden = !playing;
          if (!playing) {
            feedback.textContent = '';
            result.querySelector('strong').textContent = next.answer ?? '';
            const winner = next.players.find(p => p.id === next.round_winner);
            result.querySelector('p').textContent = winner
              ? (solo ? 'Du fandt landet.' : `${winner.name} vandt runden.`)
              : (solo ? '' : 'Runden sluttede uden en vinder.');
          }
          const best=next.history.length?Math.min(...next.history.map(item=>item.rank)):null;
          empty.hidden=next.history.length>0;
          history.replaceChildren(...next.history.map(item=>{
            const li=document.createElement('li');li.className='context-guess';if(item.rank===best)li.classList.add('is-best');
            const rank=document.createElement('strong');rank.className='context-rank';rank.textContent=`#${item.rank}`;
            const body=document.createElement('div'),name=document.createElement('strong'),meta=document.createElement('span');
            name.textContent=item.name;meta.textContent=solo?'Dit gæt':`${next.players.find(p=>p.id===item.player_id)?.name ?? 'Spiller'} gættede`;
            body.append(name,meta);
            if(!playing && item.rank!==1){const reason=document.createElement('p');reason.className='context-reason';reason.textContent=explain(item.signals);body.append(reason);}
            li.append(rank,body);return li;
          }));
        }
        tick();
      },tick,hide(){state=undefined;}
    };
  }
};
