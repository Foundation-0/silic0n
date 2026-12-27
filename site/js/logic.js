// Logic: a NAND gate from four switches, the Walsh spectrum of a 4-input
// function, and a replay of stored resolution proofs for the pigeonhole puzzle.
import { stage, clamp, rng, repoFile, C, MONO, TAU, $, $$ } from './lib.js';

export function initLogic() {
  nand();
  walsh();
  pigeons();
}

// ---------------------------------------------------------------- NAND
function nand() {
  const canvas = $('#nand-cv');
  let A = 0, B = 0, out = 1, flow = 0;                   // out is the charge on the output wire, 0..1

  function draw(ctx, w, h, t, dt) {
    const target = A && B ? 0 : 1;
    const before = out;
    out += (target - out) * Math.min(1, dt * 3.2);
    flow = (out - before) / Math.max(dt, 1e-3);
    ctx.clearRect(0, 0, w, h);
    const cx = Math.min(w * 0.36, 300), top = 38, bot = h - 38, yo = h * 0.47;
    const px = [cx - 72, cx + 72], py = (top + yo) / 2 - 6;
    const n1 = yo + (bot - yo) * 0.3, n2 = yo + (bot - yo) * 0.68;
    const hi = (a = 1) => `rgba(255,217,138,${a})`, lo = (a = 1) => `rgba(90,140,235,${a})`;
    const vcol = (v, a = 1) => `rgba(${Math.round(90 + 165 * v)},${Math.round(140 + 77 * v)},${Math.round(235 - 97 * v)},${a})`;

    ctx.lineCap = 'round'; ctx.lineJoin = 'round';
    // rails
    ctx.strokeStyle = hi(); ctx.lineWidth = 4; ctx.beginPath(); ctx.moveTo(cx - 130, top); ctx.lineTo(cx + 130, top); ctx.stroke();
    ctx.strokeStyle = lo(); ctx.beginPath(); ctx.moveTo(cx - 130, bot); ctx.lineTo(cx + 130, bot); ctx.stroke();
    ctx.font = `500 11px ${MONO}`; ctx.fillStyle = hi(); ctx.textAlign = 'left'; ctx.fillText('SUPPLY  1 V', cx + 138, top + 4);
    ctx.fillStyle = lo(); ctx.fillText('GROUND  0 V', cx + 138, bot + 4);

    // a switch: closed when it conducts
    const sw = (x, y, on, col, label, bubble) => {
      ctx.strokeStyle = on ? col : '#3a3f52'; ctx.lineWidth = 4;
      ctx.beginPath(); ctx.moveTo(x, y - 30); ctx.lineTo(x, y - 14); ctx.moveTo(x, y + 14); ctx.lineTo(x, y + 30); ctx.stroke();
      ctx.beginPath(); ctx.moveTo(x, y + 14); ctx.lineTo(x + (on ? 0 : 16), y - 14 + (on ? 0 : 5)); ctx.stroke();
      ctx.fillStyle = on ? col : '#3a3f52';
      ctx.beginPath(); ctx.arc(x, y - 14, 3.5, 0, TAU); ctx.arc(x, y + 14, 3.5, 0, TAU); ctx.fill();
      // gate plate and its input
      const v = label === 'A' ? A : B;
      ctx.strokeStyle = vcol(v); ctx.lineWidth = 3;
      ctx.beginPath(); ctx.moveTo(x - 16, y - 13); ctx.lineTo(x - 16, y + 13); ctx.moveTo(x - (bubble ? 26 : 16), y); ctx.lineTo(x - 44, y); ctx.stroke();
      if (bubble) { ctx.fillStyle = '#05060a'; ctx.beginPath(); ctx.arc(x - 21, y, 4.5, 0, TAU); ctx.fill(); ctx.stroke(); }
      ctx.fillStyle = vcol(v); ctx.font = `500 13px ${MONO}`; ctx.textAlign = 'right';
      ctx.fillText(`${label} = ${v}`, x - 50, y + 4);
    };
    // wiring between the switches
    const seg = (pts, col) => { ctx.strokeStyle = col; ctx.lineWidth = 4; ctx.beginPath(); pts.forEach(([x, y], i) => (i ? ctx.lineTo(x, y) : ctx.moveTo(x, y))); ctx.stroke(); };
    for (const x of px) seg([[x, top], [x, py - 30]], hi());
    seg([[px[0], py + 30], [px[0], yo], [px[1], yo], [px[1], py + 30]], vcol(out));
    seg([[cx, yo], [cx, n1 - 30]], vcol(out));
    seg([[cx, n1 + 30], [cx, n2 - 30]], B ? lo() : A ? vcol(out) : '#3a3f52');
    seg([[cx, n2 + 30], [cx, bot]], lo());
    sw(px[0], py, !A, hi(), 'A', true); sw(px[1], py, !B, hi(), 'B', true);
    sw(cx, n1, !!A, A && B ? lo() : vcol(out), 'A', false); sw(cx, n2, !!B, lo(), 'B', false);

    // output wire and its stored charge
    const ox = Math.min(w - 150, cx + 250);
    seg([[cx, yo], [ox - 30, yo]], vcol(out));
    ctx.fillStyle = '#05060a'; ctx.strokeStyle = vcol(out); ctx.lineWidth = 3;
    ctx.beginPath(); ctx.arc(ox, yo, 30, 0, TAU); ctx.fill(); ctx.stroke();
    ctx.save(); ctx.beginPath(); ctx.arc(ox, yo, 27, 0, TAU); ctx.clip();
    ctx.fillStyle = vcol(out, 0.85); ctx.fillRect(ox - 30, yo + 27 - 54 * out, 60, 54 * out); ctx.restore();
    ctx.fillStyle = out > 0.5 ? '#05060a' : C.ink; ctx.font = `500 15px ${MONO}`; ctx.textAlign = 'center';
    ctx.fillText(out > 0.5 ? '1' : '0', ox, yo + 5);
    ctx.fillStyle = C.ink2; ctx.font = `500 11px ${MONO}`; ctx.fillText('OUTPUT', ox, yo - 40);

    // charge on the move while the output changes
    if (Math.abs(flow) > 0.03) {
      ctx.fillStyle = '#fff'; ctx.shadowColor = '#fff'; ctx.shadowBlur = 10;
      const path = flow > 0
        ? (!A ? [[px[0], top], [px[0], yo], [cx, yo], [ox - 30, yo]] : [[px[1], top], [px[1], yo], [cx, yo], [ox - 30, yo]])
        : [[ox - 30, yo], [cx, yo], [cx, bot]];
      const lens = path.slice(1).map((p, i) => Math.hypot(p[0] - path[i][0], p[1] - path[i][1]));
      const total = lens.reduce((a, b) => a + b, 0);
      for (let k = 0; k < 7; k++) {
        let d = ((t * 1.4 + k / 7) % 1) * total, i = 0;
        while (d > lens[i]) d -= lens[i++];
        const f = d / lens[i];
        ctx.beginPath(); ctx.arc(path[i][0] + (path[i + 1][0] - path[i][0]) * f, path[i][1] + (path[i + 1][1] - path[i][1]) * f, 3, 0, TAU); ctx.fill();
      }
      ctx.shadowBlur = 0;
    }

    // truth table
    const tx = Math.max(ox + 70, w - 190), ty = h / 2 - 70;
    if (w > 700) {
      ctx.font = `500 12px ${MONO}`; ctx.textAlign = 'center';
      ctx.fillStyle = C.ink3; ['A', 'B', 'OUT'].forEach((s, i) => ctx.fillText(s, tx + i * 44, ty));
      [[0, 0], [0, 1], [1, 0], [1, 1]].forEach(([a, b], r) => {
        const y = ty + 30 + r * 30, on = a === A && b === B;
        if (on) { ctx.fillStyle = 'rgba(240,163,94,0.16)'; ctx.fillRect(tx - 24, y - 18, 136, 26); }
        ctx.fillStyle = on ? C.hot : C.ink2;
        [a, b, a && b ? 0 : 1].forEach((v, i) => ctx.fillText(v, tx + i * 44, y));
      });
    }
    ctx.textAlign = 'left';
  }

  const st = stage(canvas, draw);
  const bind = (id, name, get, set) => {
    const el = $(id);
    el.onclick = () => { set(get() ? 0 : 1); el.textContent = `Input ${name}: ${get()}`; el.setAttribute('aria-pressed', !!get()); st.kick(); };
  };
  bind('#nand-a', 'A', () => A, (v) => { A = v; });
  bind('#nand-b', 'B', () => B, (v) => { B = v; });
}

// ---------------------------------------------------------------- Walsh
function walsh() {
  const canvas = $('#walsh-cv'), grid = $('#walsh-tt');
  const rand = rng(41);
  let f = new Array(16).fill(0);
  let W = [], shown = new Array(16).fill(0);
  const bit = (x, k) => (x >> k) & 1;
  const parity = (x) => bit(x, 0) ^ bit(x, 1) ^ bit(x, 2) ^ bit(x, 3);
  const PRESET = {
    bent: (x) => (bit(x, 0) & bit(x, 1)) ^ (bit(x, 2) & bit(x, 3)),
    and: (x) => (x === 15 ? 1 : 0),
    xor: (x) => parity(x),
    maj: (x) => (bit(x, 0) + bit(x, 1) + bit(x, 2) >= 2 ? 1 : 0),
    rand: () => (rand() < 0.5 ? 1 : 0),
  };
  const cells = [];
  for (let x = 0; x < 16; x++) {
    const b = document.createElement('button');
    b.type = 'button';
    b.title = `inputs ${x.toString(2).padStart(4, '0')}`;
    b.setAttribute('aria-label', `Answer for inputs ${x.toString(2).padStart(4, '0')}`);
    b.onclick = () => { f[x] ^= 1; update(); };
    grid.append(b); cells.push(b);
  }
  function update() {
    W = [];
    for (let a = 0; a < 16; a++) { let s = 0; for (let x = 0; x < 16; x++) s += (f[x] ^ parity(a & x)) ? -1 : 1; W.push(s); }
    cells.forEach((b, x) => { b.textContent = f[x]; b.setAttribute('aria-pressed', !!f[x]); });
    const max = Math.max(...W.map(Math.abs)), sum = W.reduce((s, v) => s + v * v, 0), nl = 8 - max / 2;
    $('#walsh-max').textContent = `${max} of 16`;
    $('#walsh-nl').textContent = `${nl} of 16 answers`;
    $('#walsh-sum').textContent = `${sum}`;
    const flat = W.every((v) => Math.abs(v) === 4);
    const v = $('#walsh-verdict');
    v.textContent = flat ? 'bent: perfectly flat, as far from simple as four inputs allow'
      : max === 16 ? 'a simple XOR pattern, or its opposite' : nl === 0 ? 'distance 0' : `short of the best possible distance, 6`;
    v.className = flat ? 'ok' : '';
    st.kick();
  }
  function draw(ctx, w, h, t, dt) {
    ctx.clearRect(0, 0, w, h);
    const l = 36, r = 10, top = 14, bot = 34, mid = top + (h - top - bot) / 2, sc = (h - top - bot) / 2 / 16;
    const bw = (w - l - r) / 16;
    ctx.strokeStyle = C.line; ctx.lineWidth = 1;
    for (const v of [-16, -8, 0, 8, 16]) {
      ctx.beginPath(); ctx.moveTo(l, mid - v * sc); ctx.lineTo(w - r, mid - v * sc); ctx.stroke();
      ctx.fillStyle = C.ink3; ctx.font = `400 10px ${MONO}`; ctx.textAlign = 'right'; ctx.fillText(v, l - 6, mid - v * sc + 3);
    }
    ctx.strokeStyle = 'rgba(123,224,163,0.7)'; ctx.setLineDash([4, 4]);
    for (const v of [-4, 4]) { ctx.beginPath(); ctx.moveTo(l, mid - v * sc); ctx.lineTo(w - r, mid - v * sc); ctx.stroke(); }
    ctx.setLineDash([]);
    ctx.fillStyle = C.ok; ctx.textAlign = 'left'; ctx.fillText('flat at 4', l + 4, mid - 4 * sc - 4);
    for (let a = 0; a < 16; a++) {
      shown[a] += (W[a] - shown[a]) * Math.min(1, dt * 12);
      const x = l + a * bw + bw * 0.16, y = mid - shown[a] * sc;
      ctx.fillStyle = Math.abs(W[a]) === 4 ? C.ok : Math.abs(W[a]) === 16 ? C.bad : C.copper;
      ctx.fillRect(x, Math.min(mid, y), bw * 0.68, Math.abs(y - mid) || 1);
      ctx.fillStyle = C.ink3; ctx.font = `400 ${bw > 30 ? 9.5 : 7.5}px ${MONO}`; ctx.textAlign = 'center';
      ctx.fillText(a.toString(2).padStart(4, '0'), l + (a + 0.5) * bw, h - bot + 14);
    }
    ctx.fillStyle = C.ink2; ctx.font = `400 10.5px ${MONO}`;
    ctx.fillText('which inputs the XOR pattern uses', l + (w - l - r) / 2, h - 5);
    ctx.textAlign = 'left';
  }
  const st = stage(canvas, draw);
  for (const b of $$('[data-walsh]')) b.onclick = () => { f = f.map((_, x) => PRESET[b.dataset.walsh](x)); update(); };
  f = f.map((_, x) => PRESET.bent(x));
  update();
}

// ---------------------------------------------------------------- pigeons
function pigeons() {
  const board = $('#php-board'), list = $('#php-clauses'), log = $('#php-log');
  const P = 3, H = 2;
  const state = Array.from({ length: P }, () => new Array(H).fill(false));
  const rules = [];
  for (let p = 0; p < P; p++) rules.push({ text: `Pigeon ${p + 1} is in some hole`, ok: () => state[p].some(Boolean) });
  for (let h = 0; h < H; h++) for (let p = 0; p < P; p++) for (let q = p + 1; q < P; q++) {
    rules.push({ text: `Pigeons ${p + 1} and ${q + 1} do not share hole ${h + 1}`, ok: () => !(state[p][h] && state[q][h]) });
  }
  board.innerHTML = '<span></span><span class="hd">hole 1</span><span class="hd">hole 2</span>';
  const buttons = [];
  for (let p = 0; p < P; p++) {
    const lab = document.createElement('span'); lab.textContent = `pigeon ${p + 1}`; board.append(lab);
    for (let h = 0; h < H; h++) {
      const b = document.createElement('button');
      b.type = 'button'; b.setAttribute('aria-label', `Pigeon ${p + 1} in hole ${h + 1}`);
      b.onclick = () => { state[p][h] = !state[p][h]; render(); };
      board.append(b); buttons.push([b, p, h]);
    }
  }
  const items = rules.map((r) => { const li = document.createElement('li'); li.textContent = r.text; list.append(li); return li; });
  function render() {
    for (const [b, p, h] of buttons) { b.textContent = state[p][h] ? '●' : ''; b.setAttribute('aria-pressed', state[p][h]); }
    rules.forEach((r, i) => { const ok = r.ok(); items[i].className = ok ? 'held' : 'broken'; });
  }
  state[0][0] = true; state[1][1] = true;
  render();

  // ---- replay a stored resolution proof ----
  const DIR = 'certs/logic-circuits/boolean-sat-cdcl-resolution/data/';
  let run = 0;
  const name = (lit, holes) => { const v = Math.abs(lit) - 1; return `${lit < 0 ? '¬' : ''}p${Math.floor(v / holes) + 1}h${(v % holes) + 1}`; };
  const show = (cl, holes) => (cl.length ? `(${cl.map((l) => name(l, holes)).join(' ∨ ')})` : '⊥');

  async function replay(id) {
    const mine = ++run;
    const holes = Number(id.slice(3));
    log.textContent = 'Fetching the proof from the repository.';
    let cnf, res;
    try { [cnf, res] = await Promise.all([repoFile(`${DIR}${id}.cnf`), repoFile(`${DIR}${id}.res`)]); }
    catch (_) { log.textContent = 'Could not load the proof files from this page.'; return; }
    if (mine !== run) return;
    const nums = (line) => line.trim().split(' ').map(Number);
    const lines = cnf.trim().split('\n');
    const [, , nv, nc] = lines[0].split(' ');
    const clauses = lines.slice(1).map((l) => nums(l).slice(0, -1));
    const steps = res.trim().split('\n').map(nums);
    if (clauses.length !== Number(nc)) { log.textContent = 'Clause count does not match the header.'; return; }
    log.textContent = '';
    const head = document.createElement('span');
    head.className = 'step dim';
    head.textContent = `${holes + 1} pigeons, ${holes} holes: ${nv} yes/no unknowns, ${nc} rules, ${steps.length} proof steps. p2h1 means pigeon 2 sits in hole 1.`;
    log.append(head);
    const delay = steps.length <= 12 ? 420 : steps.length <= 50 ? 70 : 14;
    for (let j = 0; j < steps.length; j++) {
      const [li, ri, pivot, ...rest] = steps[j];
      const lits = rest.slice(0, -1), idx = clauses.length;
      // the same rule as the repository's checkers: exactly one clashing literal
      const Aa = clauses[li], Bb = clauses[ri];
      const ok = li < idx && ri < idx && Aa && Bb
        && Aa.filter((x) => Bb.includes(-x)).length === 1 && Aa.includes(pivot) && Bb.includes(-pivot)
        && sameSet([...Aa.filter((x) => x !== pivot), ...Bb.filter((x) => x !== -pivot)], lits);
      const line = document.createElement('span');
      line.className = 'step';
      if (!ok) { line.className = 'step bad-t'; line.textContent = `step ${j + 1} is not a valid inference. Proof rejected.`; log.append(line); return; }
      clauses.push(lits);
      line.innerHTML = `<span class="dim">${String(j + 1).padStart(3)}  ${show(Aa, holes)} + ${show(Bb, holes)}  cancel ${name(Math.abs(pivot), holes)}  →</span> <span class="${lits.length ? 'new' : 'empty'}">${show(lits, holes)}</span>`;
      log.append(line); log.scrollTop = log.scrollHeight;
      await new Promise((r) => setTimeout(r, delay));
      if (mine !== run) return;
    }
    const last = clauses[clauses.length - 1];
    const end = document.createElement('span');
    end.className = last.length === 0 ? 'step empty' : 'step bad-t';
    end.textContent = last.length === 0
      ? `Contradiction reached. All ${steps.length} steps checked in your browser. No arrangement exists.`
      : 'The proof does not end in a contradiction.';
    log.append(end); log.scrollTop = log.scrollHeight;
  }
  const sameSet = (a, b) => { const s = new Set(a); return s.size === b.length && b.every((x) => s.has(x)); };
  for (const b of $$('[data-php]')) b.onclick = () => replay(b.dataset.php);
}
