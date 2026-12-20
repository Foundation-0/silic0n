// A JavaScript reader for studies/conductive-medium-elmore-sram-certs.
// It follows python/verify_conductive_elmore.py: every row is rebuilt from
// its index with exact integers and must equal the stored row. Written
// separately from the Python and C readers. It shares no code with them.
import { Frac, repoFile } from './lib.js';

export const CERT_DIR = 'studies/conductive-medium-elmore-sram-certs/';

const B = BigInt;
const F = (n, d = 1n) => new Frac(n, d);
function require(ok, message) { if (!ok) throw new Error(message); }
const ratio = (f) => [f.n, f.d];
const cleared = (f) => { require(f.d === 1n, 'uncleared voltage'); return f.n; };

function network(edges, volts, shift, interior) {
  require(edges.every(([, , g]) => g > 0n), 'conductance');
  require(shift.every((h, i) => h === 0n || interior.includes(i)), 'boundary');
  const currents = (v) => {
    const net = v.map(() => 0n);
    for (const [i, j, g] of edges) { const c = g * (v[i] - v[j]); net[i] += c; net[j] -= c; }
    return net;
  };
  const power = (v) => edges.reduce((s, [i, j, g]) => s + g * (v[i] - v[j]) ** 2n, 0n);
  const net = currents(volts);
  require(interior.every((i) => net[i] === 0n), 'Kirchhoff');
  const cross = 2n * edges.reduce((s, [i, j, g]) => s + g * (volts[i] - volts[j]) * (shift[i] - shift[j]), 0n);
  const p = power(volts), q = power(shift);
  const shifted = power(volts.map((v, i) => v + shift[i]));
  require(p >= 0n && q > 0n && cross === 0n && shifted === p + q, 'Thomson');
  return [[p, q, cross, shifted], net];
}

function series(i) {
  const a = i, b = i + 2n, h = i, scale = a + b;
  const x = cleared(F(a, scale).mul(scale));
  const [powers, net] = network([[0, 1, a], [1, 2, b]], [scale, x, 0n], [0n, h, 0n], [1]);
  const cond = F(1n).div(F(1n, a).add(F(1n, b)));
  require(cond.mul(scale).eq(net[0]) && cond.mul(scale * scale).eq(powers[0]), 'series effective conductance');
  return [a, b, h, scale, x, ...ratio(cond), ...powers];
}

function star(i) {
  const arms = [i, i + 1n, i + 3n];
  const scale = arms.reduce((s, g) => s + g, 0n);
  const terminals = [scale, 0n, -scale];
  const center = cleared(F(arms.reduce((s, g, k) => s + g * terminals[k], 0n), scale));
  const [powers, net] = network(arms.map((g, k) => [k, 3, g]), [...terminals, center], [0n, 0n, 0n, -i], [3]);
  const delta = [F(0n), F(0n), F(0n)];
  let deltaPower = F(0n);
  const row = [...arms, -i, scale, center];
  for (const [j, k] of [[0, 1], [1, 2], [2, 0]]) {
    const g = F(arms[j] * arms[k], scale), drop = terminals[j] - terminals[k];
    delta[j] = delta[j].add(g.mul(drop)); delta[k] = delta[k].sub(g.mul(drop));
    deltaPower = deltaPower.add(g.mul(drop * drop));
    row.push(...ratio(g));
  }
  require(delta.every((d, k) => d.eq(net[k])) && deltaPower.eq(powers[0]), 'star-delta');
  return [...row, ...powers];
}

function bridge(i) {
  const a = i, b = i + 1n, c = 2n * i, d = 2n * (i + 1n) + (i % 2n), t = 3n;
  const p = a + b + t, q = c + d + t, scale = p * q - t * t;
  // eliminate the right node, then back-substitute
  const left = F(a).add(F(t * c, q)).div(F(p).sub(F(t * t, q)));
  const right = F(c).add(left.mul(t)).div(q);
  const x = cleared(left.mul(scale)), y = cleared(right.mul(scale));
  const edges = [[0, 1, a], [1, 3, b], [0, 2, c], [2, 3, d], [1, 2, t]];
  const [powers, net] = network(edges, [scale, x, y, 0n], [0n, i, -1n, 0n], [1, 2]);
  const g = F(1n).sub(left).mul(a).add(F(1n).sub(right).mul(c));
  const shunt = left.sub(right).mul(t);
  require((shunt.n === 0n) === (a * d === b * c) && x - y === a * d - b * c, 'balance');
  require(g.mul(scale).eq(-net[3]) && g.mul(scale * scale).eq(powers[0]), 'bridge conductance');
  return [a, b, c, d, t, i, -1n, scale, x, y, ...ratio(g), ...ratio(shunt), ...powers];
}

function ladder(n) {
  const r = 3n, c = 2n;
  let delay = 0n;
  for (let j = 0n; j < n; j++) delay += r * (n - j) * c;
  require(2n * delay === r * c * n * (n + 1n), 'Elmore');
  return [n, r, c, delay];
}

function repeater(n) {
  const alpha = 3n, b = 12n, a = alpha * n * n;
  const delay = (m) => F(a, m).add(b * m);
  let m = 1n;
  for (let j = 2n; j <= n; j++) if (delay(j).lt(delay(m))) m = j;
  require((m - 1n) * m * b <= a && a <= m * (m + 1n) * b, 'integer optimum');
  const gap = (a + m * m * b) ** 2n - 4n * m * m * a * b;
  require(gap === (a - m * m * b) ** 2n, 'square gap');
  const firstWhere = (limit, bound) => { for (let j = 1n; j < limit; j++) if (alpha * j * j > bound) return j; throw new Error('threshold'); };
  const first = firstWhere(4n * b + 2n, 4n * b), driven = firstWhere(2n * b + 2n, 2n * b);
  require((n >= first) === delay(2n).lt(a), 'bare threshold');
  require((n >= driven) === delay(2n).lt(delay(1n)), 'driven threshold');
  return [n, alpha, b, a, m, ...ratio(delay(m)), gap, first, driven];
}

function energy(i) {
  // one unit is 0.01 fF
  const k = 8n, cl = 25n, ca = 200n;
  const m = 64n + 16n * ((i - 1n) / 2n);
  const cb = (k + 1n) * cl + 75n * ((i - 1n) % 2n);
  const vn = m * cb, cim = m * cl + ca;
  require(cb >= (k + 1n) * cl && m * cl >= k * ca, 'budget');
  const strict = cb > (k + 1n) * cl || m * cl > k * ca;
  require(vn >= k * cim && (vn > k * cim) === strict, 'energy gap');
  return [m, cb, cl, ca, k, vn, cim, ...ratio(F(vn, cim)), strict ? 1n : 0n];
}

function cancellation(i) {
  const n = i << 27n;
  const [a, b, c, d, t] = [n, n - 1n, n + 1n, n, 1n];
  const scale = (a + b) * (c + d) + t * (a + b + c + d);
  const current = F(t * (a * d - b * c), scale);
  require(current.n === 1n, 'near balance');
  return [a, b, c, d, t, a * d - b * c, ...ratio(current)];
}

export const TABLES = [
  ['series', series, 12], ['star', star, 12], ['bridge', bridge, 12], ['ladder', ladder, 64],
  ['repeater', repeater, 64], ['energy', energy, 12], ['cancellation', cancellation, 1],
];
const BY_NAME = new Map(TABLES.map(([name, f]) => [name, f]));

// The row the certificate must hold at this index, or null if the checks fail.
export function expected(name, i) {
  try { return BY_NAME.get(name)(B(i)); } catch (_) { return null; }
}
export function validRow(name, i, row) {
  const want = expected(name, i);
  return !!want && Array.isArray(row) && row.length === want.length && row.every((x, k) => typeof x === 'bigint' && x === want[k]);
}

// Strict parser for the canonical file: one object of tables, each a list of
// rows of integers, no spaces, one trailing newline. Integers stay exact.
export function parse(text) {
  let p = 0;
  const fail = (why) => { throw new Error(`${why} at byte ${p}`); };
  const eat = (ch) => { if (text[p] !== ch) fail(`expected ${ch}`); p++; };
  const int = () => {
    const m = /^-?(0|[1-9][0-9]*)/.exec(text.slice(p, p + 80));
    if (!m) fail('expected integer');
    p += m[0].length;
    return B(m[0]);
  };
  const list = (item) => { const out = []; eat('['); if (text[p] !== ']') { do out.push(item()); while (text[p] === ',' && ++p); } eat(']'); return out; };
  const doc = new Map();
  eat('{');
  do {
    eat('"');
    const end = text.indexOf('"', p);
    const key = text.slice(p, end); p = end + 1;
    eat(':');
    if (doc.has(key)) fail('duplicate key');
    doc.set(key, list(() => list(int)));
  } while (text[p] === ',' && ++p);
  eat('}'); eat('\n');
  if (p !== text.length) fail('trailing bytes');
  return doc;
}
export const encode = (doc) => `{${[...doc].map(([k, rows]) => `"${k}":[${rows.map((r) => `[${r.join(',')}]`).join(',')}]`).join(',')}}\n`;

// The same pass as the Python verify(): every row valid, every field of every
// row rejected when raised by one.
export function verify(doc) {
  require([...doc.keys()].join() === TABLES.map(([n]) => n).join(), 'keys');
  const out = { tables: [], accepted: 0, rejected: 0, classes: 0, strict: 0, balanced: 0, tight: 0, rows: 0 };
  for (const [name, , count] of TABLES) {
    const rows = doc.get(name);
    require(Array.isArray(rows) && rows.length === count, `${name} row count`);
    rows.forEach((row, k) => {
      const i = k + 1;
      require(validRow(name, i, row), `${name} row ${i}`);
      if (name === 'energy') out.strict += Number(row[row.length - 1]);
      if (name === 'bridge' && row[12] === 0n) out.balanced++;
      if (name === 'repeater' && row[7] === 0n) out.tight++;
      for (let j = 0; j < row.length; j++) {
        const bad = row.slice(); bad[j] += 1n;
        if (validRow(name, i, bad)) out.accepted++; else out.rejected++;
        if (i === 1) out.classes++;
      }
    });
    out.rows += rows.length;
    out.tables.push([name, rows.length]);
  }
  require(out.accepted === 0 && out.rejected >= 80 && out.classes >= 8, 'tamper coverage');
  return out;
}

let cache = null;
// { text, bytes, doc, digestFile } for the certificate in the repository.
export function loadCert() {
  cache ??= (async () => {
    const bytes = await repoFile(`${CERT_DIR}certificate.json`, 'bytes');
    const text = new TextDecoder('ascii', { fatal: true }).decode(bytes);
    const digestFile = await repoFile(`${CERT_DIR}certificate.json.sha256`);
    return { bytes, text, doc: parse(text), digestFile };
  })();
  return cache;
}
