"use strict";
/* =====================================================================
   GHOSTBUSTERS: PARANORMAL TACTICS — PHASE 1 (the full loop)
   HUNT -> REVEAL -> WRANGLE -> TRAP -> BILL
   Per the Phase 1 build brief (Dunc, Dec 18; activated by Steve).
   Session VIII hunt rules on the locked ballroom slice:
   one complete mission. The web pages are behavior reference; this is
   the playable proof of the loop on the approved board + art.
   ===================================================================== */

/* ---------- shims over the base slice (classic-script globals) ---------- */
const basePaint = window.paint;
const baseDrawSlimer = window.drawSlimer;
const baseRenderHud = window.renderHud;
const baseRenderBtns = window.renderBtns;
const baseEndTurn = window.endTurn;
const baseStartMission = window.startMission;
const baseTapTile = window.tapTile;
const baseOverlay = window.overlay;

function huntOn(){ return !!(M && M.hunt && !M.hunt.revealed); }
function shuffleArr(a){ const r=a.slice(); for(let i=r.length-1;i>0;i--){ const j=Math.floor(Math.random()*(i+1)); const t=r[i]; r[i]=r[j]; r[j]=t; } return r; }
const DIR8=[[1,0],[-1,0],[0,1],[0,-1],[1,1],[-1,-1],[1,-1],[-1,1]];
function compassWord(dx,dy){ if(dx===0&&dy<0)return"north"; if(dx===0&&dy>0)return"south"; if(dx>0&&dy===0)return"east"; if(dx<0&&dy===0)return"west";
 if(dx>0&&dy<0)return"north-east"; if(dx<0&&dy<0)return"north-west"; if(dx>0&&dy>0)return"south-east"; return"south-west"; }

/* ===== Phase 1 hunt config (Session VIII) ===== */
const HIDE_CANDIDATES=[[1,2],[10,2],[1,7],[10,7],[3,3],[8,3],[11,4],[9,0]];
const RESIDUAL_MAIN=[5,1]; // the buffet: client said it moved. Evidence, not a lie.
const STAGE_NAMES=["QUIET","UNEASE","ACTIVITY","MANIFESTATION"];

/* ---------- mission start ---------- */
window.startMission=function(){ baseStartMission(); enterHunt(); };

function enterHunt(){
 const cand=HIDE_CANDIDATES.slice();
 const hide=cand.splice(Math.floor(Math.random()*cand.length),1)[0];
 const res2=cand.splice(Math.floor(Math.random()*cand.length),1)[0];
 M.hunt={round:1,revealed:false,heat:0,stage:0,
  hide:{x:hide[0],y:hide[1]},
  residual:[{x:RESIDUAL_MAIN[0],y:RESIDUAL_MAIN[1]},{x:res2[0],y:res2[1]}],
  traces:[],relocations:0,scans:0,inspects:0,observes:0,dry:0,intel:false,flared:false,
  residualFound:0,anomalies:0,tracesFound:0,foundVia:"",log:[]};
 logClear();
 log("📞 Janine: 'Sedgewick Hotel, ballroom. After closing. The client wants this handled quietly.'");
 log("📞 Client brief: <i>\"The ballroom's been acting strange. Noises after closing. Somebody says the buffet moved.\"</i>");
 log("🔬 Egon: \"Something is in here with us. Class V, probably. Find it before it finds us.\"");
 log("🚶 <b>HUNT</b>: Move / PKE Scan (coarse, honest) / Inspect props (close, precise) / Observe (quiet evidence).");
 log("👻 He is hiding in one of the ordinary things. The chandelier is too obvious. He knows that.");
 M.mode="move";
 renderHud();
 saveState();
 drawStatus("The hunt is on. Pick a buster. Something in this room is not furniture.");
}

/* ---------- HUD ---------- */
window.renderHud=function(){
 if(!huntOn()){ baseRenderHud(); return; }
 const cards=M.busters.map((b,i)=>`
  <div class="bcard ${i===M.sel?"sel":""}" data-bsel="${i}">
   <span class="nm">${b.name}</span><span class="role" style="background:${b.chip}">${b.role}</span>
   <div class="ap">${"●".repeat(b.ap)}${"○".repeat(Math.max(0,2-b.ap))}</div>
   <div class="st">${b.name==="Winston"?"traps ×"+M.stock[b.name]+" · 1 AP deploy":b.name==="Ray"?"steady hands +5 drain":b.name==="Egon"?"PKE meter live":"hunts hungry"}</div>
  </div>`).join("");
 $("hud").innerHTML=cards+`
  <div class="gcard">
   <span class="nm">PKE METER</span> <span style="font-size:11px;color:#c9bfa5">hidden meter — the room tells the rest</span>
   <div class="meta">Hunt round ${M.hunt.round} · damage so far <b style="color:#e8b23a">$${M.bills.reduce((a,b2)=>a+b2.amt,0).toLocaleString()}</b> · evidence: ${M.hunt.residualFound+M.hunt.anomalies+M.hunt.tracesFound}</div>
  </div>`;
 if(window.__artInjectPortraits)window.__artInjectPortraits();
};

/* ---------- hunt button bar ---------- */
window.renderBtns=function(){
 if(!huntOn()){ baseRenderBtns(); return; }
 if(SCREEN!=="mission"){ $("btns").innerHTML=""; return; }
 $("btns").innerHTML=`
  ${$("btns").dataset.status?`<div class="sub" style="flex-basis:100%;">${$("btns").dataset.status}</div>`:""}
  <button data-hmode="move" class="${M.mode==="move"?"on":""}">🚶 Move</button>
  <button data-hmode="hscan" class="${M.mode==="hscan"?"on":""}">🔬 Scan</button>
  <button data-hmode="hinspect" class="${M.mode==="hinspect"?"on":""}">🔎 Inspect</button>
  <button data-hmode="hobserve" class="${M.mode==="hobserve"?"on":""}">👀 Observe</button>
  <button id="end" class="big">End Turn ▶</button>
  <button id="restart">↺ Restart</button>
  <button id="mute">${AC.muted?"🔇":"🔊"}</button>
  <button id="help">❓</button>`;
 document.querySelectorAll("[data-hmode]").forEach(b2=>b2.onclick=()=>huntSetMode(b2.dataset.hmode));
 $("end").onclick=huntEndTurn;
 $("restart").onclick=()=>{ startMission(); };
 $("mute").onclick=()=>{ AC.muted=!AC.muted; renderBtns(); if(!AC.muted)AC.blip(); };
 $("help").onclick=showHelp;
};
function huntSetMode(m){ if(M.over)return; M.mode=m; renderHud(); AC.blip();
 const msgs={move:"🚶 Move — tap a glowing tile (4 steps per AP).",
  hscan:"🔬 PKE Scan — tap a tile or prop within 3, clear sight. Reads ambient / residual / active.",
  hinspect:"🔎 Inspect — tap a prop NEXT to the buster. Precise. Loud.",
  hobserve:"👀 Observe — tap a tile within 4, clear sight. Watch. Quiet. Commits your remaining turn."};
 drawStatus(msgs[m]||""); }

/* ---------- hunt click resolution ---------- */
window.tapTile=function(t){
 if(!huntOn()){ baseTapTile(t); return; }
 if(!t||M.over)return;
 const b=selBuster();
 if(M.mode==="move"){ baseTapTile(t); saveState(); return; }
 if(M.mode==="hscan"){
  if(dist(b,t)>3||!los(b,t)){ drawStatus("Scan reaches 3 tiles with a clear line."); return; }
  if(b.ap<=0){ drawStatus(b.name+" is out of actions."); return; }
  b.ap--; M.hunt.scans++; M.hunt.heat=Math.min(100,M.hunt.heat+6);
  const [px,py]=tileToPx(t.x,t.y); fRing(px,py-8,"#5aa7e8",44); AC.tone(660,0.25,"sine",0.06,990);
  M.hunt.scanLog=M.hunt.scanLog||{}; const sk=t.x+","+t.y; const rescan=(M.hunt.scanLog[sk]===M.hunt.relocations); // Session IX: rescan unchanged spot = no new info
  M.hunt.scanLog[sk]=M.hunt.relocations;
  const d=dist(t,M.hunt.hide);
  const tr=M.hunt.traces.some(tr2=>dist(tr2,t)<=1);
  const res=M.hunt.residual.some(r=>r.x===t.x&&r.y===t.y);
  let reading=rescan?"NO NEW INFO — the meter has read this spot already, and nothing here has moved since.":"";
  if(d<=1) reading="ACTIVE — <b>very close</b>. The meter is singing.";
  else if(d===2) reading="ACTIVE — faint. Something in the room has a pulse.";
  else if(res){ reading="RESIDUAL — cold. Activity happened <b>here</b>, past tense.";
   if(!M.hunt.residualFound){ M.hunt.log.push({tag:"reconstructed",text:"First residual read at ("+t.x+","+t.y+")."}); } if(!rescan)M.hunt.residualFound++; }
  else if(tr) reading="RESIDUAL — <b>fresh slime</b>. A trail. It moves.";
  else reading="AMBIENT — catering dust and one dead battery.";
  if(!rescan&&(d<=2||res||tr))M.hunt.intel=true; // fruitless-turn ladder: only real reads reset it
  log("🔬 <b>"+b.name+"</b> scans ("+t.x+","+t.y+"): "+reading);
  fFloat(px,py-34,reading.split(" ")[0],"#5aa7e8");
  drawStatus("Scan logged: "+reading.replace(/<[^>]*>/g,""));
  renderHud(); saveState(); return; }
 if(M.mode==="hinspect"){
  const f=furnAt(t.x,t.y);
  if(!f){ drawStatus("That's floor, not furniture."); return; }
  if(dist(b,f)>1){ drawStatus("Too far to put your hands on it. Step next to it first."); return; }
  if(b.ap<=0){ drawStatus(b.name+" is out of actions."); return; }
  b.ap--; M.hunt.inspects++; M.hunt.heat=Math.min(100,M.hunt.heat+12);
  const [px,py]=tileToPx(f.x,f.y);
  if(f.x===M.hunt.hide.x&&f.y===M.hunt.hide.y){ revealGhost("inspected"); return; }
  AC.squelch();
  if(M.hunt.residual.some(r=>r.x===f.x&&r.y===f.y)){
   fFloat(px,py-30,"RESIDUE","#8a6adf");
   log("🔎 <b>"+b.name+"</b> inspects the "+FURN_NAME[f.t]+": slime residue, dried at the edges. <b>Something fed here. It isn't here now.</b>");
   M.hunt.residualFound++; M.hunt.intel=true; }
  else { fFloat(px,py-30,"clear","#c9bfa5");
   log("🔎 <b>"+b.name+"</b> inspects the "+FURN_NAME[f.t]+": dust, crumbs, one stain that turns out to be marinara. Nothing."); }
  drawStatus("Inspected. Nothing under it — this time.");
  renderHud(); saveState(); return; }
 if(M.mode==="hobserve"){
  if(dist(b,t)>4||!los(b,t)){ drawStatus("Observe reaches 4 tiles with a clear line."); return; }
  if(b.ap<=0){ drawStatus(b.name+" is out of actions."); return; }
  b.ap=0; M.hunt.observes++; M.hunt.heat=Math.min(100,M.hunt.heat+3); // Session IX: Observe consumes ALL remaining AP
  const d=dist(t,M.hunt.hide);
  if(d<=2){
   if(Math.random()<0.65){ M.hunt.anomalies++;
    const f=furnAt(M.hunt.hide.x,M.hunt.hide.y);
    const [px,py]=tileToPx(t.x,t.y); fFloat(px,py-34,"IT MOVED","#8a6adf",true); AC.tone(180,0.5,"sine",0.05,120);
    log("👀 <b>"+b.name+"</b> watches: the "+FURN_NAME[f.t]+" nearby... <b>something under it shifted. Deniable. Barely.</b>");
    M.hunt.log.push({tag:"witnessed",text:b.name+" saw the "+FURN_NAME[f.t]+" move ("+M.hunt.round+")."});
    drawStatus("You saw it. Something is under that."); M.hunt.intel=true; }
   else { log("👀 <b>"+b.name+"</b> watches: the room breathes. Or the vents do."); drawStatus("Nothing definite. Keep watching."); } }
  else { const tr=M.hunt.traces.find(tr2=>dist(tr2,t)<=1);
   if(tr){ log("👀 <b>"+b.name+"</b> watches: a slime trail, still wet — it heads <b>"+compassWord(tr.dx,tr.dy)+"</b>.");
    M.hunt.tracesFound++; M.hunt.intel=true; drawStatus("Trail evidence. Follow it."); }
   else { log("👀 <b>"+b.name+"</b> watches: stillness. The kind you don't trust."); drawStatus("Quiet. Too quiet."); } }
  renderHud(); saveState(); return; }
};

/* ---------- end turn (hunt) ---------- */
window.endTurn=function(){
 if(!huntOn()){ baseEndTurn(); saveState(); return; }
 huntEndTurn();
};
function huntEndTurn(){
 M.busters.forEach(b=>{ b.ap=2; });
 M.hunt.round++; M.mode="move";
 M.hunt.heat=Math.min(100,M.hunt.heat+(new URLSearchParams(location.search).get("fast")?38:0)); // Session IX: no fixed turn count — investigation + ghost behavior only
 dryTick();
 checkStage();
 flareTick();
 if(huntOn()) drawStatus("Hunt round "+M.hunt.round+". "+selBuster().name+"'s move.");
 renderHud(); renderBtns(); saveState();
}
function checkStage(){
 const heat=M.hunt.heat;
 const st=heat>=90?3:heat>=70?2:heat>=40?1:0;
 if(st>M.hunt.stage){
  M.hunt.stage=st;
  if(st===1){
   M.shake=3; AC.thud();
   log("🟡 The chandelier sways. Nobody touched it. A palm shivers in dead air.");
   const pl=M.furn.find(f=>f.t==="plant");
   if(pl){ const [px,py]=tileToPx(pl.x,pl.y); fFloat(px,py-40,"shivers","#8a6adf"); } }
  else if(st===2){
   M.shake=5; AC.noise(0.4,0.12,300,90);
   log("🟠 The lights gutter. Something heavy slides across the parquet, one long line.");
   if(M.hunt.relocations<2) relocateGhost(); }
  else if(st===3){ revealGhost("manifested"); }
 }
}
function dryTick(){ // Steve's Dec 19 ruling: fruitless turns must escalate the room's activity
 const h=M.hunt; if(h.revealed)return;
 if(h.intel){ h.dry=0; h.intel=false; return; }
 h.intel=false; h.dry++;
 const bump=h.dry>=3?6:h.dry===2?4:2;
 h.heat=Math.min(100,h.heat+bump); // the ghost's own restlessness feeds the hidden clock
 if(h.dry===1){ M.shake=2; AC.thud(); log("🟡 Somewhere behind the stage curtain, a single glass rings once, and stops."); }
 else if(h.dry===2){ M.shake=3; AC.noise(0.35,0.1,240,80); log("🟠 The buffet doors swing on their own. Once. Then they hang still, like something is listening back."); }
 else { M.shake=4; AC.noise(0.5,0.14,180,70); const lines=[
   "🟠 Every wall sconce leans its flame the same direction, against the draft.",
   "🟠 The parquet creaks in one long slow wave, floorboard by floorboard, toward the far wall.",
   "🟠 The chandelier sheds a fine rain of dust. It falls in a perfectly straight line.",
   "🟠 A cold tide rolls across the parquet, and the piano's lid lifts a finger's width."];
  log(lines[(h.dry-3)%lines.length]); }
}
function flareTick(){ // pre-reveal telegraph: the reveal reads as the room's escalation, never a pop
 const h=M.hunt; if(h.revealed||h.flared||h.heat<80)return;
 h.flared=true; M.shake=6; AC.noise(0.6,0.16,120,60);
 log("🔴 The whole room holds its breath. Every glass hums one low note. He's about to give himself up.");
}
function relocateGhost(){
 const opts=HIDE_CANDIDATES.filter(c=>!(c[0]===M.hunt.hide.x&&c[1]===M.hunt.hide.y)
  &&!M.hunt.residual.some(r=>r.x===c[0]&&r.y===c[1]));
 if(!opts.length)return;
 const dest=opts[Math.floor(Math.random()*opts.length)];
 M.hunt.heat=Math.min(100,M.hunt.heat+8); // ghost behavior feeds the hidden clock
 // BFS path from a free tile near the old prop to a free tile near the new prop
 const start=freeNear(M.hunt.hide), goal=freeNear({x:dest[0],y:dest[1]});
 if(!start||!goal)return;
 const seen=new Map([[key(start.x,start.y),null]]);
 const q=[[start.x,start.y,0]]; let endKey=null;
 while(q.length){ const [x,y,d]=q.shift();
  if(x===goal.x&&y===goal.y){ endKey=key(x,y); break; }
  if(d>=9)continue;
  for(const [dx,dy] of DIR8){ const nx=x+dx,ny=y+dy;
   if(nx<0||ny<0||nx>=W||ny>=H||furnAt(nx,ny)||occupied(nx,ny)||seen.has(key(nx,ny)))continue;
   seen.set(key(nx,ny),key(x,y)); q.push([nx,ny,d+1]); } }
 if(!endKey)return;
 const path=[]; let k=endKey;
 while(k&&k!==key(start.x,start.y)){ const p=seen.get(k); if(!p)break;
  const [px2,py2]=k.split(",").map(Number); const [ppx,ppy]=p.split(",").map(Number);
  path.unshift({x:px2,y:py2,dx:px2-ppx,dy:py2-ppy}); k=p; }
 M.hunt.hide={x:dest[0],y:dest[1]};
 M.hunt.traces=path.slice(1,7).map(s=>({x:s.x,y:s.y,dx:s.dx,dy:s.dy}));
 M.hunt.relocations++;
}
function freeNear(p){
 for(const [dx,dy] of shuffleArr(DIR8)){ const nx=p.x+dx,ny=p.y+dy;
  if(nx>=0&&ny>=0&&nx<W&&ny<H&&!furnAt(nx,ny)&&!occupied(nx,ny))return {x:nx,y:ny}; }
 return null;
}

/* ---------- the reveal ---------- */
function revealGhost(reason){
 const h=M.hunt; if(h.revealed)return;
 h.revealed=true;
 const spot=freeNear(h.hide)||{x:h.hide.x,y:h.hide.y};
 const g=M.ghost;
 g.x=spot.x; g.y=spot.y; g.fx=spot.x; g.fy=spot.y;
 M.round=1; M.mode="move"; M.reach=new Map();
 M.busters.forEach(b=>{ b.fx=b.x; b.fy=b.y; b.path=[]; }); // Session IX: remaining AP carries into combat — no refill, no bonus round
 const [gx,gy]=tileToPx(g.x,g.y);
 fSparks(gx,gy-24,26,"#5adc5a",4.2); fRing(gx,gy-12,"#5adc5a",70); fFloat(gx,gy-58,"REVEALED!","#5adc5a",true);
 M.shake=9; AC.squelch(); setTimeout(()=>AC.win(),250);
 h.foundVia=reason;
 log("👻 <b>REVEAL.</b> "+(reason==="manifested"?"It stops hiding. It never liked hiding anyway.":"There it is — the "+FURN_NAME[(furnAt(h.hide.x,h.hide.y)||{}).t]||"prop")+". <b>Slimer.</b> Class V free-roamer, mouth first.");
 log("🧭 The squad holds its ground — <b>positioning carries into combat.</b> Round 1 begins.");
 h.log.push({tag:"confirmed",text:"Ghost revealed by "+(reason==="manifested"?"manifestation (Disturbance Clock filled)":"close inspection")+" on hunt round "+(h.round-0)+", at ("+g.x+","+g.y+")."});
 h.log.push({tag:"confirmed",text:h.relocations+" relocation"+(h.relocations===1?"":"s")+" on record; "+h.residualFound+" residual, "+h.anomalies+" anomaly, "+h.tracesFound+" trail read"+(h.tracesFound===1?"":"s")+"."});
 baseRenderHud(); baseRenderBtns();
 drawStatus("Combat. Stream, wrangle, drag, spring. The invoice is watching.");
 saveState();
}

/* ---------- render layer: hidden ghost + hunt overlay ---------- */
window.drawSlimer=function(g){ baseDrawSlimer(g); }; // seep handled inside art2d-anim (hunt guard)
window.paint=function(){ basePaint(); if(huntOn())drawHuntOverlay(); };
function drawHuntOverlay(){
 if(!M||M.over)return;
 const b=selBuster();
 if(b&&!M.over){
  if(M.mode==="hscan"){ highlightTiles(t=>dist(b,t)<=3&&los(b,t),"rgba(90,167,232,0.16)"); }
  if(M.mode==="hobserve"){ highlightTiles(t=>dist(b,t)<=4&&los(b,t),"rgba(244,234,210,0.10)"); }
  if(M.mode==="hinspect"){ highlightTiles(t=>{ const f=furnAt(t.x,t.y); return f&&dist(b,f)<=1; },"rgba(232,178,58,0.22)"); }
 }
 if(new URLSearchParams(location.search).get("peek")){
  const [hx,hy]=tileToPx(M.hunt.hide.x,M.hunt.hide.y);
  ctx.save(); ctx.strokeStyle="#e05a4a"; ctx.setLineDash([5,4]); ctx.lineWidth=2;
  ctx.beginPath(); ctx.ellipse(hx,hy,24,11,0,0,7); ctx.stroke(); ctx.restore(); }
 // slime trail (fresh relocations)
 for(const tr2 of M.hunt.traces){ const [px,py]=tileToPx(tr2.x,tr2.y);
  const a=0.35+0.25*Math.sin(Date.now()/700+tr2.x);
  ctx.save(); ctx.globalAlpha=Math.max(0.15,a); ctx.fillStyle="#3f9e46";
  ctx.beginPath(); ctx.ellipse(px,py+4,12,5,0,0,7); ctx.fill();
  ctx.beginPath(); ctx.ellipse(px+6,py-2,5,2.4,0,0,7); ctx.fill(); ctx.restore(); }
}
function highlightTiles(pred,col){
 for(let y=0;y<H;y++)for(let x=0;x<W;x++){
  if(!pred({x,y}))continue;
  const [px,py]=tileToPx(x,y);
  ctx.fillStyle=col; ctx.beginPath(); ctx.ellipse(px,py,20*tileScale(y),10*tileScale(y),0,0,7); ctx.fill(); }
}

/* ---------- invoice + Janine's debrief ---------- */
window.overlay=function(html){
 baseOverlay(html);
 try{
  if(html.indexOf('class="receipt"')>=0&&M&&M.hunt){
   try{ localStorage.removeItem("gb-phase1-save"); }catch(e){}
   const h=M.hunt;
   const rows=h.log.map(l2=>`<div class="tiny" style="text-align:left;"><b style="color:${l2.tag==="witnessed"?"#e05a4a":l2.tag==="reconstructed"?"#8a6adf":"#1e8449"}">[${l2.tag.toUpperCase()}]</b> ${l2.text}</div>`).join("");
   const total=$("ovcard").querySelector(".tot td:last-child");
   const card=document.createElement("div");
   card.innerHTML=`<div class="rule"></div>
    <div style="text-align:center;font-size:12px;letter-spacing:1px;">JANINE'S DEBRIEF — FOR THE FILE</div>
    <div style="margin-top:4px;">${rows||'<div class="tiny">Blind luck and a proton pack. Filed under \"technique\".</div>'}</div>
    <div class="tiny" style="margin-top:6px;">Witnessed = seen live · Reconstructed = evidence after the fact · Confirmed = on the record</div>`;
   const rec=$("ovcard").querySelector(".receipt");
   if(rec)rec.appendChild(card);
  }
  if(html.indexOf("TACTICAL RETREAT")>=0){ try{ localStorage.removeItem("gb-phase1-save"); }catch(e){} }
 }catch(e){}
};

/* ---------- help ---------- */
window.showHelp=function(){
 overlay(`
  <h2>HOW TO HUNT (AND THEN HOW TO BUST)</h2>
  <p style="text-align:left">
  <b>PHASE 1 — THE HUNT</b><br>
  🚶 <b>Move</b> — 4 tiles per AP, 2 AP each.<br>
  🔬 <b>Scan</b> — coarse, honest. Ambient / residual / active by real proximity. Raises the clock a little.<br>
  🔎 <b>Inspect</b> — hands on a prop, adjacent only. Precise. Raises the clock a lot.<br>
  👀 <b>Observe</b> — watch a spot. Quiet evidence: movement, trails. Commits your remaining turn.<br>
  The <b>Disturbance Clock</b> climbs as you investigate: Quiet → Unease → Activity → Manifestation. Poke too hard and he stops hiding — and repositions on his own, leaving slime you can follow.<br>
  Where the squad stands at the reveal is where combat starts. <b>No free re-deploy.</b></p>
  <p style="text-align:left">
  <b>PHASE 2 — THE BUST</b><br>
  ⚡ <b>Stream</b> — range 5, line of sight. Drains 25 (+10 crossed, +5 weakness, +5 Ray). Under 50 he's wrangleable: streams drag him. Ray drags 2.<br>
  ▣ <b>Trap</b> — clear tile next to a buster. Every deploy costs 1 AP now (Session IX) — Winston pays too, and carries 2.<br>
  🪤 <b>Spring</b> — 100% under 25 stamina, 75% under 40, 50% under 50.<br>
  🍽️ The invoice is the score. The pony is off-limits.</p>
  <p><button id="back">Back to the hunt</button></p>`);
 $("back").onclick=()=>{ if(M)hideOverlay(); else showTitle(); };
};

/* ---------- title card ---------- */
window.showTitle=function(){
 SCREEN="title"; renderBtns();
 let resume="";
 try{ if(localStorage.getItem("gb-phase1-save"))resume=`<p><button class="big" id="resume">🧾 Resume the bust (autosave)</button></p>`; }catch(e){}
 overlay(`
  <h2>JOB 1 · PHASE 1<br><span class="o">THE SEDGEWICK BALLROOM — THE HUNT</span></h2>
  <p><b>Client brief:</b> <i>"The ballroom's been acting strange. Noises after closing. Somebody says the buffet moved."</i></p>
  <p><b>HUNT → REVEAL → WRANGLE → TRAP → BILL.</b> The ghost is hiding in something ordinary. Scan for the truth, inspect for the catch, observe for the cheap tell. Every investigation winds a hidden clock — the room tells the rest: a swaying chandelier, a shivering palm, guttering lights. Rescanning a spot nothing has touched teaches you nothing.</p>
  <p>Where you're standing when he shows is where you fight from. <b>Then: stream, wrangle, spring, invoice.</b> Fee $5,000, every broken chair off the top.</p>
  <p class="tiny">Yes, there is a party pony. No, you may not bill the pony. — Janine</p>
  <p><button class="big" id="go">🔦 Start the hunt</button></p>
  ${resume}
  <p class="tiny">built by Fo · art direction Dunc · hunt rules: Session VIII, playtest-proven · for Steve</p>`);
 $("go").onclick=()=>{ AC.blip(); startMission(); };
 const rb=$("resume"); if(rb)rb.onclick=()=>{ AC.blip(); resumeState(); };
};

/* ---------- 'Ain't Afraid' ironman autosave ---------- */
function saveState(){
 if(!M||M.over)return;
 try{ M.reach=undefined; localStorage.setItem("gb-phase1-save",JSON.stringify(M)); M.reach=new Map(); }catch(e){}
}
function resumeState(){
 let s=null; try{ s=localStorage.getItem("gb-phase1-save"); }catch(e){}
 if(!s)return showTitle();
 try{
  M=JSON.parse(s); M.reach=new Map();
  M.busters.forEach(b=>{ b.fx=b.x; b.fy=b.y; b.path=[]; });
  M.ghost.fx=M.ghost.x; M.ghost.fy=M.ghost.y;
  for(const k2 in FX)FX[k2].length=0;
  SCREEN="mission"; hideOverlay();
  logClear(); log("🧾 Resumed from autosave. <i>'Ain't afraid of no save file.'</i>");
  if(huntOn()){ renderHud(); renderBtns(); drawStatus("Back on the hunt, round "+M.hunt.round+"."); }
  else { baseRenderHud(); baseRenderBtns(); drawStatus("Back in the fight."); }
 }catch(e){ showTitle(); }
}

showTitle(); renderBtns();
