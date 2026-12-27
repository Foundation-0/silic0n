// The switch: cross-section of a transistor. The gate voltage pushes holes
// away from the surface and pulls electrons into a thin channel. Channel
// charge and speed follow the textbook long-channel model, so the channel
// thins towards the drain and pinches off when the drain voltage is high.
import { stage, slider, clamp, rng, C, MONO, TAU, $ } from './lib.js';

const VT = 0.35;

export function initMosfet() {
  const canvas = $('#mos-cv');
  const rand = rng(23);
  let Vg = 0, Vd = 0.7, clock = false, clockT = 0;
  let G = null;                                          // geometry
  let wellE = [], bodyH = [], chan = [];

  function layout(w, h) {
    const surf = h * 0.46;
    G = {
      w, h, surf,
      sx0: w * 0.07, sx1: w * 0.31, dx0: w * 0.69, dx1: w * 0.93, wellB: surf + h * 0.21,
      gx0: w * 0.29, gx1: w * 0.71, ox: Math.max(5, h * 0.022), gh: h * 0.15,
    };
    wellE = []; bodyH = []; chan = [];
    for (let side = 0; side < 2; side++) for (let k = 0; k < 34; k++) {
      const x0 = side ? G.dx0 : G.sx0, x1 = side ? G.dx1 : G.sx1;
      wellE.push({ side, x: x0 + rand() * (x1 - x0), y: surf + 4 + rand() * (G.wellB - surf - 8) });
    }
    for (let k = 0; k < 90; k++) bodyH.push({ x: rand() * w, y: surf + 6 + rand() * (h - surf - 12) });
  }
  const inWell = (x, y) => y < G.wellB && ((x > G.sx0 && x < G.sx1) || (x > G.dx0 && x < G.dx1));

  // long-channel model in units where the widest channel is 1
  function model() {
    const vov = Math.max(0, Vg - VT);
    const sat = Vd >= vov;
    const i = sat ? vov * vov / 2 : vov * Vd - Vd * Vd / 2;
    const q = (u) => Math.sqrt(Math.max(0, vov * vov - 2 * i * u));
    return { vov, sat, i, q };
  }

  function draw(ctx, w, h, t, dt) {
    if (clock) {
      clockT += dt;
      const target = Math.floor(clockT / 0.9) % 2 ? 1 : 0;
      Vg += (target - Vg) * Math.min(1, dt * 14);
      vgSlider.el.value = Math.round(Vg * 100);
      document.querySelector('output[for="mos-vg"]').textContent = `${Vg.toFixed(2)} V`;
    }
    const m = model();
    const { surf } = G;
    ctx.clearRect(0, 0, w, h);

    // p-type body
    const bg = ctx.createLinearGradient(0, surf, 0, h);
    bg.addColorStop(0, '#1d1426'); bg.addColorStop(1, '#120d1a');
    ctx.fillStyle = bg; ctx.fillRect(0, surf, w, h - surf);

    // depletion: the gate field clears holes from under the surface
    const dep = (h - surf) * 0.3 * Math.sqrt(Math.min(Vg, VT + 0.15) / (VT + 0.15));
    if (dep > 1) {
      const dg = ctx.createLinearGradient(0, surf, 0, surf + dep);
      dg.addColorStop(0, 'rgba(111,214,255,0.10)'); dg.addColorStop(1, 'rgba(111,214,255,0)');
      ctx.fillStyle = dg; ctx.fillRect(G.sx1 - 4, surf, G.dx0 - G.sx1 + 8, dep);
    }

    // n-type source and drain
    for (const [x0, x1] of [[G.sx0, G.sx1], [G.dx0, G.dx1]]) {
      ctx.fillStyle = '#10283a';
      ctx.beginPath(); ctx.roundRect(x0, surf, x1 - x0, G.wellB - surf, [0, 0, 14, 14]); ctx.fill();
      ctx.strokeStyle = 'rgba(111,214,255,0.28)'; ctx.lineWidth = 1; ctx.stroke();
    }

    // holes in the body drift and are pushed down under the gate
    for (const p of bodyH) {
      p.x += (rand() - 0.5) * 26 * dt * 3; p.y += (rand() - 0.5) * 26 * dt * 3;
      if (p.x > G.sx1 - 10 && p.x < G.dx0 + 10 && p.y < surf + dep + 6) p.y += 60 * dt * (0.4 + Vg);
      if (inWell(p.x, p.y)) p.y = G.wellB + 4 + rand() * 6;
      p.x = (p.x + w) % w; p.y = clamp(p.y, surf + 5, h - 5);
      ctx.strokeStyle = 'rgba(255,122,168,0.7)'; ctx.lineWidth = 1.3;
      ctx.beginPath(); ctx.arc(p.x, p.y, 3.2, 0, TAU); ctx.stroke();
    }
    // electrons resting in the wells
    ctx.fillStyle = 'rgba(111,214,255,0.8)';
    for (const e of wellE) {
      const x0 = e.side ? G.dx0 : G.sx0, x1 = e.side ? G.dx1 : G.sx1;
      e.x = clamp(e.x + (rand() - 0.5) * 60 * dt * 3, x0 + 4, x1 - 4);
      e.y = clamp(e.y + (rand() - 0.5) * 60 * dt * 3, surf + 4, G.wellB - 5);
      ctx.beginPath(); ctx.arc(e.x, e.y, 2.3, 0, TAU); ctx.fill();
    }

    // the channel
    const L = G.dx0 - G.sx1, thick = h * 0.07;
    const want = Math.round(70 * (m.vov / 0.65) * (m.sat ? 0.72 : 1 - 0.28 * Vd / Math.max(m.vov, 1e-6)));
    while (chan.length < want) chan.push({ u: rand(), z: rand() });
    if (chan.length > want) chan.length = Math.max(0, want);
    if (m.vov > 0) {
      ctx.beginPath(); ctx.moveTo(G.sx1, surf);
      for (let k = 0; k <= 24; k++) { const u = k / 24; ctx.lineTo(G.sx1 + u * L, surf + 2 + thick * m.q(u) / 0.65); }
      ctx.lineTo(G.dx0, surf); ctx.closePath();
      const cg = ctx.createLinearGradient(0, surf, 0, surf + thick);
      cg.addColorStop(0, `rgba(111,214,255,${0.5 * Math.min(1, m.vov / 0.25)})`); cg.addColorStop(1, 'rgba(111,214,255,0.04)');
      ctx.fillStyle = cg; ctx.fill();
    }
    ctx.shadowColor = C.electron; ctx.shadowBlur = 8; ctx.fillStyle = '#c9f1ff';
    for (const e of chan) {
      const q = Math.max(m.q(e.u), 0.035);
      e.u += dt * 1.15 * m.i / q / 0.21 * 0.5 + (rand() - 0.5) * 0.02;
      e.z = clamp(e.z + (rand() - 0.5) * 0.3, 0, 1);
      if (e.u > 1) { e.u = 0; e.z = rand(); }
      if (e.u < 0) e.u = 0;
      const x = G.sx1 + e.u * L, y = surf + 3 + e.z * Math.max(2, thick * q / 0.65 - 3);
      ctx.beginPath(); ctx.arc(x, y, 2.4, 0, TAU); ctx.fill();
    }
    ctx.shadowBlur = 0;

    // oxide and gate
    ctx.fillStyle = '#9fd0e6'; ctx.globalAlpha = 0.55;
    ctx.fillRect(G.gx0, surf - G.ox, G.gx1 - G.gx0, G.ox); ctx.globalAlpha = 1;
    const gg = ctx.createLinearGradient(0, surf - G.ox - G.gh, 0, surf - G.ox);
    gg.addColorStop(0, '#d9c189'); gg.addColorStop(1, '#8c7445');
    ctx.fillStyle = gg;
    ctx.beginPath(); ctx.roundRect(G.gx0, surf - G.ox - G.gh, G.gx1 - G.gx0, G.gh, [6, 6, 0, 0]); ctx.fill();
    if (Vg > 0.03) {                                     // charge sitting on the gate
      ctx.fillStyle = `rgba(6,7,11,${0.35 + 0.5 * Vg})`; ctx.font = `500 13px ${MONO}`; ctx.textAlign = 'center';
      const n = Math.round(Vg * 16);
      for (let k = 0; k < n; k++) ctx.fillText('+', G.gx0 + (k + 0.5) * (G.gx1 - G.gx0) / n, surf - G.ox - 5);
      ctx.textAlign = 'left';
    }
    // contacts and leads
    ctx.fillStyle = '#b87a45';
    const cw = (G.sx1 - G.sx0) * 0.42, ch = h * 0.1;
    const scx = G.sx0 + (G.sx1 - G.sx0) * 0.2, dcx = G.dx1 - (G.dx1 - G.dx0) * 0.2 - cw;
    ctx.fillRect(scx, surf - ch, cw, ch); ctx.fillRect(dcx, surf - ch, cw, ch);
    ctx.strokeStyle = '#b87a45'; ctx.lineWidth = 3;
    const topY = h * 0.1;
    ctx.beginPath();
    ctx.moveTo(scx + cw / 2, surf - ch); ctx.lineTo(scx + cw / 2, topY);
    ctx.moveTo(dcx + cw / 2, surf - ch); ctx.lineTo(dcx + cw / 2, topY);
    ctx.moveTo(w / 2, surf - G.ox - G.gh); ctx.lineTo(w / 2, topY);
    ctx.stroke();

    // current in the leads
    if (m.i > 0.002) {
      ctx.fillStyle = C.hot;
      const sp = 40 + 600 * m.i;
      for (let k = 0; k < 4; k++) {
        const f = ((t * sp / 100 + k / 4) % 1);
        ctx.beginPath(); ctx.arc(dcx + cw / 2, topY + f * (surf - ch - topY), 2.6, 0, TAU); ctx.fill();
        ctx.beginPath(); ctx.arc(scx + cw / 2, surf - ch - f * (surf - ch - topY), 2.6, 0, TAU); ctx.fill();
      }
    }

    // labels
    ctx.font = `500 11px ${MONO}`; ctx.fillStyle = C.ink2; ctx.textAlign = 'center';
    ctx.fillText('SOURCE  0 V', scx + cw / 2, topY - 9);
    ctx.fillText(`DRAIN  ${Vd.toFixed(2)} V`, dcx + cw / 2, topY - 9);
    ctx.fillStyle = Vg > VT ? C.hot : C.ink2;
    ctx.fillText(`GATE  ${Vg.toFixed(2)} V`, w / 2, topY - 9);
    ctx.fillStyle = 'rgba(111,214,255,0.75)';
    ctx.fillText('n-type', (G.sx0 + G.sx1) / 2, G.wellB - 9); ctx.fillText('n-type', (G.dx0 + G.dx1) / 2, G.wellB - 9);
    ctx.fillStyle = 'rgba(255,122,168,0.75)'; ctx.fillText('p-type silicon', w / 2, h - 12);
    ctx.fillStyle = C.ink3; ctx.textAlign = 'left';
    if (w > 560) ctx.fillText('insulator', G.gx1 + 8, surf - G.ox + 4);
    ctx.textAlign = 'left';

    // small transfer curve
    const pw = Math.min(150, w * 0.24), ph = h * 0.2, px = w - pw - 12, py = h - ph - 30;
    if (w > 520) {
      ctx.fillStyle = 'rgba(6,7,11,0.93)'; ctx.fillRect(px - 8, py - 10, pw + 16, ph + 32);
      ctx.strokeStyle = C.line; ctx.lineWidth = 1; ctx.strokeRect(px, py, pw, ph);
      ctx.strokeStyle = C.copper; ctx.lineWidth = 1.6; ctx.beginPath();
      for (let k = 0; k <= 40; k++) {
        const vg = k / 40, vov = Math.max(0, vg - VT), i = Vd >= vov ? vov * vov / 2 : vov * Vd - Vd * Vd / 2;
        const X = px + vg * pw, Y = py + ph - (i / 0.212) * ph;
        k ? ctx.lineTo(X, Y) : ctx.moveTo(X, Y);
      }
      ctx.stroke();
      ctx.fillStyle = C.hot; ctx.beginPath(); ctx.arc(px + Vg * pw, py + ph - (m.i / 0.212) * ph, 4, 0, TAU); ctx.fill();
      ctx.fillStyle = C.ink3; ctx.font = `400 10px ${MONO}`;
      ctx.fillText('current against gate voltage', px, py + ph + 13);
    }

    $('#mos-state').textContent = m.vov <= 0 ? 'off' : m.sat ? 'on, saturated' : 'on';
    $('#mos-state').className = m.vov <= 0 ? '' : 'hot';
    $('#mos-ch').textContent = m.vov <= 0 ? (Vg > 0.12 ? 'holes cleared, no channel yet' : 'none') : m.sat && Vd > 0.02 ? 'open, pinched at the drain' : 'open';
    const leak = 0.02 * Math.exp((Math.min(Vg, VT) - VT) / 0.035) * Math.min(1, Vd * 20);
    const ua = m.i * 200 + (m.vov <= 0 ? leak : 0.02);
    $('#mos-id').textContent = Vd < 0.005 ? '0' : ua < 0.01 ? 'a few picoamps of leakage' : ua < 1 ? `${(ua * 1000).toFixed(0)} nA` : `${ua.toFixed(1)} µA`;
  }

  const st = stage(canvas, draw, { onResize: layout });
  const vgSlider = slider('mos-vg', (v) => { Vg = v / 100; st.kick(); }, (v) => `${(v / 100).toFixed(2)} V`);
  slider('mos-vd', (v) => { Vd = v / 100; st.kick(); }, (v) => `${(v / 100).toFixed(2)} V`);
  vgSlider.el.addEventListener('pointerdown', () => { if (clock) toggleClock(); });
  const btn = $('#mos-clock');
  function toggleClock() {
    clock = !clock; clockT = 0;
    btn.textContent = clock ? 'Stop the clock' : 'Run a clock on the gate';
    btn.setAttribute('aria-pressed', clock);
    st.kick(60000);
  }
  btn.onclick = toggleClock;
}
