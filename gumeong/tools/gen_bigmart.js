// 대형마트 그림 생성기: node tools/gen_bigmart.js → art/*.png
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
function disc(c, cx, cy, r, col) { for (let y = -r; y <= r; y++) for (let x = -r; x <= r; x++) if (x * x + y * y <= r * r + r * 0.6) c.set(cx + x, cy + y, col); }
function shade(hex, d) {
  const v = parseInt(hex.slice(1), 16);
  return '#' + [v >> 16, (v >> 8) & 255, v & 255].map(x => Math.max(0, Math.min(255, x + d)).toString(16).padStart(2, '0')).join('');
}
function ell(c, cx, cy, rx, ry, col) { for (let y = Math.floor(cy - ry); y <= cy + ry; y++) for (let x = Math.floor(cx - rx); x <= cx + rx; x++) if (((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1) c.set(x, y, col); }

// ================= 대형마트 매장 420x600 =================
// y 0~22 뒷벽, 22~446 매장, 446~458 앞벽(자동문 196~224), 458~528 주차장, 528~552 인도, 552~600 차도
const MW = 420, MH = 600, FRONT = 446, PARK0 = 458, WALK0 = 528, CURB = 552;
const st = new Canvas(MW, MH);
const ZONES = [
  [4, 22, 122, 80, '#f6e3e1', '#efd6d3'],      // 정육
  [122, 22, 282, 80, '#e1eef8', '#d4e5f2'],    // 수산
  [282, 22, 416, 80, '#f7ecd8', '#f0e2c8'],    // 델리
  [4, 80, 266, 140, '#e3eef6', '#d8e6f0'],     // 냉장·냉동 줄
  [284, 92, 416, 176, '#f5e8d4', '#ecdcc4'],   // 베이커리
  [4, 334, 148, 446, '#e4f1dc', '#d8e9cf'],    // 야채·과일
];
for (let y = 22; y < FRONT; y++) for (let x = 4; x < MW - 4; x++) {
  const tx = Math.floor((x - 4) / 12), ty = Math.floor((y - 22) / 12), lx = (x - 4) % 12, ly = (y - 22) % 12;
  let a = '#eee9dc', b = '#e6e0d2';
  for (const z of ZONES) if (x >= z[0] && x < z[2] && y >= z[1] && y < z[3]) { a = z[4]; b = z[5]; }
  let col = (tx + ty) % 2 ? b : a;
  if (lx === 11 || ly === 11) col = '#d6d0c2';
  st.set(x, y, col);
}
// 뒷벽: 초록 띠 + 노란 줄 (대형마트 느낌)
st.rect(0, 0, MW, 22, '#fff8ec');
st.rect(0, 0, MW, 3, '#14543a'); st.rect(0, 17, MW, 5, '#1f7a4f'); st.rect(0, 19, MW, 1, '#ffd447');
for (let x = 4; x < MW; x += 10) st.rect(x, 4, 1, 12, '#f0e8d8');
st.rect(4, 22, MW - 8, 2, '#c9c0ae');
// 옆벽
st.rect(0, 0, 4, PARK0, '#2f4a3e'); st.rect(MW - 4, 0, 4, PARK0, '#2f4a3e');
st.rect(3, 22, 1, FRONT - 22, '#4f7a62'); st.rect(MW - 4, 22, 1, FRONT - 22, '#4f7a62');
// 앞벽 + 유리창 + 자동문
st.rect(0, FRONT, MW, 3, '#4f7a62'); st.rect(0, FRONT + 3, MW, 9, '#2f4a3e');
for (const wx of [12, 66, 120, 252, 306, 360]) { st.rect(wx, FRONT + 4, 46, 7, K); st.rect(wx + 1, FRONT + 5, 44, 5, '#9fd0f0'); st.rect(wx + 3, FRONT + 5, 9, 1, '#e2f4ff'); }
for (let y = FRONT; y < PARK0; y++) for (let x = 194; x < 226; x++) st.set(x, y, y < FRONT + 3 ? '#c9c4cf' : '#e8eef7');
st.rect(192, FRONT - 2, 2, 14, '#14543a'); st.rect(226, FRONT - 2, 2, 14, '#14543a');
st.rect(196, FRONT - 14, 28, 12, '#3d4f7a'); st.rect(197, FRONT - 13, 26, 10, '#5f7aa8');
for (let x = 199; x < 222; x += 3) st.rect(x, FRONT - 12, 1, 8, '#3d4f7a');
// 화분 (문 양옆 안쪽)
for (const px of [160, 402]) {
  st.rect(px, FRONT - 16, 12, 10, K); st.rect(px + 1, FRONT - 15, 10, 8, '#c0603a'); st.rect(px + 1, FRONT - 15, 10, 2, '#e0804a');
  [[2, -8], [5, -11], [8, -8], [3, -4], [7, -5], [0, -5], [10, -4], [5, -7]].forEach(([dx, dy]) => { st.rect(px + dx, FRONT - 16 + dy, 3, 3, '#4fae4f'); st.set(px + dx, FRONT - 14 + dy, '#2f7a3a'); });
}
// 주차장: 아스팔트 + 주차칸 흰 줄 + 가운데 횡단보도
for (let y = PARK0; y < WALK0; y++) for (let x = 0; x < MW; x++) st.set(x, y, ((x * 13 + y * 7) % 29 === 0) ? '#6a6672' : '#5c5866');
st.rect(0, PARK0, MW, 2, '#46424e');
const STALLS = [8, 38, 68, 98, 128, 158, 232, 262, 292, 322, 352, 382];
for (const sx of STALLS) {
  st.rect(sx, PARK0 + 6, 1, 56, '#e8e4dc'); st.rect(sx + 30, PARK0 + 6, 1, 56, '#e8e4dc');
  st.rect(sx + 8, PARK0 + 9, 14, 2, '#a8a3b0');          // 바퀴 멈춤턱
}
for (let y = PARK0 + 4; y < WALK0 - 2; y += 6) st.rect(196, y, 28, 3, '#e8e4dc');   // 횡단보도
st.rect(0, WALK0 - 2, MW, 2, '#e8e0d0');
// 인도
for (let y = WALK0; y < CURB; y++) for (let x = 0; x < MW; x++) {
  const row = Math.floor((y - WALK0) / 6), lx = (x + (row % 2) * 5) % 10, ly = (y - WALK0) % 6;
  let col = (row + Math.floor((x + (row % 2) * 5) / 10)) % 3 === 0 ? '#c4b8a6' : '#cfc4b2';
  if (lx === 0 || ly === 0) col = '#a89c8a';
  st.set(x, y, col);
}
// 카트 보관대
st.rect(150, WALK0 + 4, 36, 12, '#a8a3b0'); st.rect(151, WALK0 + 5, 34, 10, '#d6d2dc');
for (let x = 153; x < 184; x += 4) st.rect(x, WALK0 + 6, 2, 8, '#8d8291');
// 연석 + 차도
st.rect(0, CURB, MW, 2, '#e8e0d0'); st.rect(0, CURB + 2, MW, 1, '#7a7468');
for (let y = CURB + 3; y < MH; y++) for (let x = 0; x < MW; x++) st.set(x, y, ((x * 11 + y * 7) % 23 === 0) ? '#565262' : '#4a4652');
for (let x = 4; x < MW; x += 18) st.rect(x, 576, 10, 2, '#e8d890');
st.rect(0, MH - 2, MW, 2, '#3a3642');
for (let y = CURB + 5; y < MH - 2; y += 5) st.rect(330, y, 24, 3, '#d8d4cc');
st.save('store_big');

// 주차장 공사 전: 흙바닥 + 공사 가림막 (횡단보도 길은 열려 있음)
{
  const c = new Canvas(MW, 70);
  for (let y = 0; y < 70; y++) for (let x = 0; x < MW; x++) {
    if (x >= 192 && x < 228) continue;
    c.set(x, y, ((x * 7 + y * 13) % 17 === 0) ? '#a08060' : ((x * 3 + y * 5) % 11 === 0 ? '#c8aa82' : '#b89a72'));
  }
  for (const [x0, x1] of [[0, 192], [228, MW]]) for (const yy of [4, 58]) {
    for (let x = x0; x < x1; x++) { c.set(x, yy, K); c.set(x, yy + 7, K); for (let y = yy + 1; y < yy + 7; y++) c.set(x, y, Math.floor((x + y) / 4) % 2 ? '#ffd447' : '#2a1f2d'); }
    for (let x = x0 + 4; x < x1 - 2; x += 24) c.rect(x, yy + 8, 2, 4, '#6c6775');
  }
  for (const [x, y] of [[40, 28], [120, 36], [290, 30], [360, 38]]) {          // 고깔
    c.rect(x - 1, y - 6, 3, 1, '#f08a32'); c.rect(x - 2, y - 5, 5, 2, '#fff8ec'); c.rect(x - 3, y - 3, 7, 2, '#f08a32'); c.rect(x - 4, y - 1, 9, 2, K);
  }
  c.save('lot_closed');
}

// 주차된 차: 위에서 비스듬히 내려다본 모습 24x36 (앞이 매장 쪽 위, 아래로 트렁크와 뒷면이 살짝 보임)
const CARS = ['#eef0f4', '#d8453a', '#3d6fd9', '#3a3642', '#b8bcc6', '#4fae4f'];
CARS.forEach((col, i) => {
  const c = new Canvas(24, 36);
  const hi = shade(col, 36), lo = shade(col, -40), lo2 = shade(col, -70);
  const G1 = '#36506e', G2 = '#5a7ea8', G3 = '#a8cce8', T = '#1e1b24';
  // 바퀴 (차체 옆으로 살짝 튀어나옴)
  for (const y of [5, 24]) { c.rect(0, y, 2, 6, T); c.rect(22, y, 2, 6, T); }
  // 차체 (앞뒤 모서리는 둥글게)
  c.rect(3, 0, 18, 33, col); c.rect(2, 1, 20, 31, col);
  c.rect(2, 1, 2, 31, hi); c.rect(20, 1, 2, 31, lo);                 // 왼쪽 밝게, 오른쪽 어둡게
  c.rect(3, 0, 18, 1, lo); c.rect(5, 1, 3, 1, '#fff3b0'); c.rect(16, 1, 3, 1, '#fff3b0');   // 앞 범퍼 + 전조등
  c.rect(6, 3, 12, 1, hi);                                           // 보닛 선
  // 앞유리 (사다리꼴)
  c.rect(5, 7, 14, 1, G1); c.rect(4, 8, 16, 3, G2); c.rect(5, 8, 5, 1, G3); c.rect(5, 9, 3, 1, G3);
  c.rect(1, 9, 1, 2, lo); c.rect(22, 9, 1, 2, lo);                   // 사이드미러
  // 지붕
  c.rect(5, 11, 14, 10, col); c.rect(6, 12, 9, 1, hi); c.rect(6, 13, 2, 6, hi); c.rect(17, 12, 1, 8, lo);
  c.rect(4, 11, 1, 10, G1); c.rect(19, 11, 1, 10, G1);               // 옆 유리 띠
  // 뒷유리
  c.rect(4, 21, 16, 3, G2); c.rect(5, 21, 4, 1, G3); c.rect(5, 24, 14, 1, G1);
  // 트렁크
  c.rect(4, 25, 16, 3, col); c.rect(5, 25, 10, 1, hi);
  // 뒷면 (비스듬히 보이는 면): 미등 + 번호판 + 범퍼
  c.rect(2, 28, 20, 4, lo); c.rect(2, 28, 4, 2, '#e0453a'); c.rect(18, 28, 4, 2, '#e0453a'); c.set(3, 28, '#ff9a8a'); c.set(19, 28, '#ff9a8a');
  c.rect(9, 29, 6, 2, '#fff8ec'); c.rect(10, 30, 4, 1, '#3a3642');
  c.rect(3, 32, 18, 1, lo2);
  c.rect(3, 33, 3, 2, T); c.rect(18, 33, 3, 2, T);                   // 뒷바퀴 아래쪽
  outline(c).save('car_' + i);
});

// ================= 대면 카운터 32x24 (뒤에 직원이 섬) =================
{ // 장보기 카트: 옆모습(16x12, 손잡이 왼쪽) · 앞모습 · 뒷모습(12x11)
  const W = '#5a6a8a', L = '#c8d4e8', H = '#e0453a', T = '#2a2a33';
  const s = new Canvas(16, 12);
  s.rect(0, 0, 2, 1, H); s.rect(1, 1, 1, 4, W);                       // 빨간 손잡이 + 기둥
  s.rect(2, 1, 14, 1, W); s.rect(3, 6, 12, 1, W);                     // 바구니 윗테·아랫테
  for (let y = 2; y < 6; y++) for (let x = 2 + (y - 1) / 2 | 0; x < 16 - (y > 3 ? 1 : 0); x++) s.set(x, y, (x + y) % 2 ? L : '#9fb0cc');
  s.rect(15, 1, 1, 5, W); s.rect(2, 2, 1, 2, W);
  s.rect(3, 8, 12, 1, W); s.rect(4, 7, 1, 1, W); s.rect(13, 7, 1, 1, W);  // 아래 받침
  s.rect(3, 10, 2, 2, T); s.rect(12, 10, 2, 2, T); s.rect(4, 9, 1, 1, W); s.rect(13, 9, 1, 1, W);
  s.save('cart_side');
  const f = new Canvas(12, 11);
  f.rect(0, 0, 12, 1, W);
  for (let y = 1; y < 6; y++) for (let x = (y > 3 ? 1 : 0); x < (y > 3 ? 11 : 12); x++) f.set(x, y, (x + y) % 2 ? L : '#9fb0cc');
  f.rect(0, 1, 1, 3, W); f.rect(11, 1, 1, 3, W); f.rect(1, 6, 10, 1, W);
  f.rect(2, 7, 1, 2, W); f.rect(9, 7, 1, 2, W); f.rect(1, 8, 10, 1, W);
  f.rect(1, 9, 2, 2, T); f.rect(9, 9, 2, 2, T);
  f.save('cart_front');
  const b = new Canvas(12, 11);
  for (let y = 1; y < 6; y++) for (let x = (y > 3 ? 1 : 0); x < (y > 3 ? 11 : 12); x++) b.set(x, y, (x + y) % 2 ? L : '#9fb0cc');
  b.rect(0, 1, 1, 3, W); b.rect(11, 1, 1, 3, W); b.rect(1, 6, 10, 1, W);
  b.rect(0, 0, 12, 1, H); b.rect(1, 0, 10, 1, '#ff6a5a');             // 손잡이가 앞에 보인다
  b.rect(2, 7, 1, 2, W); b.rect(9, 7, 1, 2, W); b.rect(1, 8, 10, 1, W);
  b.rect(1, 9, 2, 2, T); b.rect(9, 9, 2, 2, T);
  b.save('cart_back');
}
{ // 셀프 계산대: 회색 기둥 + 위쪽 화면 + 스캐너 받침 + 봉투 걸이 (정면, 16x26)
  const m = new Canvas(16, 26);
  m.rect(4, 10, 8, 16, K); m.rect(5, 11, 6, 14, '#b8bcc8'); m.rect(5, 11, 1, 14, '#dfe3ec'); m.rect(10, 11, 1, 14, '#8a8e9c');
  m.rect(5, 22, 6, 3, '#6c7080');
  // 화면 (기둥 위, 살짝 큰 판)
  m.rect(2, 0, 12, 9, K); m.rect(3, 1, 10, 7, '#2f8fb0'); m.rect(3, 1, 10, 1, '#7fd4ec');
  m.rect(4, 3, 5, 1, '#e8f8ff'); m.rect(4, 5, 7, 1, '#9fe0f0'); m.rect(9, 6, 3, 1, '#ffd447');
  m.rect(6, 9, 4, 1, K);
  // 스캐너 받침 (앞으로 튀어나온 판) + 빨간 불
  m.rect(0, 12, 16, 4, K); m.rect(1, 13, 14, 2, '#e8eaf0'); m.rect(1, 13, 14, 1, '#ffffff');
  m.rect(6, 13, 4, 1, '#3a3e4a'); m.set(7, 13, '#ff4a4a'); m.set(8, 13, '#ff8a8a');
  // 카드 단말 + 영수증 구멍
  m.rect(11, 17, 3, 4, K); m.set(12, 18, '#5fd18a'); m.rect(6, 18, 4, 1, '#3a3e4a');
  m.save('fx_kiosk');
}
{ // 수산: 얼음 깔린 진열대
  const m = new Canvas(32, 24);
  m.rect(0, 0, 32, 24, K);
  m.rect(1, 1, 30, 5, '#cfe8f7'); m.rect(1, 1, 30, 1, '#ffffff'); m.rect(4, 2, 10, 1, '#ffffff');
  m.rect(1, 6, 30, 11, '#bcd9ee');
  for (let y = 7; y < 16; y++) for (let x = 2; x < 30; x++) m.set(x, y, (x * 5 + y * 3) % 7 === 0 ? '#ffffff' : '#e6f3fb');
  m.rect(1, 17, 30, 6, '#25438f'); m.rect(1, 17, 30, 1, '#5f8fd9');
  for (let x = 2; x < 30; x++) m.set(x, 20 + (Math.floor(x / 3) % 2), '#8ecbff');
  m.save('fx_fish');
}
{ // 델리: 검은 몸체 + 따뜻한 조명 유리 진열대 (반찬 트레이)
  const m = new Canvas(32, 24);
  m.rect(0, 0, 32, 24, K);
  m.rect(1, 1, 30, 5, '#d6dde6'); m.rect(1, 1, 30, 1, '#ffffff'); m.rect(3, 2, 12, 1, '#ffffff');
  m.rect(1, 6, 30, 11, '#5a4a3a'); m.rect(2, 7, 28, 9, '#fff0d4');
  m.rect(2, 11, 28, 1, '#c9a878');
  m.rect(1, 17, 30, 6, '#36323c'); m.rect(1, 17, 30, 1, '#6c6775');
  m.rect(3, 19, 26, 2, '#ffd447'); m.rect(3, 19, 26, 1, '#fff3a0');
  m.save('fx_deli');
}
{ // 베이커리: 나무 받침 + 유리 케이스
  const m = new Canvas(32, 24);
  m.rect(0, 0, 32, 24, K);
  m.rect(1, 1, 30, 5, '#e8eef7'); m.rect(1, 1, 30, 1, '#ffffff'); m.rect(3, 2, 10, 1, '#ffffff');
  m.rect(1, 6, 30, 11, '#c9a878'); m.rect(2, 7, 28, 9, '#fbeedb');
  m.rect(2, 11, 28, 1, '#c9a878');
  m.rect(1, 17, 30, 6, '#8a5a2a'); m.rect(1, 17, 30, 1, '#c98d5a');
  for (const x of [4, 12, 20, 28]) m.rect(x, 18, 1, 5, '#6b4220');
  m.save('fx_bakery');
}

// ================= 새 상품 아이콘 16x16 (18개) =================
const IC = {};
{ const c = new Canvas(16, 16);  // 고등어
  ell(c, 7.5, 8, 5.8, 3, '#5a7ea8'); ell(c, 7.5, 9.5, 5.2, 1.6, '#e8eef7');
  for (const x of [3, 5, 7, 9]) c.set(x, 6, '#2c3550'), c.set(x + 1, 7, '#2c3550');
  c.rect(13, 6, 1, 5, '#5a7ea8'); c.rect(14, 5, 1, 2, '#5a7ea8'); c.rect(14, 10, 1, 2, '#5a7ea8');
  c.set(3, 8, K); c.set(2, 8, '#ffffff'); IC.mackerel = c; }
{ const c = new Canvas(16, 16);  // 새우
  for (let t = 0; t < 14; t++) { const a = t / 13 * Math.PI * 1.15; const x = 8 + Math.cos(a + 1.2) * 5, y = 8 - Math.sin(a + 1.2) * 5; disc(c, Math.round(x), Math.round(y), t < 10 ? 2 : 1, t % 3 ? '#ff8a5a' : '#ffb08a'); }
  c.set(6, 4, K); c.rect(2, 2, 1, 3, '#e0453a'); c.rect(3, 1, 1, 2, '#e0453a'); IC.shrimp = c; }
{ const c = new Canvas(16, 16);  // 오징어
  ell(c, 8, 5, 3.5, 4.5, '#f4d4cc'); c.rect(5, 0, 6, 2, '#f4d4cc'); c.rect(4, 1, 1, 2, '#f4d4cc'); c.rect(11, 1, 1, 2, '#f4d4cc');
  for (const x of [5, 7, 9, 11]) c.rect(x, 9, 1, 6, '#f0c0b8');
  c.rect(6, 10, 1, 4, '#f0c0b8'); c.rect(10, 10, 1, 4, '#f0c0b8');
  c.set(6, 7, K); c.set(10, 7, K); c.rect(7, 3, 2, 1, '#ffffff'); IC.squid = c; }
{ const c = new Canvas(16, 16);  // 연어 (블록)
  c.rect(2, 4, 12, 9, '#f08a5a'); c.rect(2, 4, 12, 2, '#ffb08a');
  for (const x of [4, 7, 10, 13]) for (let y = 6; y < 13; y++) c.set(x - Math.floor((y - 6) / 3), y, '#ffe0cc');
  c.rect(2, 12, 12, 1, '#b8603a'); IC.salmon = c; }
{ const c = new Canvas(16, 16);  // 초밥 두 개
  c.rect(1, 11, 14, 3, '#b8803a'); c.rect(1, 11, 14, 1, '#d9a874');
  for (const [x, col] of [[2, '#f08a5a'], [9, '#d8323a']]) { c.rect(x, 7, 6, 4, '#ffffff'); c.rect(x - 1, 5, 7, 3, col); c.rect(x, 5, 3, 1, shade(col, 60)); }
  IC.sushi = c; }
{ const c = new Canvas(16, 16);  // 치킨 상자
  c.rect(3, 8, 10, 7, '#e0453a'); for (const x of [5, 9]) c.rect(x, 8, 2, 7, '#fff8ec');
  for (const [x, y] of [[5, 6], [9, 5], [7, 4], [11, 7], [4, 8]]) { disc(c, x, y, 2, '#e8a050'); c.set(x - 1, y - 1, '#ffd080'); c.set(x + 1, y, '#c07830'); }
  IC.friedchicken = c; }
{ const c = new Canvas(16, 16);  // 반찬 통
  c.rect(1, 4, 14, 10, '#e8eef7'); c.rect(1, 4, 14, 2, '#ffffff');
  c.rect(2, 7, 5, 6, '#4fae4f'); c.rect(8, 7, 6, 3, '#e0453a'); c.rect(8, 10, 6, 3, '#f0c070');
  c.set(3, 8, '#8fd08a'); c.set(5, 10, '#2f7a3a'); c.set(10, 8, '#ff8a7a'); IC.sidedish = c; }
{ const c = new Canvas(16, 16);  // 식빵
  ell(c, 8, 6, 6, 4, '#c98d5a'); c.rect(2, 6, 12, 8, '#c98d5a'); ell(c, 8, 6.5, 5, 3, '#f6dcae'); c.rect(3, 6, 10, 7, '#f6dcae');
  c.rect(3, 3, 4, 1, '#e0a870'); IC.bread = c; }
{ const c = new Canvas(16, 16);  // 딸기 케이크
  c.rect(2, 6, 12, 8, '#fff8ec'); c.rect(2, 9, 12, 2, '#f0c070'); c.rect(2, 13, 12, 1, '#e8dcc4');
  for (const x of [3, 7, 11]) { c.rect(x, 4, 2, 2, '#e0453a'); c.set(x, 3, '#4fae4f'); c.set(x + 1, 3, '#4fae4f'); }
  c.rect(2, 6, 12, 1, '#ffffff'); IC.cake = c; }
{ const c = new Canvas(16, 16);  // 크루아상
  for (let t = 0; t < 12; t++) { const a = Math.PI * (0.1 + t / 11 * 0.8); const x = 8 - Math.cos(a) * 6, y = 12 - Math.sin(a) * 6; const r = t > 3 && t < 8 ? 3 : 2; disc(c, Math.round(x), Math.round(y), r, '#e8a050'); }
  for (const x of [5, 8, 11]) for (let y = 5; y < 10; y++) c.set(x, y, '#b8702a');
  c.rect(6, 6, 2, 1, '#ffd080'); IC.croissant = c; }
{ const c = new Canvas(16, 16);  // 냉동만두 봉지
  c.rect(2, 2, 12, 12, '#3d6fd9'); c.rect(2, 2, 12, 2, '#8ecbff'); c.rect(2, 12, 12, 2, '#25438f');
  for (let y = 0; y < 5; y++) { const w = Math.round(Math.sqrt(25 - y * y) * 1.6); c.rect(8 - w / 2, 11 - y, w, 1, '#fff8ec'); }
  for (const x of [5, 7, 9, 11]) c.set(x, 8 - (x === 7 || x === 9 ? 1 : 0), '#d8ccb4');
  c.rect(4, 11, 8, 1, '#e8dcc4');
  c.set(12, 4, '#ffffff'); IC.dumpling = c; }
{ const c = new Canvas(16, 16);  // 냉동피자
  disc(c, 8, 8, 6, '#e8a050'); disc(c, 8, 8, 5, '#ffd447'); disc(c, 8, 8, 4, '#f0b030');
  for (const [x, y] of [[6, 6], [10, 7], [7, 10], [10, 10], [8, 8]]) { c.set(x, y, '#c8323a'); c.set(x + 1, y, '#c8323a'); }
  c.set(5, 9, '#4fae4f'); c.set(11, 5, '#4fae4f'); IC.pizza = c; }
{ const c = new Canvas(16, 16);  // 계란 판
  c.rect(1, 8, 14, 6, '#c9b090'); c.rect(1, 8, 14, 1, '#e0c8a8');
  for (const x of [3.5, 8, 12.5]) { ell(c, x, 6.5, 2, 2.6, '#f6e0c4'); c.set(Math.floor(x) - 1, 5, '#ffffff'); }
  for (const x of [1, 6, 10, 15]) c.rect(x, 8, 1, 2, '#a88a68');
  IC.egg = c; }
{ const c = new Canvas(16, 16);  // 치즈
  for (let y = 0; y < 9; y++) c.rect(2 + Math.floor(y * 0.6), 4 + y, 12 - Math.floor(y * 0.6), 1, '#ffd447');
  c.rect(2, 4, 12, 1, '#fff3a0'); c.rect(2, 12, 12, 1, '#c99a1e');
  for (const [x, y] of [[8, 7], [11, 9], [6, 10]]) disc(c, x, y, 1, '#e0b030'); IC.cheese = c; }
{ const c = new Canvas(16, 16);  // 요거트
  c.rect(3, 3, 10, 2, '#e8eef7'); c.rect(4, 5, 8, 9, '#ffffff'); c.rect(4, 7, 8, 4, '#ff8fb1');
  c.rect(6, 8, 4, 2, '#ffffff'); c.rect(4, 5, 1, 9, '#e8eef7'); c.rect(3, 3, 10, 1, '#ffffff'); IC.yogurt = c; }
{ const c = new Canvas(16, 16);  // 참치캔
  c.rect(2, 5, 12, 8, '#3d6fd9'); ell(c, 8, 5, 6, 2, '#c9ccd4'); ell(c, 8, 5, 4.5, 1.2, '#e8eaf0');
  c.rect(2, 12, 12, 1, '#8d8291'); c.rect(4, 8, 8, 3, '#fff8ec'); c.rect(5, 9, 5, 1, '#5a7ea8'); c.set(10, 9, '#5a7ea8'); IC.tuna = c; }
{ const c = new Canvas(16, 16);  // 커피 (유리병)
  c.rect(5, 1, 6, 2, '#c8323a'); c.rect(4, 3, 8, 11, '#5a3420'); c.rect(4, 3, 2, 11, '#7a4a2a');
  c.rect(4, 7, 8, 4, '#fff0d4'); c.rect(6, 8, 4, 2, '#8a5a2a'); IC.coffee = c; }
{ const c = new Canvas(16, 16);  // 시리얼 상자
  c.rect(3, 1, 10, 14, '#e0453a'); c.rect(3, 1, 10, 2, '#ffd447'); c.rect(11, 1, 2, 14, '#b8323a');
  ell(c, 7, 10, 3.5, 2.2, '#ffffff'); for (const [x, y] of [[5, 9], [7, 8], [9, 9], [6, 10]]) c.set(x, y, '#f0a030');
  c.rect(4, 4, 6, 2, '#fff8ec'); IC.cereal = c; }
for (const [id, c] of Object.entries(IC)) outline(c).save('item_' + id);
console.log('big mart art done');