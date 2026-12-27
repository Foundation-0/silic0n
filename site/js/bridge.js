// Current chooses: a five-wire bridge solved with exact fractions, and the
// bowl of dissipated power whose lowest point is the settled state.
// Closed forms are the ones certified in
// studies/conductive-medium-elmore-sram-certs.
import { stage, pos, slider, clamp, Frac, C, MONO, TAU, $, group } from './lib.js';

const F = (n, d = 1) => new Frac(BigInt(n), BigInt(d));
const GRID = 200;                                        // drag snaps to 1/200 V so h stays rational

export function initBridge() {
  const net = $('#net-cv'), bowl = $('#bowl-cv');
  const g = { a: 1, b: 2, c: 2, d: 5, t: 3 };
  let sol = null;
  let pt = null;                                         // dragged point in grid steps, or null when settled
  let live = { l: 0, r: 0 };                             // voltages currently shown
  let dragging = false, heat = null;

  function solve() {
    const { a, b, c, d, t } = g;
    const s = (a + b) * (c + d) + t * (a + b + c + d);
    const X = a * (c + d) + t * (a + c), Y = c * (a + b) + t * (a + c);
    const vl = F(X, s), vr = F(Y, s);
    sol = {
      s, X, Y, vl, vr,
      shunt: F(t * (a * d - b * c), s),
      geff: F(b * X + d * Y, s),
    };
    if (!dragging && !pt) { live.l = vl.num; live.r = vr.num; }
    heat = null;
    readouts();
  }
  // P = sum of g * (voltage drop)^2 with terminals at 1 and 0
  const powerF = (vl, vr) => {
    const one = F(1), sq = (x) => x.mul(x);
    return F(g.a).mul(sq(one.sub(vl))).add(F(g.b).mul(sq(vl))).add(F(g.c).mul(sq(one.sub(vr)))).add(F(g.d).mul(sq(vr))).add(F(g.t).mul(sq(vl.sub(vr))));
  };
  const perturbF = (h, k) => {
    const sq = (x) => x.mul(x);
    return F(g.a + g.b).mul(sq(h)).add(F(g.c + g.d).mul(sq(k))).add(F(g.t).mul(sq(h.sub(k))));
  };
  const power = (l, r) => g.a * (1 - l) ** 2 + g.b * l * l + g.c * (1 - r) ** 2 + g.d * r * r + g.t * (l - r) ** 2;

  const show = (f, digits = 3) => `${f} ≈ ${f.num.toFixed(digits)}`;
  function readouts() {
    $('#net-vl').textContent = `${show(sol.vl)} V`;
    $('#net-vr').textContent = `${show(sol.vr)} V`;
    const sh = sol.shunt;
    $('#net-shunt').textContent = sh.n === 0n ? '0. The bridge is balanced.' : `${sh.n < 0n ? sh.mul(-1) : sh}, ${sh.n > 0n ? 'left to right' : 'right to left'}`;
    $('#net-shunt').className = sh.n === 0n ? 'ok' : '';
    $('#net-g').textContent = show(sol.geff);
    $('#net-p').textContent = show(sol.geff);
    if (!pt) {
      $('#net-px').textContent = 'the same. Drag the dot to move off it.';
      $('#net-id').textContent = 'h = 0';
      $('#net-id').className = '';
      return;
    }
    const vl = F(pt.l, GRID), vr = F(pt.r, GRID);
    const h = vl.sub(sol.vl), k = vr.sub(sol.vr);
    const p1 = powerF(vl, vr), ph = perturbF(h, k);
    const extra = p1.sub(sol.geff);
    $('#net-px').textContent = `${p1.num.toFixed(4)}, which is ${extra.num.toFixed(4)} more`;
    const resid = p1.sub(sol.geff).sub(ph);
    $('#net-id').textContent = `${resid} exactly, with P(h) = ${ph}`;
    $('#net-id').className = resid.n === 0n ? 'ok' : 'bad';
  }

  // ---------- network drawing ----------
  const volt = (v, a = 1) => {
    const t = clamp(v, 0, 1);
    const r = Math.round(70 + 185 * t), gg = Math.round(120 + 70 * t), b = Math.round(230 - 150 * t);
    return `rgba(${r},${gg},${b},${a})`;
  };
  function drawNet(ctx, w, h, t, dt) {
    // settle: each inner node moves in proportion to the current it fails to balance
    if (!dragging && pt === null) {
      const il = g.a * (1 - live.l) - g.b * live.l - g.t * (live.l - live.r);
      const ir = g.c * (1 - live.r) - g.d * live.r + g.t * (live.l - live.r);
      const rate = Math.min(1, dt * 0.7);
      live.l += il * rate / (g.a + g.b + g.t) * 4; live.r += ir * rate / (g.c + g.d + g.t) * 4;
      if (Math.abs(il) + Math.abs(ir) < 1e-5) { live.l = sol.vl.num; live.r = sol.vr.num; }
    }
    ctx.clearRect(0, 0, w, h);
    const N = {
      T: { x: w / 2, y: 46, v: 1 }, G: { x: w / 2, y: h - 46, v: 0 },
      L: { x: w * 0.17, y: h / 2, v: live.l }, R: { x: w * 0.83, y: h / 2, v: live.r },
    };
    const E = [
      ['a', 'T', 'L', g.a], ['b', 'L', 'G', g.b], ['c', 'T', 'R', g.c], ['d', 'R', 'G', g.d], ['t', 'L', 'R', g.t],
    ];
    for (const [name, p, q, cond] of E) {
      const A = N[p], B = N[q], cur = cond * (A.v - B.v);
      const lw = 3 + Math.sqrt(cond) * 3.2;
      const gr = ctx.createLinearGradient(A.x, A.y, B.x, B.y);
      gr.addColorStop(0, volt(A.v, 0.5)); gr.addColorStop(1, volt(B.v, 0.5));
      ctx.strokeStyle = gr; ctx.lineWidth = lw; ctx.lineCap = 'round';
      ctx.beginPath(); ctx.moveTo(A.x, A.y); ctx.lineTo(B.x, B.y); ctx.stroke();
      // moving charge: speed follows the current
      const len = Math.hypot(B.x - A.x, B.y - A.y), n = Math.max(3, Math.round(len / 34));
      const speed = cur * 0.22;
      ctx.fillStyle = C.hot; ctx.shadowColor = C.hot; ctx.shadowBlur = 8;
      if (Math.abs(cur) > 1e-4) for (let k = 0; k < n; k++) {
        const f = ((((k / n + t * speed) % 1) + 1) % 1);
        ctx.beginPath(); ctx.arc(A.x + (B.x - A.x) * f, A.y + (B.y - A.y) * f, 2.6, 0, TAU); ctx.fill();
      }
      ctx.shadowBlur = 0;
      const mx = (A.x + B.x) / 2, my = (A.y + B.y) / 2;
      const ox = mx - w / 2, oy = my - h / 2, ol = Math.hypot(ox, oy) || 1;
      ctx.font = `500 13px ${MONO}`; ctx.textAlign = 'center'; ctx.fillStyle = C.ink;
      const lx = name === 't' ? mx : clamp(mx + ox / ol * 44, 62, w - 62), ly = name === 't' ? my - 30 : my + oy / ol * 34;
      ctx.fillText(`${name} = ${cond}`, lx, ly);
      ctx.font = `400 11px ${MONO}`; ctx.fillStyle = C.ink3;
      ctx.fillText(`current ${Math.abs(cur).toFixed(3)}`, lx, ly + 15);
    }
    for (const key of ['T', 'G', 'L', 'R']) {
      const n = N[key], inner = key === 'L' || key === 'R';
      ctx.fillStyle = '#05060a'; ctx.strokeStyle = volt(n.v); ctx.lineWidth = 3;
      ctx.beginPath(); ctx.arc(n.x, n.y, inner ? 25 : 21, 0, TAU); ctx.fill(); ctx.stroke();
      ctx.fillStyle = volt(n.v); ctx.font = `500 12px ${MONO}`; ctx.textAlign = 'center';
      ctx.fillText(inner ? n.v.toFixed(3) : `${n.v} V`, n.x, n.y + 4);
    }
    // leftover current at an inner node means it has not settled
    const il = g.a * (1 - live.l) - g.b * live.l - g.t * (live.l - live.r);
    const ir = g.c * (1 - live.r) - g.d * live.r + g.t * (live.l - live.r);
    for (const [n, i] of [[N.L, il], [N.R, ir]]) {
      if (Math.abs(i) < 0.004) continue;
      ctx.strokeStyle = `rgba(255,107,94,${0.5 + 0.4 * Math.sin(t * 9)})`; ctx.lineWidth = 2;
      ctx.beginPath(); ctx.arc(n.x, n.y, 32, 0, TAU); ctx.stroke();
      ctx.fillStyle = C.bad; ctx.font = `400 11px ${MONO}`;
      ctx.fillText(`${i > 0 ? '+' : '−'}${Math.abs(i).toFixed(3)} unbalanced`, clamp(n.x, 78, w - 78), n.y + 50);
    }
    ctx.textAlign = 'left';
    ctx.fillStyle = C.ink3; ctx.font = `400 11px ${MONO}`;
    ctx.fillText('SUPPLY', N.T.x + 30, N.T.y + 4); ctx.fillText('GROUND', N.G.x + 30, N.G.y + 4);
  }

  // ---------- bowl drawing ----------
  const M = { l: 44, r: 14, t: 16, b: 38 };
  const toXY = (w, h, l, r) => [M.l + l * (w - M.l - M.r), h - M.b - r * (h - M.t - M.b)];
  function buildHeat() {
    const n = 96, img = new ImageData(n, n);
    const pmin = sol.geff.num;
    let pmax = 0;
    for (const [l, r] of [[0, 0], [1, 0], [0, 1], [1, 1]]) pmax = Math.max(pmax, power(l, r));
    for (let j = 0; j < n; j++) for (let i = 0; i < n; i++) {
      const l = (i + 0.5) / n, r = 1 - (j + 0.5) / n;
      const u = Math.sqrt((power(l, r) - pmin) / (pmax - pmin));
      const band = Math.floor(u * 14) / 14, edge = (u * 14) % 1 < 0.08 ? 0.75 : 1;
      const k = 4 * (j * n + i);
      img.data[k] = (18 + 215 * band) * edge; img.data[k + 1] = (16 + 110 * band * band + 30 * band) * edge;
      img.data[k + 2] = (40 + 70 * Math.sin(band * Math.PI)) * edge; img.data[k + 3] = 255;
    }
    const off = document.createElement('canvas'); off.width = off.height = n;
    off.getContext('2d').putImageData(img, 0, 0);
    heat = off;
  }
  function drawBowl(ctx, w, h, t) {
    if (!heat) buildHeat();
    ctx.clearRect(0, 0, w, h);
    const pw = w - M.l - M.r, ph = h - M.t - M.b;
    ctx.imageSmoothingEnabled = true;
    ctx.drawImage(heat, M.l, M.t, pw, ph);
    ctx.strokeStyle = C.line; ctx.lineWidth = 1; ctx.strokeRect(M.l + 0.5, M.t + 0.5, pw, ph);
    ctx.fillStyle = C.ink3; ctx.font = `400 10.5px ${MONO}`; ctx.textAlign = 'center';
    for (const v of [0, 0.5, 1]) {
      ctx.fillText(v, M.l + v * pw, h - M.b + 14);
      ctx.fillText(v, M.l - 16, h - M.b - v * ph + 4);
    }
    ctx.fillStyle = C.ink2;
    ctx.fillText('left node voltage', M.l + pw / 2, h - 6);
    ctx.save(); ctx.translate(11, M.t + ph / 2); ctx.rotate(-Math.PI / 2); ctx.fillText('right node voltage', 0, 0); ctx.restore();

    const [mx, my] = toXY(w, h, sol.vl.num, sol.vr.num);
    const [px, py] = toXY(w, h, live.l, live.r);
    ctx.strokeStyle = 'rgba(255,255,255,0.75)'; ctx.lineWidth = 1.5;
    ctx.beginPath(); ctx.moveTo(mx - 9, my); ctx.lineTo(mx + 9, my); ctx.moveTo(mx, my - 9); ctx.lineTo(mx, my + 9); ctx.stroke();
    if (Math.hypot(px - mx, py - my) > 3) {
      ctx.setLineDash([4, 4]); ctx.beginPath(); ctx.moveTo(mx, my); ctx.lineTo(px, py); ctx.stroke(); ctx.setLineDash([]);
      ctx.fillStyle = '#fff'; ctx.font = `italic 400 17px "Instrument Serif", serif`;
      ctx.fillText('h', (mx + px) / 2 + 10, (my + py) / 2 - 6);
    }
    ctx.fillStyle = '#fff'; ctx.shadowColor = '#fff'; ctx.shadowBlur = 14;
    ctx.beginPath(); ctx.arc(px, py, 7 + (dragging ? 2 : Math.sin(t * 3) * 0.8), 0, TAU); ctx.fill();
    ctx.shadowBlur = 0;
    ctx.textAlign = 'left'; ctx.font = `400 10.5px ${MONO}`; ctx.fillStyle = 'rgba(255,255,255,0.85)';
    ctx.fillText('least heat', clamp(mx + 12, M.l + 4, w - 80), clamp(my + 18, M.t + 12, h - M.b - 6));
    ctx.textAlign = 'left';
  }

  const s1 = stage(net, drawNet), s2 = stage(bowl, drawBowl);
  const kick = () => { s1.kick(); s2.kick(); };

  function drag(ev) {
    const m = pos(bowl, ev), w = s2.w, h = s2.h;
    const l = clamp((m.x - M.l) / (w - M.l - M.r), 0, 1), r = clamp((h - M.b - m.y) / (h - M.t - M.b), 0, 1);
    pt = { l: Math.round(l * GRID), r: Math.round(r * GRID) };
    live.l = pt.l / GRID; live.r = pt.r / GRID;
    readouts(); kick();
  }
  bowl.style.cursor = 'grab'; bowl.style.touchAction = 'none';
  bowl.addEventListener('pointerdown', (ev) => { dragging = true; bowl.setPointerCapture(ev.pointerId); bowl.style.cursor = 'grabbing'; drag(ev); });
  bowl.addEventListener('pointermove', (ev) => { if (dragging) drag(ev); });
  const release = () => { if (!dragging) return; dragging = false; pt = null; bowl.style.cursor = 'grab'; readouts(); kick(); };
  bowl.addEventListener('pointerup', release); bowl.addEventListener('pointercancel', release);

  const sl = {};
  for (const key of ['a', 'b', 'c', 'd', 't']) sl[key] = slider(`net-${key}`, (v) => { g[key] = v; solve(); kick(); });
  const set = (vals) => { for (const k in vals) sl[k].set(vals[k]); };
  $('#net-row1').onclick = () => set({ a: 1, b: 2, c: 2, d: 5, t: 3 });
  $('#net-balance').onclick = () => { const d = Math.min(12, Math.max(1, Math.round(g.b * g.c / g.a))); if (g.a * d === g.b * g.c) set({ d }); else set({ a: 2, b: 3, c: 4, d: 6 }); };

  // the recorded floating-point failure, run here
  const a = 2 ** 27, b = a - 1, c = a + 1, d = a;
  const pa = a * d, pb = b * c;                          // separate rounded products
  $('#rot-b-float').textContent = `${pa - pb}`;
  const A = BigInt(a), B = A - 1n, Cc = A + 1n, D = A, T = 1n;
  $('#rot-b-exact').textContent = `${A * D - B * Cc}`;
  const scale = (A + B) * (Cc + D) + T * (A + B + Cc + D);
  $('#rot-b-cur').textContent = `${new Frac(T * (A * D - B * Cc), scale)}`.replace(/\d+$/, (x) => group(x));
  solve();
}
