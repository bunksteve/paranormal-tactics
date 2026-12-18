/* Painterly 2D reskin (Option B) for sedgewick.html - Fo, Dec 18 2026.
   Loads Dunc's sprite + room assets and overrides the art layer:
   paint(), drawBusterF(), drawSlimer(), renderHud() (portrait add-on).
   Falls back to the original vector art if an asset fails to load. */
(function(){
const IMGS = {
  peter:'assets/sprites/venkman.png',
  ray:'assets/sprites/ray.png',
  egon:'assets/sprites/egon.png',
  winston:'assets/sprites/winston.png',
  slimerIdle:'assets/sprites/slimer-idle.png',
  slimerLunge:'assets/sprites/slimer-lunge.png',
  chandelier:'assets/room/chandelier.png',
  floor:'assets/room/floor-tile-1024.png',
  wall:'assets/room/wall-band.png'
};
const V = '1';
const S = { ok:false, baked:false, imgs:{}, back:null };
let pending = 0;
for (const k in IMGS){
  const im = new Image();
  pending++;
  im.onload = im.onerror = function(){ if (--pending === 0){ S.ok = true; S.baked = false; } };
  im.src = IMGS[k] + '?v=' + V;
  S.imgs[k] = im;
}

/* originals from the base slice (that script runs before this one) */
const oldPaint = window.paint, oldBuster = window.drawBusterF,
      oldSlimer = window.drawSlimer, oldHud = window.renderHud;

function quadTex(c, im, tl, tr, br, bl){
  const w = im.width, h = im.height;
  const aff = function(d0,d1,d2,s0,s1,s2){
    const x0=s0[0],y0=s0[1],x1=s1[0],y1=s1[1],x2=s2[0],y2=s2[1];
    const X0=d0[0],Y0=d0[1],X1=d1[0],Y1=d1[1],X2=d2[0],Y2=d2[1];
    const D = x0*(y1-y2)-x1*(y0-y2)+x2*(y0-y1);
    const A = (X0*(y1-y2)-X1*(y0-y2)+X2*(y0-y1))/D;
    const B = (Y0*(y1-y2)-Y1*(y0-y2)+Y2*(y0-y1))/D;
    const C = (X0*(x2-x1)-X1*(x2-x0)+X2*(x1-x0))/D;
    const Dd = (Y0*(x2-x1)-Y1*(x2-x0)+Y2*(x1-x0))/D;
    const E = (X0*(x1*y2-x2*y1)-X1*(x0*y2-x2*y0)+X2*(x0*y1-x1*y0))/D;
    const F = (Y0*(x1*y2-x2*y1)-Y1*(x0*y2-x2*y0)+Y2*(x0*y1-x1*y0))/D;
    c.transform(A,B,C,Dd,E,F);
  };
  c.save(); aff(tl,tr,bl,[0,0],[w,0],[0,h]); c.drawImage(im,0,0); c.restore();
  c.save(); aff(tr,br,bl,[w,0],[w,h],[0,h]); c.drawImage(im,0,0); c.restore();
}

function bakeRoom(){
  const cv = document.createElement('canvas'); cv.width = 960; cv.height = 600;
  const c = cv.getContext('2d');
  c.fillStyle = '#0e0b08'; c.fillRect(0,0,960,600);
  const wall = S.imgs.wall, tile = S.imgs.floor;
  if (wall && wall.width){
    const wh = 205, ww = wall.width*wh/wall.height;
    for (let x=0; x<960; x+=ww) c.drawImage(wall, x, 27, ww, wh);
    const g = c.createLinearGradient(0,27,0,225);
    g.addColorStop(0,'rgba(6,3,2,0.55)'); g.addColorStop(0.65,'rgba(6,3,2,0.18)'); g.addColorStop(1,'rgba(0,0,0,0)');
    c.fillStyle = g; c.fillRect(0,27,960,200);
  } else { c.fillStyle = '#1a1410'; c.fillRect(0,27,960,205); }
  if (tile && tile.width){
    for (let y=0; y<window.H; y++) for (let x=0; x<window.W; x++){
      quadTex(c, tile,
        window.floorPt(x/window.W, y/window.H), window.floorPt((x+1)/window.W, y/window.H),
        window.floorPt((x+1)/window.W, (y+1)/window.H), window.floorPt(x/window.W, (y+1)/window.H));
    }
    c.beginPath();
    c.moveTo(window.FLOOR.tl[0],window.FLOOR.tl[1]); c.lineTo(window.FLOOR.tr[0],window.FLOOR.tr[1]);
    c.lineTo(window.FLOOR.br[0],window.FLOOR.br[1]); c.lineTo(window.FLOOR.bl[0],window.FLOOR.bl[1]);
    c.closePath();
    const g2 = c.createLinearGradient(0,215,0,580);
    g2.addColorStop(0,'rgba(6,3,2,0.5)'); g2.addColorStop(0.35,'rgba(6,3,2,0.2)'); g2.addColorStop(1,'rgba(6,3,2,0)');
    c.fillStyle = g2; c.fill();
  } else {
    c.fillStyle = '#4a382a'; c.beginPath();
    c.moveTo(window.FLOOR.tl[0],window.FLOOR.tl[1]); c.lineTo(window.FLOOR.tr[0],window.FLOOR.tr[1]);
    c.lineTo(window.FLOOR.br[0],window.FLOOR.br[1]); c.lineTo(window.FLOOR.bl[0],window.FLOOR.bl[1]);
    c.closePath(); c.fill();
  }
  S.back = cv; S.baked = true;
}

function chandeliers(){
  const im = S.imgs.chandelier;
  if (!(im && im.complete && im.width)) return;
  const spots = [[330,0.24,310],[640,0.20,290]];
  for (const sp of spots){
    const x = sp[0], s = sp[1], poolY = sp[2];
    const h = im.height*s, w = im.width*s;
    const flick = 0.85 + 0.15*Math.sin(Date.now()/300 + x);
    const gl = ctx.createRadialGradient(x, poolY, 4, x, poolY, 170*flick);
    gl.addColorStop(0,'rgba(255,214,140,0.15)'); gl.addColorStop(1,'rgba(255,214,140,0)');
    ctx.fillStyle = gl; ctx.fillRect(x-180, poolY-170, 360, 350);
    ctx.drawImage(im, x-w/2, -6, w, h);
  }
}

function spriteAt(im, x, bottomY, h, anchor){
  const w = im.width/im.height*h;
  ctx.drawImage(im, x-w/2, bottomY - h*anchor, w, h);
}

window.paint = function(){
  if (!S.ok){ oldPaint(); return; }
  if (!S.baked){ try { bakeRoom(); } catch(e){ oldPaint(); return; } }
  ctx.clearRect(0,0,window.CW,window.CH);
  ctx.save();
  if (window.M && window.M.shake > 0.3) ctx.translate(window.rnd(-window.M.shake,window.M.shake), window.rnd(-window.M.shake,window.M.shake));
  ctx.drawImage(S.back, 0, 0);
  chandeliers();
  const motes = (window.M && window.M.motes) ? window.M.motes : [];
  for (const m of motes){
    ctx.fillStyle = 'rgba(255,230,180,' + (0.05 + 0.05*Math.sin(m.p*2)) + ')';
    ctx.beginPath(); ctx.arc(m.x,m.y,m.s,0,7); ctx.fill();
  }
  if (!window.M){ ctx.restore(); window.vignette(); return; }
  const M = window.M, b = window.selBuster();
  if (b && !M.over){
    if (M.mode === 'move'){ const r = window.reachable(b, 4*b.ap);
      for (const k of r.keys()){ const p = k.split(','); const x=+p[0], y=+p[1]; const pp = window.tileToPx(x,y);
        ctx.fillStyle = 'rgba(122,232,140,0.22)'; ctx.beginPath();
        ctx.ellipse(pp[0],pp[1],20*window.tileScale(y),10*window.tileScale(y),0,0,7); ctx.fill(); } }
    if (M.mode === 'stream' && !M.ghost.caught){ const ok = window.dist(b,M.ghost) <= 5 && window.los(b,M.ghost);
      const gp = window.tileToPx(M.ghost.x, M.ghost.y);
      ctx.fillStyle = ok ? 'rgba(255,140,46,0.25)' : 'rgba(224,90,74,0.14)';
      ctx.beginPath(); ctx.ellipse(gp[0],gp[1],26*window.tileScale(M.ghost.y),13*window.tileScale(M.ghost.y),0,0,7); ctx.fill(); }
    if (M.mode === 'scan'){ for (let y2=0;y2<window.H;y2++) for (let x2=0;x2<window.W;x2++){
      if (window.dist(b,{x:x2,y:y2}) > 3 || !window.los(b,{x:x2,y:y2})) continue;
      const pp = window.tileToPx(x2,y2); ctx.fillStyle = 'rgba(90,167,232,0.14)';
      ctx.beginPath(); ctx.ellipse(pp[0],pp[1],20*window.tileScale(y2),10*window.tileScale(y2),0,0,7); ctx.fill(); } }
    if (M.mode === 'trap' && M.stock[b.name] > 0){
      const dirs = [[1,0],[-1,0],[0,1],[0,-1]];
      for (const d of dirs){ const nx=b.x+d[0], ny=b.y+d[1];
        if (nx<0||ny<0||nx>=window.W||ny>=window.H||window.furnAt(nx,ny)||window.occupied(nx,ny)||M.traps.some(function(t){return t.x===nx&&t.y===ny;})) continue;
        const pp = window.tileToPx(nx,ny); ctx.fillStyle = 'rgba(232,178,58,0.3)';
        ctx.beginPath(); ctx.ellipse(pp[0],pp[1],20*window.tileScale(ny),10*window.tileScale(ny),0,0,7); ctx.fill(); } }
  }
  for (const sp of M.splats){ const pp = window.tileToPx(sp.x, sp.y);
    ctx.save(); ctx.translate(pp[0],pp[1]); ctx.rotate(sp.rot); ctx.fillStyle = 'rgba(63,158,70,.5)';
    for (const bl of sp.blobs){ ctx.beginPath(); ctx.ellipse(bl.dx,bl.dy,bl.rx,bl.ry,0,0,7); ctx.fill(); }
    ctx.restore(); }
  const draws = [];
  for (const f of M.furn) draws.push({y:f.y, fn:function(){ window.drawFurn(f); }});
  for (const t of M.traps) draws.push({y:t.y, fn:function(){ window.drawTrap(t); }});
  draws.push({y:M.pony.fy, fn:function(){ window.drawPony(M.pony); }});
  if (!M.ghost.caught || Date.now()-M.ghost.dying < 900) draws.push({y:M.ghost.fy, fn:function(){ window.drawSlimer(M.ghost); }});
  for (const b2 of M.busters) draws.push({y:b2.fy, fn:function(){ window.drawBusterF(b2); }});
  draws.sort(function(a,c){ return a.y-c.y; });
  for (const d of draws) d.fn();
  for (const bm of FX.beams) window.drawBeam(bm);
  for (const s2 of FX.sparks){ ctx.globalAlpha = 1-s2.t/s2.life; ctx.fillStyle = s2.col;
    ctx.beginPath(); ctx.arc(s2.x,s2.y,s2.s,0,7); ctx.fill(); ctx.globalAlpha = 1; }
  for (const s2 of FX.wisps){ ctx.globalAlpha = (1-s2.t/s2.life)*0.5; ctx.fillStyle = '#5adc5a';
    ctx.beginPath(); ctx.arc(s2.x,s2.y,s2.s,0,7); ctx.fill(); ctx.globalAlpha = 1; }
  for (const s2 of FX.puffs){ ctx.globalAlpha = (1-s2.t/s2.life)*0.4; ctx.fillStyle = '#cbbfa4';
    ctx.beginPath(); ctx.arc(s2.x,s2.y,s2.s*(1+s2.t*2),0,7); ctx.fill(); ctx.globalAlpha = 1; }
  for (const s2 of FX.crumbs){ ctx.globalAlpha = 1-s2.t/s2.life; ctx.fillStyle = s2.col;
    ctx.fillRect(s2.x,s2.y,2.4,2.4); ctx.globalAlpha = 1; }
  for (const r2 of FX.rings){ const k = r2.t/r2.life; ctx.globalAlpha = 1-k;
    ctx.strokeStyle = r2.col; ctx.lineWidth = 3;
    ctx.beginPath(); ctx.ellipse(r2.x,r2.y,r2.max*k,r2.max*k*0.5,0,0,7); ctx.stroke(); ctx.globalAlpha = 1; }
  ctx.textAlign = 'center';
  for (const f2 of FX.floats){ const k = f2.t/f2.life; ctx.globalAlpha = 1-k;
    ctx.font = (f2.big?'bold 20px':'bold 14px') + ' Verdana'; ctx.lineWidth = 3.4;
    ctx.strokeStyle = '#14100a'; ctx.strokeText(f2.txt,f2.x,f2.y);
    ctx.fillStyle = f2.col; ctx.fillText(f2.txt,f2.x,f2.y); ctx.globalAlpha = 1; }
  ctx.restore();
  window.vignette();
};

window.drawBusterF = function(b){
  const M = window.M;
  const pp = window.tileToPx(b.fx,b.fy); const cx = pp[0], cy = pp[1];
  const sc = window.tileScale(b.y)*(b.path && b.path.length ? 1+Math.abs(Math.sin(Date.now()/90))*0.12 : 1);
  if (b.i === M.sel && !M.over){
    ctx.strokeStyle = '#e8b23a'; ctx.lineWidth = 3;
    ctx.globalAlpha = 0.6+0.4*Math.sin(Date.now()/220);
    ctx.beginPath(); ctx.ellipse(cx,cy+4,20*sc,9*sc,0,0,7); ctx.stroke(); ctx.globalAlpha = 1;
  }
  window.tileShadow(cx,cy,30);
  const im = S.imgs[b.name.toLowerCase()];
  if (im && im.complete && im.width){
    spriteAt(im, cx, cy+12*sc, 64*sc, 1);
  } else { oldBuster(b); }
  ctx.font = 'bold 10px Verdana'; ctx.textAlign = 'center';
  ctx.fillStyle = 'rgba(10,8,5,.65)';
  const tw = ctx.measureText(b.name).width+10;
  ctx.fillRect(cx-tw/2, cy-64*sc, tw, 13);
  ctx.fillStyle = '#f4ead2'; ctx.fillText(b.name, cx, cy-54*sc);
  if (b.slimedFx > 0.02){ ctx.globalAlpha = b.slimedFx*0.7; ctx.fillStyle = '#5adc5a';
    ctx.beginPath(); ctx.ellipse(cx,cy-20*sc,12*sc,20*sc,0,0,7); ctx.fill(); ctx.globalAlpha = 1; }
};

const GT = { x:null, y:null, t:0 };
window.drawSlimer = function(g){
  const M = window.M;
  if (g.caught && Date.now()-g.dying > 900) return;
  const idle = S.imgs.slimerIdle, lunge = S.imgs.slimerLunge;
  if (!((idle && idle.complete && idle.width) || (lunge && lunge.complete && lunge.width))){ oldSlimer(g); return; }
  const pp = window.tileToPx(g.fx,g.fy); const cx = pp[0], cy = pp[1];
  const sc = window.tileScale(g.y)*1.15;
  if (g.fx !== GT.x || g.fy !== GT.y){ GT.x = g.fx; GT.y = g.fy; GT.t = Date.now(); }
  const lunging = (Date.now() - GT.t) < 750;
  const im = (lunging && lunge && lunge.complete && lunge.width) ? lunge : idle;
  let k = 1, X = cx, Y = cy;
  if (g.caught){ const dt = (Date.now()-g.dying)/900; k = Math.max(0,1-dt);
    const t = M.lastTrap ? window.tileToPx(M.lastTrap.x, M.lastTrap.y) : [cx,cy];
    X = window.lerp(cx, t[0], dt); Y = window.lerp(cy, t[1]-10, dt); }
  ctx.save(); ctx.translate(X,Y);
  ctx.rotate(Math.sin(Date.now()/260)*0.06 + g.wob*Math.sin(Date.now()/40)*0.1);
  ctx.scale(k,k);
  window.tileShadow(0, 14, 40*sc);
  if (im){ spriteAt(im, 0, 14, (im===lunge ? 66 : 76)*sc, 0.88); }
  if (g.flash > 0.02){ ctx.globalAlpha = g.flash*0.75; ctx.fillStyle = '#fff';
    ctx.beginPath(); ctx.ellipse(0,-14*sc,26*sc,26*sc,0,0,7); ctx.fill(); ctx.globalAlpha = 1; }
  ctx.restore();
  if (!g.caught){
    ctx.strokeStyle = g.stam <= 50 ? '#e8b23a' : 'rgba(255,255,255,.25)'; ctx.lineWidth = 3;
    ctx.beginPath(); ctx.ellipse(X,Y+16,24*sc,10*sc,0,0,Math.PI*2*(g.stam/g.max)); ctx.stroke();
  }
};

/* HUD portraits cropped from the full-res sprites */
try {
  const st = document.createElement('style');
  st.textContent = '.bcard,.gcard{position:relative}' +
    '.art2-port{position:absolute;right:6px;top:5px;width:32px;height:32px;object-fit:cover;object-position:50% 12%;border-radius:5px;box-shadow:0 1px 5px rgba(0,0,0,.55);pointer-events:none}' +
    '.art2-port.art2-ghost{object-position:50% 18%}';
  document.head.appendChild(st);
} catch(e){}
window.renderHud = function(){
  oldHud();
  try {
    if (!window.M) return;
    const cards = document.querySelectorAll('.bcard');
    cards.forEach(function(el,i){
      const b = window.M.busters[i]; if (!b) return;
      const im = S.imgs[b.name.toLowerCase()];
      if (!im || !im.complete || !im.width || el.querySelector('.art2-port')) return;
      const p = document.createElement('img'); p.className = 'art2-port'; p.src = im.src; el.appendChild(p);
    });
    const gc = document.querySelector('.gcard');
    const si = S.imgs.slimerIdle;
    if (gc && si && si.complete && si.width && !gc.querySelector('.art2-port')){
      const p = document.createElement('img'); p.className = 'art2-port art2-ghost'; p.src = si.src; gc.appendChild(p);
    }
  } catch(e){}
};
})();
