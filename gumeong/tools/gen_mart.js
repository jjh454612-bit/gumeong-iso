// 중형마트 그림 생성기: node tools/gen_mart.js  →  art/*.png
// 매장 배경(300x412), 코너 매대(정육 쇼케이스, 야채·과일 진열대), 새 상품 아이콘 12개.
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
function disc(c, cx, cy, r, col) { for (let y = -r; y <= r; y++) for (let x = -r; x <= r; x++) if (x * x + y * y <= r * r + r * 0.6) c.set(cx + x, cy + y, col); }

// ================= 매장 배경 300x412 =================
// y 0~22 뒷벽, 22~330 매장 바닥, 330~338 앞벽(문 136~164), 338~362 인도, 362~412 차도
const MW = 300, MH = 412, FRONT = 330, WALK0 = 338, CURB = 362;
const st = new Canvas(MW, MH);
// 코너별 바닥색 (타일 12x12, 연한 색으로 구역을 나눔)
const ZONES = [
  // [x0, y0, x1, y1, 밝은색, 어두운색]
  [4, 22, 120, 70, '#e3eef6', '#d8e6f0'],      // 음료 (하늘색)
  [176, 22, 296, 70, '#f6e3e1', '#efd6d3'],    // 정육 (분홍)
  [160, 80, 296, 210, '#e6e3f3', '#dcd8ec'],   // 생필품 (보라)
  [4, 226, 124, 322, '#e4f1dc', '#d8e9cf'],    // 야채·과일 (연두)
];
for (let y = 22; y < FRONT; y++) for (let x = 4; x < MW - 4; x++) {
  const tx = Math.floor((x - 4) / 12), ty = Math.floor((y - 22) / 12), lx = (x - 4) % 12, ly = (y - 22) % 12;
  let a = '#eee9dc', b = '#e6e0d2';
  for (const z of ZONES) if (x >= z[0] && x < z[2] && y >= z[1] && y < z[3]) { a = z[4]; b = z[5]; }
  let col = (tx + ty) % 2 ? b : a;
  if (lx === 11 || ly === 11) col = '#d6d0c2';
  st.set(x, y, col);
}
// 뒷벽: 마트 간판 띠 + 형광등
st.rect(0, 0, MW, 22, '#fff8ec');
st.rect(0, 0, MW, 3, '#25438f'); st.rect(0, 18, MW, 4, '#3d6fd9'); st.rect(0, 20, MW, 1, '#ffd447');
for (let x = 4; x < MW; x += 10) st.rect(x, 4, 1, 13, '#f0e8d8');
st.rect(4, 22, MW - 8, 2, '#c9c0ae');
// 옆벽
st.rect(0, 0, 4, WALK0, '#3d4f7a'); st.rect(MW - 4, 0, 4, WALK0, '#3d4f7a');
st.rect(3, 22, 1, FRONT - 22, '#5f7aa8'); st.rect(MW - 4, 22, 1, FRONT - 22, '#5f7aa8');
// 앞벽 + 유리창 + 자동문
st.rect(0, FRONT, MW, 3, '#5f7aa8'); st.rect(0, FRONT + 3, MW, 5, '#3d4f7a');
for (const wx of [10, 60, 180, 230]) { st.rect(wx, FRONT + 3, 44, 5, K); st.rect(wx + 1, FRONT + 4, 42, 3, '#9fd0f0'); st.rect(wx + 3, FRONT + 4, 8, 1, '#e2f4ff'); }
for (let y = FRONT; y < WALK0; y++) for (let x = 134; x < 166; x++) st.set(x, y, y < FRONT + 3 ? '#c9c4cf' : '#e8eef7');
st.rect(132, FRONT - 2, 2, 10, '#25438f'); st.rect(166, FRONT - 2, 2, 10, '#25438f');
st.rect(136, FRONT - 14, 28, 12, '#3d4f7a'); st.rect(137, FRONT - 13, 26, 10, '#5f7aa8');   // 발매트
for (let x = 139; x < 162; x += 3) st.rect(x, FRONT - 12, 1, 8, '#3d4f7a');
// 인도
for (let y = WALK0; y < CURB; y++) for (let x = 0; x < MW; x++) {
  const row = Math.floor((y - WALK0) / 6), lx = (x + (row % 2) * 5) % 10, ly = (y - WALK0) % 6;
  let col = (row + Math.floor((x + (row % 2) * 5) / 10)) % 3 === 0 ? '#c4b8a6' : '#cfc4b2';
  if (lx === 0 || ly === 0) col = '#a89c8a';
  st.set(x, y, col);
}
st.rect(0, WALK0, MW, 1, '#8a7e6c');
// 문 위 파란 차양
for (let x = 124; x < 176; x++) for (let y = WALK0; y < WALK0 + 5; y++) st.set(x, y, Math.floor((x - 124) / 4) % 2 ? '#fff8ec' : '#3d6fd9');
// 카트 보관대 (문 왼쪽 인도)
st.rect(92, WALK0 + 4, 30, 12, '#a8a3b0'); st.rect(93, WALK0 + 5, 28, 10, '#d6d2dc');
for (let x = 95; x < 120; x += 4) st.rect(x, WALK0 + 6, 2, 8, '#8d8291');
// 연석 + 차도
st.rect(0, CURB, MW, 2, '#e8e0d0'); st.rect(0, CURB + 2, MW, 1, '#7a7468');
for (let y = CURB + 3; y < MH; y++) for (let x = 0; x < MW; x++) st.set(x, y, ((x * 11 + y * 7) % 23 === 0) ? '#565262' : '#4a4652');
for (let x = 4; x < MW; x += 18) st.rect(x, 388, 10, 2, '#e8d890');
st.rect(0, MH - 2, MW, 2, '#3a3642');
for (let y = CURB + 5; y < MH - 2; y += 5) st.rect(250, y, 24, 3, '#d8d4cc');
st.rect(40, CURB + 4, 8, 4, '#2a2630'); for (let x = 41; x < 48; x += 2) st.rect(x, CURB + 5, 1, 2, '#6c6775');
// 장식: 화분 두 개 (문 양옆 안쪽)
for (const px of [112, 270]) {
  st.rect(px, 312, 12, 10, K); st.rect(px + 1, 313, 10, 8, '#c0603a'); st.rect(px + 1, 313, 10, 2, '#e0804a');
  [[2, -8], [5, -11], [8, -8], [3, -4], [7, -5], [0, -5], [10, -4], [5, -7]].forEach(([dx, dy]) => { st.rect(px + dx, 312 + dy, 3, 3, '#4fae4f'); st.set(px + dx, 314 + dy, '#2f7a3a'); });
}
st.save('store_mart');

// ================= 매대 =================
{ // 정육 쇼케이스 32x24 (뒷벽에 붙은 개방형 냉장 진열대)
  const m = new Canvas(32, 24);
  m.rect(0, 0, 32, 24, K);
  m.rect(1, 1, 30, 5, '#e8eef7'); m.rect(1, 1, 30, 1, '#ffffff');           // 위 덮개
  m.rect(1, 6, 30, 11, '#c9d6e8'); m.rect(2, 7, 28, 9, '#f3f7fb');          // 진열칸
  m.rect(2, 11, 28, 1, '#c9d6e8');
  m.rect(1, 17, 30, 6, '#e0453a'); m.rect(1, 17, 30, 1, '#ff7a6a');         // 앞판 (빨간 띠)
  m.rect(3, 19, 26, 2, '#fff8ec');
  m.save('fx_meat');
}
{ // 야채·과일 진열대 32x18 (나무 상자 3칸, 앞으로 기울어짐)
  const c = new Canvas(32, 18);
  c.rect(0, 0, 32, 18, K);
  c.rect(1, 1, 30, 10, '#c98d5a');
  for (const x of [1, 11, 21]) { c.rect(x, 1, 10, 10, '#a86a3c'); c.rect(x + 1, 2, 8, 8, '#d9a874'); }
  c.rect(1, 11, 30, 6, '#7a4426'); c.rect(1, 11, 30, 1, '#f0c08a');
  for (const x of [5, 15, 25]) c.rect(x, 13, 3, 2, '#fff8ec');
  c.save('fx_crate');
}

// ================= 새 상품 아이콘 16x16 =================
const IC = {};
{ // 젤리: 곰 모양
  const c = new Canvas(16, 16);
  disc(c, 5, 4, 2, '#ff5a7a'); disc(c, 10, 4, 2, '#ff5a7a');
  c.rect(4, 5, 8, 8, '#ff5a7a'); c.rect(3, 8, 10, 4, '#ff5a7a'); c.rect(5, 13, 2, 2, '#ff5a7a'); c.rect(9, 13, 2, 2, '#ff5a7a');
  c.set(6, 7, K); c.set(9, 7, K); c.rect(5, 6, 1, 4, '#ffb0c0');
  IC.jelly = c;
}
{ // 우유: 우유팩
  const c = new Canvas(16, 16);
  c.rect(5, 1, 6, 2, '#e8eef7'); c.rect(4, 3, 8, 2, '#ffffff'); c.rect(4, 5, 8, 10, '#ffffff');
  c.rect(4, 8, 8, 4, '#3d6fd9'); c.rect(6, 9, 4, 2, '#ffffff'); c.rect(4, 3, 2, 12, '#e8eef7');
  IC.milk = c;
}
{ // 이온음료: 파란 병
  const c = new Canvas(16, 16);
  c.rect(6, 1, 4, 2, '#ffffff'); c.rect(6, 3, 4, 2, '#bfe6ff'); c.rect(5, 5, 6, 10, '#8ecbff');
  c.rect(5, 8, 6, 4, '#3d6fd9'); c.rect(6, 9, 4, 1, '#ffffff'); c.rect(5, 5, 1, 10, '#bfe6ff');
  IC.sports = c;
}
{ // 양배추
  const c = new Canvas(16, 16);
  disc(c, 8, 8, 6, '#6fc06a'); disc(c, 8, 9, 4, '#a8e09a'); disc(c, 8, 9, 2, '#d8f4c8');
  c.rect(8, 3, 1, 6, '#4f9a4a'); c.set(5, 6, '#4f9a4a'); c.set(11, 6, '#4f9a4a');
  IC.cabbage = c;
}
{ // 당근
  const c = new Canvas(16, 16);
  for (let y = 4; y < 15; y++) { const w = Math.max(1, Math.round((15 - y) / 2.2)); c.rect(8 - Math.floor(w / 2), y, w, 1, '#f08a32'); }
  c.rect(7, 5, 1, 7, '#ffb060'); c.set(9, 7, '#c0601a'); c.set(8, 10, '#c0601a');
  c.rect(6, 1, 1, 3, '#4fae4f'); c.rect(8, 0, 1, 4, '#4fae4f'); c.rect(10, 1, 1, 3, '#4fae4f');
  IC.carrot = c;
}
{ // 양파
  const c = new Canvas(16, 16);
  disc(c, 8, 9, 5, '#d9a050'); c.rect(7, 2, 2, 3, '#b8803a'); c.rect(6, 6, 1, 7, '#f0c070'); c.rect(9, 6, 1, 7, '#b8803a');
  c.rect(6, 14, 4, 1, '#8a5a2a');
  IC.onion = c;
}
{ // 사과
  const c = new Canvas(16, 16);
  disc(c, 6, 9, 4, '#e0453a'); disc(c, 10, 9, 4, '#e0453a'); c.rect(4, 12, 8, 2, '#e0453a');
  c.rect(5, 7, 2, 2, '#ff8a7a'); c.rect(8, 2, 1, 4, '#7a4426'); c.rect(9, 3, 3, 2, '#4fae4f');
  IC.apple = c;
}
{ // 바나나
  const c = new Canvas(16, 16);
  for (let i = 0; i < 3; i++) for (let t = 0; t < 10; t++) { const x = 3 + t, y = 11 - Math.round(Math.sin(t / 9 * Math.PI) * 4) + i - (t > 7 ? t - 7 : 0) * 0; c.set(x, y + i, '#ffd447'); c.set(x, y + i + 1, '#ffd447'); }
  c.rect(2, 9, 2, 2, '#7a4426'); c.rect(13, 9, 1, 2, '#7a4426');
  for (let t = 1; t < 9; t++) c.set(3 + t, 13 - Math.round(Math.sin(t / 9 * Math.PI) * 4) + 1, '#c99a1e');
  IC.banana = c;
}
{ // 수박 (반쪽 단면)
  const c = new Canvas(16, 16);
  for (let y = 0; y < 7; y++) { const w = Math.round(Math.sqrt(49 - y * y) * 2); c.rect(8 - w / 2, 7 + y, w, 1, '#2f7a3a'); }
  for (let y = 0; y < 6; y++) { const w = Math.round(Math.sqrt(36 - y * y) * 2); c.rect(8 - w / 2, 7 + y, w, 1, '#ffffff'); }
  for (let y = 0; y < 5; y++) { const w = Math.round(Math.sqrt(25 - y * y) * 2); c.rect(8 - w / 2, 7 + y, w, 1, '#ff5a6a'); }
  for (const [x, y] of [[5, 8], [8, 9], [11, 8], [7, 11], [10, 11]]) c.set(x, y, K);
  IC.watermelon = c;
}
// ---- 정육: 진공 비닐팩에 든 고기 ----
// 비닐(연한 하늘색 테두리 + 흰 반사광 + 위쪽 접착선) 안에 고기 덩어리. 고기 모양은 살짝 울퉁불퉁한 타원.
function inBlob(x, y, cx, cy, rx, ry, wob, ph) {
  const a = Math.atan2(y - cy, x - cx), k = 1 + wob * Math.sin(a * 3 + ph) + wob * 0.6 * Math.sin(a * 5 + ph * 2);
  return ((x - cx) / (rx * k)) ** 2 + ((y - cy) / (ry * k)) ** 2 <= 1;
}
// 네모난 진공팩: 위아래 톱니 접착면 + 투명 비닐 + 안에 고기 + 비닐 반사광
function packBase() {
  const c = new Canvas(16, 16);
  c.rect(1, 2, 14, 12, '#dceaf5');                                   // 비닐 몸통
  c.set(1, 2, null); 
  for (const y of [1, 14]) for (let x = 1; x < 15; x++) c.set(x, y, x % 2 ? '#eef5fb' : '#b9cadb');   // 접착면 (톱니)
  for (let x = 1; x < 15; x++) { c.set(x, 2, '#c7d6e6'); c.set(x, 13, '#c7d6e6'); }
  return c;
}
function packShine(c) {
  for (const [x, y] of [[3, 3], [3, 4], [4, 3], [12, 12], [13, 11], [13, 12]]) c.set(x, y, '#ffffff');
  for (let y = 3; y < 13; y++) c.set(14, y, '#c7d6e6');               // 오른쪽 비닐 그늘
}
function meatPack(o) {
  const c = packBase();
  const { cx, cy, rx, ry, wob, ph } = o;
  for (let y = 3; y < 13; y++) for (let x = 2; x < 14; x++) {
    const px = x + 0.5, py = y + 0.5;
    if (inBlob(px, py, cx, cy, rx, ry, wob, ph)) c.set(x, y, o.meat(x, y, px - cx, py - cy));
  }
  packShine(c);
  return c;
}{ // 소고기: 진한 빨강 + 하얀 마블링 + 한쪽 지방
  const streak = new Set(['4,6', '5,6', '8,4', '9,5', '6,9', '7,9', '7,10', '10,8', '11,8', '9,11', '5,12', '10,5', '8,7']);
  IC.beef = meatPack({ cx: 8, cy: 8, rx: 6.1, ry: 5.0, wob: 0.07, ph: 1.2, meat: (x, y, dx, dy) => {
    if (dx < -3.6 + dy * 0.15 || (dy > 4.4 && dx < 0)) return '#f4c2b8';         // 가장자리 지방
    if (streak.has(x + ',' + y)) return (x + y) % 3 ? '#f3a7a7' : '#ffd8d4';     // 마블링
    return dx + dy > 4 ? '#9e2430' : '#c8323a';                                  // 오른쪽 아래 그늘
  } });
}
{ // 돼지고기(삼겹살): 분홍 살 + 하얀 비계 층
  IC.pork = meatPack({ cx: 8, cy: 8, rx: 6.2, ry: 5.0, wob: 0.03, ph: 0.4, meat: (x, y, dx, dy) => {
    if (dy < -3.2) return '#e8b49a';                                             // 껍질
    if (Math.abs(dy + 1.2 - Math.sin(x * 0.9) * 0.4) < 0.6 || Math.abs(dy - 1.6 + Math.sin(x * 0.7) * 0.4) < 0.6) return '#fff0ea';  // 비계 층
    return dx + dy > 4 ? '#d4606c' : '#f0868f';
  } });
}
{ // 닭고기: 네모 진공팩에 든 닭다리 두 개 (살은 왼쪽, 뼈는 오른쪽)
  const c = packBase();
  for (const ly of [5.6, 10.4]) {
    for (let y = 3; y < 13; y++) for (let x = 2; x < 14; x++) {
      const px = x + 0.5, py = y + 0.5;
      if (inBlob(px, py, 6, ly, 3.6, 2.2, 0.05, ly)) {
        const dx = px - 6, dy = py - ly;
        c.set(x, y, dy > 1.0 || dx + dy > 3 ? '#c98450' : dy < -1.0 ? '#ffe2bc' : '#eeb27a');
      }
    }
    const by = Math.round(ly) - 1;
    c.rect(9, by, 3, 2, '#f4eee2'); c.rect(9, by + 1, 3, 1, '#d9cfbd');   // 뼈
    c.rect(12, by - 1, 1, 4, '#fffaf0');                                 // 뼈 끝 마디
  }
  packShine(c);
  IC.chicken = c;
}for (const [id, c] of Object.entries(IC)) outline(c).save('item_' + id);

// ================= 코너 간판 =================
// 판: 테두리 + 위 밝은 줄 + 아래 그늘 두 줄 + 안쪽 흰 선, 왼쪽에 상품 그림이 들어갈 흰 칸(게임에서 그림을 얹음).
// wall: 뒷벽에 박는 간판(양쪽 나사), hang: 천장에서 사슬 두 줄로 내려온 간판.
function shade(hex, d) {
  const v = parseInt(hex.slice(1), 16);
  return '#' + [v >> 16, (v >> 8) & 255, v & 255].map(x => Math.max(0, Math.min(255, x + d)).toString(16).padStart(2, '0')).join('');
}
const SIGNS = [
  // [id, 글자 수, 색, 매다는 방식]
  ['drinks', 2, '#3d6fd9', 'wall'], ['meat', 2, '#c8323a', 'wall'],
  ['snacks', 2, '#e8782a', 'hang'], ['meal', 3, '#3f9a4a', 'hang'], ['daily', 3, '#8a52bf', 'hang'],
  ['veg', 2, '#2f8a3a', 'hang'], ['fruit', 2, '#d0507a', 'hang'],
  // 대형마트 코너
  ['seafood', 2, '#2f6f9a', 'wall'], ['deli', 2, '#5a4a3a', 'wall'], ['bakery', 4, '#b8763a', 'hang'],
  ['frozen', 2, '#3a8ec9', 'hang'], ['dairy', 3, '#6a8ad0', 'hang'], ['grocery', 4, '#c0603a', 'hang'],
];
const CHAIN = 8, BH = 16;
for (const [id, chars, col, mount] of SIGNS) {
  const bw = 18 + chars * 8 + 5;                  // 그림 창(14) + 글자(한 글자 8px) + 여백
  const top = mount === 'hang' ? CHAIN : 0;
  const c = new Canvas(bw, BH + top + 1);
  if (mount === 'hang') for (const x of [6, bw - 7]) {
    c.rect(x - 1, 0, 3, 1, '#6c6775');
    for (let y = 1; y < top; y++) c.set(x, y, y % 2 ? '#a8a3b0' : '#6c6775');
  }
  c.rect(2, top + BH, bw - 2, 1, '#2a1f2d40');    // 그림자
  c.rect(0, top, bw, BH, K);
  c.rect(1, top + 1, bw - 2, BH - 2, col);
  c.rect(1, top + 1, bw - 2, 1, shade(col, 70));
  c.rect(1, top + BH - 3, bw - 2, 2, shade(col, -45));
  // 그림 창: 간판 색을 옅게 한 판에 진한 테두리 (그림 12x12 가 들어감)
  c.rect(2, top + 1, 14, 14, shade(col, -55));
  c.rect(3, top + 2, 12, 12, shade(col, 140));
  c.rect(3, top + 2, 12, 1, shade(col, 165));
  if (mount === 'wall') { c.set(bw - 3, top + 3, '#d6d2dc'); c.set(bw - 3, top + BH - 4, '#d6d2dc'); }
  c.save('sign_' + id);
}console.log('mart art done');
