// The fall: one continuous zoom from a 10 mm die to the silicon lattice.
// Everything is drawn in metres around a single target point, so the zoom
// is a true change of scale. Layers fade in as their features reach a few
// pixels and fade out once they are larger than the screen.
import { stage, clamp, lerp, smooth, rng, C, MONO, TAU, $, $$ } from './lib.js';

const MM = 1e-3, UM = 1e-6, NM = 1e-9;
const FOV0 = 20 * MM, FOV1 = 1.0 * NM;
const A_SI = 0.5431 * NM;

const hash = (a, b) => {
  let x = Math.imul(a ^ 0x9e3779b9, 0x85ebca6b) ^ Math.imul(b ^ 0xc2b2ae35, 0x27d4eb2f);
  x ^= x >>> 15; x = Math.imul(x, 0x2c1b3c6d); x ^= x >>> 12;
  return (x >>> 0) / 4294967296;
};

// ---- die floorplan, in millimetres with the die spanning -5..5 ----
const TARGET = { x: 2.9, y: 0.4 }; // the point we fall towards, inside a memory block
const BLOCKS = [
  { x: -4.6, y: -4.6, w: 4.3, h: 3.6, t: 'core', label: 'Processor core' },
  { x: -0.1, y: -4.6, w: 4.7, h: 3.6, t: 'core', label: 'Processor core' },
  { x: -4.6, y: -0.8, w: 2.6, h: 2.9, t: 'mem', label: 'Memory' },
  { x: -1.8, y: -0.8, w: 3.2, h: 2.9, t: 'gpu', label: 'Graphics' },
  { x: 1.6, y: -0.8, w: 3.0, h: 2.9, t: 'mem', label: 'Memory' },
  { x: -4.6, y: 2.3, w: 3.4, h: 2.3, t: 'io', label: 'Input and output' },
  { x: -1.0, y: 2.3, w: 2.6, h: 2.3, t: 'core', label: 'Accelerator' },
  { x: 1.8, y: 2.3, w: 2.8, h: 2.3, t: 'mem', label: 'Memory' },
];
const HUE = { core: [262, 26], mem: [218, 42], gpu: [186, 40], io: [28, 36] };

function buildTree() {
  const out = [];
  const r = rng(7);
  const split = (b, depth, type) => {
    out.push({ ...b, depth, type, tone: r() });
    if (depth >= 6 || Math.min(b.w, b.h) < 0.12) return;
    const gap = 0.012 * Math.pow(0.72, depth);
    const mem = type === 'mem';
    const vertical = mem ? depth % 2 === 0 : (b.w > b.h ? r() < 0.8 : r() < 0.2);
    const f = mem ? 0.5 : 0.3 + r() * 0.4;
    if (vertical) {
      split({ x: b.x, y: b.y, w: b.w * f - gap, h: b.h }, depth + 1, type);
      split({ x: b.x + b.w * f + gap, y: b.y, w: b.w * (1 - f) - gap, h: b.h }, depth + 1, type);
    } else {
      split({ x: b.x, y: b.y, w: b.w, h: b.h * f - gap }, depth + 1, type);
      split({ x: b.x, y: b.y + b.h * f + gap, w: b.w, h: b.h * (1 - f) - gap }, depth + 1, type);
    }
  };
  for (const b of BLOCKS) split(b, 0, b.t);
  return out;
}
const TREE = buildTree();

function fmtLen(m) {
  const pick = (v, unit) => `${v >= 100 ? v.toFixed(0) : v >= 10 ? v.toFixed(0) : v.toFixed(1)} ${unit}`;
  if (m >= 1e-3) return pick(m / 1e-3, 'mm');
  if (m >= 1e-6) return pick(m / 1e-6, 'µm');
  return pick(m / 1e-9, 'nm');
}
function niceBar(fov, w) {
  const target = fov * 110 / w;
  const p = Math.pow(10, Math.floor(Math.log10(target)));
  const m = target / p;
  const n = m < 1.5 ? 1 : m < 3.5 ? 2 : m < 7.5 ? 5 : 10;
  return n * p;
}
function fmtMag(x) {
  if (x < 10) return `×${x.toFixed(1)}`;
  if (x < 1e3) return `×${Math.round(x)}`;
  if (x < 1e6) return `×${(x / 1e3).toFixed(x < 1e4 ? 1 : 0)} thousand`;
  return `×${(x / 1e6).toFixed(x < 1e7 ? 1 : 0)} million`;
}

export function initDescent() {
  const section = $('#descent');
  const canvas = $('#zoom');
  const hero = $('#hero'), hud = $('#hud'), note = $('.scale-note');
  const hudFov = $('#hud-fov'), hudMag = $('#hud-mag'), hudBar = $('#hud-bar'), hudBarLabel = $('#hud-bar-label');
  const caps = $$('.cap').map((el) => ({ el, at: Number(el.dataset.at) }));
  let p = 0;

  function readScroll() {
    const r = section.getBoundingClientRect();
    const span = r.height - window.innerHeight;
    p = clamp(-r.top / span, 0, 1);
    const fade = 1 - smooth(p, 0.004, 0.035);
    hero.style.opacity = fade;
    hero.style.transform = `translateY(${-(1 - fade) * 40}px)`;
    hero.style.visibility = fade < 0.01 ? 'hidden' : 'visible';
    hud.classList.toggle('on', p > 0.03);
    note.classList.toggle('on', p > 0.03 && p < 0.99);
    for (let i = 0; i < caps.length; i++) {
      const lo = i === 0 ? 0.035 : (caps[i - 1].at + caps[i].at) / 2;
      const hi = i === caps.length - 1 ? 1.01 : (caps[i].at + caps[i + 1].at) / 2;
      caps[i].el.classList.toggle('on', p >= lo && p < hi);
    }
    st.redraw();
  }

  const fovAt = (q) => Math.pow(10, lerp(Math.log10(FOV0), Math.log10(FOV1), clamp((q - 0.02) / 0.95, 0, 1)));

  let hudKey = '';
  function draw(ctx, W, H, t) {
    const fov = fovAt(p);
    const narrow = W < 760;
    const s = (narrow ? W * 1.7 : W) / fov;        // pixels per metre
    const e = smooth(p, 0, 0.13);
    const dcx = narrow ? W * 0.5 : W * 0.68, dcy = narrow ? H * 0.34 : H * 0.46;
    const ox = lerp(dcx + TARGET.x * MM * s, W / 2, e);
    const oy = lerp(dcy + TARGET.y * MM * s, H / 2, e);
    const X = (wx) => ox + wx * s, Y = (wy) => oy + wy * s;

    ctx.fillStyle = '#05060a';
    ctx.fillRect(0, 0, W, H);

    drawDie(ctx, W, H, s, X, Y, t);
    drawTransistors(ctx, W, H, s, ox, oy, t);
    drawMetal(ctx, W, H, s, ox, oy, t, { pitch: 40 * NM, width: 20 * NM, seed: 3, horiz: true, seg: true, hue: 22, lum: 20 });
    drawMetal(ctx, W, H, s, ox, oy, t, { pitch: 400 * NM, width: 170 * NM, seed: 2, horiz: false, hue: 24, lum: 27 });
    drawMetal(ctx, W, H, s, ox, oy, t, { pitch: 4 * UM, width: 1.7 * UM, seed: 1, horiz: true, hue: 27, lum: 34, cross: true });

    // reticle at the point we are falling towards
    const ra = 0.5 * (1 - smooth(p, 0.86, 0.97)) * smooth(p, 0.0, 0.03) + 0.35 * (1 - smooth(p, 0, 0.03));
    if (ra > 0.01) {
      const cx = X(0), cy = Y(0), r = 22 + 3 * Math.sin(t * 2.2);
      ctx.strokeStyle = `rgba(240,163,94,${ra})`; ctx.lineWidth = 1.25;
      for (let k = 0; k < 4; k++) {
        ctx.beginPath(); ctx.arc(cx, cy, r, k * TAU / 4 + 0.35, k * TAU / 4 + TAU / 4 - 0.35); ctx.stroke();
      }
    }

    const key = fov.toPrecision(3) + W;
    if (key !== hudKey) {
      hudKey = key;
      hudFov.textContent = fmtLen(fov);
      hudMag.textContent = fmtMag(FOV0 / fov);
      const bar = niceBar(fov, W);
      hudBar.style.width = `${(bar / fov) * W}px`;
      hudBarLabel.textContent = fmtLen(bar).replace('.0', '');
    }
  }

  // ---------- layer: die and floorplan ----------
  function drawDie(ctx, W, H, s, X, Y, t) {
    const px = MM * s;                                   // pixels per millimetre
    const fade = 1 - smooth(px, W * 14, W * 60);
    if (fade <= 0) return;
    const D = (mx, my) => [X((mx - TARGET.x) * MM), Y((my - TARGET.y) * MM)];
    const [x0, y0] = D(-5, -5), size = 10 * px;

    if (px < W) {                                        // package and die outline
      const g = ctx.createRadialGradient(x0 + size / 2, y0 + size / 2, size * 0.2, x0 + size / 2, y0 + size / 2, size * 1.5);
      g.addColorStop(0, 'rgba(240,163,94,0.10)'); g.addColorStop(1, 'rgba(240,163,94,0)');
      ctx.fillStyle = g; ctx.fillRect(0, 0, W, H);
      const pad = 0.55 * px;                             // contact pads round the edge
      ctx.fillStyle = 'rgba(240,163,94,0.34)';
      const n = 26, step = 10 / n;
      for (let i = 0; i < n; i++) {
        const c = -5 + (i + 0.25) * step, l = step * 0.5 * px;
        ctx.fillRect(D(c, 0)[0], y0 - pad, l, pad * 0.5);
        ctx.fillRect(D(c, 0)[0], y0 + size + pad * 0.5, l, pad * 0.5);
        ctx.fillRect(x0 - pad, D(0, c)[1], pad * 0.5, l);
        ctx.fillRect(x0 + size + pad * 0.5, D(0, c)[1], pad * 0.5, l);
      }
    }
    ctx.fillStyle = '#0b0e17';
    ctx.fillRect(x0, y0, size, size);

    ctx.globalAlpha = fade;
    for (const b of TREE) {
      const w = b.w * px, h = b.h * px;
      if (Math.max(w, h) < 3) continue;
      const [bx, by] = D(b.x, b.y);
      if (bx > W || by > H || bx + w < 0 || by + h < 0) continue;
      const [hue, sat] = HUE[b.type];
      const live = 0.5 + 0.5 * Math.sin(t * (0.6 + b.tone * 2.2) + b.tone * 40);
      const lum = 9 + b.depth * 2.3 + b.tone * 7 + (b.depth >= 4 ? live * live * 6 : 0);
      ctx.fillStyle = `hsl(${hue + b.tone * 14},${sat}%,${lum}%)`;
      ctx.fillRect(bx, by, w, h);
      if (b.depth === 0 && w > 90 && px < 420) {
        ctx.fillStyle = `rgba(236,232,223,${0.55 * (1 - smooth(px, 200, 420))})`;
        ctx.font = `500 ${clamp(w / 16, 9, 13)}px ${MONO}`;
        ctx.fillText(b.label.toUpperCase(), bx + 10, by + 20);
      }
    }
    ctx.globalAlpha = 1;

    if (px < W * 0.6) {                                  // thin-film shimmer of a polished wafer
      const sh = ctx.createLinearGradient(x0, y0, x0 + size, y0 + size);
      const o = (t * 0.02) % 1;
      const stops = ['rgba(111,214,255,0)', 'rgba(111,214,255,0.13)', 'rgba(255,122,168,0.10)', 'rgba(255,217,138,0.12)', 'rgba(111,214,255,0)'];
      stops.forEach((c, i) => sh.addColorStop(clamp(i / 4 * 0.6 + 0.2 + 0.15 * Math.sin(TAU * o + i), 0, 1), c));
      ctx.fillStyle = sh; ctx.globalCompositeOperation = 'lighter';
      ctx.fillRect(x0, y0, size, size);
      ctx.globalCompositeOperation = 'source-over';
      ctx.strokeStyle = 'rgba(236,232,223,0.22)'; ctx.lineWidth = 1;
      ctx.strokeRect(x0 + 0.5, y0 + 0.5, size, size);
    }
  }

  // ---------- layer: copper wiring ----------
  function drawMetal(ctx, W, H, s, ox, oy, t, L) {
    const pp = L.pitch * s;
    const a = smooth(pp, 2.2, 7) * (1 - smooth(pp, W * 0.45, W * 1.1));
    if (a <= 0.004) return;
    const wpx = Math.max(1, L.width * s);
    const o = L.horiz ? oy : ox, span = L.horiz ? H : W, len = L.horiz ? W : H, oo = L.horiz ? ox : oy;
    const k0 = Math.floor((-o / s) / L.pitch - 1), k1 = Math.ceil(((span - o) / s) / L.pitch + 1);
    const rect = (u, v, lu, lv) => (L.horiz ? ctx.fillRect(u, v, lu, lv) : ctx.fillRect(v, u, lv, lu));
    const shade = (k) => `hsla(${L.hue},${46 + hash(k, L.seed) * 12}%,${L.lum + hash(k, L.seed + 9) * 10}%,${a})`;
    const detailed = L.seg && pp >= 8;

    for (let k = k0; k <= k1; k++) {
      const c = o + (k + 0.5) * L.pitch * s - wpx / 2;
      ctx.fillStyle = shade(k);
      if (!detailed) {
        rect(0, c, len, wpx);
        if (wpx > 10) {                                  // bevel on a wide wire
          ctx.fillStyle = `rgba(255,226,180,${0.16 * a})`; rect(0, c, len, Math.max(1, wpx * 0.05));
          ctx.fillStyle = `rgba(0,0,0,${0.3 * a})`; rect(0, c + wpx * 0.93, len, wpx * 0.07);
        }
      } else {
        const block = 8 * L.pitch * s;                   // wires are cut into runs
        const b0 = Math.floor((-oo) / block - 1), b1 = Math.ceil((len - oo) / block + 1);
        for (let b = b0; b <= b1; b++) {
          const u0 = oo + (b + Math.floor(hash(k, b) * 3) / 8) * block;
          const u1 = oo + (b + 1 - Math.floor(hash(b, k + 77) * 3) / 8) * block - pp * 0.4;
          rect(u0, c, u1 - u0, wpx);
          if (pp > 22) {                                 // a contact down to the layer below
            ctx.fillStyle = `rgba(255,217,138,${0.75 * a})`;
            const v = Math.min(wpx * 0.62, wpx);
            rect(u0 + wpx * 0.2, c + (wpx - v) / 2, v, v);
            ctx.fillStyle = shade(k);
          }
        }
      }
      if (pp > 9 && hash(k, 21) < 0.45) {                // a pulse of current
        const period = len * 1.6 + 400, speed = 90 + hash(k, 5) * 240;
        const u = ((t * speed + hash(k, 11) * period) % period) - 200;
        const g = L.horiz ? ctx.createLinearGradient(u - 90, 0, u, 0) : ctx.createLinearGradient(0, u - 90, 0, u);
        g.addColorStop(0, 'rgba(255,217,138,0)'); g.addColorStop(1, `rgba(255,236,190,${0.6 * a})`);
        ctx.fillStyle = g;
        rect(u - 90, c, 90, wpx);
      }
    }
    if (L.cross) {                                       // the layer above runs the other way
      const k2 = Math.floor((-ox / s) / (L.pitch * 2) - 1), k3 = Math.ceil(((W - ox) / s) / (L.pitch * 2) + 1);
      for (let k = k2; k <= k3; k++) {
        ctx.fillStyle = `hsla(${L.hue + 4},48%,${L.lum + 8 + hash(k, 4) * 8}%,${a * 0.94})`;
        ctx.fillRect(ox + (k + 0.5) * L.pitch * 2 * s - wpx * 0.6, 0, wpx * 1.2, H);
      }
    }
  }

  // ---------- layer: fins, gates and the lattice inside a fin ----------
  function drawTransistors(ctx, W, H, s, ox, oy, t) {
    const FIN = 30 * NM, FINW = 6 * NM, GATE = 50 * NM, GATEW = 16 * NM;
    const fp = FIN * s;
    const a = smooth(fp, 3, 9);
    if (a <= 0.004) return;
    ctx.globalAlpha = a;
    ctx.fillStyle = '#080a11';
    ctx.fillRect(0, 0, W, H);
    const fw = FINW * s;
    const k0 = Math.floor((-oy / s) / FIN - 1), k1 = Math.ceil(((H - oy) / s) / FIN + 1);
    for (let k = k0; k <= k1; k++) {
      const y = oy + k * fp - fw / 2;
      const g = ctx.createLinearGradient(0, y, 0, y + fw);
      g.addColorStop(0, '#2c3650'); g.addColorStop(0.5, '#46557a'); g.addColorStop(1, '#2c3650');
      ctx.fillStyle = g;
      ctx.fillRect(0, y, W, fw);
    }
    ctx.globalAlpha = 1;

    const ap = A_SI * s;
    if (ap >= 9) drawLattice(ctx, W, H, s, ox, oy, t, ap, k0, k1, FIN, FINW);

    // gates cross the fins. They turn translucent as we pass through one.
    const ga = a * (1 - smooth(fp, W * 0.25, W * 0.7));
    if (ga > 0.004) {
      const gp = GATE * s, gw = GATEW * s;
      const j0 = Math.floor((-ox / s) / GATE - 1), j1 = Math.ceil(((W - ox) / s) / GATE + 1);
      for (let j = j0; j <= j1; j++) {
        const x = ox + j * gp - gw / 2;
        const g = ctx.createLinearGradient(x, 0, x + gw, 0);
        g.addColorStop(0, `rgba(120,104,70,${ga})`); g.addColorStop(0.5, `rgba(214,190,132,${ga})`); g.addColorStop(1, `rgba(120,104,70,${ga})`);
        ctx.fillStyle = g;
        ctx.fillRect(x, 0, gw, H);
        if (gp > 40) {                                   // switching activity on the gate
          const on = Math.sin(t * (1.5 + hash(j, 2) * 4) + hash(j, 8) * 9) > 0.55;
          if (on) { ctx.fillStyle = `rgba(255,236,190,${0.28 * ga})`; ctx.fillRect(x, 0, gw, H); }
        }
      }
    }
  }

  function drawLattice(ctx, W, H, s, ox, oy, t, ap, k0, k1, FIN, FINW) {
    // Diamond cubic silicon seen along a cube axis. Eight atoms per cell at
    // four depths. Nearest neighbours sit a quarter-cell away on the diagonal.
    const q = ap / 4;
    const la = smooth(ap, 9, 26);
    const bonds = ap > 34, pairs = ap > 150;
    const r = clamp(ap * 0.105, 0.8, 80);
    const depthOf = (i, j) => {                          // depth in quarter cells: 0..3
      const a = ((i % 4) + 4) % 4, b = ((j % 4) + 4) % 4;
      if ((a + b) % 2) return -1;
      if (a % 2 === 0) return (a + b) % 4 === 0 ? 0 : 2;
      return (a === b) ? 1 : 3;
    };
    const i0 = Math.floor(-ox / q) - 1, i1 = Math.ceil((W - ox) / q) + 1;
    for (let k = k0; k <= k1; k++) {
      const yc = oy + k * FIN * s, half = FINW * s / 2;
      const top = Math.max(0, yc - half), bot = Math.min(H, yc + half);
      if (bot <= top) continue;
      const j0 = Math.ceil((top - oy) / q), j1 = Math.floor((bot - oy) / q);
      if (bonds) {
        ctx.lineWidth = clamp(ap * 0.03, 0.6, 16); ctx.lineCap = 'round';
        ctx.strokeStyle = `rgba(143,155,184,${0.42 * la})`;
        ctx.beginPath();
        for (let j = j0; j < j1; j++) for (let i = i0; i <= i1; i++) {
          const d = depthOf(i, j);
          if (d < 0) continue;
          for (const di of [-1, 1]) {
            const d2 = depthOf(i + di, j + 1);
            if (d2 < 0 || (((d2 - d) % 4) + 4) % 4 === 2) continue;
            ctx.moveTo(ox + i * q, oy + j * q); ctx.lineTo(ox + (i + di) * q, oy + (j + 1) * q);
          }
        }
        ctx.stroke();
        if (pairs) {                                     // the two shared electrons in each bond
          const pa = smooth(ap, 150, 320);
          ctx.fillStyle = `rgba(111,214,255,${0.9 * pa})`;
          for (let j = j0; j < j1; j++) for (let i = i0; i <= i1; i++) {
            const d = depthOf(i, j);
            if (d < 0) continue;
            for (const di of [-1, 1]) {
              const d2 = depthOf(i + di, j + 1);
              if (d2 < 0 || (((d2 - d) % 4) + 4) % 4 === 2) continue;
              const mx = ox + (i + di / 2) * q, my = oy + (j + 0.5) * q;
              const ph = t * 5 + hash(i, j * 7 + di) * 30, w = q * 0.11;
              for (const sg of [-1, 1]) {
                ctx.beginPath();
                ctx.arc(mx + sg * (di * w * 0.9 + Math.sin(ph * sg) * w * 0.5), my + sg * (w * 0.9 + Math.cos(ph * 1.3) * w * 0.5), clamp(ap * 0.012, 1.2, 6), 0, TAU);
                ctx.fill();
              }
            }
          }
        }
      }
      for (let d = 3; d >= 0; d--) {                     // far atoms first
        const lum = 34 + (3 - d) * 13;
        ctx.fillStyle = `hsla(222,26%,${lum}%,${la})`;
        const rr = r * (1 - d * 0.07);
        if (rr < 2.2) {
          for (let j = j0; j <= j1; j++) for (let i = i0; i <= i1; i++) if (depthOf(i, j) === d) ctx.fillRect(ox + i * q - rr, oy + j * q - rr, rr * 2, rr * 2);
        } else {
          ctx.beginPath();
          for (let j = j0; j <= j1; j++) for (let i = i0; i <= i1; i++) if (depthOf(i, j) === d) {
            const x = ox + i * q, y = oy + j * q;
            ctx.moveTo(x + rr, y); ctx.arc(x, y, rr, 0, TAU);
          }
          ctx.fill();
          if (rr > 14 && d === 0) {
            ctx.fillStyle = `rgba(255,255,255,${0.16 * la})`;
            ctx.beginPath();
            for (let j = j0; j <= j1; j++) for (let i = i0; i <= i1; i++) if (depthOf(i, j) === 0) {
              const x = ox + i * q - rr * 0.3, y = oy + j * q - rr * 0.3;
              ctx.moveTo(x + rr * 0.35, y); ctx.arc(x, y, rr * 0.35, 0, TAU);
            }
            ctx.fill();
          }
        }
      }
    }
  }

  const st = stage(canvas, draw);
  window.addEventListener('scroll', readScroll, { passive: true });
  window.addEventListener('resize', readScroll);
  readScroll();
}
