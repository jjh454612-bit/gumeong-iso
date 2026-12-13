// 오프닝 거리 그림 생성기: node tools/gen_title.js → art/title_*.png
const zlib = require('zlib');
const fs = require('fs');
const path = require('path');

const OUT = path.join(__dirname, '..', 'art');
fs.mkdirSync(OUT, { recursive: true });

const CRC = (() => { const t = []; for (let n = 0; n < 256; n++) { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; t[n] = c >>> 0; } return t; })();
function crc32(b) { let c = 0xffffffff; for (const x of b) c = CRC[(c ^ x) & 0xff] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; }
function chunk(type, data) {
  const len = Buffer.alloc(4); len.writeUInt32BE(data.length);
  const td = Buffer.concat([Buffer.from(type), data]);
  const crc = Buffer.alloc(4); crc.writeUInt32BE(crc32(td));
  return Buffer.concat([len, td, crc]);
}
class Canvas {
  constructor(w, h) { this.w = w; this.h = h; this.px = new Uint8Array(w * h * 4); }
  set(x, y, hex) {
    if (x < 0 || y < 0 || x >= this.w || y >= this.h || !hex) return;
    const i = (y * this.w + x) * 4, v = parseInt(hex.slice(1, 7), 16);
    this.px[i] = v >> 16; this.px[i + 1] = (v >> 8) & 255; this.px[i + 2] = v & 255;
    this.px[i + 3] = hex.length === 9 ? parseInt(hex.slice(7), 16) : 255;
  }
  alpha(x, y) { return (x < 0 || y < 0 || x >= this.w || y >= this.h) ? 0 : this.px[(y * this.w + x) * 4 + 3]; }
  rgb(x, y) { const i = (y * this.w + x) * 4; return (this.px[i] << 16) | (this.px[i + 1] << 8) | this.px[i + 2]; }
  rect(x, y, w, h, hex) { for (let j = y; j < y + h; j++) for (let i = x; i < x + w; i++) this.set(i, j, hex); }
  save(name) {
    const raw = Buffer.alloc((this.w * 4 + 1) * this.h);
    for (let y = 0; y < this.h; y++) Buffer.from(this.px.buffer, y * this.w * 4, this.w * 4).copy(raw, y * (this.w * 4 + 1) + 1);
    const ihdr = Buffer.alloc(13); ihdr.writeUInt32BE(this.w, 0); ihdr.writeUInt32BE(this.h, 4); ihdr[8] = 8; ihdr[9] = 6;
    fs.writeFileSync(path.join(OUT, name + '.png'), Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ihdr), chunk('IDAT', zlib.deflateSync(raw)), chunk('IEND', Buffer.alloc(0))]));
  }
}
const K = '#2a1f2d';
function outline(c, hex = K) {
  const out = parseInt(hex.slice(1), 16), add = [];
  for (let y = 0; y < c.h; y++) for (let x = 0; x < c.w; x++) {
    if (c.alpha(x, y)) continue;
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
      const nx = x + dx, ny = y + dy;
      if (c.alpha(nx, ny) && c.rgb(nx, ny) !== out) { add.push([x, y]); break; }
    }
  }
  add.forEach(([x, y]) => c.set(x, y, hex));
  return c;
}
function shade(hex, d) {
  const v = parseInt(hex.slice(1), 16);
  return '#' + [v >> 16, (v >> 8) & 255, v & 255].map(x => Math.max(0, Math.min(255, x + d)).toString(16).padStart(2, '0')).join('');
}
function disc(c, cx, cy, r, col) { for (let y = -r; y <= r; y++) for (let x = -r; x <= r; x++) if (x * x + y * y <= r * r + r * 0.6) c.set(cx + x, cy + y, col); }

function ell(c, cx, cy, rx, ry, col) { for (let y = Math.floor(cy - ry); y <= cy + ry; y++) for (let x = Math.floor(cx - rx); x <= cx + rx; x++) if (((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1) c.set(x, y, col); }

// ================= 오프닝 거리 (옆에서 본 2D) =================
// 가게 다섯 곳이 왼쪽부터 구멍가게 → 편의점 → 중형마트 → 대형마트 → 백화점. 끝과 처음이 이어지게 그려서 계속 흘려 보낸다.
// 땅: y 118~132 인도, 132~134 연석, 134~150 차도. 간판 글자는 게임에서 글자로 얹는다 (SIGNS 위치는 main.gd 와 맞춤)
const TW = 702, TH = 150, GROUND = 118;
const t = new Canvas(TW, TH);
// 인도 + 차도
for (let x = 0; x < TW; x++) {
  for (let y = GROUND; y < 132; y++) t.set(x, y, (Math.floor(x / 12) + (y > 125 ? 1 : 0)) % 2 ? '#d9cdb8' : '#cfc2ab');
  t.set(x, GROUND, '#b8a98e');
  t.rect(x, 132, 1, 2, '#8d8291');
  for (let y = 134; y < TH; y++) t.set(x, y, '#4a4552');
  if (x % 24 < 12) t.set(x, 142, '#e8d89a');
}
function win(x, y, w, h, frame = '#6c6775') {
  t.rect(x, y, w, h, frame); t.rect(x + 1, y + 1, w - 2, h - 2, '#8ecbff');
  t.rect(x + 1, y + 1, w - 2, 1, '#c8e6ff'); for (let k = 0; k < Math.min(w, h) - 3; k += 1) if (k % 5 < 2) t.set(x + 2 + k, y + h - 3 - k, '#d8f0ff');
}
function awning(x, y, w, a, b) { for (let i = 0; i < w; i++) { const col = Math.floor(i / 4) % 2 ? a : b; t.rect(x + i, y, 1, 5, col); t.set(x + i, y + 5, i % 4 < 2 ? col : null); } t.rect(x, y, w, 1, shade(a, -40)); }
function tree(x) {
  t.rect(x, GROUND - 16, 3, 16, '#7a4426');
  disc(t, x + 1, GROUND - 22, 8, '#3d8a3d'); disc(t, x - 2, GROUND - 24, 5, '#4fae4f'); disc(t, x + 4, GROUND - 26, 4, '#6cc46c');
}
function lamp(x) {
  t.rect(x, GROUND - 40, 2, 40, '#4f4a5a'); t.rect(x - 4, GROUND - 41, 8, 2, '#4f4a5a'); t.rect(x - 4, GROUND - 39, 3, 2, '#fff3b0');
}

// 1) 구멍가게 x 20~84 (나무 벽 + 기와 지붕 + 빨간 줄무늬 차양)
{
  const x = 20, w = 64, top = 66;
  t.rect(x - 4, top, w + 8, 6, '#8a3d3d'); for (let i = 0; i < w + 8; i += 3) t.set(x - 4 + i, top + 5, '#5a2626'); t.rect(x - 2, top - 3, w + 4, 3, '#a84a4a');
  t.rect(x, top + 6, w, GROUND - top - 6, '#c89a62'); for (let yy = top + 9; yy < GROUND; yy += 4) t.rect(x, yy, w, 1, '#b08550');
  t.rect(x + 4, top + 8, w - 8, 11, '#fff3dc'); t.rect(x + 4, top + 8, w - 8, 1, '#7a4426'); t.rect(x + 4, top + 18, w - 8, 1, '#7a4426');   // 간판
  awning(x + 2, top + 21, w - 4, '#e0453a', '#fff8ec');
  win(x + 4, top + 29, 24, 18); t.rect(x + 34, top + 28, 26, GROUND - top - 28, '#7a4426'); win(x + 36, top + 30, 10, GROUND - top - 30); win(x + 48, top + 30, 10, GROUND - top - 30);
  t.rect(x + 2, GROUND - 7, 14, 7, '#d6b07a'); t.rect(x + 3, GROUND - 9, 4, 2, '#ff8fb1'); t.rect(x + 8, GROUND - 9, 4, 2, '#ffd447'); t.rect(x + 12, GROUND - 9, 3, 2, '#8fdc8f');   // 과자 상자
}
tree(101);
// 2) 편의점 x 118~196 (흰 벽 + 초록·주황·파랑 띠 + 통유리)
{
  const x = 118, w = 78, top = 56;
  t.rect(x, top, w, GROUND - top, '#f4f1ea'); t.rect(x, top, w, 2, '#d6d0c4');
  t.rect(x, top + 4, w, 12, '#fffdf6'); t.rect(x, top + 16, w, 3, '#4fae4f'); t.rect(x, top + 19, w, 3, '#f08a32'); t.rect(x, top + 22, w, 3, '#3d6fd9');
  win(x + 4, top + 29, 30, GROUND - top - 33); win(x + 44, top + 29, 30, GROUND - top - 33);
  t.rect(x + 36, top + 29, 6, GROUND - top - 29, '#a8a3b0'); win(x + 37, top + 31, 4, GROUND - top - 31);
  for (let i = 0; i < 4; i++) { t.rect(x + 7 + i * 7, top + 36, 5, 2, ['#e0453a', '#ffd447', '#4fae4f', '#ff8fb1'][i]); t.rect(x + 47 + i * 7, top + 42, 5, 2, ['#3d6fd9', '#f08a32', '#fff8ec', '#9a62c9'][i]); }
}
lamp(213);
// 3) 중형마트 x 230~340 (베이지 벽 + 초록 차양 + 과일 매대)
{
  const x = 230, w = 110, top = 38;
  t.rect(x, top, w, GROUND - top, '#efe2c6'); t.rect(x, top, w, 3, '#c9b48e');
  t.rect(x + 10, top + 7, w - 20, 16, '#3d8a3d'); t.rect(x + 11, top + 8, w - 22, 14, '#4fae4f'); t.rect(x + 11, top + 8, w - 22, 1, '#8fdc8f');   // 간판
  for (let i = 0; i < 4; i++) win(x + 6 + i * 26, top + 28, 20, 12);
  awning(x + 2, top + 44, w - 4, '#3d8a3d', '#fff8ec');
  win(x + 6, top + 53, 38, GROUND - top - 57); win(x + 66, top + 53, 38, GROUND - top - 57);
  t.rect(x + 46, top + 52, 18, GROUND - top - 52, '#a8a3b0'); win(x + 47, top + 54, 8, GROUND - top - 54); win(x + 55, top + 54, 8, GROUND - top - 54);
  // 가게 앞 과일 매대
  t.rect(x + 8, GROUND - 9, 30, 9, '#b07a4a'); t.rect(x + 8, GROUND - 9, 30, 1, '#d6a06a');
  for (let i = 0; i < 6; i++) disc(t, x + 11 + i * 5, GROUND - 11, 2, ['#e0453a', '#f08a32', '#ffd447', '#e0453a', '#8fdc8f', '#f08a32'][i]);
}
tree(357);
// 4) 대형마트 x 374~524 (큰 회색 상자 + 빨간 간판 띠 + 자동문 + 카트)
{
  const x = 374, w = 150, top = 22;
  t.rect(x, top, w, GROUND - top, '#dfe3ea'); t.rect(x, top, w, 3, '#b8bcc6');
  for (let yy = top + 6; yy < top + 44; yy += 6) t.rect(x, yy, w, 1, '#cfd4dc');
  t.rect(x + 8, top + 10, w - 16, 20, '#c8352c'); t.rect(x + 9, top + 11, w - 18, 18, '#e0453a'); t.rect(x + 9, top + 11, w - 18, 1, '#ff8a7a');   // 간판
  t.rect(x, top + 46, w, 4, '#3d6fd9');
  for (let i = 0; i < 5; i++) win(x + 6 + i * 28, top + 54, 24, 22);
  t.rect(x + 56, top + 78, 38, GROUND - top - 78, '#8d8291'); win(x + 58, top + 80, 17, GROUND - top - 80); win(x + 75, top + 80, 17, GROUND - top - 80);
  win(x + 6, top + 80, 46, GROUND - top - 84); win(x + 98, top + 80, 46, GROUND - top - 84);
  for (let i = 0; i < 3; i++) {     // 카트
    const cx = x + 104 + i * 9;
    t.rect(cx, GROUND - 9, 10, 1, '#6c6775'); for (let k = 0; k < 5; k++) t.rect(cx + 1, GROUND - 8 + k, 8, 1, k % 2 ? '#a8a3b0' : '#d8dce4');
    t.set(cx + 2, GROUND - 2, K); t.set(cx + 8, GROUND - 2, K); t.rect(cx + 9, GROUND - 12, 1, 4, '#6c6775');
  }
}
lamp(541);
// 5) 백화점 x 558~688 (돌 벽 + 기둥 + 층마다 창 + 깃발)
{
  const x = 558, w = 130, top = 8;
  t.rect(x, top + 6, w, GROUND - top - 6, '#f0e6d2'); t.rect(x - 3, top + 4, w + 6, 4, '#c9b48e'); t.rect(x - 3, top + 4, w + 6, 1, '#e8d8b4');
  for (const fx of [x + 20, x + 64, x + 108]) { t.rect(fx, top - 6, 1, 10, '#6c6775'); t.rect(fx + 1, top - 6, 6, 4, ['#e0453a', '#ffd447', '#3d6fd9'][Math.round((fx - x - 20) / 44)]); }
  t.rect(x + 14, top + 11, w - 28, 15, '#2a2a3a'); t.rect(x + 15, top + 12, w - 30, 13, '#3a3642'); t.rect(x + 15, top + 12, w - 30, 1, '#ffd447');   // 금색 테 간판
  for (let f = 0; f < 3; f++) {
    const fy = top + 31 + f * 19;
    t.rect(x, fy + 15, w, 2, '#d8c8a8');
    for (let i = 0; i < 6; i++) win(x + 6 + i * 21, fy, 14, 13);
  }
  t.rect(x, top + 88, w, 3, '#9a62c9');
  for (const px of [x + 4, x + 32, x + 92, x + 120]) { t.rect(px, top + 91, 6, GROUND - top - 91, '#fff8ec'); t.rect(px + 5, top + 91, 1, GROUND - top - 91, '#d8c8a8'); }
  win(x + 12, top + 95, 18, GROUND - top - 99); win(x + 100, top + 95, 18, GROUND - top - 99);
  t.rect(x + 42, top + 93, 46, GROUND - top - 93, '#b8860b'); win(x + 45, top + 96, 19, GROUND - top - 96, '#8a6a10'); win(x + 66, top + 96, 19, GROUND - top - 96, '#8a6a10');
}
tree(9);   // 끝과 처음이 이어지는 자리
t.save('title_street');

// 구름 (하늘을 천천히 흐름)
for (const [n, w] of [['title_cloud0', 30], ['title_cloud1', 20]]) {
  const c = new Canvas(w, 12);
  ell(c, w * 0.35, 8, w * 0.3, 4, '#ffffff'); ell(c, w * 0.62, 6, w * 0.28, 6, '#ffffff'); ell(c, w * 0.5, 9, w * 0.48, 3, '#ffffff');
  for (let x = 0; x < w; x++) for (let y = 9; y < 12; y++) if (c.alpha(x, y)) c.set(x, y, '#e4ecf6');
  c.save(n);
}
console.log('title art done');
