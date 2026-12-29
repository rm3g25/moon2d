'use strict';
// The satellite as a ball: one flat picture of its hull (2:1, a map's kind)
// wrapped onto a sphere that turns about a leaning axis, as the game's own
// globes are. The hole is painted by code at a known place of the map, so the
// smoke knows where it leaves: the point turns with the hull.
const BALL = { r: 21, axis: [-0.3, 0.92, 0.25], hole: [0.5, 0.4], wide: 0.44, lamp: [0.71, 0.36], turns: 6.2, end: -0.75 };
{ const l = Math.hypot(...BALL.axis); BALL.axis = BALL.axis.map(v => v / l); }
const onHull = ([u, v]) => { const lon = (u - 0.5) * 2 * Math.PI, lat = (0.5 - v) * Math.PI; return [Math.cos(lat) * Math.sin(lon), Math.sin(lat), Math.cos(lat) * Math.cos(lon)]; };
// x right, y up, z toward the viewer
const turned = (p, a) => turnAbout(p, [0, 0, 0], BALL.axis, a);
const holeAt = a => turned(onHull(BALL.hole), a);
const SLICES = 48, ROWS = 24, mesh = [];
for (let j = 0; j <= ROWS; j++) for (let i = 0; i <= SLICES; i++) mesh.push({ u: i / SLICES, v: j / ROWS, p: onHull([i / SLICES, j / ROWS]) });

function smoothTexture(name, canvas) {
  const t = texs[name] ? texs[name].t : gl.createTexture(); flush(); gl.bindTexture(gl.TEXTURE_2D, t); cur = null;
  gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, canvas); wrap(); gl.generateMipmap(gl.TEXTURE_2D);
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR); texs[name] = { t, w: canvas.width, h: canvas.height };
}
const sheet = () => { const c = document.createElement('canvas'); c.width = 1024; c.height = 512; return c; };
// a stand-in for the hull until there is a picture of it
function paintHull() {
  const c = sheet(), g = c.getContext('2d'), r = dice(5);
  g.fillStyle = '#77736c'; g.fillRect(0, 0, 1024, 512);
  const rows = [0, 46, 118, 196, 262, 330, 402, 466, 512];
  for (let j = 0; j + 1 < rows.length; j++) {
    const y = rows[j], h = rows[j + 1] - y, n = [6, 10, 14, 16, 16, 14, 10, 6][j];
    for (let i = 0; i < n; i++) {
      const w = 1024 / n, x = i * w, v = 92 + 60 * r(), warm = 6 * r(); g.fillStyle = `rgb(${v + warm},${v},${v - warm - 4})`; g.fillRect(x, y, w, h);
      if (r() < 0.45) { const a = 0.12 + r() * 0.2; g.fillStyle = `rgba(20,20,24,${a})`; g.fillRect(x + w * 0.18, y + h * 0.2, w * (0.25 + 0.4 * r()), h * (0.2 + 0.4 * r())); }
      if (r() < 0.22) { g.fillStyle = '#25262b'; g.fillRect(x + w * 0.2, y + h * 0.3, w * 0.6, h * 0.36); g.fillStyle = 'rgba(170,180,190,.35)'; for (let k = 0; k < 5; k++) g.fillRect(x + w * 0.24, y + h * (0.34 + k * 0.065), w * 0.52, 2); }
      g.fillStyle = 'rgba(12,12,14,.85)'; g.fillRect(x - 2, y, 4, h); g.fillStyle = 'rgba(230,225,210,.3)'; g.fillRect(x + 2, y, 2, h);
      g.fillStyle = 'rgba(15,15,15,.6)'; for (let k = 0.12; k < 1; k += 0.19) { g.fillRect(x + 8, y + h * k, 3, 3); g.fillRect(x + w - 11, y + h * k, 3, 3); }
    }
    g.fillStyle = 'rgba(12,12,14,.9)'; g.fillRect(0, y - 2, 1024, 5); g.fillStyle = 'rgba(230,225,210,.3)'; g.fillRect(0, y + 3, 1024, 2);
  }
  g.fillStyle = '#a4501c'; g.fillRect(0, 268, 1024, 12); g.fillStyle = '#17171a'; g.fillRect(0, 282, 1024, 26);
  for (let i = 0; i < 40; i++) { g.fillStyle = r() < 0.3 ? '#c98d3c' : '#3a3a40'; g.fillRect(i * 25.6 + 5, 289, 15, 11); }
  for (let i = 0; i < 90; i++) { const x = r() * 1024, y = 40 + r() * 430, l = 20 + r() * 90; const s = g.createLinearGradient(x, y, x, y + l); s.addColorStop(0, `rgba(25,14,8,${0.15 + r() * 0.3})`); s.addColorStop(1, 'rgba(25,14,8,0)'); g.fillStyle = s; g.fillRect(x, y, 3 + r() * 10, l); }
  return c;
}
// Someone's picture: cut to 2:1 from the middle, its ends brought together
function fitHull(img) {
  const c = sheet(), g = c.getContext('2d'), W2 = 1024, over = 150;
  const iw = img.width, ih = img.height, h = Math.min(ih, iw * 512 / (W2 + over)), w = h * (W2 + over) / 512, x = (iw - w) / 2, y = (ih - h) / 2;
  const wideC = document.createElement('canvas'); wideC.width = W2 + over; wideC.height = 512; const q = wideC.getContext('2d'); q.drawImage(img, x, y, w, h, 0, 0, W2 + over, 512);
  g.drawImage(wideC, 0, 0);
  // what runs past the right end is laid over the left one and fades there
  const tail2 = document.createElement('canvas'); tail2.width = over; tail2.height = 512; const k = tail2.getContext('2d'); k.drawImage(wideC, -W2, 0);
  k.globalCompositeOperation = 'destination-in'; const m = k.createLinearGradient(0, 0, over, 0); m.addColorStop(0, '#000'); m.addColorStop(1, 'rgba(0,0,0,0)'); k.fillStyle = m; k.fillRect(0, 0, over, 512);
  g.drawImage(tail2, 0, 0);
  return c;
}
function setHull(c) {
  const g = c.getContext('2d'), r = dice(21), e = sheet(), b = e.getContext('2d');
  const hx = BALL.hole[0] * 1024, hy = BALL.hole[1] * 512, R = BALL.wide * 163, squash = 1 / Math.cos((0.5 - BALL.hole[1]) * Math.PI);
  const ragged = (size, rough, seed) => { const q = dice(seed), pts = []; for (let i = 0; i < 30; i++) { const a = i / 30 * 6.2832, l = size * (1 - rough + 2 * rough * q()); pts.push([hx + Math.cos(a) * l * squash, hy + Math.sin(a) * l]); } return pts; };
  const path = (k, pts) => { k.beginPath(); pts.forEach((p, i) => i ? k.lineTo(...p) : k.moveTo(...p)); k.closePath(); };
  const burn = g.createRadialGradient(hx, hy, R * 0.6, hx, hy, R * 2.3); burn.addColorStop(0, 'rgba(8,6,5,.95)'); burn.addColorStop(0.35, 'rgba(14,9,6,.7)'); burn.addColorStop(1, 'rgba(14,9,6,0)'); g.fillStyle = burn; g.fillRect(hx - R * 3, hy - R * 2.4, R * 6, R * 4.8);
  path(g, ragged(R * 1.12, 0.17, 31)); g.fillStyle = '#4d443c'; g.fill(); path(g, ragged(R, 0.16, 31)); g.fillStyle = '#090706'; g.fill();
  // ribs and pipes inside, dim
  g.save(); g.clip(); g.strokeStyle = '#3d3128'; g.lineWidth = 7; for (let i = -3; i < 4; i++) { g.beginPath(); g.moveTo(hx + i * 24 - 30, hy - R * 1.3); g.lineTo(hx + i * 24 + 30, hy + R * 1.3); g.stroke(); } g.strokeStyle = '#59483a'; g.lineWidth = 4; for (let i = -1; i < 2; i++) { g.beginPath(); g.moveTo(hx - R * 1.4, hy + i * 26); g.lineTo(hx + R * 1.4, hy + i * 26 + 14 * r()); g.stroke(); } g.restore();
  // the light of it: a second map, added
  b.fillStyle = '#000'; b.fillRect(0, 0, 1024, 512); path(b, ragged(R, 0.16, 31)); b.save(); b.clip();
  const fireLight = b.createRadialGradient(hx + 8, hy + 10, 0, hx, hy, R * 1.25); fireLight.addColorStop(0, '#fff0c0'); fireLight.addColorStop(0.2, '#ffa030'); fireLight.addColorStop(0.5, '#9a2a08'); fireLight.addColorStop(1, '#1c0601'); b.fillStyle = fireLight; b.fillRect(hx - 140, hy - 120, 280, 240);
  b.strokeStyle = 'rgba(20,6,2,.8)'; b.lineWidth = 7; for (let i = -3; i < 4; i++) { b.beginPath(); b.moveTo(hx + i * 24 - 30, hy - R * 1.3); b.lineTo(hx + i * 24 + 30, hy + R * 1.3); b.stroke(); } b.restore();
  path(b, ragged(R * 1.06, 0.17, 31)); b.strokeStyle = '#8a300a'; b.lineWidth = 3; b.stroke();
  smoothTexture('hull', c); smoothTexture('hullfire', e);
}
// light - directions with colours, x right, y up, z toward the viewer
function drawBall(X, Y, R, angle, lights, ambient, heat) {
  const pts = mesh.map(m => { const n = turned(m.p, angle); return { x: X + n[0] * R, y: Y - n[1] * R, n, m }; });
  const shade = q => { const c = [ambient[0], ambient[1], ambient[2], 1]; for (const l of lights) { const d = Math.max(0, q.n[0] * l.d[0] + q.n[1] * l.d[1] + q.n[2] * l.d[2]) ** (l.p || 1); for (let i = 0; i < 3; i++) c[i] += l.c[i] * d; } return c; };
  const lay = (name, colour) => {
    for (let j = 0; j < ROWS; j++) for (let i = 0; i < SLICES; i++) {
      const o = j * (SLICES + 1) + i, a = pts[o], b = pts[o + 1], c = pts[o + SLICES + 2], d = pts[o + SLICES + 1];
      if (a.n[2] + b.n[2] + c.n[2] + d.n[2] < -0.12) continue;
      use(texs[name].t); for (const q of [a, b, c, a, c, d]) vert(q.x, q.y, q.m.u, q.m.v, colour(q));
    }
  };
  // its edge, softened: the frame's texture has no smoothing of its own
  for (let i = 0; i < 64; i++) { const a = i / 64 * 6.2832, b = (i + 1) / 64 * 6.2832, k = R + 0.45, n = R - 0.5, col = [0.05, 0.045, 0.04, 1], off = [0, 0, 0, 0]; const p = (t, l) => [X + Math.cos(t) * l, Y + Math.sin(t) * l, 0.5, 0.5]; tri('white', p(a, n), p(b, n), p(b, k), col, col, off); tri('white', p(a, n), p(b, k), p(a, k), col, off, off); }
  for (const q of pts) q.c = shade(q);
  lay('hull', q => q.c); if (heat > 0) lay('hullfire', () => [heat, heat, heat, 0]);
}
// broken aerials: they show the turn from any side
const AERIALS = [[[0.12, 0.3], 1.75], [[0.3, 0.72], 1.45], [[0.86, 0.66], 1.9]];
function drawAerials(X, Y, R, angle, front, lit) {
  for (const [at, long] of AERIALS) { const n = turned(onHull(at), angle); if ((n[2] > 0) !== front) continue; const v = lit * (0.55 + 0.45 * (n[2] * 0.5 + 0.5)); line(X + n[0] * R * 0.97, Y - n[1] * R * 0.97, X + n[0] * R * long, Y - n[1] * R * long, R * 0.045, [v, v * 0.94, v * 0.86, 1]); line(X + n[0] * R * 0.97, Y - n[1] * R * 0.97, X + n[0] * R * 1.2, Y - n[1] * R * 1.2, R * 0.12, [v * 0.6, v * 0.56, v * 0.52, 1]); }
}
// The smoke of the hole wherever the hull stands still: a plume that loops
function drawPlume(X, Y, R, angle, t, front, level, wind) {
  const h = holeAt(angle); if ((h[2] > 0) !== front || level <= 0) return;
  for (let i = 0; i < 26; i++) { const k = (t * 0.42 + i / 26) % 1, u = k * 2.4, seed = (i * 0.377) % 1, e = 1 - Math.exp(-u * 1.6), hot = Math.exp(-u * 6), v = 0.2 + 0.1 * seed; drawPuff(X + h[0] * R * (0.92 + e) + (wind[0] * u + (seed - 0.5) * 6 * u) * R / 21, Y - h[1] * R * (0.92 + e) + wind[1] * u * R / 21, R * mix(0.13, 0.85, Math.sqrt(k)), i + u * (seed - 0.5), seed, [v + 1.4 * hot, v * 0.94 + 0.7 * hot * hot, v * 0.88 + 0.3 * hot ** 3], 0.5 * level * Math.min(1, k * 14) * (1 - k) ** 1.2, false); }
}
// The satellite alone and large, for looking at a hull
function drawCloseUp(t) {
  begin(); shiftX = shiftY = 0; glow(W * 0.8, H * 0.86, 330, [120, 52, 44], 0.5);
  const a = t * 1.1, X = W / 2, Y = H / 2, R = 118;
  drawAerials(X, Y, R, a, false, 0.7); drawPlume(X, Y, R, a, t, false, 1, [-7, -9]);
  drawBall(X, Y, R, a, [{ d: [0.62, 0.42, 0.66], c: [0.95, 0.88, 0.8] }, { d: [-0.85, -0.2, -0.1], c: [0.4, 0.2, 0.32] }], [0.09, 0.09, 0.11], 0.85 + 0.15 * Math.sin(t * 23));
  drawAerials(X, Y, R, a, true, 0.9); drawPlume(X, Y, R, a, t, true, 1, [-7, -9]); present(null);
}
