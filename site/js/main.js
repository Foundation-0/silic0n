import { $$ } from './lib.js';

// Each chapter is its own module. One failing demo must not stop the rest.
const modules = [
  ['descent', 'initDescent'], ['crystal', 'initCrystal'], ['mosfet', 'initMosfet'],
  ['bridge', 'initBridge'], ['wire', 'initWire'], ['sram', 'initSram'],
  ['logic', 'initLogic'], ['arith', 'initArith'], ['secrets', 'initSecrets'],
  ['beyond', 'initBeyond'], ['proof', 'initProof'],
];
for (const [file, fn] of modules) {
  import(`./${file}.js`).then((m) => m[fn]()).catch((err) => console.error(file, err));
}

// Highlight the current chapter on the depth rail.
const links = $$('.rail a');
const byId = new Map(links.map((a) => [a.getAttribute('href').slice(1), a]));
const seen = new IntersectionObserver((entries) => {
  for (const e of entries) {
    if (!e.isIntersecting) continue;
    links.forEach((a) => a.classList.remove('on'));
    byId.get(e.target.id)?.classList.add('on');
  }
}, { rootMargin: '-45% 0px -50% 0px' });
for (const id of byId.keys()) {
  const el = document.getElementById(id);
  if (el) seen.observe(el);
}
