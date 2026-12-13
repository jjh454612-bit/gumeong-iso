const zlib = require('zlib');
const fs = require('fs');
const path = require('path');

const OUT = path.join(__dirname, '..', 'art_hd','mall');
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
const K = '#482628';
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

const W='#fff5de',R='#e55354',Y='#ffcc58',P='#ffabb1',G='#509868',B='#4876ab',V='#9364af',T='#ed9448'
function ell(c,x,y,w,h,col){
 for(let j=-h;j<h;j++)for(let i=-w;i<w;i++)if(((i+.5)/w)**2+((j+.5)/h)**2<=1)c.set(x+i,y+j,col)
}
let c
const r=(...a)=>c.rect(...a), d=(...a)=>disc(c,...a), e=(...a)=>ell(c,...a)
function block(x,y,w,h,col){
 r(x,y,w,h,shade(col,-43));r(x,y,w-2,h-2,col);r(x+1,y+1,w-4,1,shade(col,45))
}
for(let i=0;i<12;i++){
 c=new Canvas(32,32)
 switch(i){
 case 0: // strawberry shortcake
 e(16,25,14,4,'#abcbcf'); e(16,24,14,3,W)
 block(5,12,22,13,Y);r(5,16,22,5,W);r(6,17,20,2,R)
 e(16,12,11,4,W);for(let x of [8,15,22]){d(x,10,3,R);r(x-1,8,2,1,P);r(x-1,6,3,2,G)}break
 case 1:
 d(24,17,6,K);d(24,17,5,W);d(24,17,3,K);e(15,26,13,3,B);block(4,10,20,15,'#88c7aa');e(14,10,10,4,W);e(14,10,8,3,'#925443');d(12,10,2,W);d(16,10,2,W);r(13,11,3,2,W);r(7,16,2,5,W);break
 case 2:
 block(2,6,28,21,'#994646');r(4,8,24,17,K)
 for(let x of [8,16,24])for(let y of [12,21]){e(x,y,4,4,W);e(x,y-1,4,3,y===12?T:R);r(x-2,y-3,1,4,P);r(x+1,y-3,1,4,W)}break
 case 3:
 for(let y of [21,15,9]){block(3,y,26,6,y===15?Y:'#653838');r(6,y+2,20,1,W)}
 e(16,8,13,5,'#864232');for(let x of [9,16,23]){d(x,6,3,R);r(x-1,4,2,1,P)}break
 case 4:
 for(let j=0;j<3;j++){block(3+j,21-j*7,24,7,[B,R,G][j]);r(8+j,23-j*7,18,3,W)}r(19,8,3,8,Y);break
 case 5:
 for(let x of [9,22]) d(x,8,4,'#985138')
 e(16,21,8,8,T);e(16,12,10,8,'#e4a360');for(let x of [11,20])r(x,10,2,3,K)
 e(16,15,4,3,W);r(15,13,2,2,K);r(10,19,12,4,R);for(let x of [8,23])d(x,25,4,T);break
 case 6:
 for(let x of [8,15,22]){r(x,11,2,14,G);r(x-3,16,4,3,G)}
 for(let [x,y,z] of [[7,12,P],[23,11,R],[15,7,Y],[15,15,R]]){d(x,y,5,z);d(x,y,2,W)}
 for(let y=19;y<29;y++)r(y-14,y,60-y*2, W); r(9,23,14,3,B);break
 case 7:
 block(5,4,22,25,'#374260');d(15,16,9,K);d(15,16,7,B);d(15,16,5,K);d(13,14,2,W);r(8,6,6,2,Y);break
 case 8:
 r(11,3,10,6,W);r(5,6,22,7,B);r(10,7,12,12,B);for(let y=16;y<28;y++)r(10-(y-16>>1),y,12+2*(y-16>>1),y%4?B:'#779bcd');r(9,14,14,3,Y);r(14,6,4,5,W);break
 case 9:
 block(10,3,12,8,Y);r(13,6,6,4,W);block(7,10,18,5,K);block(4,15,24,14,P);r(8,17,16,9,W);d(16,21,4,V);r(7,16,2,8,W);break
 case 10:
 d(16,12,9,K);d(16,12,7,Y);d(16,12,5,W);block(3,11,26,17,'#ad4b3e');block(3,11,26,9,R);r(14,17,5,6,Y);r(15,18,3,2,W);break
 case 11:
 d(16,19,10,'#bd782e');d(16,18,9,Y);d(16,18,6,K);d(16,18,5,W)
 for(let y=0;y<11;y++){let w=y<4?6+y:10-y;r(16-w,3+y,2*w+1,1,B);r(16-w,3+y,w+1,1,'#72e5f5')}r(12,5,8,2,W)
 }
 outline(c).save('item'+i)
}
for(const dir of ['front','side','back']) for(let f=0;f<2;f++){
 c=new Canvas(30,36)
 const side=dir==='side', back=dir==='back', fur='#ed9047'
 e(7,27,6,5,fur);r(1,25,4,4,W)
 for(let x of [10,18])r(x,30+(f===(x===10?0:1)?1:0),4,4,'#883d2c')
 e(15,27,9,7,'#245452');r(8,25,14,6,'#347d75')
 if(!back){r(14,24,4,6,W);r(12,24,8,2,R);r(15,28,2,2,Y)}
 for(let x of [6,21])r(x,25,3,5,fur)
 for(let j=0;j<10;j++)for(let x of [4,24]){r(x-(j>>1)+1,3+j,j+1,1,fur);if(j>3&&!back)r(x-(j>>1)+3,3+j,j-3,1,P)}
 e(15,16,13,9,fur);e(15,13,11,6,'#ffa852')
 if(!back){
 for(let x of side?[21]:[9,20]){r(x,15,2,3,K);r(x-1,19,4,2,P)}
 e(side?23:15,21,side?5:8,3,W);r(side?26:14,19,3,2,K);r(side?26:15,21,1,1,K)
 }
 r(side?10:8,6,14,4,'#245452');r(side?10:8,5,14,2,'#469686');r(side?15:7,9,15,2,K);r(side?20:14,7,3,2,Y)
 outline(c).save('fox_'+dir+f)
}
