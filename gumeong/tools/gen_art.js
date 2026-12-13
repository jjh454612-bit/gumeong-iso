// 픽셀아트 생성기: node tools/gen_art.js  →  art/*.png
// 각 스프라이트는 문자 지도(한 글자 = 한 픽셀)로 정의되어 있어 직접 고쳐 그릴 수 있습니다.
const zlib = require('zlib');
const fs = require('fs');
const path = require('path');

const OUT = path.join(__dirname, '..', 'art');
fs.mkdirSync(OUT, { recursive: true });

// ---------- PNG 인코더 ----------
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
  blit(src, ox, oy) { for (let y = 0; y < src.h; y++) for (let x = 0; x < src.w; x++) if (src.alpha(x, y)) { const i = (y * src.w + x) * 4, j = ((oy + y) * this.w + ox + x) * 4; for (let k = 0; k < 4; k++) this.px[j + k] = src.px[i + k]; } }
  save(name) {
    const raw = Buffer.alloc((this.w * 4 + 1) * this.h);
    for (let y = 0; y < this.h; y++) Buffer.from(this.px.buffer, y * this.w * 4, this.w * 4).copy(raw, y * (this.w * 4 + 1) + 1);
    const ihdr = Buffer.alloc(13); ihdr.writeUInt32BE(this.w, 0); ihdr.writeUInt32BE(this.h, 4); ihdr[8] = 8; ihdr[9] = 6;
    fs.writeFileSync(path.join(OUT, name + '.png'), Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ihdr), chunk('IDAT', zlib.deflateSync(raw)), chunk('IEND', Buffer.alloc(0))]));
  }
}

// ---------- 팔레트 ----------
const PAL = {
  K: '#2a1f2d', W: '#fff8ec', A: '#a8a3b0', a: '#6c6775', R: '#e0453a', r: '#9e2a2b',
  Y: '#ffd447', y: '#c99a1e', O: '#f08a32', P: '#ff8fb1', p: '#d65f86', B: '#3d6fd9',
  b: '#25438f', L: '#8ecbff', G: '#4fae4f', g: '#2f7a3a', N: '#7a4a2a', n: '#4f2f1c',
  S: '#ffd2a8', s: '#e8a97e', C: '#f3d9a4', M: '#9a62c9',
};
function fromMap(rows, w, h, extra = {}) {
  const c = new Canvas(w, h), pal = { ...PAL, ...extra };
  rows.forEach((row, y) => {
    if (row.length > w) console.warn('row too long', row);
    [...row].forEach((ch, x) => { if (ch !== '.' && pal[ch]) c.set(x, y, pal[ch]); });
  });
  return c;
}
function outline(c, hex = PAL.K) {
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

// ---------- 상품 아이콘 16x16 ----------
const ITEMS = {
  candy: [ // 불량식품
    '................', '.....KKKKKK.....', '....KPPPPPPK....', '....KPWPPPPK....',
    '...KPPPPYPPPK...', '...KPPPYYYPPK...', '...KPPPPYPPPK...', '...KRRRRRRRRK...',
    '...KYWYWYWYWK...', '...KRRRRRRRRK...', '...KPPPPPPPPK...', '...KPPWPPPPPK...',
    '...KPPPPPPPPK...', '....KPPPPPPK....', '.....KKKKKK.....', '................'],
  pen: [ // 볼펜
    '................', '.............KK.', '............KbbK', '...........KBLbK',
    '..........KBLbK.', '.........KBLbK..', '........KBLbK...', '.......KBLbK....',
    '......KWWAK.....', '.....KWWAK......', '....KWWAK.......', '...KAAAK........',
    '...KaaK.........', '..KaK...........', '..KK............', '................'],
  eraser: [ // 지우개
    '................', '................', '................', '................',
    '......KKKKKKKK..', '.....KWWWWWWWK..', '....KWWWWWWWKK..', '...KKKKKKKKKbK..',
    '...KBBBBBBBKbK..', '...KBLLBBBBKbK..', '...KBBBBBBBKK...', '...KWWWWWWWK....',
    '...KKKKKKKKK....', '................', '................', '................'],
  note: [ // 노트
    '................', '...KKKKKKKKKK...', '..KaKGGGGGGGGK..', '..KWKGGGGGGGGK..',
    '..KaKGWWWWWWGK..', '..KWKGWAAAAWGK..', '..KaKGWWWWWWGK..', '..KWKGGGGGGGGK..',
    '..KaKGGGGGGGGK..', '..KWKGGGGGGGGK..', '..KaKGGGGGGGGK..', '..KWKGGGGGGGGK..',
    '..KaKggggggggK..', '...KKKKKKKKKK...', '................', '................'],
  snack: [ // 과자
    '................', '....KKKKKKKK....', '....KaAaAaAK....', '...KOOOOOOOOK...',
    '...KOOWOOOOOK...', '...KOOOOOOOOK...', '...KRRRRRRRRK...', '...KRYYYYYYRK...',
    '...KRRRRRRRRK...', '...KOOOYYOOOK...', '...KOOYNNYOOK...', '...KOOOYYOOOK...',
    '...KOOOOOOOOK...', '....KaAaAaAK....', '....KKKKKKKK....', '................'],
  drink: [ // 음료수
    '................', '.....KKKKKK.....', '....KAAAAAAK....', '....KaAAAAaK....',
    '....KRRRRRRK....', '....KRWRRRRK....', '....KRWWWWRK....', '....KRWRRRRK....',
    '....KRRRRRRK....', '....KRWWWWRK....', '....KRWRRRRK....', '....KRRRRRRK....',
    '....KrrrrrrK....', '....KaAAAAaK....', '.....KKKKKK.....', '................'],
  icecream: [ // 아이스크림
    '................', '.....KKKKKK.....', '....KNNNNNNK....', '....KNCNNNNK....',
    '....KNCNNNNK....', '....KNNNNNnK....', '....KPPPPPPK....', '....KPWPPPPK....',
    '....KPPPPPPK....', '....KPPPPPpK....', '.....KKKKKK.....', '.......KCK......',
    '.......KCK......', '.......KCK......', '.......KK.......', '................'],
  ramen: [ // 라면
    '................', '..KKKKKKKKKKKK..', '..KrRRRRRRRRrK..', '..KRWWRRWWRRRK..',
    '..KRRRRRRRRRRK..', '..KRRYYYYYYRRK..', '..KRYYYYYYYYRK..', '..KRKWWWWWWKRK..',
    '..KRRKWWWWKRRK..', '..KRRRKKKKRRRK..', '..KRRRRRRRRRRK..', '..KrRRRRRRRRrK..',
    '..KKKKKKKKKKKK..', '................', '................', '................'],
};
for (const [id, rows] of Object.entries(ITEMS)) fromMap(rows, 16, 16).save('item_' + id);

// ---------- 편의점 상품 아이콘 16x16 (구멍가게 것과 다르게 새로 그림) ----------
const CV_PAL = { m: '#6b3f99', o: '#c0661c', u: '#3d8ee6', l: '#bfe3ff', h: '#ffc48a', c: '#e8b25a', d: '#b5742e' };
const CV_ITEMS = {
  cvnote: [
    '................',
    '...A.A.A.A.A....',
    '..KAKAKAKAKAKK..',
    '..KMMMMMMMMMMK..',
    '..KMMMMMMMMMMK..',
    '..KMWWWWWWWWMK..',
    '..KMWaaaaaaWMK..',
    '..KMWWWWWWWWMK..',
    '..KMMMMMMMMMMK..',
    '..KMMMMMMMMMMK..',
    '..KMMMMMMMMMMK..',
    '..KMMMMMMMMMMK..',
    '..KMMMMMMMMMMK..',
    '..KmmmmmmmmmmK..',
    '..KKKKKKKKKKKK..',
    '................',
  ],
  energybar: [
    '................',
    '................',
    '................',
    '................',
    '.y............y.',
    'yYKKKKKKKKKKKKYy',
    '.YuuuhhhhhhcccY.',
    'yYullOOOOOOcdcYy',
    '.YullOWWWWOdddY.',
    'yYuuuOOOOOOnnnYy',
    '.YuuuuuuuuunnnY.',
    'yYKKKKKKKKKKKKYy',
    '.y............y.',
    '................',
    '................',
    '................',
  ],
  cvsnack: [
    '................',
    '................',
    '..KKKKKKKKKKKK..',
    '..KRRRRRRRRRRK..',
    '..KRRRRRRRRRRK..',
    '..KYYYYYYYYYYK..',
    '..KYYKKKKYYYYK..',
    '..KYKNCNCKYWWK..',
    '..KYKCNCNKYYYK..',
    '..KYKNCNCKYWWK..',
    '..KYYKKKKYYYYK..',
    '..KYYYYYYYYYYK..',
    '..KyyyyyyyyyyK..',
    '..KKKKKKKKKKKK..',
    '................',
    '................',
  ],
  can: [
    '................',
    '................',
    '.....KKKKKK.....',
    '....KAAaAAAK....',
    '....KKKKKKKK....',
    '....KGWGGGGK....',
    '....KGWGGGgK....',
    '....KWWWWWWK....',
    '....KWLLWLWK....',
    '....KWWWWWWK....',
    '....KGWGGGgK....',
    '....KGWGGGgK....',
    '....KGGGGGgK....',
    '....KKKKKKKK....',
    '.....KAAAAK.....',
    '......KKKK......',
  ],
  bottle: [
    '......KKKK......',
    '.....KBBBBK.....',
    '.....KbbbbK.....',
    '......KLLK......',
    '.....KLWLLK.....',
    '....KLWLLLLK....',
    '....KOWOOOOK....',
    '....KRRRRRRK....',
    '....KRWWWWRK....',
    '....KRRRRRRK....',
    '....KOWOOOOK....',
    '....KOWOOOOK....',
    '....KOOOOOOK....',
    '....KOOOOOoK....',
    '....KKKKKKKK....',
    '................',
  ],
  cupramen: [
    '................',
    '................',
    '..KKKKKKKKKKKK..',
    '..KAWWWWWWWWAK..',
    '..KKKKKKKKKKKK..',
    '..KWWWWWWWWWWK..',
    '..KRRRRRRRRRRK..',
    '...KRWRRRRWRK...',
    '...KRRYYYYRRK...',
    '...KRRRRRRRRK...',
    '...KWWWWWWWWK...',
    '....KWWWWWAK....',
    '....KWWWWWAK....',
    '....KKKKKKKK....',
    '................',
    '................',
  ],
  shampoo: [
    '....KKKKKK......',
    '....KAAAAAK.....',
    '....KKKKAAK.....',
    '.......KAAK.....',
    '......KKKKKK....',
    '......KAaaAK....',
    '.....KPPPPPPK...',
    '....KPWPPPPPPK..',
    '....KPWWWWWWPK..',
    '....KPWMMMMWPK..',
    '....KPWWWWWWPK..',
    '....KPWPPPPPPK..',
    '....KPPPPPPPpK..',
    '....KppppppppK..',
    '....KKKKKKKKKK..',
    '................',
  ],
  frozen: [
    '................',
    '................',
    '..KKKKKKKKKKKK..',
    '..KWLWLLWLLWLK..',
    '..KBBBBBBBBBBK..',
    '..KBBBBWBBBBBK..',
    '..KBBWBWBWBBBK..',
    '..KBBBWWWBBBBK..',
    '..KBWWWWWWWBBK..',
    '..KBBBWWWBBBBK..',
    '..KBBWBWBWBBBK..',
    '..KBBBBWBBBBBK..',
    '..KbbbbbbbbbbK..',
    '..KKKKKKKKKKKK..',
    '................',
    '................',
  ],
};
for (const [id, rows] of Object.entries(CV_ITEMS)) fromMap(rows, 16, 16, CV_PAL).save('item_' + id);
fromMap(ITEMS.pen, 16, 16).save('item_cvpen');   // 편의점 볼펜은 그림만 구멍가게 볼펜과 같다

fromMap([
  '................', '................', '......KKKK......', '.....KaaaaK.....',
  '....KaK..KaK....', '....KaK..KaK....', '...KKKKKKKKKK...', '...KYYYYYYYYK...',
  '...KYyyKKyyYK...', '...KYYYKKYYYK...', '...KYYYKKYYYK...', '...KYYYYYYYYK...',
  '...KyyyyyyyyK...', '...KKKKKKKKKK...', '................', '................'], 16, 16).save('lock');

fromMap(['..KKKK..', '.KYYYYK.', 'KYWYYyYK', 'KYWYYyYK', 'KYYYYyYK', 'KYYYyyYK', '.KyyyyK.', '..KKKK..'], 8, 8).save('coin');

// ---------- 캐릭터 16x24 (머리 모양 x 팔레트, 앞/뒤 모습, 걷기 2프레임) ----------
const HEADS = {
  short: {
    front: ['................', '.....HHHHHH.....', '....HHHHHHHH....', '...HHHHHHHHHH...',
      '...HHSSSSSSHH...', '...HSSSSSSSSH...', '...SSSKSSKSSS...', '...SSSKSSKSSS...',
      '...SPSSSSSSPS...', '....SSSrrSSS....', '.....SSSSSS.....'],
    back: ['................', '.....HHHHHH.....', '....HHHHHHHH....', '...HHHHHHHHHH...',
      '...HHHHHHHHHH...', '...HHHHHHHHHH...', '...HHHHHHHHHH...', '...HHHHHHHHHH...',
      '...SHHHHHHHHS...', '....HHHHHHHH....', '.....SSSSSS.....'],
  },
  long: {
    front: ['................', '.....HHHHHH.....', '....HHHHHHHH....', '...HHHHHHHHHH...',
      '...HHSSSSSSHH...', '..HHSSSSSSSSHH..', '..HSSSKSSKSSSH..', '..HSSSKSSKSSSH..',
      '..HSPSSSSSSPSH..', '..HHSSSrrSSSHH..', '..HH.SSSSSS.HH..'],
    back: ['................', '.....HHHHHH.....', '....HHHHHHHH....', '...HHHHHHHHHH...',
      '...HHHHHHHHHH...', '..HHHHHHHHHHHH..', '..HHHHHHHHHHHH..', '..HHHHHHHHHHHH..',
      '..HHHHHHHHHHHH..', '..HHHHHHHHHHHH..', '..HHHHHHHHHHHH..'],
    torso: { front: ['..HHTTTTTTTTHH..', '..HTTTTTTTTTTH..'], back: ['..HHHHHHHHHHHH..', '...HHHHHHHHHH...'] },
  },
  cap: {
    front: ['................', '.....QQQQQQ.....', '....QQQQWQQQ....', '...QQQQQQQQQQ...',
      '...qqqqqqqqqq...', '...HSSSSSSSSH...', '...SSSKSSKSSS...', '...SSSKSSKSSS...',
      '...SPSSSSSSPS...', '....SSSrrSSS....', '.....SSSSSS.....'],
    back: ['................', '.....QQQQQQ.....', '....QQQQQQQQ....', '...QQQQQQQQQQ...',
      '...QQQQQQQQQQ...', '...HHHHHHHHHH...', '...HHHHHHHHHH...', '...HHHHHHHHHH...',
      '...SHHHHHHHHS...', '....HHHHHHHH....', '.....SSSSSS.....'],
  },
  bald: {
    front: ['................', '.....SSSSSS.....', '....SSSSSSSS....', '...SSSSSSSSSS...',
      '...HSSSSSSSSH...', '...HSSSSSSSSH...', '...HSSKSSKSSH...', '...SSSKSSKSSS...',
      '...SSSSSSSSSS...', '....SHHHHHHS....', '.....SSSSSS.....'],
    back: ['................', '.....SSSSSS.....', '....SSSSSSSS....', '...SSSSSSSSSS...',
      '...HHSSSSSSHH...', '...HHHHHHHHHH...', '...HHHHHHHHHH...', '...HHHHHHHHHH...',
      '...SHHHHHHHHS...', '....HHHHHHHH....', '.....SSSSSS.....'],
  },
};
const TORSO = [
  '....TTTTTTTT....', '...TTTTTTTTTT...', '..STTTTTTTTTTS..', '..STTTTTTTTTTS..',
  '..SSTTTTTTTTSS..', '....TTTTTTTT....', '....UUUUUUUU....', '....UUUUUUUU....'];
const LEGS = [
  ['....UUU..UUU....', '....UUU..UUU....', '....UUU..UUU....', '....KKK..KKK....', '................'],
  ['.....UU..UUU....', '.....UU...UU....', '.....KK...UU....', '..........KK....', '................']];
const PEOPLE = {
  kid: { style: 'cap', pal: { Q: '#e0453a', q: '#9e2a2b', H: '#3a2a20', T: '#ffd447', U: '#3d6fd9' } },
  student: { style: 'short', pal: { H: '#1f1a24', T: '#e8eef7', U: '#2c3550' } },
  worker: { style: 'short', pal: { H: '#5a3a2a', T: '#4fae4f', U: '#6b5a4a' } },
  girl: { style: 'long', pal: { H: '#8a3d1e', T: '#ff8fb1', U: '#9a62c9' } },
  grandpa: { style: 'bald', pal: { H: '#c9c4cf', T: '#8a6a4a', U: '#4f4a5a' } },
  office: { style: 'long', pal: { H: '#1f1a24', T: '#3d4f7a', U: '#2c3550' } },
  courier: { style: 'cap', pal: { Q: '#7a4426', q: '#4f2f1c', H: '#2a1f2d', T: '#e0a050', U: '#4a4250' } },
  staff: { style: 'cap', pal: { Q: '#2f7a3a', q: '#1d4433', H: '#5a3a2a', T: '#4fae4f', U: '#2c3550' } },
};
function person(style, dir, legs) {
  const h = HEADS[style];
  const torso = [...TORSO];
  if (h.torso) { torso[0] = h.torso[dir][0]; torso[1] = h.torso[dir][1]; }
  return [...h[dir], ...torso, ...legs];
}
// 작은 얼굴은 눈을 한 픽셀로 정리하고 머리·옷에 같은 방향의 명암을 준다.
function character(rows, pal, dir, kind) {
  const c = fromMap(rows, 16, 24, pal);
  for (let y = 0; y < rows.length; y++) for (let x = 0; x < 16; x++) {
    const ch = rows[y][x];
    if (!['H', 'T', 'U', 'Q'].includes(ch)) continue;
    const base = parseInt((pal[ch] || PAL[ch] || '#2a1f2d').slice(1), 16);
    const delta = x < 6 && y < 17 ? 18 : (x > 10 ? -16 : 0);
    const rgb = [base >> 16, (base >> 8) & 255, base & 255].map(v => Math.max(0, Math.min(255, v + delta)));
    c.set(x, y, '#' + rgb.map(v => v.toString(16).padStart(2, '0')).join(''));
  }
  if (dir === 'front') {
    for (let x = 0; x < 16; x++) if (rows[6][x] === 'K') c.set(x, 6, pal.S || PAL.S);
    c.set(6, 9, pal.S || PAL.S); c.set(7, 9, pal.s || PAL.s); c.set(8, 9, pal.S || PAL.S);
  }
  // 몸통 두 줄을 줄이고 발 위치를 유지: 큰 머리와 짧은 몸의 비율.
  const cute = new Canvas(16, 24);
  const trim = kind === 'kid' ? 3 : 2;
  for (let y = 0; y < 24; y++) {
    if (y >= 13 && y < 13 + trim) continue;
    const dy = y < 13 ? y + trim : y;
    for (let x = 0; x < 16; x++) if (c.alpha(x, y)) {
      cute.set(x, dy, '#' + c.rgb(x, y).toString(16).padStart(6, '0'));
    }
  }
  if (dir === 'front') {
    cute.set(4, 8 + trim, '#ee9d9a'); cute.set(11, 8 + trim, '#ee9d9a');
  }
  return outline(cute, '#493747');
}
for (const [id, p] of Object.entries(PEOPLE))
  for (const dir of ['front', 'back'])
    for (const f of [0, 1]) {
      let rows = person(p.style, dir, LEGS[f]);
      if (id === 'staff') rows = rows.map((r, y) => (y >= 12 && y <= 16) ? r.slice(0, 5) + r.slice(5, 11).replace(/T/g, 'W') + r.slice(11) : r);
      character(rows, p.pal, dir, id).save(`cust_${id}_${dir}_${f}`);
    }
// ---- 대형마트 코너 직원 (카운터 뒤에 서 있음, 앞모습 2프레임: 가만히 / 손 들고 인사) ----
const CLERKS = {
  meat: { style: 'cap', pal: { Q: '#f4f0ea', q: '#c9c4cf', H: '#3a2a20', T: '#fff8ec', U: '#2c3550', E: '#c8323a' } },
  fish: { style: 'cap', pal: { Q: '#25438f', q: '#182c5e', H: '#1f1a24', T: '#e8eef7', U: '#2c3550', E: '#2f6f9a' } },
  deli: { style: 'cap', pal: { Q: '#2a2630', q: '#141218', H: '#1f1a24', T: '#fff8ec', U: '#2c3550', E: '#36323c' } },
  bake: { style: 'short', pal: { H: '#8a3d1e', T: '#fff8ec', U: '#6b5a4a', E: '#d9a874' } },
};
for (const [id, p] of Object.entries(CLERKS)) for (const f of [0, 1]) {
  let rows = person(p.style, 'front', LEGS[0]);
  rows = rows.map((r, y) => (y >= 12 && y <= 18) ? r.slice(0, 5) + r.slice(5, 11).replace(/[TU]/g, 'E') + r.slice(11) : r);
  const c = character(rows, { ...p.pal }, 'front', 'clerk');
  if (id === 'bake') {   // 높은 요리사 모자
    c.rect(4, 0, 8, 1, '#493747'); c.rect(3, 1, 10, 3, '#493747');
    c.rect(5, 0, 6, 1, '#ffffff'); c.rect(4, 1, 8, 2, '#ffffff'); c.rect(4, 3, 8, 1, '#e8e0d4');
  }
  // 앞치마 끈 + 주머니
  c.set(6, 12, '#493747'); c.set(9, 12, '#493747');
  if (f === 1) {         // 오른손 들고 인사
    c.rect(13, 9, 3, 5, '#493747'); c.rect(14, 10, 1, 3, '#ffd2a8'); c.set(14, 9, '#493747');
    c.set(13, 13, '#493747');
  }
  c.save(`clerk_${id}_${f}`);
}// 옆모습 (오른쪽을 봄, 왼쪽은 게임에서 좌우 반전) — 걷기 2프레임
const SIDE_HEADS = {
  short: ['................', '.....HHHHHH.....', '....HHHHHHHH....', '...HHHHHHHHHH...',
    '...HHHHHHHHSH...', '...HHHHSSSSSS...', '...HHHSSSSSKS...', '...HHHSSSSSKS...',
    '...HHSSSSSSPSS..', '....HSSSSSrSS...', '.....SSSSSS.....'],
  long: ['................', '.....HHHHHH.....', '....HHHHHHHH....', '...HHHHHHHHHH...',
    '..HHHHHHHHHSH...', '..HHHHHSSSSSS...', '..HHHHSSSSSKS...', '..HHHHSSSSSKS...',
    '..HHHHSSSSSPSS..', '..HHHHHSSSrSS...', '..HHHH.SSSSS....'],
  cap: ['................', '.....QQQQQQ.....', '....QQQQWQQQ....', '...QQQQQQQQQQ...',
    '...qqqqqqqqqqqq.', '...HHHHSSSSSS...', '...HHHSSSSSKS...', '...HHHSSSSSKS...',
    '...HHSSSSSSPSS..', '....HSSSSSrSS...', '.....SSSSSS.....'],
  bald: ['................', '.....SSSSSS.....', '....SSSSSSSS....', '...SSSSSSSSSS...',
    '...HSSSSSSSSS...', '...HHSSSSSSSS...', '...HHSSSSSSKS...', '...HHSSSSSSKS...',
    '...HSSSSSSSPSS..', '....SSSSSSrSS...', '.....SSSSSS.....'],
};
const SIDE_TORSO = [
  ['.....TTTTTT.....', '....TTTTTTTT....', '....TTTTTTTT....', '....TTTSTTTT....',
    '....TTTSTTTT....', '.....TTSTTT.....', '.....UUUUUU.....', '.....UUUUUU.....'],
  ['.....TTTTTT.....', '....TTTTTTTT....', '....TTTTTTTTT...', '....TTTTTTTSS...',
    '....TTTTTTT.....', '.....TTTTTT.....', '.....UUUUUU.....', '.....UUUUUU.....']];
const SIDE_LEGS = [
  ['....UUU..UUU....', '...UUU....UUU...', '...UU......UU...', '..KKK......KKK..', '................'],
  ['.....UUUUUU.....', '......UUUU......', '......UUUU......', '......KKKKK.....', '................']];
for (const [id, p] of Object.entries(PEOPLE))
  for (const f of [0, 1]) {
    const torso = [...SIDE_TORSO[f]];
    if (p.style === 'long') { torso[0] = '..HHHTTTTTTT....'; torso[1] = '..HHTTTTTTTT....'; }
    let rows = [...SIDE_HEADS[p.style], ...torso, ...SIDE_LEGS[f]];
    if (id === 'staff') rows = rows.map((r, y) => (y >= 12 && y <= 16) ? r.slice(0, 8) + r.slice(8, 12).replace(/T/g, 'W') + r.slice(12) : r);
    character(rows, p.pal, 'side', id).save(`cust_${id}_side_${f}`);
  }
// ---------- 손님 외형 변형: 손님 종류마다 4명씩 (머리 모양·머리색·피부·옷 색을 바꿈) ----------
// 게임에서는 cust_{종류}{번호}_{방향}_{프레임} 으로 쓰고, 화면에 이미 있는 외형은 피해서 고른다.
const SKINS = [['#ffd2a8', '#e8a97e'], ['#f6c497', '#dc9a6c'], ['#ffdcbc', '#efb48d'], ['#e2a878', '#c2845a']];
const HAIRS = ['#1f1a24', '#3a2a20', '#5a3a2a', '#8a3d1e', '#2a2a3a', '#6b4a2e', '#b8860b'];
const GREYS = ['#c9c4cf', '#e8e4ec', '#a8a3b0', '#8d8291'];
const VARIANTS = {
  kid: { styles: ['cap', 'short', 'long', 'cap'], shirts: ['#4fae4f', '#ff8fb1', '#8ecbff', '#f08a32'], pants: ['#3d6fd9', '#e0453a', '#4f4a5a', '#9a62c9'], caps: ['#3d6fd9', '#f08a32'] },
  student: { styles: ['long', 'short', 'long', 'cap'], shirts: ['#e8eef7', '#c9d6e8', '#ffe9a8', '#e8eef7'], pants: ['#6b2a3a', '#2c3550', '#4f4a5a', '#25438f'], caps: ['#1f1a24'] },
  worker: { styles: ['cap', 'short', 'bald', 'cap'], shirts: ['#3d6fd9', '#f08a32', '#a8a3b0', '#e0453a'], pants: ['#4f4a5a', '#3a2f28', '#25438f', '#6b5a4a'], caps: ['#ffd447', '#e0453a'] },
  girl: { styles: ['long', 'short', 'long', 'long'], shirts: ['#ffd447', '#8ecbff', '#4fae4f', '#fff8ec'], pants: ['#3d6fd9', '#ff8fb1', '#2c3550', '#e0453a'], caps: [] },
  grandpa: { styles: ['short', 'bald', 'cap', 'long'], shirts: ['#4f6a8a', '#7a4a2a', '#2f7a3a', '#9a62c9'], pants: ['#3a2f28', '#4f4a5a', '#6b5a4a', '#2c3550'], caps: ['#7a4426'], grey: true },
  office: { styles: ['short', 'long', 'short', 'long'], shirts: ['#2a2a3a', '#7a4a5a', '#fff8ec', '#4f6a8a'], pants: ['#1f1a24', '#2c3550', '#3a2f28', '#4f4a5a'], caps: [] },
};
const variantInfo = [];
for (const [kind, v] of Object.entries(VARIANTS))
  for (let i = 0; i < 4; i++) {
    const style = v.styles[i];
    const hair = v.grey ? GREYS[i % GREYS.length] : HAIRS[(i * 3 + kind.length) % HAIRS.length];
    const [S, s] = SKINS[(i + kind.length) % SKINS.length];
    const cap = v.caps.length ? v.caps[i % v.caps.length] : '#3d6fd9';
    const capDark = '#' + [1, 3, 5].map(k => Math.max(0, parseInt(cap.slice(k, k + 2), 16) - 60).toString(16).padStart(2, '0')).join('');
    const pal = { S, s, H: hair, T: v.shirts[i], U: v.pants[i], Q: cap, q: capDark };
    const id = `${kind}${i + 1}`;
    for (const dir of ['front', 'back'])
      for (const f of [0, 1]) character(person(style, dir, LEGS[f]), pal, dir, kind).save(`cust_${id}_${dir}_${f}`);
    for (const f of [0, 1]) {
      const torso = [...SIDE_TORSO[f]];
      if (style === 'long') { torso[0] = '..HHHTTTTTTT....'; torso[1] = '..HHTTTTTTTT....'; }
      character([...SIDE_HEADS[style], ...torso, ...SIDE_LEGS[f]], pal, 'side', kind).save(`cust_${id}_side_${f}`);
    }
    variantInfo.push(id);
  }

// 주인 할머니: 쪽진 머리 + 앞치마, 숨쉬기 2프레임
const OWNER = person('short', 'front', LEGS[0]).map((row, y) => {
  if (y === 0) return '.......HH.......';
  if (y >= 13 && y <= 18) { const r = [...row]; for (let x = 5; x <= 10; x++) if (r[x] === 'T' || r[x] === 'U') r[x] = 'W'; return r.join(''); }
  return row;
});
const OWNER_PAL = { H: '#c9c4cf', T: '#9a62c9', U: '#6c4a7a' };
outline(fromMap(OWNER, 16, 24, OWNER_PAL)).save('owner_0');
outline(fromMap(OWNER.map((r, y) => y === 6 || y === 7 ? r.replace(/K/g, 'S') : r).map((r, y) => y === 7 ? r.slice(0, 6) + 'K' + r.slice(7, 9) + 'K' + r.slice(10) : r), 16, 24, OWNER_PAL)).save('owner_1'); // 눈 감음(웃음)

// 고를 수 있는 젊은 사장님: 남자(짧은 머리) · 여자(긴 머리), 할머니와 같은 앞치마
for (const [id, style, pal] of [
  ['man', 'short', { H: '#2a2030', T: '#3d6fd9', U: '#2c3550' }],
  ['woman', 'long', { H: '#5a3a2a', T: '#ff8fb1', U: '#3a3642' }],
]) {
  const m = person(style, 'front', LEGS[0]).map((row, y) => {
    if (y >= 13 && y <= 18) { const r = [...row]; for (let x = 5; x <= 10; x++) if (r[x] === 'T' || r[x] === 'U') r[x] = 'W'; return r.join(''); }
    return row;
  });
  outline(fromMap(m, 16, 24, pal)).save('owner_' + id + '_0');
  // 웃는 얼굴: 할머니와 같은 방법으로 눈을 감긴다
  const smile = m.map((r, y) => y === 6 || y === 7 ? r.replace(/K/g, 'S') : r).map((r, y) => y === 7 ? r.slice(0, 6) + 'K' + r.slice(7, 9) + 'K' + r.slice(10) : r);
  outline(fromMap(smile, 16, 24, pal)).save('owner_' + id + '_1');
}

// 발밑 그림자
const sh = new Canvas(12, 4);
sh.rect(2, 0, 8, 4, '#2a1f2d55'); sh.rect(0, 1, 12, 2, '#2a1f2d55');
sh.save('shadow');

// ---------- 말풍선 / 감정 ----------
fromMap([
  '..KKKKKKKK..', '.KWWWWWWWWK.', 'KWWWWWWWWWWK', 'KWWWWWWWWWWK', 'KWWWWWWWWWWK', 'KWWWWWWWWWWK',
  'KWWWWWWWWWWK', 'KWWWWWWWWWWK', '.KWWWWWWWWK.', '..KKKWKKKK..', '....KWK.....', '....KK......'], 12, 12).save('bubble');
fromMap(['........', '.RR..RR.', 'RWRRRRRR', 'RRRRRRRR', '.RRRRRR.', '..RRRR..', '...RR...', '........'], 8, 8).save('emo_heart');
fromMap(['.R....R.', 'RR....RR', '..R..R..', '........', '........', '..R..R..', 'RR....RR', '.R....R.'], 8, 8).save('emo_angry');
fromMap(['........', '........', '........', 'aa.aa.aa', 'aa.aa.aa', '........', '........', '........'], 8, 8).save('emo_dots');
fromMap(['...LL...', '...LL...', '..LLLL..', '..LLLL..', '.LLLLLL.', '.LWLLLL.', '..LLLL..', '........'], 8, 8).save('emo_sweat');

// ---------- 택배 상자 ----------
const box = new Canvas(12, 10);
box.rect(0, 0, 12, 10, '#2a1f2d'); box.rect(1, 1, 10, 8, '#c98d5a'); box.rect(1, 1, 10, 3, '#a86a3c');
box.rect(5, 1, 2, 8, '#f3d9a4'); box.rect(1, 1, 10, 1, '#e0a870');
box.save('box');

// ---------- 날씨 / UI 아이콘 ----------
// ---------- 날씨 아이콘 20x20 (날짜 칸에 1:1로 표시) ----------
function wxOutline(c, hex) { // 바깥 테두리 (대각선 포함)
  const add = [];
  for (let y = 0; y < c.h; y++) for (let x = 0; x < c.w; x++) {
    if (c.alpha(x, y)) continue;
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) if (c.alpha(x + dx, y + dy)) { add.push([x, y]); break; }
  }
  add.forEach(([x, y]) => c.set(x, y, hex));
}
function wxDisc(c, cx, cy, r, fill) { for (let y = 0; y < c.h; y++) for (let x = 0; x < c.w; x++) if ((x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r) c.set(x, y, fill); }
function wxCloud(c, oy, body, shade, line) {
  const parts = [[5.2, 11.8 + oy, 3.1], [9.8, 8.6 + oy, 4.1], [14.6, 10.6 + oy, 3.1]];
  const inside = (x, y) => y <= 14 + oy && (parts.some(([cx, cy, r]) => (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r) || (y >= 12 + oy && x >= 4 && x <= 16));
  for (let y = 0; y < c.h; y++) for (let x = 0; x < c.w; x++) if (inside(x, y)) c.set(x, y, (y >= 13 + oy || !inside(x, y + 2)) ? shade : body);
  wxOutline(c, line);
  c.set(8, 7 + oy, '#ffffff'); c.set(9, 6 + oy, '#ffffff'); c.set(10, 6 + oy, '#ffffff'); c.set(4, 11 + oy, '#ffffff');   // 윗면 반짝
}
{ // 맑음: 둥근 해 + 햇살 8개
  const c = new Canvas(20, 20);
  const rays = [[9, 0], [10, 0], [9, 1], [10, 1], [9, 18], [10, 18], [9, 19], [10, 19], [0, 9], [0, 10], [1, 9], [1, 10], [18, 9], [18, 10], [19, 9], [19, 10],
    [3, 3], [4, 4], [3, 4], [4, 3], [15, 3], [16, 3], [15, 4], [16, 4], [3, 15], [4, 15], [3, 16], [4, 16], [15, 15], [16, 15], [15, 16], [16, 16]];
  wxDisc(c, 10, 10, 5.6, '#ffd447');
  for (let y = 0; y < 20; y++) for (let x = 0; x < 20; x++) {   // 오른쪽 아래 그늘
    const d = (x + 0.5 - 10) ** 2 + (y + 0.5 - 10) ** 2;
    if (d <= 5.6 * 5.6 && d > 3.6 * 3.6 && x + y > 21) c.set(x, y, '#f5a524');
  }
  c.set(7, 7, '#fff8ec'); c.set(8, 7, '#fff8ec'); c.set(7, 8, '#fff8ec');
  wxOutline(c, '#c0661c');
  rays.forEach(([x, y]) => c.set(x, y, '#ff9f1c'));
  c.save('ev_sun');
}
{ // 흐림: 큰 구름 하나
  const c = new Canvas(20, 20);
  wxCloud(c, 1, '#f1eef5', '#c4bfd0', '#5e5970');
  c.save('ev_cloud');
}
{ // 비: 회색 구름 + 빗방울
  const c = new Canvas(20, 20);
  wxCloud(c, -3, '#e4e0ea', '#b9b3c6', '#4f4a63');
  for (const [x, y] of [[6, 15], [11, 15], [16, 15], [8, 18], [13, 18]]) { c.set(x, y, '#3b82e8'); c.set(x - 1, y + 1, '#3b82e8'); }
  c.save('ev_rain');
}
{ // 눈: 눈송이 (긴 네 갈래 끝에 V자 가지, 짧은 대각선 네 갈래)
  const c = new Canvas(20, 20), C = 10, pts = [];
  for (let i = -8; i <= 8; i++) { pts.push([C + i, C]); pts.push([C, C + i]); }
  for (const s of [-1, 1]) for (const t of [-1, 1]) {
    pts.push([C + t, C + s * 7], [C + 2 * t, C + s * 8]);           // 위아래 끝 V
    pts.push([C + s * 7, C + t], [C + s * 8, C + 2 * t]);           // 좌우 끝 V
    for (let i = 1; i <= 5; i++) pts.push([C + s * i, C + t * i]);   // 대각선
  }
  pts.forEach(([x, y]) => c.set(x, y, '#3f86e8'));
  for (const [x, y] of [[0, -1], [-1, 0], [1, 0], [0, 1]]) c.set(C + x, C + y, '#7fbcff');
  c.set(C, C, '#d8eeff');
  c.save('ev_snow');
}
fromMap(['....K.....', '...KK.....', '.KKWK..K..', '.KWWK.K.K.', '.KWWK.K.K.', '.KKWK..K..', '...KK.....', '....K.....', '..........', '..........'], 10, 10, { W: '#fff3dc', K: '#fff3dc' }).save('spk_on');
fromMap(['....K.....', '...KK.....', '.KKWK.....', '.KWWK.K.K.', '.KWWK..K..', '.KKWK.K.K.', '...KK.....', '....K.....', '..........', '..........'], 10, 10, { W: '#8d8291', K: '#8d8291' }).save('spk_off');

// ---------- 계산대 위 계산 도구 4단계 (16x13) ----------
const regs = [];
{ // 0: 주판
  const r = new Canvas(16, 13);
  r.rect(1, 5, 14, 8, '#5a3418'); r.rect(2, 6, 12, 6, '#c98d5a');
  for (let y = 7; y < 12; y += 2) { r.rect(2, y, 12, 1, '#7a4426'); for (let x = 3; x < 13; x += 3) r.rect(x, y, 2, 1, y === 9 ? '#e0453a' : '#2a1f2d'); }
  regs.push(r);
}
{ // 1: 계산기
  const r = new Canvas(16, 13);
  r.rect(3, 1, 11, 12, '#2a1f2d'); r.rect(4, 2, 9, 10, '#6c6775'); r.rect(5, 3, 7, 3, '#9fd89a');
  for (let y = 7; y < 12; y += 2) for (let x = 5; x < 12; x += 2) r.set(x, y, '#fff8ec');
  r.set(11, 11, '#f08a32');
  regs.push(r);
}
{ // 2: 금전등록기
  const r = new Canvas(16, 13);
  r.rect(1, 0, 14, 13, '#2a1f2d'); r.rect(2, 1, 12, 5, '#c9c4cf'); r.rect(2, 6, 12, 6, '#a8a3b0'); r.rect(3, 2, 7, 3, '#5fd18a');
  for (let x = 3; x < 13; x += 2) { r.set(x, 7, '#fff8ec'); r.set(x, 9, '#fff8ec'); }
  r.rect(2, 11, 12, 1, '#6c6775');
  regs.push(r);
}
{ // 3: 금전등록기 + 바코드 스캐너
  const r = new Canvas(16, 13);
  r.blit(regs[2], 0, 0);
  r.rect(0, 3, 15, 0, '#000000');
  regs.push(r);
}
regs.forEach((r, i) => r.save('reg_' + i));
{ // 3단계: 등록기 옆 스캐너 (별도 스프라이트)
  const s = new Canvas(8, 10);
  s.rect(1, 0, 6, 4, '#2a1f2d'); s.rect(2, 1, 4, 2, '#3d3a44'); s.rect(2, 2, 4, 1, '#e0453a');
  s.rect(3, 4, 3, 6, '#2a1f2d'); s.rect(4, 4, 1, 5, '#6c6775');
  s.save('scanner');
}

// ---------- 매장 전체 배경 180x276 (화면에선 2배 = 360x552) ----------
// y 0~206: 가게 안, 206~232: 인도, 232~276: 차도
const ST_W = 180, ST_H = 276;
const FRONT_Y = 198, WALK_Y0 = 206, CURB_Y = 232;
const st = new Canvas(ST_W, ST_H);
// 바닥 타일 12x12
for (let y = 22; y < FRONT_Y; y++) for (let x = 4; x < 176; x++) {
  const tx = Math.floor((x - 4) / 12), ty = Math.floor((y - 22) / 12), lx = (x - 4) % 12, ly = (y - 22) % 12;
  let col = (tx + ty) % 2 ? '#d8c9aa' : '#dfd1b4';
  if (lx === 11 || ly === 11) col = '#ccbea1';
  else if (lx === 0 || ly === 0) col = (tx + ty) % 2 ? '#ddcfb0' : '#e4d7bc';
  st.set(x, y, col);
}
// 뒷벽 (벽면이 보임)
st.rect(0, 0, ST_W, 22, '#f3e2b8');
for (let x = 0; x < ST_W; x += 6) st.rect(x, 3, 2, 15, '#ead39f');
st.rect(0, 0, ST_W, 3, '#5a3418'); st.rect(0, 3, ST_W, 1, '#7a4426');
st.rect(0, 18, ST_W, 4, '#9a5f34'); st.rect(0, 18, ST_W, 1, '#7a4426');
st.rect(4, 22, 172, 2, '#a8987a');
// 창문 + 포스터 + 시계
st.rect(66, 4, 34, 14, '#7a4426'); st.rect(68, 6, 30, 10, '#bfe6ff'); st.rect(68, 6, 30, 3, '#d8f0ff');
st.rect(82, 6, 2, 10, '#7a4426');
st.set(70, 8, '#ffffff'); st.set(71, 9, '#ffffff'); st.set(87, 8, '#ffffff'); st.set(88, 9, '#ffffff');
st.rect(104, 4, 12, 14, '#2a1f2d'); st.rect(105, 5, 10, 12, '#ff8fb1'); st.rect(107, 7, 6, 4, '#fff8ec'); st.rect(107, 13, 6, 1, '#d65f86');
st.rect(118, 6, 5, 5, '#2a1f2d'); st.rect(119, 7, 3, 3, '#fff8ec'); st.set(120, 8, '#2a1f2d');
// 옆벽
st.rect(0, 0, 4, WALK_Y0, '#7a4426'); st.rect(176, 0, 4, WALK_Y0, '#7a4426');
st.rect(3, 22, 1, FRONT_Y - 22, '#a86a3c'); st.rect(176, 22, 1, FRONT_Y - 22, '#a86a3c');
// 앞벽 (위에서 본 두께 + 앞면) + 문
st.rect(0, FRONT_Y, ST_W, 3, '#a86a3c'); st.rect(0, FRONT_Y + 3, ST_W, 5, '#7a4426');
for (let x = 2; x < ST_W; x += 8) st.rect(x, FRONT_Y + 3, 1, 5, '#5a3418');
// 앞면 창 두 개 (가게 안이 비치는 유리)
for (const wx of [18, 128]) { st.rect(wx, FRONT_Y + 3, 34, 5, '#2a1f2d'); st.rect(wx + 1, FRONT_Y + 4, 32, 3, '#9fd0f0'); st.rect(wx + 2, FRONT_Y + 4, 6, 1, '#e2f4ff'); }
for (let y = FRONT_Y; y < WALK_Y0; y++) for (let x = 76; x < 104; x++) st.set(x, y, y < FRONT_Y + 3 ? '#b9ad94' : '#d6c9a6');
st.rect(74, FRONT_Y - 2, 2, 10, '#5a3418'); st.rect(104, FRONT_Y - 2, 2, 10, '#5a3418');
st.rect(78, FRONT_Y - 12, 24, 10, '#8a3d3d'); st.rect(79, FRONT_Y - 11, 22, 8, '#a84a4a');    // 발매트
for (let x = 81; x < 100; x += 3) st.rect(x, FRONT_Y - 10, 1, 6, '#8a3d3d');
// 인도 (보도블록)
for (let y = WALK_Y0; y < CURB_Y; y++) for (let x = 0; x < ST_W; x++) {
  const row = Math.floor((y - WALK_Y0) / 6), lx = (x + (row % 2) * 5) % 10, ly = (y - WALK_Y0) % 6;
  let col = (row + Math.floor((x + (row % 2) * 5) / 10)) % 3 === 0 ? '#c4b8a6' : '#cfc4b2';
  if (lx === 0 || ly === 0) col = '#a89c8a';
  st.set(x, y, col);
}
st.rect(0, WALK_Y0, ST_W, 1, '#8a7e6c');                                    // 건물 아래 그늘
// 차양 (문 위, 빨강/흰 줄무늬)
for (let x = 70; x < 110; x++) for (let y = WALK_Y0; y < WALK_Y0 + 5; y++) st.set(x, y, Math.floor((x - 70) / 4) % 2 ? '#fff8ec' : '#e0453a');
for (let x = 70; x < 110; x += 4) st.set(x + 1, WALK_Y0 + 5, '#e0453a');
// 연석
st.rect(0, CURB_Y, ST_W, 2, '#e8e0d0'); st.rect(0, CURB_Y + 2, ST_W, 1, '#7a7468');
// 차도 (아스팔트)
for (let y = CURB_Y + 3; y < ST_H; y++) for (let x = 0; x < ST_W; x++) st.set(x, y, ((x * 11 + y * 7) % 23 === 0) ? '#565262' : '#4a4652');
for (let x = 4; x < ST_W; x += 18) st.rect(x, 256, 10, 2, '#e8d890');       // 가운데 점선
st.rect(0, 274, ST_W, 2, '#3a3642');
// 횡단보도 (오른쪽)
for (let y = CURB_Y + 5; y < ST_H - 2; y += 5) st.rect(146, y, 22, 3, '#d8d4cc');
// 하수구 뚜껑
st.rect(30, CURB_Y + 4, 8, 4, '#2a2630'); for (let x = 31; x < 38; x += 2) st.rect(x, CURB_Y + 5, 1, 2, '#6c6775');
// 장식: 화분 + 우유 상자 (가게 안 아래쪽)
st.rect(160, 178, 12, 10, '#2a1f2d'); st.rect(161, 179, 10, 8, '#c0603a'); st.rect(161, 179, 10, 2, '#e0804a');
[[162, 170], [165, 167], [168, 170], [163, 174], [167, 173], [160, 173], [170, 174], [165, 171]].forEach(([x, y]) => { st.rect(x, y, 3, 3, '#4fae4f'); st.set(x, y + 2, '#2f7a3a'); });
st.rect(8, 182, 14, 12, '#2a1f2d'); st.rect(9, 183, 12, 4, '#3d6fd9'); st.rect(9, 187, 12, 6, '#25438f');
st.save('store');

// ---------- 매대(진열대) 스프라이트 ----------
{ // 가운데 테이블 32x20
  const t = new Canvas(32, 20);
  t.rect(0, 0, 32, 19, '#2a1f2d');
  t.rect(1, 1, 30, 12, '#d39a63'); t.rect(1, 1, 30, 1, '#f0c08a');
  for (let x = 4; x < 30; x += 7) t.rect(x, 3, 1, 9, '#c58a55');
  t.rect(1, 13, 30, 5, '#9a5f34'); t.rect(1, 13, 30, 1, '#7a4426');
  t.rect(2, 19, 3, 1, '#2a1f2d'); t.rect(27, 19, 3, 1, '#2a1f2d');
  t.rect(28, 2, 3, 16, '#7a4426');
  t.rect(1, 2, 27, 1, '#e6b680');
  for (const x of [3, 12, 21]) {
    t.rect(x, 4, 8, 8, '#9a5f34');
    t.rect(x + 1, 4, 6, 7, '#c98d5a');
    t.rect(x, 12, 8, 2, '#f0c08a');
    t.rect(x + 2, 14, 4, 2, '#fff8ec');
  }
  t.save('fx_table');
}
{ // 벽 선반 18x34 (왼쪽 벽에 붙음, 오른쪽이 앞)
  const s = new Canvas(18, 34);
  s.rect(0, 0, 18, 34, '#2a1f2d');
  s.rect(1, 1, 16, 32, '#7a4426');
  s.rect(2, 2, 11, 30, '#c98d5a');
  for (const y of [11, 21, 31]) {
    s.rect(2, y, 11, 2, '#9a5f34');
    s.rect(2, y, 11, 1, '#f0c08a');
    s.rect(6, y + 1, 3, 1, '#fff8ec');
  }
  s.rect(13, 1, 4, 32, '#a86a3c'); s.rect(16, 1, 1, 32, '#d39a63');
  s.save('fx_shelf_l');
  const r = new Canvas(18, 34);
  for (let y = 0; y < 34; y++) for (let x = 0; x < 18; x++) if (s.alpha(x, y)) { const i = (y * 18 + x) * 4, j = (y * 18 + (17 - x)) * 4; for (let k = 0; k < 4; k++) r.px[j + k] = s.px[i + k]; }
  r.save('fx_shelf_r');
}
{ // 음료 냉장고 24x32 (뒷벽)
  const f = new Canvas(24, 32);
  f.rect(0, 0, 24, 32, '#2a1f2d');
  f.rect(1, 1, 22, 30, '#e8eef7'); f.rect(1, 1, 22, 2, '#c9d6e8');
  f.rect(2, 4, 19, 23, '#8ecbff'); f.rect(2, 4, 19, 3, '#bfe6ff');
  for (const y of [11, 19]) f.rect(2, y, 19, 1, '#c9d6e8');
  f.rect(21, 10, 1, 10, '#a8a3b0');
  f.rect(1, 28, 22, 3, '#a8b6cc');
  f.save('fx_fridge');
}
{ // 아이스크림 냉동고 28x22 (위에서 본 유리 뚜껑)
  const fz = new Canvas(28, 22);
  fz.rect(0, 0, 28, 22, '#2a1f2d');
  fz.rect(1, 1, 26, 12, '#e8eef7');
  fz.rect(3, 3, 22, 8, '#8ecbff'); fz.rect(3, 3, 22, 2, '#bfe6ff');
  fz.rect(1, 13, 26, 8, '#c9d6e8'); fz.rect(1, 13, 26, 1, '#a8b6cc');
  fz.rect(4, 15, 20, 4, '#3d6fd9'); fz.rect(5, 16, 18, 2, '#8ecbff');
  fz.save('fx_freezer');
}
{ // 계산대 44x26 (윗면 + 앞면)
  const c = new Canvas(44, 26);
  c.rect(0, 0, 44, 26, '#2a1f2d');
  c.rect(1, 1, 42, 12, '#d39a63'); c.rect(1, 1, 42, 1, '#f0c08a');
  c.rect(1, 13, 42, 12, '#9a5f34'); c.rect(1, 13, 42, 1, '#7a4426');
  c.rect(3, 15, 18, 8, '#7a4426'); c.rect(23, 15, 18, 8, '#7a4426');
  c.rect(4, 16, 16, 6, '#a86a3c'); c.rect(24, 16, 16, 6, '#a86a3c');
  c.rect(4, 3, 8, 6, '#fff8ec'); c.rect(4, 3, 8, 1, '#e8eef7'); c.rect(6, 5, 5, 1, '#a8a3b0');
  c.save('fx_counter');
}

// ---------- 밤 창문 덮개 (창 유리 30x10) ----------
const wn = new Canvas(30, 10);
wn.rect(0, 0, 30, 10, '#1d2350'); wn.rect(0, 7, 30, 3, '#2a3170');
[[2, 2], [6, 5], [11, 1], [19, 4], [26, 2], [23, 6]].forEach(([x, y]) => wn.set(x, y, '#fff8ec'));
wn.rect(24, 1, 3, 3, '#fff3b0'); wn.set(24, 1, '#1d2350');
wn.rect(14, 0, 2, 10, '#7a4426');
wn.save('window_night');

// ---------- 앱 아이콘 64x64 ----------
const icon = new Canvas(64, 64);
icon.rect(0, 0, 64, 64, '#2f6b4f'); icon.rect(2, 2, 60, 60, '#f3e2b8');
for (let x = 2; x < 62; x++) icon.rect(x, 2, 1, 8, Math.floor(x / 6) % 2 ? '#fff8ec' : '#e0453a');
const snack = fromMap(ITEMS.snack, 16, 16);
for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) if (snack.alpha(x, y)) icon.rect(x * 3 + 8, y * 3 + 12, 3, 3, '#' + snack.rgb(x, y).toString(16).padStart(6, '0'));
icon.save('icon');



// ---------- 택배 트럭 56x34 (오른쪽을 보고 달림, 3/4 시점) ----------
{
  const t = new Canvas(56, 34);
  // 짐칸 (윗면 + 옆면)
  t.rect(0, 0, 38, 27, '#2a1f2d');
  t.rect(1, 1, 36, 8, '#f3f0e8'); t.rect(1, 1, 36, 1, '#ffffff');
  t.rect(1, 9, 36, 17, '#e8e2d4'); t.rect(1, 9, 36, 1, '#c9c0ae');
  t.rect(4, 13, 30, 7, '#e0a050'); t.rect(4, 13, 30, 1, '#f0c070');          // 회사 띠
  t.rect(8, 15, 6, 3, '#fff8ec'); t.rect(16, 15, 14, 1, '#7a4426'); t.rect(16, 17, 10, 1, '#7a4426');
  t.rect(1, 23, 36, 3, '#a8a090');
  // 운전석
  t.rect(37, 6, 18, 21, '#2a1f2d');
  t.rect(38, 7, 16, 5, '#5f8fd9'); t.rect(38, 7, 16, 1, '#8ab0f0');
  t.rect(38, 12, 16, 14, '#3d6fd9'); t.rect(44, 13, 9, 6, '#bfe6ff'); t.rect(44, 13, 9, 2, '#e2f4ff');
  t.rect(38, 23, 16, 3, '#25438f'); t.rect(52, 20, 2, 3, '#ffd447');
  // 바퀴
  for (const wx of [6, 42]) { t.rect(wx, 24, 9, 9, '#2a1f2d'); t.rect(wx + 1, 25, 7, 7, '#3d3a44'); t.rect(wx + 3, 27, 3, 3, '#a8a3b0'); }
  t.save('truck');
}
// ---------- 메뉴 아이콘 (원본 16x16 → 2배로 저장) ----------
function scale2(src) {
  const d = new Canvas(src.w * 2, src.h * 2);
  for (let y = 0; y < src.h; y++) for (let x = 0; x < src.w; x++) {
    const i = (y * src.w + x) * 4;
    for (const [dx, dy] of [[0, 0], [1, 0], [0, 1], [1, 1]]) { const j = ((y * 2 + dy) * d.w + x * 2 + dx) * 4; for (let k = 0; k < 4; k++) d.px[j + k] = src.px[i + k]; }
  }
  return d;
}
{ // 발주: 클립보드 체크리스트
  const m = new Canvas(16, 16);
  m.rect(2, 2, 12, 13, '#a86a3c'); m.rect(3, 3, 10, 11, '#fff8ec');
  m.rect(5, 1, 6, 3, '#a8a3b0'); m.rect(6, 1, 4, 1, '#e8eef7');
  for (const [y, col] of [[5, '#4fae4f'], [8, '#4fae4f'], [11, '#e0453a']]) { m.rect(4, y, 2, 2, col); m.rect(7, y, 5, 1, '#a8a3b0'); m.rect(7, y + 1, 3, 1, '#d6d2dc'); }
  scale2(outline(m)).save('mi_order');
}
{ // 확장: 가게 건물 + 초록 위 화살표
  const m = new Canvas(16, 16);
  m.rect(1, 7, 11, 8, '#fff3dc'); m.rect(1, 14, 11, 1, '#d6c9a6');
  for (let x = 0; x < 13; x++) m.rect(x, 5, 1, 3, Math.floor(x / 2) % 2 ? '#fff8ec' : '#e0453a');
  m.rect(5, 10, 3, 5, '#7a4426'); m.rect(2, 9, 2, 3, '#8ecbff'); m.rect(9, 9, 2, 3, '#8ecbff');
  m.rect(12, 2, 2, 6, '#4fae4f'); m.rect(11, 3, 4, 1, '#4fae4f'); m.rect(10, 4, 6, 1, '#4fae4f'); m.set(12, 1, '#4fae4f'); m.set(13, 1, '#4fae4f');
  scale2(outline(m)).save('mi_upgrade');
}
{ // 기록: 막대그래프
  const m = new Canvas(16, 16);
  m.rect(1, 2, 14, 13, '#fff8ec');
  m.rect(3, 9, 3, 5, '#3d6fd9'); m.rect(3, 9, 3, 1, '#8ecbff');
  m.rect(7, 6, 3, 8, '#4fae4f'); m.rect(7, 6, 3, 1, '#8fdc8f');
  m.rect(11, 3, 3, 11, '#ffd447'); m.rect(11, 3, 3, 1, '#fff3b0');
  m.rect(2, 14, 13, 1, '#6c6775');
  scale2(outline(m)).save('mi_stats');
}
{ // 평점: 노란 별
  const m = new Canvas(16, 16);
  const P = []; for (let k = 0; k < 10; k++) { const a = -Math.PI / 2 + k * Math.PI / 5, r = k % 2 ? 3.2 : 7.4; P.push([7.5 + r * Math.cos(a), 8.3 + r * Math.sin(a)]); }
  const inside = (x, y) => { let c = false; for (let i = 0, j = P.length - 1; i < P.length; j = i++) { const [xi, yi] = P[i], [xj, yj] = P[j]; if ((yi > y) !== (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) c = !c; } return c; };
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) if (inside(x + 0.5, y + 0.5)) m.set(x, y, y < 8 ? '#ffd447' : '#f0b020');
  m.set(6, 5, '#fff3b0'); m.set(6, 6, '#fff3b0'); m.set(5, 7, '#fff3b0');
  scale2(outline(m)).save('mi_review');
}
{ // 랜덤 이름: 주사위 두 개 겹침
  const m = new Canvas(16, 16);
  const die = (x, y, pips) => { m.rect(x, y, 9, 9, '#fff8ec'); m.rect(x, y + 8, 9, 1, '#d6c9a6'); m.rect(x + 8, y, 1, 9, '#d6c9a6'); for (const [px, py] of pips) m.set(x + px, y + py, '#e0453a'); };
  die(1, 1, [[2, 2], [4, 4], [6, 6]]);
  m.rect(6, 6, 10, 10, '#2a1f2d');                       // 뒤 주사위와 앞 주사위 사이 테두리
  die(7, 7, [[2, 2], [6, 2], [4, 4], [2, 6], [6, 6]]);
  scale2(outline(m)).save('mi_dice');
}
{ // 화살표 (오른쪽). 왼쪽은 뒤집어서 쓴다
  const m = new Canvas(10, 14);
  for (let i = 0; i < 7; i++) m.rect(2 + i, 1 + i, 1, 13 - 2 * i - 0, '#ffd447');
  for (let i = 0; i < 6; i++) m.set(2 + i, 1 + i, '#fff3b0');
  m.rect(2, 1, 1, 12, '#fff3b0');
  scale2(outline(m)).save('mi_arrow');
}
{ // 설정: 톱니바퀴 12x12
  const m = new Canvas(12, 12);
  for (let y = 0; y < 12; y++) for (let x = 0; x < 12; x++) {
    const dx = x - 5.5, dy = y - 5.5, r = Math.hypot(dx, dy), a = Math.atan2(dy, dx);
    const tooth = Math.cos(a * 8) > 0.2;
    if (r <= 3.6 || (r <= 5.4 && tooth)) m.set(x, y, r < 1.8 ? '#00000000' : (r <= 2.6 ? '#a8a3b0' : '#e8eef7'));
  }
  scale2(outline(m, '#23306b')).save('mi_settings');
}
// ---------- 말풍선 꼬리 8x6 (흰 바탕 + 남색 테두리, 위쪽은 풍선과 겹침) ----------
{
  const t = new Canvas(6, 3);
  const rows = ['NWWWWN', '.NWWN.', '..NN..'];
  rows.forEach((r, y) => [...r].forEach((ch, x) => { if (ch === 'N') t.set(x, y, '#23306b'); else if (ch === 'W') t.set(x, y, '#ffffff'); }));
  t.save('talk_tail');
}
// ---------- 홍보 아이콘 ----------
{ // 메뉴: 확성기
  const m = new Canvas(16, 16);
  m.rect(1, 6, 3, 5, '#a8a3b0'); m.rect(1, 6, 3, 1, '#e8eef7');
  m.rect(4, 5, 2, 7, '#e0453a'); m.rect(6, 4, 2, 9, '#e0453a'); m.rect(8, 3, 2, 11, '#e0453a'); m.rect(10, 2, 2, 13, '#e0453a');
  m.rect(4, 5, 8, 1, '#ff7a6a');
  m.rect(12, 2, 1, 13, '#fff8ec');
  m.rect(3, 11, 2, 3, '#6c6775');
  m.set(14, 5, '#ffd447'); m.set(15, 4, '#ffd447'); m.set(14, 8, '#ffd447'); m.set(15, 8, '#ffd447'); m.set(14, 11, '#ffd447'); m.set(15, 12, '#ffd447');
  scale2(outline(m)).save('mi_ad');
}
{ // 전단지
  const m = new Canvas(16, 16);
  m.rect(3, 1, 10, 14, '#fff8ec'); m.rect(3, 1, 10, 4, '#ffd447');
  m.rect(5, 2, 6, 2, '#e0453a'); m.rect(5, 7, 6, 1, '#a8a3b0'); m.rect(5, 9, 6, 1, '#a8a3b0'); m.rect(5, 11, 4, 1, '#a8a3b0');
  m.rect(10, 11, 2, 2, '#ff8fb1');
  outline(m).save('ad_flyer');
}
{ // 라디오
  const m = new Canvas(16, 16);
  m.rect(1, 5, 14, 9, '#c0603a'); m.rect(1, 5, 14, 1, '#e0804a');
  m.rect(3, 7, 5, 5, '#4f2f1c'); for (let y = 8; y < 12; y += 2) for (let x = 4; x < 8; x += 2) m.set(x, y, '#a86a3c');
  m.rect(9, 7, 4, 2, '#ffd447'); m.rect(10, 10, 2, 2, '#e8eef7');
  m.rect(10, 1, 1, 4, '#6c6775'); m.set(11, 1, '#6c6775');
  outline(m).save('ad_radio');
}
{ // SNS (휴대폰 + 하트)
  const m = new Canvas(16, 16);
  m.rect(4, 1, 8, 14, '#3d3a44'); m.rect(5, 3, 6, 9, '#8ecbff'); m.rect(7, 13, 2, 1, '#a8a3b0');
  m.rect(6, 5, 2, 2, '#ff5a7a'); m.rect(8, 5, 2, 2, '#ff5a7a'); m.rect(6, 7, 4, 1, '#ff5a7a'); m.rect(7, 8, 2, 1, '#ff5a7a');
  m.rect(6, 10, 4, 1, '#fff8ec');
  outline(m).save('ad_sns');
}
{ // TV
  const m = new Canvas(16, 16);
  m.rect(1, 3, 14, 10, '#3d3a44'); m.rect(2, 4, 10, 8, '#4fae4f'); m.rect(2, 4, 10, 2, '#8fdc8f');
  m.rect(4, 7, 3, 3, '#ffd447'); m.rect(13, 5, 1, 1, '#e0453a'); m.rect(13, 8, 1, 1, '#a8a3b0');
  m.rect(4, 13, 2, 2, '#3d3a44'); m.rect(10, 13, 2, 2, '#3d3a44');
  m.set(5, 1, '#6c6775'); m.set(6, 2, '#6c6775'); m.set(10, 1, '#6c6775'); m.set(9, 2, '#6c6775');
  outline(m).save('ad_tv');
}
console.log('done →', OUT);

// 편의점 상품: 원본과 같은 16x16, 팔레트 및 1픽셀 윤곽선.
for (const id of ['riceball', 'lunchbox', 'sandwich', 'umbrella', 'battery', 'household']) {
  const c = new Canvas(id === 'umbrella' ? 6 : 16, id === 'umbrella' ? 30 : 16);
  if (id === 'riceball' || id === 'sandwich') {
    for (let y = 2; y < 13; y++) {
      const half = Math.floor((y - 2) / 2);
      c.rect(7 - half, y, half * 2 + 1, 1, PAL.W);
    }
    if (id === 'riceball') { c.rect(5, 9, 5, 5, PAL.K); c.rect(6, 10, 3, 2, PAL.G); }
    else { c.rect(4, 9, 7, 1, PAL.G); c.rect(3, 11, 9, 1, PAL.R); c.rect(2, 13, 11, 1, PAL.Y); }
  } else if (id === 'lunchbox') {
    c.rect(1, 3, 14, 10, PAL.K); c.rect(2, 4, 12, 8, PAL.W);
    c.rect(3, 5, 5, 6, PAL.C); c.rect(4, 5, 3, 5, PAL.W);
    c.rect(9, 5, 4, 3, PAL.N); c.rect(9, 9, 2, 2, PAL.G); c.rect(12, 9, 1, 2, PAL.R);
  } else if (id === 'umbrella') {
    c.rect(2, 1, 1, 3, PAL.A);
    c.rect(1, 4, 3, 19, PAL.B);
    c.rect(1, 5, 1, 17, PAL.L);
    c.rect(1, 15, 3, 2, PAL.b);
    c.rect(2, 23, 1, 5, PAL.A);
    c.rect(2, 27, 3, 1, PAL.N);
    c.rect(4, 24, 1, 3, PAL.N);
  } else if (id === 'battery') {
    for (const x of [3, 9]) { c.rect(x + 1, 2, 2, 1, PAL.A); c.rect(x, 3, 4, 10, PAL.B); c.rect(x, 3, 4, 3, PAL.Y); c.rect(x + 1, 7, 2, 1, PAL.W); c.set(x + 2, 6, PAL.W); }
  } else {
    c.rect(2, 7, 9, 7, PAL.L); c.rect(3, 6, 7, 2, PAL.W); c.rect(5, 3, 3, 4, PAL.W);
    c.rect(4, 10, 5, 2, PAL.W); c.rect(11, 6, 3, 8, PAL.P); c.rect(11, 4, 3, 2, PAL.W);
  }
  outline(c).save('item_' + id);
}

