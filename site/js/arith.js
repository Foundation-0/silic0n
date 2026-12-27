// Numbers: floating-point failures recorded in the certificates, run live
// beside exact integers. Then Montgomery reduction and a small transform.
import { stage, pos, rng, modpow, mod, group, C, MONO, TAU, $, $$ } from './lib.js';

export function initArith() {
  rotCards();
  redc();
  ntt();
}

// ---------------------------------------------------------------- rot cards
function rotCards() {
  const grid = $('#rotgrid');
  const card = (title, text, floatLabel, floatVal, exactLabel, exactVal, src) => {
    const el = document.createElement('article');
    el.className = 'rotcard';
    el.innerHTML = `<h3>${title}</h3><p>${text}</p><div class="pair">
      <div class="vs bad"><span>${floatLabel}</span><b>${floatVal}</b></div>
      <div class="vs ok"><span>${exactLabel}</span><b>${exactVal}</b></div></div>
      <p class="src">${src}</p>`;
    grid.append(el);
  };

  { // 1. a square reduced with separate rounded operations
    const n = 998244353, a = n - 2;
    const product = a * a, q = Math.floor(product / n), r = product - q * n;
    const exact = (BigInt(a) * BigInt(a)) % BigInt(n);
    card('A remainder that vanishes',
      'Square 998,244,351 and take the remainder after dividing by 998,244,353. The true answer is 4. The square needs 60 bits. A float keeps 53.',
      '64-bit float', `${r}`, 'Exact integers', `${exact}`,
      'certs/machine-arithmetic/montgomery-barrett-modular-arith');
  }
  { // 2. a tone that 32-bit floats cannot hold
    const D = 2 ** 25;
    let changed = 0;
    for (let k = 0; k < 64; k++) if (Math.fround(D + Math.cos(TAU * 5 * k / 64)) !== D) changed++;
    // the same signal over the 65537-element field, where nothing is rounded
    const p = 65537n, w = modpow(3n, (p - 1n) / 64n, p), half = modpow(2n, p - 2n, p);
    let bin = 0n;
    for (let k = 0n; k < 64n; k++) {
      const x = mod(BigInt(D) + half * (modpow(w, 5n * k, p) + modpow(w, 64n * 5n - 5n * k, p)), p);
      bin = mod(bin + x * modpow(w, 64n * 5n - 5n * k, p), p);
    }
    card('A signal erased before it is measured',
      'Add a small wave to a steady level of 2²⁵ and store 64 samples as 32-bit floats. Every sample rounds back to the level. The wave is gone before any analysis starts.',
      'Samples that still carry the wave', `${changed} of 64`, 'Strength of the wave, computed exactly', `${bin}`,
      'certs/machine-arithmetic/fourier-dft-cooley-tukey-parseval');
  }
  { // 3. polynomial product for a post-quantum signature ring
    const q = 8380417, n = 256;
    const a = new Array(n).fill(q - 1), b = new Array(n).fill(q - 1);
    a[0] = q - 2; b[255] = q - 2;
    const exact = new Array(n).fill(0n);
    for (let i = 0; i < n; i++) for (let j = 0; j < n; j++) {
      const k = i + j, v = BigInt(a[i]) * BigInt(b[j]);
      if (k < n) exact[k] += v; else exact[k - n] -= v;
    }
    const fl = fftProduct(a, b);
    let wrong = 0;
    for (let k = 0; k < n; k++) if (mod(BigInt(fl[k]), BigInt(q)) !== mod(exact[k], BigInt(q))) wrong++;
    card('256 numbers, most of them wrong',
      'Multiply two polynomials from the ML-DSA signature standard with a floating-point Fourier transform. One coefficient should be 17,979,231,300,501,505. That is an odd number above 2⁵³, and no 64-bit float can hold it.',
      'Floating-point transform', `${wrong} of 256 wrong`, 'Exact integers', '256 of 256 right',
      'certs/cryptography/pqc-lattice-ntt');
  }
  { // 4. the order of a sum
    const r = rng(1234), vals = [], scaled = [];
    for (let k = 0; k < 2000; k++) {
      const m = Math.floor(r() * 2 ** 30) - 2 ** 29, e = Math.floor(r() * 50) - 25;
      vals.push(m * 2 ** e); scaled.push(BigInt(m) << BigInt(e + 25));
    }
    const floats = new Set(), exacts = new Set();
    const idx = vals.map((_, i) => i);
    for (let trial = 0; trial < 16; trial++) {
      for (let i = idx.length - 1; i > 0; i--) { const j = Math.floor(r() * (i + 1)); [idx[i], idx[j]] = [idx[j], idx[i]]; }
      let s = 0, e = 0n;
      for (const i of idx) { s += vals[i]; e += scaled[i]; }
      floats.add(s); exacts.add(e);
    }
    card('Add the same numbers, get a different sum',
      'Add 2,000 numbers of mixed sizes in 16 different orders. In floating point the order changes the rounding, so parallel machines disagree with each other. Exact integer accumulation does not care about order.',
      'Different float answers', `${floats.size} from 16 orders`, 'Different exact answers', `${exacts.size} from 16 orders`,
      'projects/frontier-specs');
  }
}

// product in Z[X]/(X^256 + 1) through a 512-point complex FFT in doubles
function fftProduct(a, b) {
  const n = 512;
  const fft = (re, im, inv) => {
    for (let i = 1, j = 0; i < n; i++) {
      let bit = n >> 1;
      for (; j & bit; bit >>= 1) j ^= bit;
      j ^= bit;
      if (i < j) { [re[i], re[j]] = [re[j], re[i]]; [im[i], im[j]] = [im[j], im[i]]; }
    }
    for (let len = 2; len <= n; len <<= 1) {
      const ang = (inv ? -1 : 1) * TAU / len;
      for (let i = 0; i < n; i += len) for (let k = 0; k < len / 2; k++) {
        const wr = Math.cos(ang * k), wi = Math.sin(ang * k), p = i + k, q = p + len / 2;
        const xr = re[q] * wr - im[q] * wi, xi = re[q] * wi + im[q] * wr;
        re[q] = re[p] - xr; im[q] = im[p] - xi; re[p] += xr; im[p] += xi;
      }
    }
  };
  const ar = new Float64Array(n), ai = new Float64Array(n), br = new Float64Array(n), bi = new Float64Array(n);
  a.forEach((v, i) => { ar[i] = v; }); b.forEach((v, i) => { br[i] = v; });
  fft(ar, ai, false); fft(br, bi, false);
  for (let i = 0; i < n; i++) { const r = ar[i] * br[i] - ai[i] * bi[i]; ai[i] = ar[i] * bi[i] + ai[i] * br[i]; ar[i] = r; }
  fft(ar, ai, true);
  const out = [];
  for (let k = 0; k < 256; k++) out.push(BigInt(Math.round(ar[k] / n)) - BigInt(Math.round(ar[k + 256] / n)));
  return out;
}

// ---------------------------------------------------------------- Montgomery
function redc() {
  const host = $('#redc');
  const N = 998244353n, R = 1n << 32n;
  const Ninv = (() => { let x = 1n; for (let i = 0; i < 6; i++) x = mod(x * (2n - N * x), R); return x; })();  // N^-1 mod R
  const Np = mod(-Ninv, R);
  const Rinv = modpow(R % N, N - 2n, N);
  const rand = rng(77);
  let timers = [];

  const strip = (value, opts = {}) => {
    const el = document.createElement('div');
    el.className = 'bits';
    for (let k = 65; k >= 0; k--) {
      if (k === 31) { const g = document.createElement('i'); g.className = 'gap'; el.append(g); }
      const i = document.createElement('i');
      const on = (value >> BigInt(k)) & 1n;
      i.className = `${on ? 'on' : ''} ${k < 32 ? 'lo' : ''} ${opts.zeroLow && k < 32 ? 'zero' : ''} ${opts.dropLow && k < 32 ? 'gone' : ''}`;
      el.append(i);
    }
    return el;
  };
  function show(T, title) {
    timers.forEach(clearTimeout); timers = [];
    const m = mod((T % R) * Np, R), mN = m * N, sum = T + mN, t = sum >> 32n, out = t >= N ? t - N : t;
    const ok = out < N && (T >= R * N + N ? false : true);
    const rows = [
      [`T = ${title}`, group(T), strip(T)],
      ['m = (low half of T) × N′, low half kept', group(m), strip(m)],
      ['m × N', group(mN), strip(mN)],
      ['T + m × N', 'the low 32 bits cancel to zero', strip(sum, { zeroLow: true })],
      ['shift right by 32', `t = ${group(t)}`, strip(sum, { dropLow: true })],
    ];
    host.textContent = '';
    rows.forEach(([lab, small, bits], i) => {
      const row = document.createElement('div');
      row.className = 'redc-row';
      row.style.opacity = 0; row.style.transition = 'opacity 0.35s';
      row.innerHTML = `<div class="lab">${lab}<small>${small}</small></div>`;
      row.append(bits); host.append(row);
      timers.push(setTimeout(() => { row.style.opacity = 1; }, 60 + i * 330));
    });
    const res = document.createElement('p');
    res.className = 'redc-out';
    const want = mod(T * Rinv, N);
    const verdict = out < N
      ? `<span class="ok-t">${t >= N ? `t is at least N, so subtract N once: ${group(out)}.` : `t is already below N: ${group(out)}.`} It equals T ÷ R in arithmetic modulo N${out === want ? '' : ' (mismatch)'}. No division was used.</span>`
      : `<span class="bad-t">t = 2N. One subtraction leaves ${group(out)}, which is N itself and not a valid remainder. This is the first input where a single correction fails.</span>`;
    res.innerHTML = verdict;
    res.style.opacity = 0; res.style.transition = 'opacity 0.35s';
    host.append(res);
    timers.push(setTimeout(() => { res.style.opacity = 1; }, 60 + rows.length * 330));
    void ok;
  }
  const pick = {
    rand: () => { const a = BigInt(Math.floor(rand() * 998244353)), b = BigInt(Math.floor(rand() * 998244353)); show(a * b, `${group(a)} × ${group(b)}`); },
    edge: () => show((N - 1n) * (N - 1n), '(N − 1) × (N − 1)'),
    rn: () => show(R * N, 'R × N'),
    fail: () => show((R + 1n) * N, '(R + 1) × N'),
  };
  for (const b of $$('[data-redc]')) b.onclick = pick[b.dataset.redc];
  pick.rand();
}

// ---------------------------------------------------------------- transform
function ntt() {
  const canvas = $('#ntt-cv');
  const P = 17, W = 2, n = 8;                            // 2 has order 8 modulo 17
  const rev = [0, 4, 2, 6, 1, 5, 3, 7];
  const rand = rng(9);
  let x = [0, 1, 0, 0, 0, 0, 0, 0], cols = [], flies = [], phase = 0, nodes = [];
  const pw = (e) => { let r = 1; for (let i = 0; i < ((e % 8) + 8) % 8; i++) r = r * W % P; return r; };

  function compute() {
    let a = rev.map((i) => x[i]);
    cols = [a.slice()]; flies = [];
    for (let s = 0, len = 2; len <= n; len <<= 1, s++) {
      const nxt = a.slice();
      for (let i = 0; i < n; i += len) for (let j = 0; j < len / 2; j++) {
        const w = pw(j * n / len), u = a[i + j], v = a[i + j + len / 2] * w % P;
        nxt[i + j] = (u + v) % P; nxt[i + j + len / 2] = (u - v + P) % P;
        flies.push({ s, top: i + j, bot: i + j + len / 2, w });
      }
      a = nxt; cols.push(a.slice());
    }
    const direct = [];
    for (let k = 0; k < n; k++) { let s = 0; for (let j = 0; j < n; j++) s = (s + x[j] * pw(k * j)) % P; direct.push(s); }
    const ok = direct.every((v, k) => v === a[k]);
    $('#ntt-count').textContent = `${flies.length} = (8 ÷ 2) × 3 stages`;
    $('#ntt-check').textContent = ok ? 'all 8 outputs match' : 'mismatch';
    $('#ntt-check').className = ok ? 'ok' : 'bad';
    phase = 0;
  }

  function draw(ctx, w, h, t, dt) {
    phase = Math.min(3.4, phase + dt * 0.75);
    ctx.clearRect(0, 0, w, h);
    const l = 70, r = 70, top = 44, rowH = (h - top - 22) / (n - 1), colW = (w - l - r) / 3;
    const X = (c) => l + c * colW, Y = (i) => top + i * rowH;
    nodes = [];
    ctx.font = `500 11px ${MONO}`; ctx.fillStyle = C.ink3; ctx.textAlign = 'center';
    ['input', 'pairs', 'fours', 'output'].forEach((s, c) => ctx.fillText(s.toUpperCase(), X(c), 18));
    // butterflies
    for (const f of flies) {
      const prog = Math.max(0, Math.min(1, phase - f.s));
      for (const [from, to, cross] of [[f.top, f.top, 0], [f.bot, f.top, 1], [f.top, f.bot, 1], [f.bot, f.bot, 0]]) {
        const x0 = X(f.s) + 17, y0 = Y(from), x1 = X(f.s + 1) - 17, y1 = Y(to);
        ctx.strokeStyle = prog >= 1 ? (cross ? 'rgba(240,163,94,0.55)' : 'rgba(111,214,255,0.4)') : 'rgba(99,106,125,0.28)';
        ctx.lineWidth = 1.4; ctx.beginPath(); ctx.moveTo(x0, y0); ctx.lineTo(x1, y1); ctx.stroke();
        if (prog > 0 && prog < 1) {
          ctx.fillStyle = cross ? C.hot : C.electron; ctx.shadowColor = ctx.fillStyle; ctx.shadowBlur = 8;
          ctx.beginPath(); ctx.arc(x0 + (x1 - x0) * prog, y0 + (y1 - y0) * prog, 3, 0, TAU); ctx.fill(); ctx.shadowBlur = 0;
        }
      }
      if (f.w !== 1 && colW > 120) {
        ctx.fillStyle = C.ink3; ctx.font = `400 10px ${MONO}`; ctx.textAlign = 'left';
        ctx.fillText(`×${f.w}`, X(f.s) + 22, Y(f.bot) - 5);
      }
    }
    // values
    for (let c = 0; c <= 3; c++) for (let i = 0; i < n; i++) {
      const ready = phase >= c, xx = X(c), yy = Y(i);
      ctx.fillStyle = '#0c0e16'; ctx.strokeStyle = ready ? (c === 3 ? C.ok : c === 0 ? C.copper : C.ink2) : C.line; ctx.lineWidth = 1.6;
      ctx.beginPath(); ctx.arc(xx, yy, 15, 0, TAU); ctx.fill(); ctx.stroke();
      if (ready) { ctx.fillStyle = C.ink; ctx.font = `500 13px ${MONO}`; ctx.textAlign = 'center'; ctx.fillText(cols[c][i], xx, yy + 4.5); }
      if (c === 0) { nodes.push({ x: xx, y: yy, i: rev[i] }); ctx.fillStyle = C.ink3; ctx.font = `400 11px ${MONO}`; ctx.textAlign = 'right'; ctx.fillText(`x${rev[i]}`, xx - 24, yy + 4); }
      if (c === 3) { ctx.fillStyle = C.ink3; ctx.font = `400 11px ${MONO}`; ctx.textAlign = 'left'; ctx.fillText(`X${i}`, xx + 24, yy + 4); }
    }
    ctx.textAlign = 'left';
  }

  const st = stage(canvas, draw);
  const set = (v) => { x = v; compute(); st.kick(6000); };
  const PRE = {
    impulse: () => [0, 1, 0, 0, 0, 0, 0, 0],
    ramp: () => [0, 1, 2, 3, 4, 5, 6, 7],
    rand: () => Array.from({ length: 8 }, () => Math.floor(rand() * P)),
  };
  for (const b of $$('[data-ntt]')) b.onclick = () => set(PRE[b.dataset.ntt]());
  $('#ntt-run').onclick = () => { phase = 0; st.kick(6000); };
  canvas.style.cursor = 'pointer';
  canvas.addEventListener('click', (ev) => {
    const m = pos(canvas, ev);
    const hit = nodes.find((q) => Math.hypot(q.x - m.x, q.y - m.y) < 22);
    if (hit) { const v = x.slice(); v[hit.i] = (v[hit.i] + 1) % P; set(v); }
  });
  compute();
}
