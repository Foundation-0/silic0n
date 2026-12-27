// Past silicon: the CHSH game on an entangled pair, and the 16-ring optical
// lattice from projects/frontier-specs run with the same exact integer rule
// as scripts/verify_specs_exact_q.py (scale 10^12, floor division).
import { stage, pos, rng, clamp, C, MONO, TAU, $, $$ } from './lib.js';

export function initBeyond() {
  chsh();
  rings();
}

// ---------------------------------------------------------------- CHSH
function chsh() {
  const canvas = $('#chsh-cv');
  const rand = rng(31);
  const deg = (d) => d * Math.PI / 180;
  const ang = { a: deg(0), a2: deg(5), b: deg(25), b2: deg(-25) };
  const NAMES = { a: 'Alice 1', a2: 'Alice 2', b: 'Bob 1', b2: 'Bob 2' };
  let dials = {}, grab = null;
  const E = (x, y) => Math.cos(2 * (x - y));             // correlation for polarisation angles
  const score = () => E(ang.a, ang.b) + E(ang.a, ang.b2) + E(ang.a2, ang.b) - E(ang.a2, ang.b2);

  function draw(ctx, w, h, t) {
    ctx.clearRect(0, 0, w, h);
    const narrow = w < 620;
    const R = narrow ? Math.min(34, h * 0.085) : Math.min(46, w * 0.075), cy = h * 0.36;
    const xs = narrow ? [0.17, 0.17, 0.83, 0.83] : [0.1, 0.27, 0.73, 0.9];
    const ys = narrow ? [cy - R - 26, cy + R + 26, cy - R - 26, cy + R + 26] : [cy, cy, cy, cy];
    dials = {};
    ['a', 'a2', 'b', 'b2'].forEach((k, i) => { dials[k] = { x: w * xs[i], y: ys[i], r: R }; });
    // source and flying pairs
    const sx = w / 2;
    ctx.fillStyle = '#141826'; ctx.strokeStyle = C.ink2; ctx.lineWidth = 1.4;
    ctx.beginPath(); ctx.arc(sx, cy, 15, 0, TAU); ctx.fill(); ctx.stroke();
    ctx.fillStyle = C.ink3; ctx.font = `400 10.5px ${MONO}`; ctx.textAlign = 'center';
    ctx.fillText(narrow ? 'linked pairs' : 'source of linked pairs', sx, cy + 36);
    for (let k = 0; k < 4; k++) {
      const f = (t * 0.55 + k / 4) % 1, d = f * (sx - w * xs[1] - R - 6);
      ctx.fillStyle = `rgba(255,122,168,${1 - f})`; ctx.shadowColor = C.hole; ctx.shadowBlur = 8;
      ctx.beginPath(); ctx.arc(sx - 18 - d, cy, 3, 0, TAU); ctx.arc(sx + 18 + d, cy, 3, 0, TAU); ctx.fill();
    }
    ctx.shadowBlur = 0;
    for (const k in dials) {
      const d = dials[k], th = ang[k];
      ctx.fillStyle = '#0c0e16'; ctx.strokeStyle = grab === k ? C.hot : C.line; ctx.lineWidth = 2;
      ctx.beginPath(); ctx.arc(d.x, d.y, d.r, 0, TAU); ctx.fill(); ctx.stroke();
      ctx.strokeStyle = k[0] === 'a' ? C.electron : C.copper; ctx.lineWidth = 4; ctx.lineCap = 'round';
      ctx.beginPath(); ctx.moveTo(d.x - Math.cos(th) * d.r * 0.82, d.y + Math.sin(th) * d.r * 0.82); ctx.lineTo(d.x + Math.cos(th) * d.r * 0.82, d.y - Math.sin(th) * d.r * 0.82); ctx.stroke();
      ctx.fillStyle = C.ink2; ctx.font = `500 11px ${MONO}`; ctx.fillText(NAMES[k].toUpperCase(), d.x, d.y - d.r - (narrow ? 8 : 12));
      let dg = ((th * 180 / Math.PI) % 180 + 180) % 180; if (dg > 90) dg -= 180;
      ctx.fillStyle = C.ink; ctx.fillText(`${dg.toFixed(1)}°`, d.x, d.y + d.r + (narrow ? 15 : 18));
    }
    // gauge from 0 to 4
    const S = Math.abs(score()), gx = w * 0.08, gw = w * 0.84, gy = h - 78;
    const G = (v) => gx + gw * v / 4;
    ctx.fillStyle = '#141826'; ctx.fillRect(gx, gy, gw, 14);
    ctx.fillStyle = 'rgba(111,214,255,0.25)'; ctx.fillRect(gx, gy, G(2) - gx, 14);
    ctx.fillStyle = 'rgba(255,122,168,0.25)'; ctx.fillRect(G(2), gy, G(2 * Math.SQRT2) - G(2), 14);
    ctx.fillStyle = S > 2 ? C.hole : C.electron; ctx.fillRect(gx, gy + 3, G(S) - gx, 8);
    ctx.font = `400 10.5px ${MONO}`;
    for (const [v, lab, col] of [[2, narrow ? 'hidden plan: 2' : 'hidden instructions stop here: 2', C.electron], [2 * Math.SQRT2, narrow ? 'quantum: 2√2' : 'quantum physics stops here: 2√2', C.hole], [4, narrow ? '4' : 'arithmetic allows 4', C.ink3]]) {
      ctx.strokeStyle = col; ctx.lineWidth = 1.5; ctx.beginPath(); ctx.moveTo(G(v), gy - 8); ctx.lineTo(G(v), gy + 22); ctx.stroke();
      ctx.fillStyle = col; ctx.textAlign = v === 4 ? 'right' : v === 2 ? 'right' : 'left';
      ctx.fillText(lab, G(v) + (v === 2 ? -6 : v === 4 ? 0 : 6), v === 4 ? gy + 40 : gy - 14);
    }
    ctx.fillStyle = '#fff'; ctx.beginPath(); ctx.arc(G(S), gy + 7, 6, 0, TAU); ctx.fill();
    ctx.textAlign = 'left';

    $('#chsh-s').textContent = S.toFixed(4);
    const v = $('#chsh-verdict');
    v.textContent = S <= 2 + 1e-9 ? 'hidden instructions could explain this' : S > 2 * Math.SQRT2 - 0.002 ? 'at the quantum limit. No settings go higher.' : 'no set of hidden instructions can score this';
    v.className = S > 2 + 1e-9 ? 'hot' : '';
  }

  const st = stage(canvas, draw);
  canvas.style.touchAction = 'none'; canvas.style.cursor = 'grab';
  const turn = (ev) => { const m = pos(canvas, ev), d = dials[grab]; ang[grab] = Math.atan2(-(m.y - d.y), m.x - d.x); st.kick(); };
  canvas.addEventListener('pointerdown', (ev) => {
    const m = pos(canvas, ev);
    grab = Object.keys(dials).find((k) => Math.hypot(dials[k].x - m.x, dials[k].y - m.y) < dials[k].r + 14) || null;
    if (grab) { canvas.setPointerCapture(ev.pointerId); turn(ev); }
  });
  canvas.addEventListener('pointermove', (ev) => { if (grab) turn(ev); });
  const drop = () => { grab = null; st.kick(); };
  canvas.addEventListener('pointerup', drop); canvas.addEventListener('pointercancel', drop);
  $('#chsh-best').onclick = () => { Object.assign(ang, { a: 0, a2: deg(45), b: deg(22.5), b2: deg(-22.5) }); st.kick(); };
  $('#chsh-run').onclick = () => {
    // each pair agrees with probability cos^2 of the angle between the two settings
    const est = (x, y) => { let s = 0; for (let k = 0; k < 500; k++) s += rand() < Math.cos(x - y) ** 2 ? 1 : -1; return s / 500; };
    const S = Math.abs(est(ang.a, ang.b) + est(ang.a, ang.b2) + est(ang.a2, ang.b) - est(ang.a2, ang.b2));
    $('#chsh-meas').textContent = `${S.toFixed(3)} from 4 × 500 pairs`;
    st.kick();
  };
}

// ---------------------------------------------------------------- rings
const Q = 10n ** 12n, NR = 16;
const KA = 13n * Q / 20n;

// One configuration of the lattice. Mirrors simulate_optifab_ring_exact_q with
// a static detuning: (h_gain, h_ctrl, k_qq = 42/100, I/K_I = 5/4, K_S = 7/20).
function lattice(hGain, hCtrl) {
  const hg = BigInt(hGain), hc = BigInt(hCtrl);
  const ksh = (7n * Q / 20n) ** hc;
  const rawKph = KA ** hg;
  const staticKph = (KA + KA * 5n / 4n) ** hg;
  return (p, active) => p.map((_, j) => {
    const neigh = p[(j + NR - 1) % NR] + p[(j + 1) % NR];
    const le = (17n * p[j] + 4n * neigh) / 25n;
    const lehG = le ** hg;
    let kph = rawKph, sink = 0n;
    if (active) { const lehC = le ** hc; kph = staticKph; sink = 42n * le * lehC / (100n * (ksh + lehC)); }
    const nl = 21n * Q * lehG / (20n * (kph + lehG));
    const val = 76n * le / 100n - sink + nl;
    return val > 0n ? val : 0n;
  });
}
// weak-signal test from the verifier: 15 steps of input at ring 0, read ring 4 for 40 steps
function gainKept(hGain, hCtrl) {
  const step = lattice(hGain, hCtrl);
  const run = (active) => { let p = new Array(NR).fill(0n), out = 0n; for (let t = 0; t < 40; t++) { if (t < 15) p[0] += Q / 50n; p = step(p, active); out += p[4]; } return out; };
  const num = run(true), den = run(false);
  const tenThousandths = (num * 1000000n * 2n + den) / (2n * den);   // percent with 4 decimals, half up
  const s = tenThousandths.toString().padStart(5, '0');
  return `${s.slice(0, -4)}.${s.slice(-4)}%`;
}
const defect = () => { const p = new Array(NR).fill(Q / 100n); p[0] = 130n * Q / 100n; p[1] = 105n * Q / 100n; return p; };

function rings() {
  const canvas = $('#ring-cv');
  const MODES = { raw: [2, 2, false], h2: [2, 2, true], h4: [4, 4, true] };
  let mode = 'raw', step = lattice(2, 2), active = false, p = defect(), n = 0, acc = 0, zeroAt = -1;
  const val = (x) => Number(x) / 1e12;

  function draw(ctx, w, h, t, dt) {
    acc += dt;
    while (acc > 0.11 && n < 400) { acc -= 0.11; p = step(p, active); n++; if (zeroAt < 0 && p.every((x) => x === 0n)) zeroAt = n; }
    if (n >= 400) acc = 0;
    ctx.clearRect(0, 0, w, h);
    const cx = w / 2, cy = h / 2, R = Math.min(w * 0.36, h * 0.36), rr = Math.min(R * 0.17, 30);
    const sum = p.reduce((a, b) => a + b, 0n), mean = val(sum / BigInt(NR));
    for (let j = 0; j < NR; j++) {                       // light leaking between neighbours
      const a0 = j / NR * TAU - Math.PI / 2, a1 = (j + 1) / NR * TAU - Math.PI / 2;
      const v = Math.min(1, (val(p[j]) + val(p[(j + 1) % NR])) / 3);
      ctx.strokeStyle = `rgba(255,217,138,${0.08 + 0.6 * v})`; ctx.lineWidth = 1 + 3 * v;
      ctx.beginPath(); ctx.moveTo(cx + Math.cos(a0) * R, cy + Math.sin(a0) * R); ctx.lineTo(cx + Math.cos(a1) * R, cy + Math.sin(a1) * R); ctx.stroke();
    }
    for (let j = 0; j < NR; j++) {
      const a = j / NR * TAU - Math.PI / 2, x = cx + Math.cos(a) * R, y = cy + Math.sin(a) * R;
      const v = val(p[j]), u = clamp(v / 4.4, 0, 1), glow = Math.min(1, v / 0.6);
      const col = `rgb(${Math.round(60 + 195 * Math.min(1, glow))},${Math.round(90 + 127 * glow - 110 * u)},${Math.round(160 - 60 * glow - 70 * u)})`;
      ctx.shadowColor = col; ctx.shadowBlur = 4 + 34 * Math.min(1, v / 2);
      ctx.strokeStyle = col; ctx.lineWidth = 3 + 5 * Math.min(1, v / 2);
      ctx.beginPath(); ctx.arc(x, y, rr, 0, TAU); ctx.stroke(); ctx.shadowBlur = 0;
      if (v > 0.002) {                                   // light circulating in the ring
        ctx.fillStyle = '#fff';
        const ph = t * (2 + 3 * u) + j;
        ctx.beginPath(); ctx.arc(x + Math.cos(ph) * rr, y + Math.sin(ph) * rr, 2.4, 0, TAU); ctx.fill();
      }
      ctx.fillStyle = v > 0.05 ? C.ink : C.ink3; ctx.font = `400 ${rr > 22 ? 11 : 9}px ${MONO}`; ctx.textAlign = 'center';
      ctx.fillText(v >= 0.995 ? v.toFixed(1) : v.toFixed(2), x, y + 4);
    }
    const locked = mean > 1, dark = sum === 0n;
    ctx.textAlign = 'center';
    ctx.fillStyle = locked ? C.bad : dark ? C.ok : C.ink2; ctx.font = `400 ${Math.min(34, R * 0.2)}px "Instrument Serif", serif`;
    ctx.fillText(locked ? 'locked on' : dark ? 'dark' : mean > 0.02 ? 'settling' : 'fading', cx, cy - 4);
    ctx.font = `400 11px ${MONO}`; ctx.fillStyle = C.ink3;
    ctx.fillText(locked ? (R < 170 ? 'every ring saturated' : 'the runaway has taken the whole chain') : dark ? `exactly zero since step ${zeroAt}` : `step ${n}`, cx, cy + 18);
    ctx.textAlign = 'left';
    $('#ring-step').textContent = n;
    $('#ring-mean').textContent = dark ? '0, exactly' : mean.toFixed(4);
    $('#ring-mean').className = locked ? 'bad' : dark ? 'ok' : '';
  }

  const st = stage(canvas, draw);
  const restart = () => { p = defect(); n = 0; acc = 0; zeroAt = -1; st.kick(20000); };
  for (const b of $$('[data-ring]')) b.onclick = () => {
    mode = b.dataset.ring;
    const [g, c, on] = MODES[mode];
    step = lattice(g, c); active = on;
    $$('[data-ring]').forEach((o) => o.setAttribute('aria-pressed', o === b));
    restart();
  };
  $('#ring-defect').onclick = restart;
  // the two headline numbers, recomputed here
  setTimeout(() => {
    const g2 = gainKept(2, 2), g4 = gainKept(4, 4);
    $('#ring-g2').textContent = `${g2}, below the 90% target`; $('#ring-g2').className = 'bad';
    $('#ring-g4').textContent = g4; $('#ring-g4').className = 'ok';
  }, 50);
}

export const _test = { gainKept, lattice, defect };
