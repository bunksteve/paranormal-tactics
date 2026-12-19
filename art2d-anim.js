/* Animation + iso facing layer for the Sedgewick 2D slice - Fo, Dec 18 2026.
   Loads Dunc's keyframes (walk/fire/wrangle/slimed/down) + iso direction set
   and re-overrides the drawers installed by art2d.js. Falls back to art2d's
   single-pose rendering if any asset is missing. */
(function(){
const KFMAP = { peter:'venkman', ray:'stantz', egon:'spengler', winston:'zeddemore' };
const IMGS = {};
const V = 'anim1';
function add(k, src){ const im = new Image(); im.src = src + '?v=' + V; IMGS[k] = im; }
const poses = ['walk-a','walk-b','fire','wrangle','slimed','down'];
for (const game in KFMAP){
  const dk = KFMAP[game];
  for (const p of poses) add(dk + '-' + p.replace('-',''), 'assets/sprites/keyframes/' + dk + '-' + p + '.png');
  for (const d of ['sw','se','nw','ne']) add(dk + '-iso-' + d, 'assets/sprites/iso-directions/' + dk + '-' + d + '.png');
}
for (const d of ['sw','se','nw','ne']) add('slimer-iso-' + d, 'assets/sprites/iso-directions/slimer-' + d + '.png');
/* ludo squad preview (candidate art, ?ludo=1): 8-frame walk cycles per facing,
   512x640, anchor 0.5/0.772 - same spec as the locked iso set */
const LUDO = /(?:^|[&])ludo=1/.test(location.search);
if (LUDO){
  const LF = ['sw','se','nw','ne'];
  for (const game in KFMAP)
    for (const d of LF) for (let n = 1; n <= 8; n++)
      add('ludo-' + KFMAP[game] + '-' + d + '-' + n, 'assets/sprites/ludo/facings-' + game + '/' + game + '-walk-' + d + '-' + n + '.png');
  for (const d of LF) for (let n = 1; n <= 8; n++)
    add('ludo-slimer-' + d + '-' + n, 'assets/sprites/ludo/facings-slimer/slimer-walk-' + d + '-' + n + '.png');
}
add('slimerwrangled', 'assets/sprites/keyframes/slimer-wrangled.png');
add('slimersuck', 'assets/sprites/keyframes/slimer-trapped-suck.png');
add('trapopen', 'assets/sprites/keyframes/trap-open.png');
add('trapclosed', 'assets/sprites/keyframes/trap-closed.png');
let pending = 0, ready = false;
const keys = Object.keys(IMGS);
for (const k of keys){ pending++; const im = IMGS[k];
  im.onload = im.onerror = function(){ if (--pending === 0) ready = true; }; }
function okImg(im){ return im && im.complete && im.width; }
function allOk(){ if (!ready) return false; for (const k of keys) if (!okImg(IMGS[k])) return false; return true; }

/* the drawers art2d.js installed */
const artBuster = window.drawBusterF, artSlimer = window.drawSlimer,
      artTrap = window.drawTrap, artSlimerIdle = null;

const LAST = {}; /* b.i -> {fx,fy,face} */
function trackFace(b){
  const p = LAST[b.i];
  if (!p){ LAST[b.i] = { fx:b.fx, fy:b.fy, face:'sw' }; return p ? p.face : 'sw'; }
  const dx = b.fx - p.fx, dy = b.fy - p.fy;
  if (Math.abs(dx) + Math.abs(dy) > 0.02){
    if (Math.abs(dx) >= Math.abs(dy)) p.face = dx > 0 ? 'se' : 'sw';
    else p.face = dy > 0 ? 'sw' : 'ne';
  }
  p.fx = b.fx; p.fy = b.fy;
  return p.face;
}
function sprite(im, x, bottomY, h, anchor){
  const w = im.width / im.height * h;
  ctx.drawImage(im, x - w/2, bottomY - h*anchor, w, h);
}
function streamOk(b){
  return M && M.ghost && !M.ghost.caught && M.sel === b.i && M.mode === 'stream' &&
    dist(b, M.ghost) <= 5 && los(b, M.ghost);
}

window.drawBusterF = function(b){
  if (!M){ artBuster(b); return; }
  const pp = tileToPx(b.fx, b.fy), cx = pp[0], cy = pp[1];
  const sc = tileScale(b.y);
  const face = trackFace(b);
  const moving = b.path && b.path.length > 0;
  if (b.i === M.sel && !M.over){
    ctx.strokeStyle = '#e8b23a'; ctx.lineWidth = 3;
    ctx.globalAlpha = 0.6 + 0.4*Math.sin(Date.now()/220);
    ctx.beginPath(); ctx.ellipse(cx, cy+4, 20*sc, 9*sc, 0, 0, 7); ctx.stroke();
    ctx.globalAlpha = 1;
  }
  const kf = KFMAP[b.name.toLowerCase()];
  let im, h, anchor, bob = 0;
  if (!b.alive){ im = IMGS[kf + '-down']; h = 74; anchor = 0.965; }
  else if (b.slimed || b.slimedFx > 0.35){ im = IMGS[kf + '-slimed']; h = 66; anchor = 0.965; }
  else if (streamOk(b)){
    im = (M.ghost.stam <= 50) ? IMGS[kf + '-wrangle'] : IMGS[kf + '-fire'];
    h = 66; anchor = 0.965;
  }
  else if (moving){
    if (LUDO){
      im = IMGS['ludo-' + kf + '-' + face + '-' + (1 + Math.floor(Date.now()/110)%8)];
      h = 84; anchor = 0.772; bob = 0;
    } else {
      im = (Math.floor(Date.now()/140) % 2) ? IMGS[kf + '-walka'] : IMGS[kf + '-walkb'];
      h = 64; anchor = 0.965; bob = Math.sin(Date.now()/90)*2.2;
    }
  }
  else { im = IMGS[kf + '-iso-' + face]; h = 84; anchor = 0.772; }
  if (!okImg(im)){ artBuster(b); return; }
  /* baked contact shadows in both new sets; no vector shadow underneath */
  sprite(im, cx, cy + 12*sc + bob, h*sc, anchor);
  ctx.font = 'bold 10px Verdana'; ctx.textAlign = 'center';
  ctx.fillStyle = 'rgba(10,8,5,.65)';
  const tw = ctx.measureText(b.name).width + 10;
  ctx.fillRect(cx - tw/2, cy - 64*sc, tw, 13);
  ctx.fillStyle = '#f4ead2'; ctx.fillText(b.name, cx, cy - 54*sc);
  if (b.slimedFx > 0.02 && !(b.slimed || b.slimedFx > 0.35)){
    ctx.globalAlpha = b.slimedFx*0.7; ctx.fillStyle = '#5adc5a';
    ctx.beginPath(); ctx.ellipse(cx, cy - 20*sc, 12*sc, 20*sc, 0, 0, 7); ctx.fill();
    ctx.globalAlpha = 1;
  }
};

function artSlimerSeep(g){
  const st = (M.hunt && M.hunt.stage) || 0;
  if (st >= 1){
    const hp = (M.hunt && M.hunt.hide) ? tileToPx(M.hunt.hide.x, M.hunt.hide.y) : tileToPx(g.fx, g.fy);
    const pp = hp;
    const a = (0.05 + 0.03 * Math.sin(Date.now()/900)) * st;
    ctx.save(); ctx.globalAlpha = Math.max(0.03, a);
    ctx.fillStyle = '#5adc5a';
    ctx.beginPath(); ctx.ellipse(pp[0], pp[1] + 6, 26, 9, 0, 0, 7); ctx.fill();
    ctx.restore();
  }
}
const GT2 = { x:null, y:null, t:0 };
window.drawSlimer = function(g){
  if (M && M.hunt && !M.hunt.revealed){ artSlimerSeep(g); return; }
  if (!M){ artSlimer(g); return; }
  if (g.caught && Date.now() - g.dying > 900) return;
  const pp = tileToPx(g.fx, g.fy), cx = pp[0], cy = pp[1];
  const sc = tileScale(g.y)*1.15;
  if (g.fx !== GT2.x || g.fy !== GT2.y){ GT2.x = g.fx; GT2.y = g.fy; GT2.t = Date.now(); }
  const lunging = Date.now() - GT2.t < 750;
  let im, h, anchor = 0.772, bob = 0;
  if (g.caught){ im = IMGS['slimersuck']; h = 92; }
  else if (lunging){ im = IMGS['slimerwrangled']; h = 92; }
  else if (g.stam <= 50){ im = IMGS['slimerwrangled']; h = 92; bob = Math.sin(Date.now()/130)*3; }
  else { im = IMGS['slimer-iso-sw']; h = 92; bob = Math.sin(Date.now()/500)*1.5; }
  if (!okImg(im)){ artSlimer(g); return; }
  let X = cx, Y = cy, k = 1;
  if (g.caught){
    const dt = (Date.now() - g.dying)/900; k = Math.max(0, 1 - dt);
    const t = M.lastTrap ? tileToPx(M.lastTrap.x, M.lastTrap.y) : [cx, cy];
    X = lerp(cx, t[0], dt); Y = lerp(cy, t[1] - 10, dt);
  }
  ctx.save(); ctx.translate(X, Y);
  ctx.rotate(Math.sin(Date.now()/260)*0.06 + g.wob*Math.sin(Date.now()/40)*0.1);
  ctx.scale(k, k);
  sprite(im, 0, 16 + bob, h*sc, anchor);
  if (g.flash > 0.02){
    ctx.globalAlpha = g.flash*0.75; ctx.fillStyle = '#fff';
    ctx.beginPath(); ctx.ellipse(0, -14*sc, 26*sc, 26*sc, 0, 0, 7); ctx.fill();
    ctx.globalAlpha = 1;
  }
  ctx.restore();
  if (!g.caught){
    ctx.strokeStyle = g.stam <= 50 ? '#e8b23a' : 'rgba(255,255,255,.25)'; ctx.lineWidth = 3;
    ctx.beginPath(); ctx.ellipse(X, Y + 16, 24*sc, 10*sc, 0, 0, Math.PI*2*(g.stam/g.max)); ctx.stroke();
  }
};

window.drawTrap = function(t){
  if (!M){ artTrap(t); return; }
  const pp = tileToPx(t.x, t.y), sc = tileScale(t.y);
  const closed = M.lastTrap && M.lastTrap.x === t.x && M.lastTrap.y === t.y && M.ghost.caught;
  const im = closed ? IMGS['trapclosed'] : IMGS['trapopen'];
  if (!okImg(im)){ artTrap(t); return; }
  sprite(im, pp[0], pp[1] + 10*sc, 46*tileScale(t.y), 0.965);
};
})();
