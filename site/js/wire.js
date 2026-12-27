// The slow wire: a resistor-capacitor ladder stepped forward in time, next to
// the exact delay model from the certificate (r = 3, c = 2, alpha = 3, B = 12).
import { stage, slider, clamp, Frac, C, MONO, TAU, $ } from './lib.js';
import { loadCert, expected } from './cert.js';

const R = 3, CAP = 2, ALPHA = 3, BSTAGE = 12;

export function initWire() {
  const canvas = $('#wire-cv');
  let N = 32, m = 4, lanes = [], simT = 0, rate = 1, hold = 0, cert = null;

  const delayOf = (n, k) => new Frac(BigInt(ALPHA * n * n), BigInt(k)).add(BigInt(BSTAGE * k));
  function bestM(n) {
    let best = 1;
    for (let k = 2; k <= n; k++) if (delayOf(n, k).lt(delayOf(n, best))) best = k;
    return best;
  }

  function makeLane(n, segs) {
    const cuts = [];                                     // first node of each segment
    for (let j = 0; j < segs; j++) cuts.push(Math.round(j * n / segs));
    return { n, segs, cuts, v: new Float64Array(n + 1), fired: cuts.map(() => -1), seen: cuts.map(() => -1), arrive: -1 };
  }
  function reset() {
    lanes = [makeLane(N, 1), makeLane(N, m)];
    simT = 0; hold = 0;
    rate = (0.4 * R * CAP * N * N + BSTAGE) / 4.5;        // bare wire takes about 4.5 s on screen
    readouts();
  }

  function stepLane(L, dt) {
    const { v, n, cuts } = L;
    for (let j = 0; j < cuts.length; j++) {
      const a = cuts[j], b = j + 1 < cuts.length ? cuts[j + 1] : n;
      // the stage ahead of this segment switches once its input is half way up
      if (L.seen[j] < 0 && (j === 0 || v[a] >= 0.5)) L.seen[j] = simT;
      if (L.fired[j] < 0 && L.seen[j] >= 0 && simT >= L.seen[j] + BSTAGE) L.fired[j] = simT;
      const drive = L.fired[j] >= 0 ? 1 : 0;
      let prev = drive;
      for (let i = a + 1; i <= b; i++) {
        const cur = v[i], next = i < b ? v[i + 1] : cur;
        const dv = ((prev - cur) - (cur - next)) / (R * CAP);
        prev = cur;
        v[i] = cur + dv * dt;
      }
    }
    if (L.arrive < 0 && v[n] >= 0.5) L.arrive = simT;
  }

  function draw(ctx, w, h, t, dt) {
    // advance the physics
    if (hold <= 0) {
      let budget = rate * dt;
      while (budget > 0) { const d = Math.min(1, budget); for (const L of lanes) stepLane(L, d); simT += d; budget -= d; }
      if (lanes.every((L) => L.arrive >= 0 && L.v[L.n] > 0.97)) hold = 2.2;
    } else { hold -= dt; if (hold <= 0) reset(); }

    ctx.clearRect(0, 0, w, h);
    const x0 = 64, x1 = w - 96, top = 28, laneH = h * 0.19;
    const names = ['One long wire', `${m} segment${m > 1 ? 's' : ''}`];
    lanes.forEach((L, k) => {
      const y = top + k * (laneH + 26) + 30;
      const cw = (x1 - x0) / L.n;
      ctx.fillStyle = C.ink2; ctx.font = `500 11px ${MONO}`; ctx.textAlign = 'left';
      ctx.fillText(names[k].toUpperCase(), x0, y - 36);
      // voltage profile above the wire
      ctx.strokeStyle = 'rgba(255,217,138,0.9)'; ctx.lineWidth = 1.6; ctx.beginPath();
      for (let j = 0; j < L.cuts.length; j++) {
        const a = L.cuts[j], b = j + 1 < L.cuts.length ? L.cuts[j + 1] : L.n;
        const drive = L.fired[j] >= 0 ? 1 : 0;
        ctx.moveTo(x0 + a * cw, y - 4 - drive * 24);
        for (let i = a + 1; i <= b; i++) ctx.lineTo(x0 + i * cw, y - 4 - L.v[i] * 24);
      }
      ctx.stroke();
      ctx.strokeStyle = 'rgba(255,255,255,0.16)'; ctx.lineWidth = 1; ctx.setLineDash([3, 4]);
      ctx.beginPath(); ctx.moveTo(x0, y - 16); ctx.lineTo(x1, y - 16); ctx.stroke(); ctx.setLineDash([]);
      // the wire, lit by its voltage
      for (let i = 1; i <= L.n; i++) {
        const v = clamp(L.v[i], 0, 1);
        ctx.fillStyle = `rgb(${Math.round(34 + 221 * v)},${Math.round(26 + 191 * v * v)},${Math.round(22 + 116 * v * v * v)})`;
        ctx.fillRect(x0 + (i - 1) * cw + 0.5, y, Math.max(1, cw - 1), laneH * 0.34);
      }
      // drivers and repeaters
      for (let j = 0; j < L.cuts.length; j++) {
        const x = x0 + L.cuts[j] * cw, on = L.fired[j] >= 0, yy = y + laneH * 0.17;
        ctx.fillStyle = on ? C.hot : '#3a3f52';
        ctx.beginPath(); ctx.moveTo(x - 9, yy - 11); ctx.lineTo(x + 7, yy); ctx.lineTo(x - 9, yy + 11); ctx.closePath(); ctx.fill();
        ctx.strokeStyle = '#05060a'; ctx.lineWidth = 1.5; ctx.stroke();
      }
      // receiver and clock
      const done = L.arrive >= 0;
      ctx.fillStyle = done ? C.ok : '#3a3f52';
      ctx.beginPath(); ctx.arc(x1 + 14, y + laneH * 0.17, 7, 0, TAU); ctx.fill();
      ctx.fillStyle = done ? C.ok : C.ink3; ctx.font = `500 12px ${MONO}`;
      ctx.fillText(done ? `t = ${Math.round(L.arrive)}` : `t = ${Math.round(simT)}`, x1 + 28, y + laneH * 0.17 + 4);
    });
    if (lanes[0].arrive >= 0 && lanes[1].arrive >= 0 && m > 1) {
      const f = lanes[0].arrive / lanes[1].arrive;
      ctx.fillStyle = f > 1 ? C.ok : C.bad; ctx.font = `500 12px ${MONO}`; ctx.textAlign = 'right';
      ctx.fillText(f > 1 ? `${f.toFixed(1)} times faster with repeaters` : `${(1 / f).toFixed(1)} times slower: too many repeaters`, x1, top + 2 * (laneH + 26) + 4);
    }

    // exact model: delay against number of segments, on a log scale
    const px = 64, pw = w - px - 24, py = top + 2 * (laneH + 26) + 26, ph = h - py - 34;
    const dMax = ALPHA * N * N + BSTAGE, bound = 2 * N * Math.sqrt(ALPHA * BSTAGE);
    const lo = Math.log(bound * 0.8), hi = Math.log(Math.max(dMax, BSTAGE * N + ALPHA * N) * 1.15);
    const Y = (d) => py + ph - (Math.log(d) - lo) / (hi - lo) * ph;
    const X = (k) => px + (N === 1 ? 0.5 : (k - 1) / (N - 1)) * pw;
    ctx.strokeStyle = C.line; ctx.lineWidth = 1; ctx.strokeRect(px + 0.5, py + 0.5, pw, ph);
    ctx.strokeStyle = 'rgba(123,224,163,0.7)'; ctx.setLineDash([5, 4]);
    ctx.beginPath(); ctx.moveTo(px, Y(bound)); ctx.lineTo(px + pw, Y(bound)); ctx.stroke(); ctx.setLineDash([]);
    ctx.fillStyle = C.ok; ctx.font = `400 10.5px ${MONO}`; ctx.textAlign = 'right';
    ctx.fillText(`bound ${bound}`, px + pw - 6, Y(bound) + 13);
    const best = bestM(N);
    for (let k = 1; k <= N; k++) {
      const d = ALPHA * N * N / k + BSTAGE * k;
      ctx.fillStyle = k === m ? C.hot : k === best ? C.ok : 'rgba(163,168,184,0.55)';
      ctx.beginPath(); ctx.arc(X(k), Y(d), k === m ? 5.5 : k === best ? 4 : 2.2, 0, TAU); ctx.fill();
    }
    ctx.strokeStyle = C.hot; ctx.lineWidth = 1; ctx.beginPath(); ctx.moveTo(X(m), py + ph); ctx.lineTo(X(m), Y(ALPHA * N * N / m + BSTAGE * m)); ctx.stroke();
    ctx.fillStyle = C.ink2; ctx.textAlign = 'center';
    ctx.fillText('number of segments m', px + pw / 2, py + ph + 22);
    ctx.fillStyle = C.ink3;
    ctx.fillText('1', px, py + ph + 13); ctx.fillText(N, px + pw, py + ph + 13);
    ctx.save(); ctx.translate(18, py + ph / 2); ctx.rotate(-Math.PI / 2); ctx.fillStyle = C.ink2; ctx.fillText('delay, log scale', 0, 0); ctx.restore();
    ctx.textAlign = 'left';
  }

  function readouts() {
    const A = ALPHA * N * N, best = bestM(N), dm = delayOf(N, m), db = delayOf(N, best);
    const bound = 12 * N;
    $('#wire-d1').textContent = `${R * CAP * N * (N + 1) / 2}`;
    $('#wire-dm').textContent = `${dm}${dm.d === 1n ? '' : ` ≈ ${dm.num.toFixed(1)}`}`;
    $('#wire-mbest').textContent = `m = ${best}, delay ${db}${db.d === 1n ? '' : ` ≈ ${db.num.toFixed(1)}`}`;
    const tight = A === best * best * BSTAGE;
    $('#wire-bound').textContent = tight ? `${bound}, reached exactly at m = ${best}` : `${bound}, just out of reach for whole m`;
    $('#wire-bound').className = tight ? 'ok' : '';
    const el = $('#wire-cert');
    if (!cert) { el.textContent = 'loading the certificate'; return; }
    const lad = cert.get('ladder')[N - 1], rep = cert.get('repeater')[N - 1];
    const okL = lad && `${lad}` === `${expected('ladder', N)}` && Number(lad[3]) === R * CAP * N * (N + 1) / 2;
    const okR = rep && `${rep}` === `${expected('repeater', N)}` && Number(rep[4]) === best && new Frac(rep[5], rep[6]).eq(db);
    el.textContent = okL && okR ? `ladder row ${N} and repeater row ${N} match these numbers` : `row ${N} does not match`;
    el.className = okL && okR ? 'ok' : 'bad';
  }

  const st = stage(canvas, draw);
  const mSlider = slider('wire-m', (v) => { m = clamp(v, 1, N); reset(); st.kick(8000); });
  slider('wire-n', (v) => {
    N = v; mSlider.el.max = N;
    if (m > N) mSlider.set(N); else { reset(); st.kick(8000); }
  });
  $('#wire-go').onclick = () => { reset(); st.kick(8000); };
  $('#wire-best').onclick = () => mSlider.set(bestM(N));
  reset();
  loadCert().then((c) => { cert = c.doc; readouts(); }).catch(() => { $('#wire-cert').textContent = 'certificate file not reachable from this page'; });
}
