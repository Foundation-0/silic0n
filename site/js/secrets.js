// Secrets: Shamir sharing drawn on the 17-element field, and key extraction
// from two Schnorr transcripts that reuse a nonce (first record of
// certs/cryptography/cryptographic-shamir-zk/data/schnorr.jsonl).
import { stage, slider, rng, modpow, mod, C, MONO, TAU, $ } from './lib.js';

const P = 17;
const m17 = (x) => ((x % P) + P) % P;
const inv17 = (x) => { let r = 1; for (let i = 0; i < P - 2; i++) r = r * m17(x) % P; return r; };

// value at x of the lowest-degree polynomial through the points, modulo 17
function interp(points, x) {
  let s = 0;
  for (const [xi, yi] of points) {
    let num = 1, den = 1;
    for (const [xj] of points) if (xj !== xi) { num = num * m17(x - xj) % P; den = den * m17(xi - xj) % P; }
    s = (s + yi * num * inv17(den)) % P;
  }
  return s;
}

export function initSecrets() {
  shamir();
  schnorr();
}

function shamir() {
  const canvas = $('#shamir-cv');
  const rand = rng(99);
  let secret = 5, held = 1, need = 2, coef = [3, 1];
  const f = (x) => m17(secret + coef[0] * x + (need === 3 ? coef[1] * x * x : 0));
  const reroll = () => { coef = [1 + Math.floor(rand() * 16), 1 + Math.floor(rand() * 16)]; };

  function draw(ctx, w, h, t) {
    ctx.clearRect(0, 0, w, h);
    const s = Math.min((h - 62) / 17, (w - 70) / 17, 26);
    const gx = Math.max(46, Math.min(w * 0.08, 90)), gy = 20;
    const X = (x) => gx + (x + 0.5) * s, Y = (y) => gy + (16 - y + 0.5) * s;
    // the column where the secret lives
    ctx.fillStyle = 'rgba(123,224,163,0.08)'; ctx.fillRect(gx, gy, s, 17 * s);
    for (let x = 0; x < P; x++) for (let y = 0; y < P; y++) {
      ctx.fillStyle = 'rgba(163,168,184,0.16)'; ctx.fillRect(X(x) - 1, Y(y) - 1, 2, 2);
    }
    ctx.fillStyle = C.ink3; ctx.font = `400 10px ${MONO}`; ctx.textAlign = 'center';
    for (let x = 0; x < P; x += 2) ctx.fillText(x, X(x), gy + 17 * s + 14);
    ctx.textAlign = 'right';
    for (let y = 0; y < P; y += 4) ctx.fillText(y, gx - 8, Y(y) + 3);
    ctx.fillStyle = C.ok; ctx.textAlign = 'left'; ctx.fillText('secret', gx - 4, gy - 6);

    const shares = [1, 2, 3, 4, 5].map((x) => [x, f(x)]);
    const mine = shares.slice(0, held);
    const known = held >= need;
    const curve = (pts, col, lw, dots) => {
      ctx.strokeStyle = col; ctx.lineWidth = lw; ctx.beginPath();
      for (let x = 0; x < P; x++) { const y = interp(pts, x); x ? ctx.lineTo(X(x), Y(y)) : ctx.moveTo(X(x), Y(y)); }
      ctx.stroke();
      if (dots) { ctx.fillStyle = col; for (let x = 0; x < P; x++) { ctx.beginPath(); ctx.arc(X(x), Y(interp(pts, x)), dots, 0, TAU); ctx.fill(); } }
    };
    if (known) {
      curve(shares.slice(0, need), 'rgba(255,217,138,0.35)', 1.2, 3.4);
      ctx.strokeStyle = C.ok; ctx.lineWidth = 2.5; ctx.beginPath(); ctx.arc(X(0), Y(secret), 10, 0, TAU); ctx.stroke();
    } else {
      // every candidate secret has a polynomial through the shares you hold
      const focus = Math.floor(t * 1.6) % P;
      for (let c = 0; c < P; c++) {
        const hue = c * 360 / P, on = c === focus;
        curve([[0, c], ...mine], `hsla(${hue},75%,66%,${on ? 0.95 : 0.2})`, on ? 1.8 : 1, on ? 3.4 : 0);
        ctx.fillStyle = `hsla(${hue},75%,66%,${on ? 1 : 0.75})`;
        ctx.beginPath(); ctx.arc(X(0), Y(c), on ? 6 : 3.6, 0, TAU); ctx.fill();
      }
    }
    for (const [x, y] of shares) {
      const have = x <= held;
      ctx.fillStyle = have ? C.copper : '#05060a'; ctx.strokeStyle = have ? '#fff' : C.ink3; ctx.lineWidth = 1.6;
      ctx.beginPath(); ctx.arc(X(x), Y(y), 6.5, 0, TAU); ctx.fill(); ctx.stroke();
    }

    // legend on the right
    const lx = gx + 17 * s + 34;
    if (w - lx > 210) {
      ctx.textAlign = 'left'; ctx.font = `500 11px ${MONO}`; ctx.fillStyle = C.ink2;
      ctx.fillText('SHARES HANDED OUT', lx, gy + 14);
      shares.forEach(([x, y], i) => {
        const have = x <= held, yy = gy + 42 + i * 26;
        ctx.fillStyle = have ? C.copper : '#05060a'; ctx.strokeStyle = have ? '#fff' : C.ink3;
        ctx.beginPath(); ctx.arc(lx + 7, yy - 4, 6, 0, TAU); ctx.fill(); ctx.stroke();
        ctx.fillStyle = have ? C.ink : C.ink3; ctx.font = `400 12px ${MONO}`;
        ctx.fillText(have ? `share ${x}: the value at ${x} is ${y}` : `share ${x}: held by someone else`, lx + 24, yy);
      });
      ctx.fillStyle = C.ink2; ctx.font = `400 12px ${MONO}`;
      const lines = known
        ? [`${need} shares fix one curve.`, `It crosses the left edge at ${secret}.`]
        : held === 0 ? ['With no shares, any curve fits.']
        : [`${held} share${held > 1 ? 's' : ''} out of the ${need} needed.`, 'One curve per secret passes through', 'what you hold. All 17 fit equally.'];
      lines.forEach((ln, i) => ctx.fillText(ln, lx, gy + 200 + i * 20));
    }
    ctx.textAlign = 'left';
  }

  function readouts() {
    const known = held >= need;
    $('#shamir-poss').textContent = known ? '1 of 17' : '17 of 17';
    $('#shamir-poss').className = known ? 'ok' : '';
    const ways = P ** (need - 1 - held);
    $('#shamir-say').textContent = known ? `the secret is ${secret}`
      : `nothing. Each of the 17 secrets fits your shares in exactly ${ways} way${ways > 1 ? 's' : ''}.`;
  }
  const st = stage(canvas, draw);
  slider('shamir-s', (v) => { secret = v; readouts(); st.kick(); });
  slider('shamir-k', (v) => { held = v; readouts(); st.kick(); });
  slider('shamir-t', (v) => { need = v; readouts(); st.kick(); });
  $('#shamir-new').onclick = () => { reroll(); st.kick(); };
}

function schnorr() {
  const host = $('#schnorr');
  const p = 23n, q = 11n, g = 2n, h = 13n, a = 8n;
  const T = [[2n, 6n], [9n, 0n]];
  const card = (cls, label, value) => { const d = document.createElement('div'); d.className = `vs ${cls}`; d.innerHTML = `<span>${label}</span><b>${value}</b>`; host.append(d); };
  T.forEach(([e, z], i) => {
    const left = modpow(g, z, p), right = a * modpow(h, e, p) % p;
    card(left === right ? 'ok' : 'bad', `Proof ${i + 1} (challenge ${e}, response ${z}) passes its check`, `${left} = ${right}`);
  });
  const x = mod((T[0][1] - T[1][1]) * modpow(mod(T[0][0] - T[1][0], q), q - 2n, q), q);
  card('bad', 'Secret key, from the two responses', `(6 − 0) ÷ (2 − 9) mod 11 = ${x}`);
  card(modpow(g, x, p) === h ? 'ok' : 'bad', 'Check against the public key', `2^${x} mod 23 = ${modpow(g, x, p)}`);
}
