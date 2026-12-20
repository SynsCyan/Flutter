// 잼민이 인트로 HTML의 그리기 코드를 브라우저 없이 돌려서 프레임 PNG를 뽑아요.
// usage: node render.js intro.html OUT_DIR LANG(EN|KO)
const fs = require('fs'), zlib = require('zlib'), path = require('path');
const [,, htmlPath, outDir, LANG] = process.argv;
let html = fs.readFileSync(htmlPath, 'utf8');
let js = html.slice(html.lastIndexOf('<script>') + 8, html.lastIndexOf('</script>'));
const must = (a, b) => { if (!js.includes(a)) throw new Error('patch miss: ' + a); js = js.replace(a, b); };
must("let activeHeroIdx = Math.floor(Math.random() * HEROES.length);", "let activeHeroIdx = HEROES.findIndex(h => h.id === 'dog');");
must("let lang = 'EN';", `let lang = '${LANG}';`);
must("if (BAYER4[by & 3][bx & 3] < uiP * 16) {", "if (false) {"); // EN/KO 버튼은 Flutter 쪽에서 따로 그려요
must("  updateHeroLabel();\n  resizeCanvas();\n})();", "  window.__render = render;\n})();");

function parseColor(s) {
  s = String(s).trim();
  if (s[0] === '#') {
    let h = s.slice(1);
    if (h.length === 3) h = h.split('').map(c => c + c).join('');
    const n = parseInt(h.slice(0, 6), 16);
    return [n >> 16 & 255, n >> 8 & 255, n & 255, h.length === 8 ? parseInt(h.slice(6), 16) / 255 : 1];
  }
  const m = s.match(/rgba?\(([^)]+)\)/);
  if (m) { const p = m[1].split(',').map(Number); return [p[0], p[1], p[2], p.length > 3 ? p[3] : 1]; }
  throw new Error('color ' + s);
}
class Ctx {
  constructor(cv) { this.canvas = cv; this._fill = [0, 0, 0, 1]; this.imageSmoothingEnabled = false; }
  set fillStyle(v) { this._fs = v; this._fill = parseColor(v); }
  get fillStyle() { return this._fs; }
  fillRect(x, y, w, h) {
    const cv = this.canvas, d = cv.data, W = cv.width, H = cv.height;
    let x0 = Math.round(x), y0 = Math.round(y), x1 = Math.round(x + w), y1 = Math.round(y + h);
    if (x1 < x0) [x0, x1] = [x1, x0]; if (y1 < y0) [y0, y1] = [y1, y0];
    x0 = Math.max(0, x0); y0 = Math.max(0, y0); x1 = Math.min(W, x1); y1 = Math.min(H, y1);
    const [r, g, b, a] = this._fill;
    for (let yy = y0; yy < y1; yy++) for (let xx = x0; xx < x1; xx++) {
      const i = (yy * W + xx) * 4;
      if (a >= 1) { d[i] = r; d[i + 1] = g; d[i + 2] = b; d[i + 3] = 255; }
      else { const da = d[i + 3] / 255, oa = a + da * (1 - a);
        d[i] = (r * a + d[i] * da * (1 - a)) / oa; d[i + 1] = (g * a + d[i + 1] * da * (1 - a)) / oa;
        d[i + 2] = (b * a + d[i + 2] * da * (1 - a)) / oa; d[i + 3] = oa * 255; }
    }
  }
  clearRect(x, y, w, h) { const s = this._fill; this._fill = [0, 0, 0, 0]; const cv = this.canvas;
    for (let yy = Math.max(0, y | 0); yy < Math.min(cv.height, (y + h) | 0); yy++) for (let xx = Math.max(0, x | 0); xx < Math.min(cv.width, (x + w) | 0); xx++) cv.data.fill(0, (yy * cv.width + xx) * 4, (yy * cv.width + xx) * 4 + 4);
    this._fill = s; }
  drawImage(src, dx, dy, dw, dh) {
    if (dw === undefined) { dw = src.width; dh = src.height; }
    const cv = this.canvas, d = cv.data, s = src.data;
    const x0 = Math.round(dx), y0 = Math.round(dy), x1 = Math.round(dx + dw), y1 = Math.round(dy + dh);
    for (let yy = Math.max(0, y0); yy < Math.min(cv.height, y1); yy++) {
      const sy = Math.min(src.height - 1, Math.floor((yy - dy) * src.height / dh));
      for (let xx = Math.max(0, x0); xx < Math.min(cv.width, x1); xx++) {
        const sx = Math.min(src.width - 1, Math.floor((xx - dx) * src.width / dw));
        const si = (sy * src.width + sx) * 4, di = (yy * cv.width + xx) * 4, a = s[si + 3] / 255;
        if (a <= 0) continue;
        if (a >= 1) { d[di] = s[si]; d[di + 1] = s[si + 1]; d[di + 2] = s[si + 2]; d[di + 3] = 255; }
        else { for (let k = 0; k < 3; k++) d[di + k] = s[si + k] * a + d[di + k] * (1 - a); d[di + 3] = 255; }
      }
    }
  }
}
class Canvas {
  constructor(w, h) { this.width = w || 300; this.height = h || 150; this.style = {}; this._ctx = null; }
  set width(v) { this._w = v; this.data = new Uint8ClampedArray(v * (this._h || 150) * 4); }
  get width() { return this._w; }
  set height(v) { this._h = v; this.data = new Uint8ClampedArray((this._w || 300) * v * 4); }
  get height() { return this._h; }
  getContext() { return this._ctx || (this._ctx = new Ctx(this)); }
  addEventListener() {} getBoundingClientRect() { return { left: 0, top: 0, width: this._w, height: this._h }; }
}
const elems = {};
const fakeEl = () => ({ style: { setProperty() {} }, textContent: '', addEventListener() {}, classList: { add() {}, remove() {}, toggle() {} }, setAttribute() {}, getBoundingClientRect: () => ({ left: 0, top: 0, width: 640, height: 360 }), clientWidth: 640, clientHeight: 360 });
global.document = {
  getElementById(id) { if (id === 'screen') return elems.screen || (elems.screen = new Canvas(320, 180)); return elems[id] || (elems[id] = fakeEl()); },
  createElement(t) { return new Canvas(300, 150); },
  addEventListener() {},
};
global.window = { addEventListener() {}, innerWidth: 1280, innerHeight: 720, devicePixelRatio: 1 };
global.requestAnimationFrame = () => 0; global.cancelAnimationFrame = () => {};
global.performance = { now: () => 0 };
new Function(js)();
const screen = elems.screen;

function png(cv, file) {
  const W = cv.width, H = cv.height, raw = Buffer.alloc((W * 3 + 1) * H);
  for (let y = 0; y < H; y++) { raw[y * (W * 3 + 1)] = 0;
    for (let x = 0; x < W; x++) { const i = (y * W + x) * 4, o = y * (W * 3 + 1) + 1 + x * 3; raw[o] = cv.data[i]; raw[o + 1] = cv.data[i + 1]; raw[o + 2] = cv.data[i + 2]; } }
  const crc = (b) => { let c, t = []; for (let n = 0; n < 256; n++) { c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; t[n] = c >>> 0; }
    let r = 0xffffffff; for (const x of b) r = t[(r ^ x) & 255] ^ (r >>> 8); return (r ^ 0xffffffff) >>> 0; };
  const chunk = (type, data) => { const l = Buffer.alloc(4); l.writeUInt32BE(data.length); const td = Buffer.concat([Buffer.from(type), data]); const c = Buffer.alloc(4); c.writeUInt32BE(crc(td)); return Buffer.concat([l, td, c]); };
  const ihdr = Buffer.alloc(13); ihdr.writeUInt32BE(W, 0); ihdr.writeUInt32BE(H, 4); ihdr[8] = 8; ihdr[9] = 2;
  fs.writeFileSync(file, Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ihdr), chunk('IDAT', zlib.deflateSync(raw, { level: 9 })), chunk('IEND', Buffer.alloc(0))]));
}
fs.mkdirSync(outDir, { recursive: true });
const FPS = 15, INTRO = 7.6, LOOP = 2.5;
let n = 0;
for (let i = 0; i <= Math.round(INTRO * FPS); i++, n++) { window.__render(i / FPS); png(screen, path.join(outDir, `f${String(n).padStart(3, '0')}.png`)); }
const introFrames = n;
for (let i = 1; i <= Math.round(LOOP * FPS); i++, n++) { window.__render(INTRO + i / FPS); png(screen, path.join(outDir, `f${String(n).padStart(3, '0')}.png`)); }
console.log(JSON.stringify({ introFrames, total: n, fps: FPS }));
