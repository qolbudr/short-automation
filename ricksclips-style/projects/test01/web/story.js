// "Apa yang terjadi jika tidak ada internet" — 9:16, 30fps.
// Voice skip (test lokal) -> timing manual, bebas.
// Metafora: jembatan = koneksi antar manusia. Tanpa internet, kembali ke cara lama.
export const FPS = 30, TOTAL = 480, DECK = 6;
export const SHOTS = [
  { id: 'hook', a: 0, b: 89, light: 'day' },
  { id: 'refuse', a: 90, b: 179, light: 'day' },
  { id: 'collapse', a: 180, b: 269, light: 'golden' },
  { id: 'crazy', a: 270, b: 359, light: 'golden' },
  { id: 'workers', a: 360, b: 449, light: 'day' },
  { id: 'inside', a: 450, b: 479, light: 'day' },
];
export const shotAt = (f) => SHOTS.find((s) => f >= s.a && f <= s.b) || SHOTS[SHOTS.length - 1];

const clamp = (x, a = 0, b = 1) => Math.max(a, Math.min(b, x));
export const smooth = (t) => { t = clamp(t); return t * t * t * (t * (t * 6 - 15) + 10); };
const lerp = (a, b, t) => a + (b - a) * t;
const lerp3 = (a, b, t) => a.map((v, i) => lerp(v, b[i], t));
const ramp = (f, a, b) => clamp((f - a) / (b - a));

export const LIGHTS = {
  day: { az: 140, el: 46, sky: '#c4d6f2', ground: '#8a8262', hemi: 1.15, sun: '#fff1dc', sunI: 2.5, fog: '#cadcf0', fogNear: 70, fogFar: 900,
    skyTop: '#3f80d4', skyHor: '#c3daf2', sat: 1.1, waterDeep: '#2c6c8c', waterShal: '#5aaec4', glint: '#effaff', vig: 0.2, shadowExt: 18 },
  golden: { az: 8, el: 9, sky: '#9a90c8', ground: '#6a4c40', hemi: 1.0, sun: '#ffb46c', sunI: 2.9, fog: '#f0b88c', fogNear: 60, fogFar: 760,
    skyTop: '#6f6eb0', skyHor: '#ffc27e', sunDisc: '#fff0c8', sunSize: 0.0035, sat: 1.12, gain: '#fff2e2', waterDeep: '#3d5a86', waterShal: '#d99a6e',
    glint: '#ffe2a8', vig: 0.26, shadowExt: 18 },
};
export const lightFor = (S, f) => ({ ...LIGHTS[S.light] });

const SOL = [-21.5, DECK, 0];
const CAMS = {
  hook: [
    { f: 0, pos: [-19.35, 7.42, 1.55], look: [-21.5, 7.32, 0], fov: 34 },
    { f: 16, pos: [-19.5, 7.42, 1.45], look: [-21.5, 7.32, 0], fov: 33 },
    { f: 60, pos: [-30.5, 10.8, 12.0], look: [-15.5, 5.4, -3.5], fov: 46 },
    { f: 89, pos: [-30.0, 10.6, 11.6], look: [-15.5, 5.4, -3.5], fov: 44.5 },
  ],
  refuse: [
    { f: 90, pos: [-16.6, 7.42, 0.15], look: [-20.9, 7.05, -0.5], fov: 40 },
    { f: 179, pos: [-16.95, 7.4, 0.1], look: [-20.9, 7.05, -0.5], fov: 38 },
  ],
  collapse: [
    { f: 180, pos: [-26.6, 7.25, 1.6], look: [30, 12.5, -12], fov: 22 },
    { f: 220, pos: [-26.6, 7.25, 1.6], look: [30, 12.8, -12], fov: 20.5 },
    { f: 250, pos: [-24.4, 7.4, 0.9], look: [-21.5, 7.3, -0.15], fov: 30 },
    { f: 269, pos: [-24.25, 7.4, 0.85], look: [-21.5, 7.3, -0.15], fov: 28.5 },
  ],
  crazy: [
    { f: 270, pos: [-12.9, 7.65, 0.0], look: [-19.5, 6.95, 0.0], fov: 42 },
    { f: 359, pos: [-13.4, 7.6, 0.0], look: [-19.5, 6.95, 0.0], fov: 40 },
  ],
  workers: [
    { f: 360, pos: [-13.6, 7.75, 0.2], look: [-21.5, 7.15, 0], fov: 33 },
    { f: 449, pos: [-14.6, 7.7, 0.2], look: [-21.5, 7.25, 0], fov: 32 },
  ],
  inside: [
    { f: 450, pos: [-18.75, 7.9, 0.15], look: [-19.6, 6.95, 0], fov: 40 },
    { f: 479, pos: [-19.36, 7.5, 0.04], look: [-19.6, 6.98, 0], fov: 33 },
  ],
};
const KICKS = [{ f: 200, a: 0.04 }, { f: 466, a: 0.04 }];
export const camAt = (f) => {
  const S = shotAt(f), K = CAMS[S.id];
  let c;
  if (f <= K[0].f) c = { ...K[0] };
  else if (f >= K[K.length - 1].f) c = { ...K[K.length - 1] };
  else for (let i = 0; i < K.length - 1; i++) if (f >= K[i].f && f <= K[i + 1].f) {
    const t = smooth((f - K[i].f) / (K[i + 1].f - K[i].f)), a = K[i], b = K[i + 1];
    c = { pos: lerp3(a.pos, b.pos, t), look: lerp3(a.look, b.look, t), fov: lerp(a.fov, b.fov, t), roll: lerp(a.roll || 0, b.roll || 0, t) };
  }
  for (const k of KICKS) { const d = f - k.f; if (d >= 0 && d < 7) { const s = (d % 2 ? -1 : 1) * k.a * (1 - d / 7); c.look = [c.look[0], c.look[1] + s * 3, c.look[2] + s * 2]; c.roll = (c.roll || 0) + s * 20; } }
  c.flash = 0;
  return c;
};

const dist = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1], a[2] - b[2]);
export const dofAt = (f) => {
  const S = shotAt(f), C = camAt(f), eye = [SOL[0], 7.32, 0];
  switch (S.id) {
    case 'hook': return { focus: dist(C.pos, eye), cinf: lerp(13, 0, smooth(ramp(f, 16, 46))) };
    case 'refuse': return { focus: dist(C.pos, [-20.8, 7.3, 0.2]), cinf: 11 };
    case 'collapse': { const t = smooth(ramp(f, 198, 212)); return { focus: lerp(95, dist(C.pos, eye), t), cinf: lerp(9, 13, t), near: 1 }; }
    case 'crazy': return { focus: dist(C.pos, [-16.6, 7.2, 0]), cinf: 6 };
    case 'workers': return { focus: dist(C.pos, eye), cinf: 9 };
    case 'inside': return { focus: dist(C.pos, [-19.6, 6.95, 0]), cinf: 14 };
  }
  return { focus: 10, cinf: 0 };
};

export const worldAt = (f) => {
  const S = shotAt(f);
  const W = { collapse: 0, banner: 'fall', bannerFall: (f - 190) / 18, old: false, braceFall: 0, helmet: null };
  if (S.id === 'collapse') W.collapse = clamp((f - 190) / 40, 0, 1.2);
  if (S.id === 'inside') W.helmet = { x: -19.6, y: 6.85, z: 0, rx: Math.PI, ry: Math.PI / 2, s: 0.16 };
  return W;
};

const blinkAt = (f, seed) => { const per = 38 + (seed * 17) % 31, ph = (f + seed * 13) % per; return ph < 2 ? 0.5 : ph < 4 ? 1 : 0; };
const R = (T, who, o, pos, extra = {}) => ({ key: who + JSON.stringify(o), draw: (p) => T.romanFront(p, who, o), x: pos[0], y: pos[1], z: pos[2], ...extra });
const q = (x, n = 2) => Math.round(x * 10 ** n) / 10 ** n;

export const actorsAt = (f, T) => {
  const S = shotAt(f), out = [];
  const tint = S.light === 'golden' ? '#ffe2c8' : '#ffffff';
  const hero = (o, pos = SOL, extra = {}) => out.push(R(T, 'legion', { L: 'shield', expr: 'stern', seed: 3, blink: blinkAt(f, 3), ...o }, pos, { tint, ...extra }));
  switch (S.id) {
    case 'hook': {
      hero({ look: f < 30 ? 0 : 0.3 });
      const w = ((f % 20) / 20);
      out.push(R(T, 'civA', { seed: 11, step: q(w), facing: 1, blink: blinkAt(f, 11) }, [-4 + f * 0.035, DECK, 0.9], { tint }));
      out.push(R(T, 'civB', { seed: 12, facing: 1, blink: blinkAt(f, 12) }, [2.5 + f * 0.03, DECK, -1.0], { tint }));
      break;
    }
    case 'refuse': {
      hero({ expr: 'stern', look: 0.4 });
      const wob = q(Math.sin(f * 0.4) * 2, 1);
      out.push(R(T, 'toga', { seed: 21, L: 'hold', R: 'hip', expr: 'neutral', facing: 1, look: 0.6, blink: blinkAt(f, 21), headTilt: q(3 * Math.sin(f * 0.35), 1) },
        [-20.3, DECK, -1.05], { tint }));
      out.push(R(T, 'old', { seed: 26, expr: 'neutral', blink: blinkAt(f, 26), headTilt: wob }, [-17.8, DECK, 0.7], { tint }));
      break;
    }
    case 'collapse': {
      hero({ expr: 'stern', look: 0 }, SOL, { tint });
      break;
    }
    case 'crazy': {
      hero({ expr: f > 330 ? 'squint' : 'stern', look: 0.5 }, SOL, { tint });
      const lb = (s) => q(Math.abs(Math.sin((f + s) * 0.55)) * 0.025, 3);
      out.push(R(T, 'civA', { seed: 31, L: 'point', R: 'belly', expr: 'laugh', facing: -1, bob: lb(0), tilt: q(-4 + 3 * Math.sin(f * 0.5), 1) }, [-16.3, DECK, -0.62], { tint }));
      out.push(R(T, 'civC', { seed: 32, L: 'belly', R: 'belly', expr: 'laugh', facing: -1, bob: lb(5), tilt: q(5 * Math.sin(f * 0.55 + 1), 1) }, [-18.3, DECK, 0.78], { tint }));
      out.push(R(T, 'civB', { seed: 33, L: 'temple', R: 'hang', expr: f > 320 ? 'grin' : 'smile', facing: 1, swirl: q((f * 0.35) % 6.283, 1), blink: blinkAt(f, 33) }, [-16.9, DECK, 0.66], { tint }));
      break;
    }
    case 'workers': case 'inside': {
      const off = S.id === 'inside';
      out.push(R(T, 'old', { seed: 3, expr: off ? 'shock' : 'snore', blink: off ? 0 : 1, web: true, nohelmet: off }, SOL, { order: 2 }));
      const shockE = off ? 'shock' : 'grin';
      const wl = { seed: 41, expr: shockE, L: 'hang', R: off ? 'hang' : 'reach', facing: 1, blink: off ? 0 : blinkAt(f, 41), look: off ? 0 : 0.6 };
      const wr = { seed: 42, expr: shockE, R: 'hang', L: off ? 'hang' : 'reach', facing: -1, blink: off ? 0 : blinkAt(f, 42), look: off ? 0 : -0.6 };
      out.push(R(T, 'workA', wl, [SOL[0] - 0.05, DECK, 0.74], { order: 3 }));
      out.push(R(T, 'workB', wr, [SOL[0] - 0.05, DECK, -0.74], { order: 3 }));
      break;
    }
  }
  return out;
};

const FX = (key, draw, pos, s, extra = {}) => ({ key, draw, x: pos[0], y: pos[1], z: pos[2], s, blob: false, shadow: false, order: 5, ...extra });
export const fxAt = (f, T) => {
  const S = shotAt(f), out = [];
  if (S.id === 'refuse') {
    for (let i = 0; i < 6; i++) {
      const t = ((f - 90) * 0.015 + i / 6) % 1, cols = ['#d9822b', '#c4452c', '#e6b13a'];
      const x = -24 + t * 7 + Math.sin(i * 3.1) * 0.6, y = DECK + 3.2 - t * 3.4 + Math.sin(t * 9 + i) * 0.25, z = -1.5 + i * 0.45;
      out.push(FX('leaf' + i % 3, (p) => T.fxLeaf(p, cols[i % 3]), [x, y, z], 0.12, { roll: q(t * 8 + i, 1) }));
    }
  }
  if (S.id === 'collapse' && f >= 190) {
    const k = q(ramp(f, 190, 269), 2);
    [[0, 0], [-6, 5], [6, -4], [2, 9]].forEach(([dx, dz], i) => {
      const kk = q(clamp(k * 1.3 - i * 0.12), 2);
      if (kk > 0) out.push(FX('dust' + kk, (p) => T.fxDust(p, kk, '#f2d6b4'), [62 + dx, 13.5, -16 + dz], 9 + i * 1.5, { tint: '#ffd9b0' }));
    });
  }
  return out;
};

