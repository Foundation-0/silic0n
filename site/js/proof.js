// The last chapter: the browser reads the real certificate from
// studies/conductive-medium-elmore-sram-certs and checks it row by row, then
// lets the visitor change one number and watch the check fail.
import { REDUCED, group, $ } from './lib.js';
import { TABLES, validRow, expected, encode, verify, loadCert } from './cert.js';

const hex = (buf) => [...new Uint8Array(buf)].map((b) => b.toString(16).padStart(2, '0')).join('');
const sha256 = async (bytes) => (globalThis.crypto?.subtle ? hex(await crypto.subtle.digest('SHA-256', bytes)) : null);
const pause = (ms) => (REDUCED ? Promise.resolve() : new Promise((r) => setTimeout(r, ms)));

export async function initProof() {
  const out = $('#proof-console');
  const line = (text, cls = '') => { const s = document.createElement('span'); s.className = `ln ${cls}`; s.textContent = text; out.append(s); return s; };

  let cert;
  try { cert = await loadCert(); } catch (err) {
    line(`could not load the certificate: ${err.message}`, 'bad-t bad');
    return;
  }
  const published = cert.digestFile.trim().split(/\s+/)[0];

  // run the log when the chapter first comes into view
  await new Promise((go) => {
    const io = new IntersectionObserver((es) => { if (es.some((e) => e.isIntersecting)) { io.disconnect(); go(); } }, { threshold: 0.2 });
    io.observe(out);
  });

  line(`read certificate.json: ${group(cert.bytes.length)} bytes of integers`);
  await pause(250);
  const digest = await sha256(cert.bytes);
  if (digest) {
    line(`sha-256 ${digest}`);
    line(digest === published ? 'same digest as the one published beside it' : `digest differs from the published ${published}`, digest === published ? 'ok-t ok' : 'bad-t bad');
  } else {
    line('this page is not on a secure connection, so the browser will not compute a digest');
  }
  await pause(250);
  const canonical = encode(cert.doc) === cert.text;
  line(canonical ? 'one spelling only: writing the parsed file back out gives the same bytes' : 'the file is not in canonical form', canonical ? 'ok-t ok' : 'bad-t bad');

  let rows = 0, forged = 0, slipped = 0, allGood = canonical;
  const narrow = out.clientWidth < 640;
  for (const [name, , count] of TABLES) {
    await pause(170);
    const table = cert.doc.get(name) || [];
    let good = table.length === count, rej = 0;
    table.forEach((row, k) => {
      if (!validRow(name, k + 1, row)) good = false;
      for (let j = 0; j < row.length; j++) { const bad = row.slice(); bad[j] += 1n; if (validRow(name, k + 1, bad)) slipped++; else rej++; }
    });
    rows += table.length; forged += rej; allGood &&= good;
    const n = `${String(table.length).padStart(3)} ${table.length === 1 ? 'row ' : 'rows'}`;
    line(narrow ? `${name.padEnd(13)}${n}, ${rej} refused`
      : `${name.padEnd(13)}${n} recomputed from scratch   ${String(rej).padStart(4)} forgeries tried, all refused`, good ? 'ok-t ok' : 'bad-t bad');
  }
  await pause(250);
  let totals = null;
  try { totals = verify(cert.doc); } catch (_) { allGood = false; }
  if (totals) line(`${totals.balanced} balanced bridges, ${totals.tight} wires that meet the bound exactly, ${totals.strict} strict energy wins`);
  const status = line('', 'big');
  const accept = () => {
    status.className = `ln big ${allGood && slipped === 0 ? 'ok-t ok' : 'bad-t bad'}`;
    status.textContent = allGood && slipped === 0
      ? `Accepted. ${group(rows)} rows hold. ${group(forged)} forged values tried, ${slipped} got through.`
      : 'Rejected. The file in the repository does not pass.';
  };
  accept();

  // ---- tamper with the first row of each table
  const host = $('#tamper-rows');
  const work = new Map(TABLES.map(([name]) => [name, cert.doc.get(name)[0].slice()]));
  const ui = [];
  for (const [name] of TABLES) {
    const orig = cert.doc.get(name)[0];
    const row = document.createElement('div'); row.className = 'trow';
    const label = document.createElement('span'); label.className = 'name'; label.textContent = `${name} row 1`;
    const cells = document.createElement('span'); cells.className = 'cells';
    const verdict = document.createElement('span'); verdict.className = 'verdict';
    const buttons = orig.map((_, j) => {
      const b = document.createElement('button'); b.type = 'button';
      b.setAttribute('aria-label', `${name} row 1, field ${j + 1}: add one`);
      b.onclick = () => { work.get(name)[j] += 1n; refresh(); };
      cells.append(b);
      return b;
    });
    row.append(label, cells, verdict); host.append(row);
    ui.push({ name, orig, buttons, verdict });
  }

  let ticket = 0;
  async function refresh() {
    const mine = ++ticket;
    let firstBad = null;
    for (const { name, orig, buttons, verdict } of ui) {
      const cur = work.get(name), ok = validRow(name, 1, cur);
      buttons.forEach((b, j) => { b.textContent = cur[j].toString(); b.classList.toggle('mut', cur[j] !== orig[j]); });
      verdict.textContent = ok ? '✓ holds' : '✗ refused';
      verdict.className = `verdict ${ok ? 'ok' : 'bad'}`;
      if (!ok && !firstBad) {
        const want = expected(name, 1), j = cur.findIndex((x, k) => x !== want[k]);
        firstBad = `${name} row 1, field ${j + 1} must be ${want[j]}, found ${cur[j]}`;
      }
    }
    if (!firstBad) { accept(); return; }
    const doc = new Map([...cert.doc].map(([k, v]) => [k, [work.get(k), ...v.slice(1)]]));
    const now = await sha256(new TextEncoder().encode(encode(doc)));
    if (mine !== ticket) return;
    status.className = 'ln big bad-t bad';
    status.textContent = `Rejected. ${firstBad}.${now ? ` The digest is now ${now.slice(0, 16)}…, not ${published.slice(0, 16)}…` : ''}`;
  }
  $('#tamper-reset').onclick = () => { for (const { name, orig } of ui) work.set(name, orig.slice()); refresh(); };
  refresh();
}
