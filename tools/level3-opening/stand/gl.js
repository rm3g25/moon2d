'use strict';
// The stand's renderer: triangles with a texture and a colour in each corner,
// and one render target - what SDL_RenderGeometry can do. Units of the wide
// frame, 672 x 384. Colours are premultiplied: an alpha of 0 adds, 1 covers.
const W = 672, H = 384, PX = 1890 / 672;
const clamp = (x, a = 0, b = 1) => x < a ? a : x > b ? b : x;
const mix = (a, b, k) => a + (b - a) * k;
const span = (t, from, long) => clamp((t - from) / long);
const ease = x => x * x * (3 - 2 * x);
const bell = (x, c, w) => Math.exp(-(((x - c) / w) ** 2));
function dice(seed) {
  let x = (seed * 2654435761) | 0 || 1;
  const next = () => { x ^= x << 13; x ^= x >>> 17; x ^= x << 5; return (x >>> 0) / 4294967296; };
  next(); next(); next();
  return next;
}
let gl, prog, uFlip, texs = {}, cur = null, bn = 0, target, targetTex, shiftX = 0, shiftY = 0;
const STRIDE = 8, buf = new Float32Array(STRIDE * 3 * 24000);
function initGL(canvas) {
  gl = canvas.getContext('webgl', { alpha: false, antialias: true, preserveDrawingBuffer: true });
  if (!gl) return false;
  const shader = (type, src) => { const s = gl.createShader(type); gl.shaderSource(s, src); gl.compileShader(s); return s; };
  prog = gl.createProgram();
  gl.attachShader(prog, shader(gl.VERTEX_SHADER, 'attribute vec2 p;attribute vec2 t;attribute vec4 c;uniform float f;varying vec2 q;varying vec4 k;void main(){q=t;k=c;gl_Position=vec4(p.x/336.-1.,(1.-p.y/192.)*f,0.,1.);}'));
  gl.attachShader(prog, shader(gl.FRAGMENT_SHADER, 'precision mediump float;varying vec2 q;varying vec4 k;uniform sampler2D s;void main(){gl_FragColor=texture2D(s,q)*k;}'));
  gl.linkProgram(prog); gl.useProgram(prog);
  gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
  gl.bufferData(gl.ARRAY_BUFFER, buf.byteLength, gl.STREAM_DRAW);
  [['p', 2, 0], ['t', 2, 8], ['c', 4, 16]].forEach(([n, size, at]) => {
    const l = gl.getAttribLocation(prog, n); gl.enableVertexAttribArray(l); gl.vertexAttribPointer(l, size, gl.FLOAT, false, 32, at);
  });
  uFlip = gl.getUniformLocation(prog, 'f');
  gl.enable(gl.BLEND); gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA);
  gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, true);
  targetTex = gl.createTexture(); gl.bindTexture(gl.TEXTURE_2D, targetTex);
  gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, canvas.width, canvas.height, 0, gl.RGBA, gl.UNSIGNED_BYTE, null);
  wrap(); target = gl.createFramebuffer(); gl.bindFramebuffer(gl.FRAMEBUFFER, target);
  gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, targetTex, 0);
  gl.viewport(0, 0, canvas.width, canvas.height);
  return true;
}
function wrap() {
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
}
function addTexture(name, src) {
  const t = gl.createTexture(); gl.bindTexture(gl.TEXTURE_2D, t);
  gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, src); wrap();
  texs[name] = { t, w: src.width, h: src.height };
}
function flush() {
  if (!bn) return;
  gl.bindTexture(gl.TEXTURE_2D, cur); gl.bufferSubData(gl.ARRAY_BUFFER, 0, buf.subarray(0, bn));
  gl.drawArrays(gl.TRIANGLES, 0, bn / STRIDE); bn = 0;
}
function use(t) { if (t !== cur) { flush(); cur = t; } if (bn > buf.length - STRIDE * 6) flush(); }
function vert(x, y, u, v, c) {
  buf[bn++] = x + shiftX; buf[bn++] = y + shiftY; buf[bn++] = u; buf[bn++] = v;
  buf[bn++] = c[0]; buf[bn++] = c[1]; buf[bn++] = c[2]; buf[bn++] = c[3];
}
function tri(name, a, b, c, ca, cb = ca, cc = ca) { use(texs[name].t); vert(...a, ca); vert(...b, cb); vert(...c, cc); }
function quad4(name, a, b, c, d, col, u0 = 0, v0 = 0, u1 = 1, v1 = 1) {
  use(texs[name].t);
  vert(a[0], a[1], u0, v0, col); vert(b[0], b[1], u1, v0, col); vert(c[0], c[1], u1, v1, col);
  vert(a[0], a[1], u0, v0, col); vert(c[0], c[1], u1, v1, col); vert(d[0], d[1], u0, v1, col);
}
const WHITE = [1, 1, 1, 1];
function pic(name, x, y, w, h, col = WHITE, u0 = 0, v0 = 0, u1 = 1, v1 = 1) {
  quad4(name, [x, y], [x + w, y], [x + w, y + h], [x, y + h], col, u0, v0, u1, v1);
}
function spin(name, x, y, w, h, angle, col, u0 = 0, v0 = 0, u1 = 1, v1 = 1) {
  const c = Math.cos(angle), s = Math.sin(angle), a = w / 2, b = h / 2;
  const at = (i, j) => [x + i * c - j * s, y + i * s + j * c];
  quad4(name, at(-a, -b), at(a, -b), at(a, b), at(-a, b), col, u0, v0, u1, v1);
}
function glow(x, y, size, rgb, level) { pic('glow', x - size, y - size, size * 2, size * 2, [rgb[0] / 255 * level, rgb[1] / 255 * level, rgb[2] / 255 * level, 0]); }
function line(ax, ay, bx, by, wide, col) {
  let nx = ay - by, ny = bx - ax; const l = Math.hypot(nx, ny) || 1, half = wide / 2 + 0.22; nx *= half / l; ny *= half / l;
  quad4('edge', [ax + nx, ay + ny], [bx + nx, by + ny], [bx - nx, by - ny], [ax - nx, ay - ny], col);
}
function canvasTexture(name, w, h, draw) {
  const c = document.createElement('canvas'); c.width = w; c.height = h; draw(c.getContext('2d'), w, h); addTexture(name, c);
}
function makeTextures() {
  canvasTexture('white', 4, 4, (g, w, h) => { g.fillStyle = '#fff'; g.fillRect(0, 0, w, h); });
  canvasTexture('glow', 128, 128, (g, w, h) => {
    const d = g.createImageData(w, h);
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const r = Math.hypot(x - 63.5, y - 63.5) / 64, k = r >= 1 ? 0 : (1 - r) ** 2.4;
      d.data.fill(255, (y * w + x) * 4, (y * w + x) * 4 + 3); d.data[(y * w + x) * 4 + 3] = 255 * k;
    }
    g.putImageData(d, 0, 0);
  });
  canvasTexture('edge', 4, 16, (g, w, h) => {
    const d = g.createImageData(w, h);
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const o = (y * w + x) * 4; d.data[o] = d.data[o + 1] = d.data[o + 2] = 255;
      d.data[o + 3] = 255 * clamp((8 - Math.abs(y - 7.5)) / 4);
    }
    g.putImageData(d, 0, 0);
  });
  canvasTexture('key', 96, 96, (g) => {
    g.fillStyle = '#12100e'; g.strokeStyle = '#ffb040'; g.lineWidth = 6; g.beginPath(); g.rect(8, 8, 80, 80); g.fill(); g.stroke();
    g.fillStyle = '#ffe2b0'; g.font = 'bold 58px sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText('E', 48, 51);
  });
  // four puffs of smoke in a row: fractal noise in a soft ball
  canvasTexture('puff', 512, 128, (g, w, h) => {
    const d = g.createImageData(w, h), r = dice(77), n = 64, field = Float32Array.from({ length: n * n }, r);
    const at = (x, y) => {
      const i = Math.floor(x), j = Math.floor(y), a = ease(x - i), b = ease(y - j), f = (p, q) => field[(q & 63) * n + (p & 63)];
      return mix(mix(f(i, j), f(i + 1, j), a), mix(f(i, j + 1), f(i + 1, j + 1), a), b);
    };
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const k = x >> 7, u = ((x & 127) - 63.5) / 64, v = (y - 63.5) / 64;
      let s = 0, a = 0.5, f = 3; for (let o = 0; o < 5; o++) { s += a * at((u + 2 + k * 5) * f + o * 9, (v + 2) * f + o * 17); a /= 2; f *= 2; }
      const body = clamp((1 - Math.hypot(u, v)) * 1.7 + (s - 0.5) * 1.5 - 0.12), o = (y * w + x) * 4, shade = 150 + 105 * clamp(s * 1.3 - v * 0.25);
      d.data[o] = d.data[o + 1] = d.data[o + 2] = shade; d.data[o + 3] = 255 * ease(body) * clamp((1 - Math.hypot(u, v)) * 5);
    }
    g.putImageData(d, 0, 0);
  });
}
// The frame through a bent grid: bend(x, y) gives how far a point is pulled
function present(bend) {
  flush(); gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.uniform1f(uFlip, 1); shiftX = shiftY = 0;
  const cols = bend ? 56 : 1, rows = bend ? 32 : 1, pts = [];
  for (let j = 0; j <= rows; j++) for (let i = 0; i <= cols; i++) {
    const x = W * i / cols, y = H * j / rows, d = bend && i && j && i < cols && j < rows ? bend(x, y) : [0, 0];
    pts.push([x, y, (x + d[0]) / W, (y + d[1]) / H]);
  }
  use(targetTex);
  for (let j = 0; j < rows; j++) for (let i = 0; i < cols; i++) {
    const a = pts[j * (cols + 1) + i], b = pts[j * (cols + 1) + i + 1], c = pts[(j + 1) * (cols + 1) + i + 1], d = pts[(j + 1) * (cols + 1) + i];
    use(targetTex); for (const p of [a, b, c, a, c, d]) vert(p[0], p[1], p[2], p[3], WHITE);
  }
  flush();
}
function begin() { gl.bindFramebuffer(gl.FRAMEBUFFER, target); gl.uniform1f(uFlip, -1); gl.clearColor(0, 0, 0, 1); gl.clear(gl.COLOR_BUFFER_BIT); }
