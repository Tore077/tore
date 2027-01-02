// Ағаштардың пішінін шығарады (ez-tree, MIT). Қолданысы: node trees.mjs ШЫҒЫС_ҚАЛТА, ezтree мен three орнатылған қалтада.
import fs from 'fs'; import path from 'path'; import { pathToFileURL } from 'url';
const el = () => ({ addEventListener() {}, removeEventListener() {}, set src(v) {}, style: {}, getContext: () => null });
globalThis.document = { createElementNS: el, createElement: el }; globalThis.self = globalThis; globalThis.window = globalThis;
const out = process.argv[2], root = process.argv[3]; const { Tree } = await import(pathToFileURL(path.join(root, 'node_modules/@dgreenheck/ez-tree/build/ez-tree.es.js')));
//  аты: [негізі, тұқымдар, өзгерісі, жақын жапырақ, алыс жапырақ]
const K = {
  oak: ['Oak Medium', [11, 47], {}, .8, .30], ash: ['Ash Medium', [5, 83], {}, .7, .28], aspen: ['Aspen Medium', [21, 64], {}, 1, .4], pine: ['Pine Medium', [13977, 402], {}, .55, .2], giant: ['Oak Large', [31], {}, 1, .3], bush: ['Bush 1', [8, 90], {}, .7, .3], dead: ['Ash Medium', [17, 230], { bare: 1 }, 0, 0],
};
fs.mkdirSync(out, { recursive: true });
for (const [name, [preset, seeds, mod, a, b]] of Object.entries(K)) for (const [si, seed] of seeds.entries()) for (const lod of [0, 1]) {
  const t = new Tree(); t.loadPreset(preset); const o = t.options; o.seed = seed; const k = lod ? b : a, n0 = o.leaves.count;
  if (mod.bare) { o.leaves.count = 0; o.branch.gnarliness[1] *= 1.6; o.branch.gnarliness[2] = .35; } else { o.leaves.count = Math.max(2, Math.round(n0 * k)); o.leaves.size *= Math.pow(n0 / o.leaves.count, lod ? .40 : .30); if (lod) o.leaves.billboard = 'single'; }
  if (name === 'pine') { o.branch.children[0] = lod ? 40 : 66; if (lod) o.leaves.size *= 1.18; }
  if (lod) for (let i = 0; i < 4; i++) { o.branch.sections[i] = Math.max(i ? 1 : 3, Math.round(o.branch.sections[i] * .35)); o.branch.segments[i] = 3; }
  else for (let i = 0; i < 4; i++) { o.branch.sections[i] = Math.max(2, Math.round(o.branch.sections[i] * (i ? .55 : .9))); o.branch.segments[i] = Math.max(3, Math.round(o.branch.segments[i] * (i > 1 ? .7 : .9))); }
  t.generate(); const g = m => { const q = m.geometry; return { p: Array.from(q.attributes.position.array, v => +v.toFixed(3)), n: Array.from(q.attributes.normal.array, v => +v.toFixed(3)), u: Array.from(q.attributes.uv.array, v => +v.toFixed(4)), i: q.index ? Array.from(q.index.array) : [] }; };
  const r = { bark: g(t.branchesMesh), leaf: mod.bare ? null : g(t.leavesMesh) }; fs.writeFileSync(path.join(out, `${name}${si}_${lod}.json`), JSON.stringify(r)); let h = 0, w = 0; for (let i = 0; i < r.bark.p.length; i += 3) { h = Math.max(h, r.bark.p[i + 1]); w = Math.max(w, Math.hypot(r.bark.p[i], r.bark.p[i + 2])); }
  console.log(name + si, 'LOD' + lod, 'бұтақ', r.bark.i.length / 3, 'жапырақ', r.leaf ? r.leaf.i.length / 3 : 0, 'биіктік', h.toFixed(1), 'ені', w.toFixed(1));
}
