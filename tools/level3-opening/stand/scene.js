'use strict';
// The satellite falls on the greenhouse. Nothing here is stepped: every piece
// is a function of the scene's second, so the slider runs both ways.
const T = { spark: 3.1, hit: 5.2, fall: 6.75, crash: 7.85, burst: 9.55, soot: 12.2, leaf: 13.4, door: 17.2, end: 24 };
const D = GEO, FOCAL = D.focal, HIT = [-62, 90, -10], SUN = D.sun;
const GRAVITY = 44, GLASS_GRAVITY = 27;
const project = (x, y, z) => { const k = FOCAL / (FOCAL + z); return [W / 2 + (D.cx - W / 2 + x) * k, D.horizon + (D.baseY - D.horizon) * k - y * k, k]; };
const HITX = project(...HIT)[0], CRASHY = 256;
const far3 = p => Math.hypot(p[0] - HIT[0], (p[1] - HIT[1]) * 0.8, (p[2] - HIT[2]) * 0.7);
const crackAt = d => T.hit + 0.04 + 1.45 * (d / 250) ** 1.35;
const breakAt = (d, r) => T.fall + 0.02 + Math.max(0, d - 14) / 205 + r * 0.3;

// how far the standing frame is pressed in at a point
function press(p, t) {
  if (t < T.hit) return 0;
  const s = t - T.hit, d = far3(p);
  const deep = 6 * (1 - Math.exp(-s * 9) * Math.cos(s * 21)) + 5 * span(t, T.hit + 0.5, T.fall - T.hit - 0.5) ** 3;
  let y = -deep * Math.exp(-((d / 46) ** 2)) * clamp(p[1] / 60);
  if (t > T.fall) y -= 10 * clamp(1 - (d - (t - T.fall) * 205) / 60) * clamp(p[1] / 70);
  return y + Math.sin(s * 47 + p[0] * 0.3) * 0.5 * Math.exp(-s * 2.2) * clamp(p[1] / 40);
}

let ribs = [], bodies = [], panes = [], shards = [], beacons = [], puffs = [], sparks = [], leaves = [], tail = [], jets = [], dust = [], shorts = [], bits = [], smoke = [], creep = [], cloud = [], soot = [];
function lightAt(x, y) {
  let c = [0, 0, 0];
  for (const [sx, sy, col, pow] of D.src) { const q = pow * Math.exp(-((x - sx) ** 2 + (y - sy) ** 2) / 1600); for (let i = 0; i < 3; i++) c[i] += col[i] / 255 * q; }
  return c;
}
const kink = (w, h, r) => { const m = w.map((v, i) => Math.max(0, mix(v, h[i], 0.45) + (r() - 0.5) * 0.16)), n = m[0] + m[1] + m[2]; return m.map(v => v / n); };
function build() {
  const r = dice(11);
  // rigid pieces the frame comes apart into: seeds over its shell
  const seeds = [];
  for (let i = 0; i < 130; i++) { const e = D.ribs[Math.floor(r() * D.ribs.length)]; seeds.push({ at: [(e[0] + e[3]) / 2, (e[1] + e[4]) / 2, (e[2] + e[5]) / 2], list: [] }); }
  const arch = {};
  for (const e of D.ribs) {
    const a = e.slice(0, 3), b = e.slice(3, 6), m = a.map((v, i) => (v + b[i]) / 2), thick = e[6];
    const sm = project(...m); if (sm[0] > W + 60) continue;
    const rib = { a, b, m, thick, light: m[2] > 0 ? lightAt(sm[0], sm[1]).map(v => 1 - Math.exp(-v * 0.1)) : [0, 0, 0] };
    ribs.push(rib);
    // what stays standing: stumps along the foot, the broken belts
    let stays;
    if (thick > 2) { const key = Math.round(a[0]) + (m[2] > 0 ? 'f' : 'n'); arch[key] ??= Math.abs(a[0] - HIT[0]) < 45 ? 12 + r() * 14 : 26 + r() * 44; stays = m[1] < arch[key]; }
    else stays = m[1] < 9 + 13 * (0.5 + 0.5 * Math.sin(m[0] * 0.11 + (m[2] > 0 ? 2 : 0))) * (r() < 0.75 ? 1 : 0.2);
    if (stays) continue;
    if (r() < 0.24) { const s = { at: m, list: [rib] }; bodies.push(s); }
    else { let best = seeds[0], least = 1e9; for (const s of seeds) { const d = (s.at[0] - m[0]) ** 2 + (s.at[1] - m[1]) ** 2 + (s.at[2] - m[2]) ** 2; if (d < least) { least = d; best = s; } } best.list.push(rib); }
  }
  bodies.push(...seeds.filter(s => s.list.length));
  for (const s of bodies) {
    const n = s.list.length, c = [0, 1, 2].map(i => s.list.reduce((v, q) => v + q.m[i], 0) / n), d = far3(c), near = Math.exp(-d / 60);
    const long = Math.hypot(c[0], c[2]) || 1;
    s.c = c; s.t = breakAt(d, r()); s.lift = press(c, s.t);
    s.v = [(r() - 0.5) * 22 + (HIT[0] - c[0]) * 0.03, mix(6 + r() * 26, -30 - r() * 30, near) + (n === 1 ? 14 * r() : 0), -c[2] / long * 10 + (r() - 0.5) * 10];
    const ax = [r() - 0.5, (r() - 0.5) * 0.4, r() - 0.5], al = Math.hypot(...ax); s.axis = ax.map(v => v / al); s.w = (0.35 + r() * 1.3) * (n === 1 ? 2.2 : 1) * (r() < 0.5 ? -1 : 1);
    s.rest = 2 + r() * 7;
    s.land = (s.v[1] + Math.sqrt(s.v[1] ** 2 + 2 * GRAVITY * Math.max(0.1, c[1] + s.lift - s.rest))) / GRAVITY;
    for (const q of s.list) q.body = s;
    if (n > 3) dust.push({ t: s.t + s.land, at: [c[0] + s.v[0] * s.land, 3, c[2]], big: 9 + r() * 12, long: 2.4, up: 9, seed: r() });
  }
  // the panes: triangles of the frame's nodes
  const id = {}, nodes = [], links = [], num = p => { const k = p.map(v => v.toFixed(1)).join(); if (!(k in id)) { id[k] = nodes.length; nodes.push(p); links.push(new Set()); } return id[k]; };
  for (const e of D.ribs) if (e[6] < 2) { const a = num(e.slice(0, 3)), b = num(e.slice(3, 6)); links[a].add(b); links[b].add(a); }
  links.forEach((set, a) => { for (const b of set) if (b > a) for (const c of links[b]) if (c > b && set.has(c)) {
    const p = [nodes[a], nodes[b], nodes[c]], m = [0, 1, 2].map(i => (p[0][i] + p[1][i] + p[2][i]) / 3);
    if (project(...m)[0] > W + 30) continue;
    const d = far3(m), pane = { p, m, crack: crackAt(d) + r() * 0.22, t: breakAt(d, r() * 0.8) - 0.03, lines: [] };
    const hub = [r(), r(), r()], sum = hub[0] + hub[1] + hub[2]; const h = hub.map(v => v / sum);
    for (let i = 0; i < 5; i++) { const k = r(), q = i % 3, w = [0, 0, 0]; w[q] = k; w[(q + 1) % 3] = 1 - k; pane.lines.push([h, kink(w, h, r), w]); }
    panes.push(pane);
    const out = [m[0] * 0.2, m[1], m[2] * 0.5], ol = Math.hypot(...out) || 1, blow = 0.55 + 0.75 * Math.exp(-d / 130);
    for (let i = 0; i < 6; i++) {
      const w = [r(), r(), r()], ws = w[0] + w[1] + w[2], at = [0, 1, 2].map(j => (p[0][j] * w[0] + p[1][j] * w[1] + p[2][j] * w[2]) / ws);
      const f = (20 + r() * 50) * blow, up = (18 + 125 * r() ** 1.6) * blow * (m[1] > 25 ? 1 : 0.35);
      shards.push({ t: pane.t + r() * 0.1, at, v: [out[0] / ol * f + (r() - 0.5) * 34, out[1] / ol * f * 0.6 + up, out[2] / ol * f + (r() - 0.5) * 30], size: 0.6 + 2.6 * r() ** 2.2, spin: 1.5 + r() * 7, turn: r() * 6.3, flip: 2 + r() * 8, ph: r() * 6.3 });
    }
  } });
  for (const n of D.nodes) { const s = project(...n); if (s[0] < W + 20) beacons.push({ n, period: 1.7 + r() * 1.2, ph: r() * 2, off: Math.min(crackAt(far3(n)) + 0.1, T.fall + 0.3) + r() * 0.12 }); }
  // the air: thin jets out of the cracks, then all of it
  for (let j = 0; j < 9; j++) { const x = HIT[0] + (r() - 0.5) * 150, z = -r() * 60, y = 90 * Math.sqrt(Math.max(0, 1 - (z / 110) ** 2)); jets.push({ x, y, z, t: crackAt(far3([x, y, z])) + 0.12, a: (x - HIT[0]) * 0.006 + (r() - 0.5) * 0.5, long: 26 + r() * 34 }); }
  for (let i = 0; i < 230; i++) {
    const x = clamp(HIT[0] + (r() + r() + r() - 1.5) * 300, -310, 190), z = (r() - 0.5) * 120, y = 20 + 65 * r(), d = far3([x, 85, z]), s = project(x, 40, z), c = lightAt(s[0], 240), top = Math.max(...c, 0.01);
    puffs.push({ t: breakAt(d, 0) + r() ** 1.5 * 2.6, at: [x, y, z], v: [(x - HIT[0]) * 0.12 + (r() - 0.5) * 24, 34 + 85 * r() * (0.5 + Math.exp(-d / 120)), 0], from: 7 + r() * 8, to: 34 + r() * 46, long: 1.8 + r() * 2.4, col: c.map(v => 0.35 + 0.65 * v / top), seed: r(), turn: (r() - 0.5) * 0.7 });
  }
  // the fire: the farm's own oxygen, while it lasts
  for (let i = 0; i < 150; i++) bits.push({ t: T.crash + r() ** 2.2 * 1.5, x: HITX + (r() + r() - 1) * 52, y: CRASHY - r() * 12, vx: (r() - 0.5) * 60, vy: -(16 + 75 * r()), from: 4 + r() * 7, to: 12 + r() * 26, long: 0.6 + r() * 1.9, seed: r(), turn: (r() - 0.5) * 1.4 });
  for (let i = 0; i < 330; i++) { const a = -Math.PI * (0.04 + 0.92 * r()), v = 40 + 210 * r() ** 1.7; sparks.push({ t: T.crash + r() * 0.12, x: HITX + (r() - 0.5) * 20, y: CRASHY - 4, vx: Math.cos(a) * v, vy: Math.sin(a) * v, long: 0.8 + r() * 2.6 }); }
  for (let i = 0; i < 90; i++) { const a = -Math.PI * r(), v = 30 + 120 * r(); sparks.push({ t: T.hit + r() * 0.06, x: HITX, y: 172, vx: Math.cos(a) * v, vy: Math.sin(a) * v, long: 0.4 + r() * 1.1 }); }
  for (let i = 0; i < 150; i++) { const x = clamp(HIT[0] + (r() + r() - 1) * 300, -300, 160), d = far3([x, 60, 0]); leaves.push({ t: breakAt(d, 0) + 0.15 + r() * 1.7, at: [x, 12 + r() * 40, (r() - 0.5) * 90], v: [(r() - 0.5) * 60, 45 + 95 * r(), (r() - 0.5) * 30], size: 1.1 + r() * 1.7, spin: (r() - 0.5) * 9, flip: 2 + r() * 6, ph: r() * 6, soil: r() < 0.35, hue: r() }); }
  // the comet's tail: smoke that hangs where it was let go, sparks that are flung
  // all of it leaves by the one hole, and the hole goes round
  for (let i = 0; i < 300; i++) { const t = T.spark + (T.hit - T.spark) * (i + r()) / 300; smoke.push({ t, jet: 26 + r() * 16, vx: (r() - 0.5) * 7 + 5, vy: (r() - 0.5) * 7 + 2, from: 2.6 + r() * 2.4, to: 12 + r() * 13, long: 1.4 + r() * 1.7, seed: r(), turn: (r() - 0.5) * 1.6 }); }
  for (let i = 0; i < 420; i++) { const t = T.spark + (T.hit - T.spark) * r(), a = r() * 6.3, v = 26 * r() ** 2; tail.push({ t, jet: 30 + 75 * r(), vx: Math.cos(a) * v + 26, vy: Math.sin(a) * v + 14, long: 0.25 + r() * 1.0, size: 0.3 + 0.7 * r() ** 2 }); }
  // the dust: creeps over the crater floor toward the viewer, dives under the
  // road, which stands higher, and bursts up in front of it
  for (let i = 0; i < 170; i++) { const side = (r() + r() - 1) * 1.15, late = r() ** 1.5 * 1.1; creep.push({ t: T.crash + 0.12 + late, side, far: 0.75 + 0.25 * r(), long: 1.75 + 0.5 * r() + Math.abs(side) * 0.35, big: 0.7 + 0.7 * r(), seed: r(), turn: (r() - 0.5) * 1.2, up: r() }); }
  for (let i = 0; i < 125; i++) { const x = -30 + 732 * r(), wait = Math.abs(x - HITX) / 420, q = r(); cloud.push({ t: T.burst + wait + 0.9 * r() ** 1.6, x, rise: 50 + 215 * q, vx: (r() - 0.5) * 30 - 6, from: 16 + r() * 16, to: 58 + r() * 48, long: 2.3 + r() * 1.7, seed: r(), turn: (r() - 0.5) * 0.9, tone: 0.8 + 0.4 * r(), front: r() < 0.72 }); }
  for (let i = 0; i < 300; i++) soot.push({ t: T.soot - 0.6 + 10 * r() ** 1.4, x: r() * (W + 60) - 30, fall: 13 + r() * 17, size: 0.8 + 1.7 * r() ** 2, sway: 3 + r() * 9, slow: 0.4 + r() * 0.8, ph: r() * 6.3, spin: (r() - 0.5) * 2.4, tone: 0.13 + 0.17 * r(), ember: r() < 0.07, front: r() < 0.45 });
  for (let i = 0; i < 26; i++) shorts.push({ t: T.crash + 0.9 + r() * 6.5, x: 215 + r() * 440, y: 236 + r() * 26, long: 0.05 + r() * 0.09, big: 12 + r() * 20 });
  D.lights.forEach(l => { l.mx = (l.x + l.w / 2) / PX; const d = Math.abs(l.mx - HITX); l.off = d < 46 ? T.crash + r() * 0.05 : T.crash + 0.7 + d / 95 + r() * 1.5; l.seed = r() * 100; });
}

// ---------------------------------------------------------------- what is where
function satellite(t) {
  if (t < T.spark) return null;
  if (t < T.hit) {
    const k = (t - T.spark) / (T.hit - T.spark), p = 0.62 * k + 0.38 * k * k;
    return { x: mix(HITX - 372, HITX, p), y: mix(-78, 166, p), turn: BALL.end - BALL.turns * (T.hit - t) };
  }
  const s = t - T.hit;
  if (t < T.fall) return { x: HITX, y: 168 - press([HIT[0], 90, 0], t) * 0.95, turn: BALL.end + 0.1 * Math.exp(-s * 5) * Math.sin(s * 22) + 0.16 * span(t, T.hit + 0.6, 0.95) ** 2 };
  const f = Math.min(1, (t - T.fall) / (T.crash - T.fall)), y0 = 177;
  return { x: HITX + 4 * f, y: mix(y0, CRASHY - 9, f * f), turn: BALL.end + 0.16 + 0.9 * f * f, down: f >= 1 };
}
const satAt = t => satellite(Math.min(Math.max(t, T.spark), T.hit - 0.001));
const lampLevel = (l, t) => t > l.off ? 0 : l.lit * (t > l.off - 0.55 && Math.sin(t * 61 + l.seed) + Math.sin(t * 37 + l.seed * 3) > 0.3 ? 0.15 : 1) * (t > T.hit && t < T.hit + 0.5 && Math.sin(t * 70 + l.seed) > 0.4 ? 0.4 : 1) * (t > T.crash && t < T.crash + 0.45 && Math.sin(t * 80 + l.seed) > 0 ? 0.2 : 1);
const crush = (x, t) => 1 - (0.72 + 0.12 * Math.sin(x * 1.7)) * Math.exp(-(((x - HITX) / 27) ** 4)) * clamp((t - T.crash + 0.06) / 0.1);
function turnAbout(p, c, u, a) {
  const x = p[0] - c[0], y = p[1] - c[1], z = p[2] - c[2], s = Math.sin(a), k = Math.cos(a), d = (x * u[0] + y * u[1] + z * u[2]) * (1 - k);
  return [x * k + (u[1] * z - u[2] * y) * s + u[0] * d, y * k + (u[2] * x - u[0] * z) * s + u[1] * d, z * k + (u[0] * y - u[1] * x) * s + u[2] * d];
}
const flash = t => t < T.crash ? 0 : Math.exp(-(t - T.crash) * 3.1);
const fire = t => t < T.crash ? 0 : span(t, T.crash, 0.08) * (Math.exp(-(t - T.crash) * 1.1)) * (0.85 + 0.15 * Math.sin(t * 43));
const blowLight = t => t < T.hit ? 0 : Math.exp(-(t - T.hit) * 7);
function trauma(t) {
  let v = 0; const add = (at, level, fall) => { if (t >= at) v = Math.max(v, level * Math.exp(-(t - at) * fall)); };
  add(T.hit, 0.62, 3.2); add(T.fall, 0.4, 0.9); add(T.crash, 1, 1.25); return v * v;
}

// ---------------------------------------------------------------- drawing
function drawRib(q, t, lit) {
  let A, B; const s = q.body;
  if (s && t > s.t) {
    const u = t - s.t, f = Math.min(u, s.land), y = f < s.land ? s.c[1] + s.lift + s.v[1] * f - GRAVITY * f * f / 2 : s.rest;
    const c = [s.c[0] + s.v[0] * f, y, s.c[2] + s.v[2] * f], a = s.w * f;
    const p = turnAbout(q.a, s.c, s.axis, a), r = turnAbout(q.b, s.c, s.axis, a);
    A = [c[0] + p[0], Math.max(0, c[1] + p[1]), c[2] + p[2]]; B = [c[0] + r[0], Math.max(0, c[1] + r[1]), c[2] + r[2]];
  } else { A = [q.a[0], q.a[1] + press(q.a, t), q.a[2]]; B = [q.b[0], q.b[1] + press(q.b, t), q.b[2]]; }
  const a = project(...A), b = project(...B), wide = D.rib * q.thick * (a[2] + b[2]) / 2, L = q.light, dk = D.ribDark;
  const mx = (a[0] + b[0]) / 2, my = (a[1] + b[1]) / 2;
  const k = lit(mx), heat = fire(t) * Math.exp(-Math.hypot(mx - HITX, my - 240) / 80);
  line(a[0], a[1], b[0], b[1], Math.max(0.36, wide), [(dk[0] + (255 - dk[0]) * L[0] * k) / 255 + heat * 0.7, (dk[1] + (255 - dk[1]) * L[1] * k) / 255 + heat * 0.32, (dk[2] + (255 - dk[2]) * L[2] * k) / 255 + heat * 0.1, 1]);
  let nx = a[1] - b[1], ny = b[0] - a[0]; const l = Math.hypot(nx, ny) || 1; nx /= l; ny /= l;
  let tx = SUN[0] - mx, ty = SUN[1] - my; const away = Math.hypot(tx, ty) || 1; let face = (nx * tx + ny * ty) / away; if (face < 0) { nx = -nx; ny = -ny; face = -face; }
  const level = Math.min(1, 0.12 + 0.88 * Math.exp(-away / 150)) * (0.35 + 0.65 * face), o = wide * 0.35;
  if (level > 0.03) line(a[0] + nx * o, a[1] + ny * o, b[0] + nx * o, b[1] + ny * o, Math.max(0.1, wide * 0.3) - 0.2, [level, level * 0.886, level * 0.706, 0]);
}
function drawPuff(x, y, size, turn, seed, col, alpha, adds) {
  const k = Math.floor(seed * 4) / 4; spin('puff', x, y, size * 2, size * 2, turn, [col[0] * alpha, col[1] * alpha, col[2] * alpha, adds ? 0 : alpha], k + 0.002, 0, k + 0.248, 1);
}
function strips(name, x, y, w, h, t, step, col, uv) {
  for (let at = x; at < x + w; at += step) {
    const long = Math.min(step, x + w - at), k = crush(at + long / 2, t), foot = 268, top = foot - (foot - y) * k, low = foot - (foot - y - h) * k;
    const c = typeof col === 'function' ? col(at + long / 2) : col; if (!c) continue;
    pic(name, at, top, long, low - top, c, mix(uv[0], uv[2], (at - x) / w), uv[1], mix(uv[0], uv[2], (at - x + long) / w), uv[3]);
  }
}
function drawScene(t) {
  begin();
  const tr = trauma(t), sx = Math.sin(t * 61) * 0.6 + Math.sin(t * 97 + 1) * 0.4, sy = Math.sin(t * 71 + 2) * 0.6 + Math.sin(t * 113) * 0.4;
  const shake = k => { shiftX = sx * tr * 7 * k; shiftY = sy * tr * 7 * k; };
  const zones = new Float32Array(43), sums = new Float32Array(43);
  for (const l of D.lights) { const v = lampLevel(l, t); for (let i = 0; i < 43; i++) { const q = Math.exp(-(((i * 16 - l.mx) / 34) ** 2)) * l.w * l.lit; zones[i] += q * v; sums[i] += q; } }
  const lit = x => { const i = clamp(Math.round(x / 16), 0, 42); return sums[i] > 0.01 ? zones[i] / sums[i] : 0; };
  const airGone = x => t < T.fall ? 1 : Math.exp(-Math.max(0, t - breakAt(Math.abs(x - HITX), 0)) * 0.75);
  const fl = flash(t), fr = fire(t), bl = blowLight(t);

  shake(0.35);
  pic('back', -4, -4, W + 8, H + 8);
  const standing = 1 - 0.8 * ease(span(t, T.fall + 0.2, 1.8));
  pic('shadow', -1, 0, W + 2, H, [0, 0, 0, standing]);
  if (fl > 0.01) pic('back', -4, -4, W + 8, H + 8, [fl * 1.1, fl * 0.75, fl * 0.5, 0]);
  shake(0.5);
  const S = satellite(t);
  if (S) drawTail(t, false);
  if (S && t < T.hit) { drawSatellite(S, t); drawTail(t, true); }
  for (const q of ribs) if (q.m[2] > 0) drawRib(q, t, lit);
  const hx = 560 / PX, hy = 500 / PX, hw = 1330 / PX, hh = 270 / PX;
  strips('halls', hx, hy, hw, hh, t, 4, x => { const near = Math.exp(-(((x - HITX) / 60) ** 2)), burnt = 1 - 0.55 * near * clamp((t - T.crash) * 8), g = 1 + fr * 2.6 * near; return [burnt * g, burnt * (1 + (g - 1) * 0.55), burnt * (1 + (g - 1) * 0.25), 1]; }, [0, 0, 1, 1]);
  const [aw, ah] = D.atlas;
  for (const l of D.lights) { const v = lampLevel(l, t); if (v > 0) strips('lights', l.x / PX, l.y / PX, l.w / PX, l.h / PX, t, 8, [v, v, v, 0], [l.u / aw, l.v / ah, (l.u + l.w) / aw, (l.v + l.h) / ah]); }
  for (let x = 0; x < W; x += 16) { const a = lit(x + 8) * airGone(x + 8) + fr * Math.exp(-(((x - HITX) / 80) ** 2)) * airGone(x + 8); if (a > 0.01) pic('haze', x, 0, 16, H, [a, a, a, 0], x / W, 0, (x + 16) / W, 1); }
  if (fr > 0.01) { glow(HITX, 246, 150, [255, 150, 70], fr * 0.75); glow(HITX, 250, 55, [255, 225, 170], fr); }
  if (S && t >= T.hit) drawSatellite(S, t);
  for (const p of bits) { const u = t - p.t; if (u < 0 || u > p.long) continue; const k = u / p.long, e = 1 - Math.exp(-u * 2.2), hot = (1 - k) ** 1.5; drawPuff(p.x + p.vx * e * 0.5, p.y + p.vy * e * 0.7, mix(p.from, p.to, Math.sqrt(k)), p.seed * 6 + p.turn * u, p.seed, [0.09 + 1.5 * hot, 0.08 + 1.05 * hot ** 2, 0.08 + 0.75 * hot ** 4], ease(Math.min(1, (1 - k) * 1.6)) * 0.62, false); if (hot > 0.3) glow(p.x + p.vx * e * 0.5, p.y + p.vy * e * 0.7, p.to * 0.7, [255, 130, 40], (hot - 0.3) * 0.2); }
  // glass while it stands: the cracks
  if (t > T.hit && t < T.fall + 3) for (const p of panes) {
    if (t < p.crack || t > p.t) continue;
    const u = t - p.crack, new_ = Math.exp(-u * 7), grown = clamp(u / 0.13), at = w => { const x = [0, 1, 2].map(i => p.p[0][i] * w[0] + p.p[1][i] * w[1] + p.p[2][i] * w[2]); return project(x[0], x[1] + press(x, t), x[2]); };
    const back = p.m[2] > 0 ? 0.35 : 1, c = (0.36 + 0.9 * new_) * back, warm = Math.exp(-Math.hypot(project(...p.m)[0] - SUN[0], 60) / 90), col = [c, c * (1 - 0.08 * warm), c * (1 - 0.25 * warm), 0];
    if (new_ > 0.05) { const a = at([1, 0, 0]), b = at([0, 1, 0]), d = at([0, 0, 1]), g = new_ * 0.22 * back; tri('white', [a[0], a[1], 0.5, 0.5], [b[0], b[1], 0.5, 0.5], [d[0], d[1], 0.5, 0.5], [g, g, g * 1.1, 0]); }
    for (const [h, m, e] of p.lines) { const a = at(h), b = at(m.map((v, i) => mix(h[i], v, clamp(grown * 2)))); line(a[0], a[1], b[0], b[1], 0.1, col); if (grown > 0.5) { const z = at(e.map((v, i) => mix(m[i], v, grown * 2 - 1))); line(b[0], b[1], z[0], z[1], 0, col); } }
  }
  for (const q of ribs) if (q.m[2] <= 0) drawRib(q, t, lit);
  for (const b of beacons) if (t < b.off) { const s = project(b.n[0], b.n[1] + press(b.n, t), b.n[2]), on = (t + b.ph) % b.period < 0.09 ? 0.85 : 0.3; glow(s[0], s[1], 6, D.beacon.color, on * 0.6); glow(s[0], s[1], 1.6, [255, 90, 70], on); }
  if (bl > 0.01) { glow(HITX, 174, 120, [255, 236, 205], bl * 0.9); glow(HITX, 174, 26, [255, 255, 250], bl * 1.6); }
  // the thin jets of the held second
  for (const j of jets) { const on = ease(span(t, j.t, 0.25)) * (1 - span(t, T.fall, 0.3)); if (on <= 0) continue; const s = project(j.x, j.y + press([j.x, j.y, j.z], t), j.z); for (let i = 0; i < 12; i++) { const k = ((t * 1.9 + i / 12) % 1), l = j.long * k * on; drawPuff(s[0] + Math.sin(j.a) * l, s[1] - Math.cos(j.a) * l, 1 + 7 * k, i + t, (i * 0.37) % 1, [0.85, 0.88, 1], 0.2 * (1 - k) * on, true); } }
  // the air going out, lit from below while there is light
  for (const p of puffs) { const u = t - p.t; if (u < 0 || u > p.long) continue; const k = u / p.long, s = project(p.at[0] + p.v[0] * u, p.at[1] + p.v[1] * u, p.at[2]), below = lit(s[0]) * 0.8 + fr * 0.6, sun = 0.26 * Math.exp(-Math.hypot(s[0] - SUN[0], s[1] - SUN[1]) / 75), a = (0.17 - 0.1 * Math.exp(-(((s[0] - SUN[0]) / 45) ** 2) - (((s[1] - SUN[1]) / 60) ** 2))) * ease(Math.min(1, k * 7)) * (1 - k) ** 1.4; drawPuff(s[0], s[1], mix(p.from, p.to, Math.sqrt(k)), p.seed * 6 + p.turn * u, p.seed, [0.28 + p.col[0] * below + sun, 0.3 + p.col[1] * below + sun * 0.8, 0.38 + p.col[2] * below + sun * 0.6], a, true); }
  // the frame's fall raises dust among the houses
  for (const p of dust) if (!p.low) { const u = t - p.t; if (u < 0 || u > p.long) continue; const k = u / p.long, s = project(...p.at), v = 0.1 + 0.25 * lit(s[0]) + 0.5 * fr; drawPuff(s[0], s[1] - p.up * k, p.big * (0.5 + k), p.seed * 6, p.seed, [v, v * 0.92, v * 0.85], 0.4 * (1 - k) * Math.min(1, k * 8), false); }
  // glass on the wing, the sun behind it
  for (const p of shards) {
    const u = t - p.t; if (u < 0) continue; const e = u - 0.22 * (1 - Math.exp(-u * 4.5)), y = p.at[1] + p.v[1] * e - GLASS_GRAVITY * u * u / 2; if (y < 0) continue;
    const s = project(p.at[0] + p.v[0] * e, y, p.at[2] + p.v[2] * e); if (s[1] < -6 || s[0] > W + 6 || s[0] < -6) continue;
    const a = p.turn + p.spin * u * 0.5, f = Math.cos(p.flip * u + p.ph), size = p.size * s[2], dSun = Math.hypot(s[0] - SUN[0], s[1] - SUN[1]), near = Math.exp(-dSun / 95), shine = Math.abs(Math.sin(p.flip * u + p.ph)) ** 14;
    const low = Math.exp(-(266 - s[1]) / 60), L = lit(s[0]) * low, base = 0.09 + 0.38 * near + 0.35 * fr * low, g = shine * (0.45 + 1.1 * near);
    const col = [base + g + 0.4 * L + bl * 0.5, base * 0.9 + g * 0.93 + 0.18 * L + bl * 0.5, base * 0.92 + g * 0.86 + 0.34 * L + bl * 0.5, 0.25], c = Math.cos(a) * size, n = Math.sin(a) * size;
    tri('white', [s[0] + c, s[1] + n, 0.5, 0.5], [s[0] - n * f * 0.8 - c * 0.4, s[1] + c * f * 0.8 - n * 0.4, 0.5, 0.5], [s[0] + n * f * 0.5 - c * 0.8, s[1] - c * f * 0.5 - n * 0.8, 0.5, 0.5], col);
    if (shine > 0.75 && p.size > 1.5) glow(s[0], s[1], size * 2.6, [255, 236, 210], (shine - 0.75) * (0.7 + 2 * near));
  }
  for (const p of leaves) { const u = t - p.t; if (u < 0) continue; const y = p.at[1] + p.v[1] * u - GLASS_GRAVITY * u * u / 2; if (y < 0) continue; const s = project(p.at[0] + p.v[0] * u, y, p.at[2] + p.v[2] * u), near = Math.exp(-Math.hypot(s[0] - SUN[0], s[1] - SUN[1]) / 100), k = 0.22 + 0.5 * lit(s[0]) + 0.9 * near + fr * 0.5; drawLeaf(s[0], s[1], p.size * (p.soil ? 0.6 : 1), p.ph + p.spin * u, Math.cos(p.flip * u + p.ph), p.soil ? [0.42 * k, 0.32 * k, 0.24 * k] : [(0.35 + 0.35 * p.hue) * k, 0.72 * k, 0.26 * k]); }
  for (const p of sparks) { const u = t - p.t; if (u < 0 || u > p.long) continue; const k = 1 - u / p.long, at = v => [p.x + p.vx * v, Math.min(268, p.y + p.vy * v + GRAVITY * v * v / 2)], a = at(u), b = at(Math.max(0, u - 0.045)); line(a[0], a[1], b[0], b[1], 0.25, [k * 1.4, k * (0.35 + 0.55 * k), k * k * 0.5, 0]); }
  for (const p of shorts) { const u = t - p.t; if (u < 0 || u > p.long) continue; glow(p.x, p.y, p.big, [150, 190, 255], 0.8); glow(p.x, p.y, 3, [240, 248, 255], 1.2); }
  // the sun, free of the glass
  const free = ease(span(t, T.fall + 0.25, 0.8)), burst = bell(t, T.fall + 1.0, 0.55); glow(SUN[0], SUN[1], 24 + 26 * free, [255, 214, 170], 0.16 + 0.34 * free + 0.4 * burst);
  if (free > 0) pic('glow', SUN[0] - 330, SUN[1] - 5, 660, 10, [0.36 * (free * 0.35 + burst), 0.42 * (free * 0.35 + burst), 0.55 * (free * 0.35 + burst), 0]);

  shake(0.75);
  const cy = 740 / PX; pic('hills', -6, cy, W + 12, H - cy + 6); pic('shadowhill', -1, 0, W + 2, H, [0, 0, 0, standing]);
  const f2 = fl * 1.3 + fr * 0.55; if (f2 > 0.01) for (let x = 0; x < W; x += 32) { const k = f2 * Math.exp(-(((x + 16 - HITX) / 190) ** 2)); pic('hills', x, cy, 32, H - cy, [k * 1.3, k * 0.75, k * 0.4, 0], (x + 6) / (W + 12), 0, (x + 38) / (W + 12), 1); }
  drawCreep(t, false, fr);
  shake(1);
  pic('fangs', 0, cy, W, H - cy); if (f2 > 0.01) pic('fangs', 0, cy, W, H - cy, [f2 * 0.5, f2 * 0.28, f2 * 0.15, 0]);
  drawCreep(t, true, fr); drawCloud(t, false, fr);
  const ry = 980 / PX; pic('road', -8, ry, W + 16, H - ry + 8); if (f2 > 0.01) pic('road', -8, ry, W + 16, H - ry + 8, [f2 * 0.6, f2 * 0.36, f2 * 0.2, 0]);
  drawSoot(t, false); drawGate(t, f2); drawHero(t, f2); drawLastLeaf(t); drawCloud(t, true, fr); drawSoot(t, true); drawPrompt(t);
  if (hero.enter !== null) { const k = ease(span(hero.enter, 1.5, 0.9)); if (k > 0) pic('white', -20, -20, W + 40, H + 40, [0, 0, 0, k]); }
  if (fl > 0.02) pic('white', 0, 0, W, H, [fl ** 3 * 0.9, fl ** 3 * 0.8, fl ** 3 * 0.66, 0]);
  const w = t - T.crash, w0 = t - T.hit;
  present(w > 0 && w < 1.6 ? wave(HITX, 246, w * 430, 46, 15 * Math.exp(-w * 1.6)) : w0 > 0 && w0 < 0.9 && w < 0 ? wave(HITX, 172, w0 * 380, 26, 4.5 * Math.exp(-w0 * 3)) : null);
}
// q is the way from the dome's foot to the road's, nearer and larger as it comes
function drawCreep(t, near, fr) {
  for (const p of creep) {
    const u = t - p.t; if (u < 0 || u > p.long + 0.7) continue;
    const q = Math.min(1.12, (u / p.long) ** 1.45 * 1.05) * p.far; if ((q > 0.62) !== near) continue;
    const y = mix(265, 366, q), size = mix(7, 40, q) * p.big, x = HITX + p.side * mix(46, 420, Math.sqrt(q)), sun = 0.16 * Math.exp(-(((x - SUN[0]) / 130) ** 2)), v = 0.17 + 0.05 * p.seed + 0.55 * fr * (1 - q) + sun;
    drawPuff(x, y - size * (0.25 + 0.3 * p.up), size, p.seed * 6 + p.turn * u, p.seed, [v * 1.08, v * 0.95, v * 0.82], 0.52 * Math.min(1, u * 5) * (1 - span(u, p.long, 0.7)), false);
  }
}
function drawCloud(t, front, fr) {
  for (const p of cloud) {
    if (p.front !== front) continue; const u = t - p.t; if (u < 0 || u > p.long) continue;
    const k = u / p.long, y = 404 - p.rise * (1 - Math.exp(-u * 1.9)) + 5 * u * u, x = p.x + p.vx * u, sun = 0.22 * Math.exp(-(((x - SUN[0]) / 150) ** 2) - (((y - SUN[1]) / 130) ** 2)), v = (0.2 + 0.1 * clamp((400 - y) / 260)) * p.tone + sun;
    drawPuff(x, y, mix(p.from, p.to, Math.sqrt(k)), p.seed * 6 + p.turn * u, p.seed, [v * 1.1, v * 0.96, v * 0.82], 0.72 * Math.min(1, u * 4) * (1 - k) ** 0.9, false);
  }
  if (front) { const a = 0.5 * ease(span(t, T.burst + 0.5, 0.9)) * (1 - ease(span(t, T.burst + 1.9, 2))); if (a > 0) pic('white', -20, -20, W + 40, H + 40, [0.21 * a, 0.18 * a, 0.155 * a, a]); }
}
function drawSoot(t, front) {
  for (const p of soot) {
    if (p.front !== front || t < p.t) continue; const u = t - p.t, way = 392, y = (p.fall * u) % way - 6; if (!front && y > 352) continue;
    const x = p.x + Math.sin(u * p.slow + p.ph) * p.sway, size = p.size * (front ? 1.35 : 0.9), f = 0.35 + 0.65 * Math.abs(Math.cos(u * p.spin + p.ph)), a = p.ph + u * p.spin * 0.6, v = p.tone + 0.35 * Math.exp(-Math.hypot(x - SUN[0], y - SUN[1]) / 70), c = Math.cos(a) * size, n = Math.sin(a) * size, col = [v, v * 0.93, v * 0.84, 1];
    quad4('white', [x - c, y - n], [x + n * f, y - c * f], [x + c * 0.8, y + n * 0.8], [x - n * f, y + c * f], col, 0.5, 0.5, 0.5, 0.5);
    if (p.ember) glow(x, y, 3.2, [255, 120, 40], 0.7 * Math.max(0, Math.sin(u * 2.3 + p.ph)) * Math.exp(-u * 0.12));
  }
}
const wave = (cx, cy, r, wide, deep) => (x, y) => { const dx = x - cx, dy = y - cy, d = Math.hypot(dx, dy) || 1, k = -deep * bell(d, r, wide) * Math.min(1, x / 30, y / 30, (W - x) / 30, (H - y) / 30); return [dx / d * k, dy / d * k]; };
function drawLeaf(x, y, size, turn, flip, c) { const a = Math.cos(turn) * size * 1.7, b = Math.sin(turn) * size * 1.7, n = -Math.sin(turn) * size * 0.7 * flip, m = Math.cos(turn) * size * 0.7 * flip, col = [...c, 1], dk = [c[0] * 0.6, c[1] * 0.6, c[2] * 0.6, 1]; tri('white', [x - a, y - b, 0.5, 0.5], [x + n, y + m, 0.5, 0.5], [x + a, y + b, 0.5, 0.5], col); tri('white', [x - a, y - b, 0.5, 0.5], [x - n, y - m, 0.5, 0.5], [x + a, y + b, 0.5, 0.5], dk); }
function drawTail(t, front) {
  if (t > T.hit + 3.4) return;
  for (const p of smoke) {
    const u = t - p.t; if (u < 0 || u > p.long) continue; const at = satAt(p.t), h = holeAt(at.turn); if ((h[2] > 0.1 && u < 0.16) !== front) continue;
    const k = u / p.long, e = p.jet * (1 - Math.exp(-u * 2.6)), hot = Math.exp(-u * 6.5), v = 0.2 + 0.12 * p.seed; drawPuff(at.x + h[0] * (BALL.r * 0.95 + e) + p.vx * u, at.y - h[1] * (BALL.r * 0.95 + e) + p.vy * u, mix(p.from, p.to, Math.sqrt(k)), p.seed * 6 + p.turn * u, p.seed, [v + 1.6 * hot, v * 0.94 + 0.85 * hot * hot, v * 0.9 + 0.4 * hot ** 3], 0.62 * (1 - k) ** 1.2 * Math.min(1, u * 30), false);
  }
  for (const p of tail) { const u = t - p.t; if (u < 0 || u > p.long) continue; const at = satAt(p.t), h = holeAt(at.turn); if ((h[2] > 0.1 && u < 0.16) !== front) continue; const k = 1 - u / p.long, f = v => [at.x + h[0] * (BALL.r + p.jet * v) + p.vx * v, at.y - h[1] * (BALL.r + p.jet * v) + p.vy * v + 22 * v * v], a = f(u), b = f(Math.max(0, u - 0.05)); line(a[0], a[1], b[0], b[1], p.size * 0.5, [k * 1.5, k * (0.4 + 0.6 * k), k * k * 0.55, 0]); if (p.size > 0.7) glow(a[0], a[1], 3.4, [255, 170, 80], k * 0.6); }
}
function drawSatellite(S, t) {
  const R = BALL.r, heat = fire(t), hit = blowLight(t), sx = SUN[0] - S.x, sy = S.y - SUN[1], sl = Math.hypot(sx, sy, 60);
  const lights = [{ d: [sx / sl, sy / sl, -0.25], c: [0.95, 0.72, 0.5] }, { d: [-0.35, 0.6, 0.72], c: S.down ? [0.2, 0.2, 0.24] : [0.5, 0.5, 0.54] }];
  if (t < T.hit) lights.push({ d: [0.74, -0.52, 0.42], c: [0.75, 0.32, 0.1], p: 2 }); else if (!S.down) lights.push({ d: [0, -0.95, 0.3], c: [0.42, 0.24, 0.36] });
  if (heat > 0.01) lights.push({ d: [0, 0.5, 0.86], c: [1.3 * heat, 0.7 * heat, 0.3 * heat] });
  const a = S.down ? [0.075, 0.075, 0.085] : [0.13 + hit, 0.13 + hit, 0.14 + hit], inside = (S.down ? 0.28 + 0.6 * Math.exp(-(t - T.crash) * 0.4) : 0.95) * (0.86 + 0.14 * Math.sin(t * 27)), smokes = t < T.hit ? 0 : S.down ? 0.75 : 1, up = S.down ? [-3, -15] : [-4, -6];
  drawAerials(S.x, S.y, R, S.turn, false, 0.4); drawPlume(S.x, S.y, R, S.turn, t, false, smokes, up);
  drawBall(S.x, S.y, R, S.turn, lights, a, inside);
  drawAerials(S.x, S.y, R, S.turn, true, S.down ? 0.3 : 0.6);
  const h = holeAt(S.turn); if (h[2] > -0.1) glow(S.x + h[0] * R * 0.95, S.y - h[1] * R * 0.95, 17, [255, 130, 50], 0.55 * inside * clamp(h[2] + 0.35));
  // its lamp of level 1: a dying flutter; once more, at the very end
  const on = t < T.hit ? (Math.sin(t * 19) + Math.sin(t * 31) > 0.5 ? 1 : 0.12) : t < T.crash ? (Math.sin(t * 40) > 0.7 ? 0.7 : 0) : Math.max(bell(t, 15.95, 0.16), bell(t, 16.4, 0.09) * 0.7);
  const l = turned(onHull(BALL.lamp), S.turn); if (l[2] > -0.15) { const lx = S.x + l[0] * R, ly = S.y - l[1] * R; glow(lx, ly, 12, [255, 70, 40], on); glow(lx, ly, 2.2, [255, 220, 200], on); }
  drawPlume(S.x, S.y, R, S.turn, t, true, smokes, up);
}
// The hero is the player's all along: the page moves him, the scene only draws
const DOORX = 34.4;
const hero = { x: 136, left: false, walks: false, steps: 0, push: 0, enter: null, knock: -9 };
const doorOpen = t => ease(span(t, T.door, 0.55)) * (hero.enter === null ? 1 : 1 - ease(span(hero.enter, 0.95, 0.4)) ** 2);
const atDoor = () => Math.abs(hero.x - DOORX) < 30;
function drawGate(t, f2) {
  const [dx, dy, dw, dh, seam] = D.door.map(v => v / PX), open = doorOpen(t);
  pic('white', dx, dy, dw, dh, [0.06, 0.05, 0.045, 1]);
  if (open > 0) { glow(dx + dw / 2, dy + dh * 0.35, 44, [255, 190, 120], 0.55 * open); pic('white', dx, dy + dh - 3, dw, 3, [0.35 * open, 0.25 * open, 0.16 * open, 1]); }
  if (hero.enter !== null && hero.enter > 0.3) drawHeroFrame(mix(0.85, 0.12, span(hero.enter, 0.3, 0.7)), 0, mix(1, 0.86, span(hero.enter, 0.3, 0.7)));
  const cut = seam / dw, slide = open * dw * 0.47;
  pic('leaf', dx, dy, seam - slide, dh, WHITE, cut * slide / seam, 0, cut, 1); pic('leaf', dx + seam + slide, dy, dw - seam - slide, dh, WHITE, cut, 0, 1 - (1 - cut) * slide / (dw - seam), 1);
  const [gx, gy, gw, gh] = D.gateBox.map(v => v / PX); pic('gate', -9, gy, 9.2, gh, WHITE, 0, 0, 0.012, 1); pic('gate', gx, gy, gw, gh); if (f2 > 0.01) pic('gate', gx, gy, gw, gh, [f2 * 0.8, f2 * 0.46, f2 * 0.24, 0]);
  if (open > 0) glow(dx + dw / 2, 354, 60, [255, 180, 110], 0.2 * open);
  const free = ease(span(t, T.door - 0.5, 0.12)) * (hero.enter === null ? 1 : 1 - span(hero.enter, 1.3, 0.1)), u = t - hero.knock, no = u >= 0 && u < 0.6 && Math.sin(u * 32) < 0 ? 0.1 : 1;
  const col = [255, mix(60, 176, free), mix(48, 64, free)], x = 120 - D.lamp[0], y = 242.2 + D.lamp[1]; glow(x, y, 18, col, 0.6 * no); glow(x, y, 3.6, col, 1.4 * no);
}
function drawHeroFrame(c, f2, small = 1) {
  const k = hero.walks || (hero.enter !== null && hero.enter < 0.9) ? Math.floor((hero.steps * 33 / 2) % 7.5) : 0, size = 32 * small, x = hero.x + (32 - size) / 2, y = 352.6 - size, a = (hero.left ? k + 1 : k) / 8, b = (hero.left ? k : k + 1) / 8;
  pic('hero', x, y, size, size, [c, c, c, 1], a, 0, b, 1); if (f2 > 0.01) pic('hero', x, y, size, size, [f2 * 0.9, f2 * 0.5, f2 * 0.25, 0], a, 0, b, 1);
}
function drawHero(t, f2) { if (hero.enter === null || hero.enter <= 0.3) drawHeroFrame(1, f2); }
function drawPrompt(t) {
  if (hero.enter !== null || !atDoor() || t < T.door + 0.3) return;
  pic('key', hero.x + 8, 299 + Math.sin(t * 4) * 1.5, 16, 16);
}
// the last leaf: slow, alone, down onto the road before him
function drawLastLeaf(t) { if (t < T.leaf) return; const u = t - T.leaf, y = Math.min(350.6, 150 + 14 * u + 17 * u * u), down = y >= 350.6, v = down ? 3.05 : u; drawLeaf(236 - 7 * Math.min(u, 3.05), y, 2.6, 0.5 + v * 0.9 * (down ? 0 : 1), down ? 0.35 : Math.cos(v * 1.9), [0.5, 0.86, 0.32]); }
