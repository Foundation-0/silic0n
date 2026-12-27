// The crystal: a flat bond model of silicon. Every bond holds two electrons.
// Heat breaks bonds into a free electron and a hole. Dopant atoms add one or
// the other. A voltage makes electrons and holes drift in opposite directions.
import { stage, pos, slider, clamp, rng, C, MONO, TAU, $ } from './lib.js';

const SI = 0, P = 1, B = 2;

export function initCrystal() {
  const canvas = $('#crystal-cv');
  const rand = rng(11);
  let cols = 0, rows = 0, S = 56, x0 = 0, y0 = 0, W = 0, H = 0;
  let atoms = [], bonds = [], electrons = [], holes = [];
  let T = 300, V = 0.6, flow = 0, flashes = [];

  const A = (i, j) => atoms[j * cols + i];

  function build(w, h) {
    W = w; H = h;
    S = clamp(Math.round(w / 17), 38, 60);
    cols = Math.max(6, Math.floor((w - 70) / S));
    rows = Math.max(4, Math.floor((h - 30) / S));
    x0 = (w - (cols - 1) * S) / 2; y0 = (h - (rows - 1) * S) / 2;
    const old = atoms, oc = old.cols || 0;
    atoms = [];
    for (let j = 0; j < rows; j++) for (let i = 0; i < cols; i++) {
      atoms.push({ i, j, x: x0 + i * S, y: y0 + j * S, type: SI, ph: rand() * TAU, bonds: [] });
    }
    atoms.cols = cols;
    bonds = [];
    const link = (a, b) => { const k = bonds.length; bonds.push({ a, b, mx: (a.x + b.x) / 2, my: (a.y + b.y) / 2, hole: null, horiz: a.j === b.j }); a.bonds.push(k); b.bonds.push(k); };
    for (let j = 0; j < rows; j++) for (let i = 0; i < cols; i++) {
      if (i + 1 < cols) link(A(i, j), A(i + 1, j));
      if (j + 1 < rows) link(A(i, j), A(i, j + 1));
    }
    electrons = []; holes = [];
    if (oc) {                                            // keep dopants across a resize
      for (const o of old) if (o.type !== SI && o.i < cols && o.j < rows) setType(A(o.i, o.j), o.type);
    }
    for (let k = 0; k < 3; k++) breakBond();
  }

  function addElectron(x, y, donor = null) {
    const a = rand() * TAU;
    electrons.push({ x, y, vx: Math.cos(a), vy: Math.sin(a), donor, trail: [] });
  }
  function addHole(k, acceptor = null) {
    if (bonds[k].hole) return false;
    const h = { k, x: bonds[k].mx, y: bonds[k].my, acceptor, wait: rand() * 0.4 };
    bonds[k].hole = h; holes.push(h);
    return true;
  }
  function dropHole(h) { bonds[h.k].hole = null; holes.splice(holes.indexOf(h), 1); }
  function breakBond() {
    for (let n = 0; n < 8; n++) {
      const k = Math.floor(rand() * bonds.length);
      if (!bonds[k].hole) { addHole(k); addElectron(bonds[k].mx, bonds[k].my); return; }
    }
  }
  function setType(atom, type) {
    if (atom.type === P) { const e = electrons.findIndex((q) => q.donor === atom); if (e >= 0) electrons.splice(e, 1); else if (electrons.length) electrons.pop(); }
    if (atom.type === B) { const h = holes.find((q) => q.acceptor === atom) || holes[0]; if (h) dropHole(h); }
    atom.type = type;
    if (type === P) addElectron(atom.x, atom.y, atom);
    if (type === B) { const free = atom.bonds.filter((k) => !bonds[k].hole); if (free.length) addHole(free[Math.floor(rand() * free.length)], atom); }
  }
  function dope(type, n) {
    const pool = atoms.filter((a) => a.type === SI && a.i > 0 && a.i < cols - 1);
    for (let k = 0; k < n && pool.length; k++) setType(pool.splice(Math.floor(rand() * pool.length), 1)[0], type);
    st.kick();
  }

  function step(dt) {
    const frozen = T < 40;
    const hot = Math.sqrt(T / 300);
    // heat breaks bonds
    const g = T > 0 ? 36 * Math.exp(-1075 / T) * (bonds.length / 200) : 0;
    if (rand() < g * dt) breakBond();

    // free electrons: thermal wander plus drift towards the positive side
    const left = x0 - S * 0.5, right = x0 + (cols - 1) * S + S * 0.5, top = y0 - S * 0.4, bot = y0 + (rows - 1) * S + S * 0.4;
    for (let n = electrons.length - 1; n >= 0; n--) {
      const e = electrons[n];
      if (frozen && e.donor) {                           // too cold to leave its atom
        e.x += (e.donor.x + 9 - e.x) * Math.min(1, dt * 6); e.y += (e.donor.y - 9 - e.y) * Math.min(1, dt * 6);
        e.trail.length = 0; e.bound = true; continue;
      }
      e.bound = false;
      if (rand() < 3.2 * dt) { const a = rand() * TAU; e.vx = Math.cos(a); e.vy = Math.sin(a); }
      e.vx += V * 3.4 * dt;
      const sp = 70 * hot + 12;
      e.x += e.vx * sp * dt; e.y += e.vy * sp * dt;
      if (e.y < top) { e.y = top; e.vy = Math.abs(e.vy); }
      if (e.y > bot) { e.y = bot; e.vy = -Math.abs(e.vy); }
      if (e.x > right) { e.x = left; flow -= 1; e.trail.length = 0; }
      if (e.x < left) { e.x = right; flow += 1; e.trail.length = 0; }
      e.trail.push(e.x, e.y); if (e.trail.length > 16) e.trail.splice(0, 2);
      for (const h of holes) {                           // electron meets hole: both vanish
        if (Math.abs(h.x - e.x) < 11 && Math.abs(h.y - e.y) < 11 && rand() < 2.5 * dt) {
          flashes.push({ x: h.x, y: h.y, t: 0 });
          dropHole(h); electrons.splice(n, 1); break;
        }
      }
    }

    // holes: a neighbouring bond electron hops in, so the gap moves the other way
    for (const h of holes) {
      const b = bonds[h.k];
      h.x += (b.mx - h.x) * Math.min(1, dt * 14); h.y += (b.my - h.y) * Math.min(1, dt * 14);
      if (frozen && h.acceptor) continue;
      h.wait -= dt * (0.5 + hot) * (1 + Math.abs(V) * 1.5);
      if (h.wait > 0) continue;
      h.wait = 0.22 + rand() * 0.3;
      const opts = [];
      for (const atom of [b.a, b.b]) for (const k of atom.bonds) if (k !== h.k && !bonds[k].hole) opts.push(k);
      // wrap through the outside circuit at the electrodes
      const edge = b.horiz ? null : (b.a.i === 0 ? 'L' : b.a.i === cols - 1 ? 'R' : null);
      let best = -1, bw = 0;
      for (const k of opts) {
        const w = Math.exp(-V * 2.6 * (bonds[k].mx - b.mx) / S) * (0.5 + rand());
        if (w > bw) { bw = w; best = k; }
      }
      const wantOut = edge && ((edge === 'L' && V > 0.05) || (edge === 'R' && V < -0.05)) && rand() < 0.6;
      if (wantOut) {
        const j = b.a.j, other = edge === 'L' ? cols - 1 : 0;
        const k = A(other, j).bonds.find((q) => !bonds[q].horiz && !bonds[q].hole);
        if (k !== undefined) { b.hole = null; h.k = k; bonds[k].hole = h; h.x = bonds[k].mx; h.y = bonds[k].my; flow += edge === 'L' ? -1 : 1; continue; }
      }
      if (best >= 0) { b.hole = null; h.k = best; bonds[best].hole = h; }
    }
    for (let n = flashes.length - 1; n >= 0; n--) { flashes[n].t += dt * 2.6; if (flashes[n].t > 1) flashes.splice(n, 1); }
  }

  let shownI = 0, tick = 0;
  function draw(ctx, w, h, t, dt) {
    step(dt);
    ctx.clearRect(0, 0, w, h);
    const jig = Math.min(3.2, T / 190);

    // electrodes
    for (const side of [0, 1]) {
      const plus = (side === 1) === (V > 0), on = Math.abs(V) > 0.02;
      const x = side ? w - 14 : 4;
      ctx.fillStyle = !on ? '#1b2030' : plus ? `rgba(240,163,94,${0.35 + 0.5 * Math.abs(V)})` : `rgba(111,214,255,${0.2 + 0.4 * Math.abs(V)})`;
      ctx.fillRect(x, 14, 10, h - 28);
      ctx.fillStyle = C.ink2; ctx.font = `500 15px ${MONO}`; ctx.textAlign = 'center';
      if (on) ctx.fillText(plus ? '+' : '−', x + 5, 11 + (side ? 0 : 0) + 0.5 * 0);
    }
    ctx.textAlign = 'left';

    // bonds, with their two shared electrons
    ctx.lineWidth = 1;
    for (const b of bonds) {
      ctx.strokeStyle = 'rgba(143,155,184,0.2)';
      ctx.beginPath(); ctx.moveTo(b.a.x, b.a.y); ctx.lineTo(b.b.x, b.b.y); ctx.stroke();
      const ph = t * 7 + b.mx * 0.37 + b.my * 0.51;
      for (const sg of [-1, 1]) {
        if (b.hole && sg === 1) continue;
        const ox = (b.horiz ? 0 : 3.4 * sg) + Math.sin(ph * sg + sg) * jig * 0.7 + (b.horiz ? sg * 4 : 0) * 0;
        const oy = (b.horiz ? 3.4 * sg : 0) + Math.cos(ph * 1.3 + sg) * jig * 0.7;
        ctx.fillStyle = 'rgba(111,214,255,0.72)';
        ctx.beginPath(); ctx.arc(b.mx + ox, b.my + oy, 2.3, 0, TAU); ctx.fill();
      }
    }
    // atoms
    ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
    for (const a of atoms) {
      const dx = Math.sin(t * 9 + a.ph) * jig * 0.5, dy = Math.cos(t * 8 + a.ph * 2) * jig * 0.5;
      const r = S * 0.24;
      ctx.fillStyle = a.type === P ? '#7a5a2a' : a.type === B ? '#6b2f4b' : '#28304a';
      ctx.strokeStyle = a.type === P ? C.copper : a.type === B ? C.hole : 'rgba(143,155,184,0.55)';
      ctx.lineWidth = a.type === SI ? 1 : 1.6;
      ctx.beginPath(); ctx.arc(a.x + dx, a.y + dy, r, 0, TAU); ctx.fill(); ctx.stroke();
      ctx.fillStyle = a.type === SI ? 'rgba(236,232,223,0.55)' : '#fff';
      ctx.font = `500 ${Math.round(r * 0.85)}px ${MONO}`;
      ctx.fillText(a.type === P ? 'P' : a.type === B ? 'B' : 'Si', a.x + dx, a.y + dy + 0.5);
      if (a.type !== SI) {
        ctx.font = `500 ${Math.round(r * 0.8)}px ${MONO}`;
        ctx.fillStyle = a.type === P ? C.hot : C.hole;
        ctx.fillText(a.type === P ? '+' : '−', a.x + dx + r * 0.95, a.y + dy - r * 0.95);
      }
    }
    ctx.textAlign = 'left'; ctx.textBaseline = 'alphabetic';

    // holes
    for (const hl of holes) {
      ctx.strokeStyle = C.hole; ctx.lineWidth = 1.8;
      ctx.shadowColor = C.hole; ctx.shadowBlur = 10;
      ctx.beginPath(); ctx.arc(hl.x, hl.y, 5.5, 0, TAU); ctx.stroke();
    }
    // free electrons
    ctx.shadowColor = C.electron; ctx.shadowBlur = 12;
    for (const e of electrons) {
      if (e.trail.length > 4) {
        ctx.strokeStyle = 'rgba(111,214,255,0.3)'; ctx.lineWidth = 2;
        ctx.beginPath(); ctx.moveTo(e.trail[0], e.trail[1]);
        for (let k = 2; k < e.trail.length; k += 2) ctx.lineTo(e.trail[k], e.trail[k + 1]);
        ctx.stroke();
      }
      ctx.fillStyle = e.bound ? 'rgba(111,214,255,0.6)' : '#bdeeff';
      ctx.beginPath(); ctx.arc(e.x, e.y, 4, 0, TAU); ctx.fill();
    }
    ctx.shadowBlur = 0;
    for (const f of flashes) {
      ctx.strokeStyle = `rgba(255,217,138,${1 - f.t})`; ctx.lineWidth = 1.5;
      ctx.beginPath(); ctx.arc(f.x, f.y, 6 + f.t * 16, 0, TAU); ctx.stroke();
    }

    // readouts, a few times a second
    tick += dt;
    if (tick > 0.25) {
      shownI = shownI * 0.7 + (flow / tick) * 0.3; flow = 0; tick = 0;
      const ne = electrons.filter((e) => !e.bound).length;
      const nh = holes.filter((q) => !(T < 40 && q.acceptor)).length;
      $('#crystal-ne').textContent = ne;
      $('#crystal-nh').textContent = nh;
      const mag = Math.abs(shownI);
      $('#crystal-i').textContent = mag < 0.15 ? 'none' : `${shownI > 0 ? '→' : '←'} ${mag.toFixed(1)} charges per second`;
      $('#crystal-type').textContent = ne + nh === 0 ? 'an insulator'
        : ne > nh * 1.5 + 1 ? 'n-type: electrons carry the current'
        : nh > ne * 1.5 + 1 ? 'p-type: holes carry the current'
        : 'a weak conductor';
    }
  }

  const st = stage(canvas, draw, { onResize: build });
  slider('crystal-temp', (v) => { T = v; st.kick(); }, (v) => `${v} K`);
  slider('crystal-field', (v) => { V = v / 100; st.kick(); }, (v) => `${(v / 100).toFixed(2)} V`);
  $('#crystal-pure').onclick = () => { for (const a of atoms) a.type = SI; electrons = []; for (const h of [...holes]) dropHole(h); st.kick(); };
  $('#crystal-n').onclick = () => dope(P, 3);
  $('#crystal-p').onclick = () => dope(B, 3);
  canvas.addEventListener('click', (ev) => {
    const m = pos(canvas, ev);
    let best = null, bd = S * S * 0.3;
    for (const a of atoms) { const d = (a.x - m.x) ** 2 + (a.y - m.y) ** 2; if (d < bd) { bd = d; best = a; } }
    if (best) { setType(best, (best.type + 1) % 3); st.kick(); }
  });
  canvas.style.cursor = 'pointer';
}
