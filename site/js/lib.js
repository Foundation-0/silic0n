// Shared helpers: canvas stages, exact rationals, small maths.

export const REDUCED = window.matchMedia('(prefers-reduced-motion: reduce)').matches;

const css = getComputedStyle(document.documentElement);
const tok = (name) => css.getPropertyValue(name).trim();
export const C = {
  bg: tok('--bg'), panel: tok('--panel'), line: tok('--line'),
  ink: tok('--ink'), ink2: tok('--ink-2'), ink3: tok('--ink-3'),
  copper: tok('--copper'), hot: tok('--hot'), electron: tok('--electron'),
  hole: tok('--hole'), si: tok('--si'), ok: tok('--ok'), bad: tok('--bad'),
};
export const MONO = '"IBM Plex Mono", ui-monospace, Menlo, monospace';
export const SANS = '"IBM Plex Sans", system-ui, sans-serif';

export const clamp = (x, a, b) => Math.max(a, Math.min(b, x));
export const lerp = (a, b, t) => a + (b - a) * t;
export const smooth = (x, a, b) => {
  const t = clamp((x - a) / (b - a), 0, 1);
  return t * t * (3 - 2 * t);
};
export const TAU = Math.PI * 2;

// Deterministic random numbers so every visitor sees the same layout.
export function rng(seed) {
  let s = seed >>> 0;
  return () => {
    s = (s + 0x6d2b79f5) | 0;
    let t = Math.imul(s ^ (s >>> 15), 1 | s);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

// A canvas that tracks its CSS box, draws only while on screen and
// stays still for visitors who ask for reduced motion until they touch it.
export function stage(canvas, draw, opts = {}) {
  const ctx = canvas.getContext('2d');
  let w = 0, h = 0, visible = false, raf = 0, last = 0, t = 0, awakeUntil = 0;
  const always = opts.always === true;

  function resize() {
    const r = canvas.getBoundingClientRect();
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    w = Math.max(1, Math.round(r.width));
    h = Math.max(1, Math.round(r.height));
    canvas.width = Math.round(w * dpr);
    canvas.height = Math.round(h * dpr);
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    if (opts.onResize) opts.onResize(w, h);
    frameOnce();
  }
  function frame(now) {
    raf = 0;
    const dt = Math.min(0.05, (now - last) / 1000 || 0.016);
    last = now;
    t += dt;
    draw(ctx, w, h, t, dt);
    if (shouldRun()) raf = requestAnimationFrame(frame);
  }
  function shouldRun() {
    if (!visible || document.hidden) return false;
    if (REDUCED && !always) return performance.now() < awakeUntil;
    return true;
  }
  function frameOnce() {
    if (!raf) { last = performance.now(); raf = requestAnimationFrame(frame); }
  }
  function kick(ms = 4000) {
    awakeUntil = performance.now() + ms;
    frameOnce();
  }
  new ResizeObserver(resize).observe(canvas);
  new IntersectionObserver((es) => {
    visible = es[0].isIntersecting;
    if (visible) frameOnce();
  }, { rootMargin: '80px' }).observe(canvas);
  document.addEventListener('visibilitychange', () => { if (!document.hidden) frameOnce(); });
  canvas.addEventListener('pointerdown', () => kick());
  canvas.addEventListener('pointermove', () => { if (REDUCED) kick(1500); });
  resize();
  return { kick, redraw: frameOnce, get w() { return w; }, get h() { return h; } };
}

// Pointer position in canvas CSS pixels.
export function pos(canvas, e) {
  const r = canvas.getBoundingClientRect();
  return { x: e.clientX - r.left, y: e.clientY - r.top };
}

export const $ = (sel, root = document) => root.querySelector(sel);
export const $$ = (sel, root = document) => [...root.querySelectorAll(sel)];

// Bind a range input to a callback and to its <output> label.
export function slider(id, fn, fmt = (v) => v) {
  const el = document.getElementById(id);
  const out = document.querySelector(`output[for="${id}"]`);
  const fire = () => {
    const v = Number(el.value);
    if (out) out.textContent = fmt(v);
    fn(v);
  };
  el.addEventListener('input', fire);
  fire();
  return { el, set(v) { el.value = v; fire(); } };
}

// ---------- exact arithmetic ----------

const gcd = (a, b) => { a = a < 0n ? -a : a; b = b < 0n ? -b : b; while (b) [a, b] = [b, a % b]; return a; };

export class Frac {
  constructor(n, d = 1n) {
    n = BigInt(n); d = BigInt(d);
    if (d === 0n) throw new RangeError('zero denominator');
    if (d < 0n) { n = -n; d = -d; }
    const g = gcd(n, d) || 1n;
    this.n = n / g; this.d = d / g;
  }
  static of(x) { return x instanceof Frac ? x : new Frac(x); }
  add(o) { o = Frac.of(o); return new Frac(this.n * o.d + o.n * this.d, this.d * o.d); }
  sub(o) { o = Frac.of(o); return new Frac(this.n * o.d - o.n * this.d, this.d * o.d); }
  mul(o) { o = Frac.of(o); return new Frac(this.n * o.n, this.d * o.d); }
  div(o) { o = Frac.of(o); return new Frac(this.n * o.d, this.d * o.n); }
  eq(o) { o = Frac.of(o); return this.n === o.n && this.d === o.d; }
  lt(o) { o = Frac.of(o); return this.n * o.d < o.n * this.d; }
  get num() { return Number(this.n) / Number(this.d); }
  toString() { return this.d === 1n ? `${this.n}` : `${this.n}/${this.d}`; }
}

export const modpow = (b, e, m) => {
  b = BigInt(b) % BigInt(m); e = BigInt(e); m = BigInt(m);
  let r = 1n;
  while (e > 0n) { if (e & 1n) r = r * b % m; b = b * b % m; e >>= 1n; }
  return r;
};
export const mod = (a, m) => ((a % m) + m) % m;

// Group digits in threes with thin spaces.
export const group = (x) => String(x).replace(/\B(?=(\d{3})+(?!\d))/g, '\u2009');

// Fetch a file that lives in the repository. The deployed site carries a
// copy under data/. A local server at the repository root reads the original.
export async function repoFile(path, as = 'text') {
  for (const base of ['data/', '../']) {
    try {
      const r = await fetch(base + path);
      if (r.ok) return as === 'bytes' ? new Uint8Array(await r.arrayBuffer()) : await r.text();
    } catch (_) { /* try the next base */ }
  }
  throw new Error(`could not load ${path}`);
}

export const REPO = 'https://github.com/Foundation-0/silic0n';
