// The cell: two inverters in a ring hold one bit. Then the certified charge
// model that compares moving bits over a bus with computing inside the array.
import { stage, pos, slider, clamp, rng, Frac, C, MONO, TAU, $ } from './lib.js';
import { loadCert, expected } from './cert.js';

const inv = (v) => 1 / (1 + Math.exp(13 * (v - 0.5)));   // an inverter's output for a given input

export function initSram() {
  cell();
  energy();
}

function cell() {
  const canvas = $('#sram-cv');
  const rand = rng(5);
  let q = 0.97, qb = 0.03, dragging = false, force = null, forceT = 0;
  const trail = [];
  let plot = null;

  const vcol = (v, a = 1) => `rgba(${Math.round(70 + 185 * v)},${Math.round(120 + 97 * v)},${Math.round(230 - 92 * v)},${a})`;

  function draw(ctx, w, h, t, dt) {
    if (!dragging) {
      const n = 6;
      for (let k = 0; k < n; k++) {
        const d = dt / n / 0.16;
        if (force !== null) { q += (force - q) * d * 4; qb += (1 - force - qb) * d * 4; }
        const nq = q + (inv(qb) - q) * d + (rand() - 0.5) * 0.0016, nqb = qb + (inv(q) - qb) * d + (rand() - 0.5) * 0.0016;
        q = clamp(nq, 0, 1); qb = clamp(nqb, 0, 1);
      }
      if (force !== null && (forceT -= dt) <= 0) force = null;
    }
    trail.push(q, qb); if (trail.length > 120) trail.splice(0, 2);
    ctx.clearRect(0, 0, w, h);
    const stacked = w < 640;
    const cw = stacked ? w : w * 0.5, chh = stacked ? h * 0.42 : h;

    // ---- the ring of two inverters ----
    const cx = cw / 2, cy = chh / 2, rx = Math.min(cw * 0.3, 150), ry = Math.min(chh * 0.27, 92);
    const wire = (pts, v) => { ctx.strokeStyle = vcol(v); ctx.lineWidth = 4; ctx.lineJoin = 'round'; ctx.shadowColor = vcol(v); ctx.shadowBlur = 10 * v; ctx.beginPath(); pts.forEach(([x, y], i) => (i ? ctx.lineTo(x, y) : ctx.moveTo(x, y))); ctx.stroke(); ctx.shadowBlur = 0; };
    wire([[cx + 34, cy - ry], [cx + rx, cy - ry], [cx + rx, cy + ry], [cx + 26, cy + ry]], q);
    wire([[cx - 34, cy + ry], [cx - rx, cy + ry], [cx - rx, cy - ry], [cx - 26, cy - ry]], qb);
    const tri = (x, y, dir, vin, vout) => {
      ctx.fillStyle = '#141826'; ctx.strokeStyle = C.ink2; ctx.lineWidth = 1.6;
      ctx.beginPath(); ctx.moveTo(x - 26 * dir, y - 22); ctx.lineTo(x + 20 * dir, y); ctx.lineTo(x - 26 * dir, y + 22); ctx.closePath(); ctx.fill(); ctx.stroke();
      ctx.beginPath(); ctx.arc(x + 27 * dir, y, 6, 0, TAU); ctx.fillStyle = vcol(vout); ctx.fill(); ctx.stroke();
      ctx.fillStyle = vcol(vin); ctx.beginPath(); ctx.arc(x - 26 * dir, y, 4, 0, TAU); ctx.fill();
    };
    tri(cx, cy - ry, 1, qb, q); tri(cx, cy + ry, -1, q, qb);
    ctx.font = `500 13px ${MONO}`; ctx.textAlign = 'center';
    ctx.fillStyle = vcol(q); ctx.fillText(`Q  ${q.toFixed(2)} V`, clamp(cx + rx + 44, 0, cw - 46), cy + 4);
    ctx.fillStyle = vcol(qb); ctx.fillText(`Q̄  ${qb.toFixed(2)} V`, clamp(cx - rx - 44, 48, cw), cy + 4);
    ctx.fillStyle = C.ink3; ctx.font = `400 11px ${MONO}`;
    ctx.fillText('inverter', cx, cy - ry - 32); ctx.fillText('inverter', cx, cy + ry + 42);

    // ---- the map: each axis is one node's voltage ----
    const s = Math.min(stacked ? w - 80 : w * 0.5 - 80, (stacked ? h * 0.58 : h) - 64);
    const px = stacked ? (w - s) / 2 + 10 : w * 0.5 + (w * 0.5 - s) / 2 + 10, py = stacked ? h * 0.42 + 8 : (h - s) / 2 - 8;
    plot = { px, py, s };
    const X = (v) => px + v * s, Y = (v) => py + s - v * s;
    ctx.fillStyle = 'rgba(240,163,94,0.05)'; ctx.beginPath(); ctx.moveTo(X(0), Y(0)); ctx.lineTo(X(1), Y(0)); ctx.lineTo(X(1), Y(1)); ctx.closePath(); ctx.fill();
    ctx.fillStyle = 'rgba(111,214,255,0.05)'; ctx.beginPath(); ctx.moveTo(X(0), Y(0)); ctx.lineTo(X(0), Y(1)); ctx.lineTo(X(1), Y(1)); ctx.closePath(); ctx.fill();
    ctx.strokeStyle = C.line; ctx.lineWidth = 1; ctx.strokeRect(px + 0.5, py + 0.5, s, s);
    // where the state would flow from each point
    ctx.strokeStyle = 'rgba(163,168,184,0.22)';
    for (let i = 1; i < 10; i++) for (let j = 1; j < 10; j++) {
      const a = i / 10, b = j / 10, dx = inv(b) - a, dy = inv(a) - b, l = Math.hypot(dx, dy) || 1;
      ctx.beginPath(); ctx.moveTo(X(a), Y(b)); ctx.lineTo(X(a) + dx / l * 9, Y(b) - dy / l * 9); ctx.stroke();
    }
    ctx.lineWidth = 2;
    ctx.strokeStyle = C.copper; ctx.beginPath();
    for (let k = 0; k <= 60; k++) { const a = k / 60; k ? ctx.lineTo(X(a), Y(inv(a))) : ctx.moveTo(X(a), Y(inv(a))); }
    ctx.stroke();
    ctx.strokeStyle = C.electron; ctx.beginPath();
    for (let k = 0; k <= 60; k++) { const b = k / 60; k ? ctx.lineTo(X(inv(b)), Y(b)) : ctx.moveTo(X(inv(b)), Y(b)); }
    ctx.stroke();
    for (const [a, b, stable] of [[inv(0), 0, 1], [0, inv(0), 1], [0.5, 0.5, 0]]) {
      ctx.strokeStyle = stable ? C.ok : C.bad; ctx.lineWidth = 1.6;
      ctx.beginPath(); ctx.arc(X(a), Y(b), 9, 0, TAU); ctx.stroke();
    }
    ctx.fillStyle = C.ok; ctx.font = `400 10.5px ${MONO}`; ctx.textAlign = 'left';
    ctx.fillText('stores 1', X(1) - 62, Y(0) - 14); ctx.fillText('stores 0', X(0) + 12, Y(1) + 18);
    ctx.fillStyle = C.bad; ctx.fillText('unstable', X(0.5) + 13, Y(0.5) - 8);
    ctx.strokeStyle = 'rgba(255,255,255,0.35)'; ctx.lineWidth = 1.5; ctx.beginPath();
    for (let k = 0; k < trail.length; k += 2) k ? ctx.lineTo(X(trail[k]), Y(trail[k + 1])) : ctx.moveTo(X(trail[k]), Y(trail[k + 1]));
    ctx.stroke();
    ctx.fillStyle = '#fff'; ctx.shadowColor = '#fff'; ctx.shadowBlur = 14;
    ctx.beginPath(); ctx.arc(X(q), Y(qb), dragging ? 9 : 7, 0, TAU); ctx.fill(); ctx.shadowBlur = 0;
    ctx.fillStyle = C.ink2; ctx.textAlign = 'center'; ctx.font = `400 10.5px ${MONO}`;
    ctx.fillText('voltage at Q', px + s / 2, py + s + 16);
    ctx.save(); ctx.translate(px - 10, py + s / 2); ctx.rotate(-Math.PI / 2); ctx.fillText('voltage at Q̄', 0, 0); ctx.restore();
    ctx.textAlign = 'left';

    $('#sram-q').textContent = `${q.toFixed(3)} V`;
    $('#sram-qb').textContent = `${qb.toFixed(3)} V`;
    const settled = Math.abs(q - qb) > 0.8;
    $('#sram-bit').textContent = settled ? (q > qb ? '1' : '0') : 'undecided';
    $('#sram-bit').className = settled ? 'ok' : 'bad';
  }

  const st = stage(canvas, draw);
  const grab = (ev) => {
    const m = pos(canvas, ev);
    q = clamp((m.x - plot.px) / plot.s, 0, 1); qb = clamp((plot.py + plot.s - m.y) / plot.s, 0, 1);
    trail.length = 0; st.kick();
  };
  canvas.style.touchAction = 'none'; canvas.style.cursor = 'crosshair';
  canvas.addEventListener('pointerdown', (ev) => {
    const m = pos(canvas, ev);
    if (!plot || m.x < plot.px - 16 || m.x > plot.px + plot.s + 16 || m.y < plot.py - 16 || m.y > plot.py + plot.s + 16) return;
    dragging = true; force = null; canvas.setPointerCapture(ev.pointerId); grab(ev);
  });
  canvas.addEventListener('pointermove', (ev) => { if (dragging) grab(ev); });
  const up = () => { dragging = false; st.kick(); };
  canvas.addEventListener('pointerup', up); canvas.addEventListener('pointercancel', up);
  $('#sram-w0').onclick = () => { force = 0; forceT = 0.5; st.kick(); };
  $('#sram-w1').onclick = () => { force = 1; forceT = 0.5; st.kick(); };
  $('#sram-kick').onclick = () => { force = null; q = 0.5; qb = 0.5; trail.length = 0; st.kick(9000); };
}

function energy() {
  const canvas = $('#energy-cv');
  let M = 64, busHi = 0, cert = null;
  const K = 8, CL = 25, CA = 200;                        // units of 0.01 fF, as in the certificate
  const cb = () => 225 + 75 * busHi;
  const fF = (x) => (x / 100).toFixed(2).replace(/\.?0+$/, '');

  function draw(ctx, w, h, t) {
    ctx.clearRect(0, 0, w, h);
    const vn = M * cb(), cim = M * CL + CA;
    const stacked = w < 640, half = stacked ? w : w / 2, hh = stacked ? h / 2 : h;
    const cols = 16, rows = Math.ceil(M / cols);
    [0, 1].forEach((k) => {
      const ox = stacked ? 0 : k * half, oy = stacked ? k * hh : 0;
      const gx = ox + 26, gy = oy + 44, cs = Math.min(11, (half * 0.42) / cols), gap = 2;
      ctx.fillStyle = C.ink2; ctx.font = `500 11px ${MONO}`; ctx.textAlign = 'left';
      ctx.fillText(k ? 'COMPUTE IN THE ARRAY' : 'FETCH OVER THE BUS', gx, oy + 24);
      const gw = cols * (cs + gap), gh = rows * (cs + gap);
      for (let i = 0; i < M; i++) {
        const cx = gx + (i % cols) * (cs + gap), cy = gy + Math.floor(i / cols) * (cs + gap);
        const lit = k ? 0.35 + 0.35 * Math.sin(t * 4 + i * 0.9) : ((t * 14) % M | 0) === i ? 1 : 0.25;
        ctx.fillStyle = `rgba(111,214,255,${lit})`; ctx.fillRect(cx, cy, cs, cs);
      }
      const bx = gx + gw + 18, ex = ox + half - 96, my = gy + gh / 2;
      if (!k) {                                          // long shared wire to the arithmetic unit
        ctx.strokeStyle = C.copper; ctx.lineWidth = 3 + busHi * 1.5; ctx.beginPath(); ctx.moveTo(bx - 14, my); ctx.lineTo(ex, my); ctx.stroke();
        ctx.fillStyle = C.hot;
        for (let j = 0; j < 5; j++) { const f = (t * 0.9 + j / 5) % 1; ctx.beginPath(); ctx.arc(bx - 14 + f * (ex - bx + 14), my, 3, 0, TAU); ctx.fill(); }
        ctx.fillStyle = '#141826'; ctx.strokeStyle = C.ink2; ctx.lineWidth = 1.2; ctx.fillRect(ex, my - 20, 70, 40); ctx.strokeRect(ex, my - 20, 70, 40);
        ctx.fillStyle = C.ink2; ctx.font = `400 10px ${MONO}`; ctx.textAlign = 'center'; ctx.fillText('arithmetic', ex + 35, my + 3);
        ctx.fillStyle = C.ink3; ctx.fillText(`bus ${fF(cb())} fF per bit`, (bx + ex) / 2, my - 10);
      } else {                                           // short local wires and one accumulator
        ctx.strokeStyle = C.copper; ctx.lineWidth = 1.5;
        for (let r = 0; r < rows; r++) { const y = gy + r * (cs + gap) + cs / 2; ctx.beginPath(); ctx.moveTo(gx + gw, y); ctx.lineTo(bx + 4, y); ctx.stroke(); }
        ctx.beginPath(); ctx.moveTo(bx + 4, gy); ctx.lineTo(bx + 4, gy + gh); ctx.stroke();
        ctx.fillStyle = '#141826'; ctx.strokeStyle = C.ink2; ctx.lineWidth = 1.2; ctx.fillRect(bx + 4, my - 16, 84, 32); ctx.strokeRect(bx + 4, my - 16, 84, 32);
        ctx.fillStyle = C.ink2; ctx.font = `400 10px ${MONO}`; ctx.textAlign = 'center'; ctx.fillText('accumulator', bx + 46, my + 3);
      }
      // energy bar, both on one scale
      const e = k ? cim : vn, full = half - 52, top = 144 * 300;
      const by = oy + hh - 40;
      ctx.fillStyle = '#141826'; ctx.fillRect(gx, by, full, 12);
      ctx.fillStyle = k ? C.ok : C.bad; ctx.fillRect(gx, by, full * e / top, 12);
      ctx.fillStyle = C.ink; ctx.font = `500 12px ${MONO}`; ctx.textAlign = 'left';
      ctx.fillText(k ? `${M} × ${fF(CL)} + ${fF(CA)} = ${fF(cim)}` : `${M} × ${fF(cb())} = ${fF(vn)}`, gx, by + 30);
    });
    ctx.textAlign = 'left';
  }

  function readouts() {
    const vn = M * cb(), cim = M * CL + CA, ratio = new Frac(BigInt(vn), BigInt(cim));
    $('#energy-vn').textContent = `${fF(vn)} fF·V²`;
    $('#energy-cim').textContent = `${fF(cim)} fF·V²`;
    $('#energy-ratio').textContent = ratio.d === 1n ? `exactly ${ratio}` : `${ratio} ≈ ${ratio.num.toFixed(2)}, above ${K}`;
    $('#energy-ratio').className = 'ok';
    const el = $('#energy-cert');
    if (!cert) return;
    const i = 2 * ((M - 64) / 16) + 1 + busHi;
    const row = cert.get('energy')[i - 1], want = expected('energy', i);
    const ok = row && want && `${row}` === `${want}` && Number(row[5]) === vn && Number(row[6]) === cim;
    el.textContent = ok ? `energy row ${i} matches` : `energy row ${i} does not match`;
    el.className = ok ? 'ok' : 'bad';
  }

  const st = stage(canvas, draw);
  slider('energy-m', (v) => { M = v; readouts(); st.kick(); });
  slider('energy-bus', (v) => { busHi = v; readouts(); st.kick(); }, (v) => (v ? '3 fF' : '2.25 fF'));
  loadCert().then((c) => { cert = c.doc; readouts(); }).catch(() => { $('#energy-cert').textContent = 'certificate file not reachable from this page'; });
}
