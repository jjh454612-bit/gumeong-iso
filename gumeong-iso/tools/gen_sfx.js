// 효과음 + 칩튠 BGM 합성기: node tools/gen_sfx.js  →  audio/*.wav
// 외부 음원 없이 파형을 직접 계산해서 만듭니다.
const fs = require('fs');
const path = require('path');
const OUT = path.join(__dirname, '..', 'audio');
fs.mkdirSync(OUT, { recursive: true });
const SR = 22050;

function writeWav(name, samples) {
  let peak = 0; for (const s of samples) peak = Math.max(peak, Math.abs(s));
  const gain = peak > 0.9 ? 0.9 / peak : 1;
  const data = Buffer.alloc(samples.length * 2);
  samples.forEach((s, i) => data.writeInt16LE(Math.round(Math.max(-1, Math.min(1, s * gain)) * 32767), i * 2));
  const h = Buffer.alloc(44);
  h.write('RIFF', 0); h.writeUInt32LE(36 + data.length, 4); h.write('WAVE', 8);
  h.write('fmt ', 12); h.writeUInt32LE(16, 16); h.writeUInt16LE(1, 20); h.writeUInt16LE(1, 22);
  h.writeUInt32LE(SR, 24); h.writeUInt32LE(SR * 2, 28); h.writeUInt16LE(2, 32); h.writeUInt16LE(16, 34);
  h.write('data', 36); h.writeUInt32LE(data.length, 40);
  fs.writeFileSync(path.join(OUT, name + '.wav'), Buffer.concat([h, data]));
}
const buf = (sec) => new Float32Array(Math.ceil(sec * SR));
const midi = (n) => 440 * Math.pow(2, (n - 69) / 12);
const osc = {
  sine: (p) => Math.sin(2 * Math.PI * p),
  square: (p, duty = 0.5) => ((p % 1) < duty ? 1 : -1),
  tri: (p) => 1 - 4 * Math.abs((p % 1) - 0.5),
  noise: () => Math.random() * 2 - 1,
};
// 한 음 추가: 시작(초), 길이, 주파수(또는 함수), 파형, 볼륨, 감쇠
function tone(b, start, dur, freq, wave = 'square', vol = 0.3, opts = {}) {
  const { decay = 0, attack = 0.004, release = 0.02, duty = 0.5, vib = 0 } = opts;
  const s0 = Math.floor(start * SR), n = Math.floor(dur * SR);
  let ph = 0;
  for (let i = 0; i < n && s0 + i < b.length; i++) {
    const t = i / SR;
    const f = (typeof freq === 'function' ? freq(t) : freq) * (1 + vib * Math.sin(2 * Math.PI * 6 * t));
    ph += f / SR;
    let env = Math.min(1, t / attack) * Math.min(1, (dur - t) / release);
    if (decay) env *= Math.exp(-t / decay);
    const v = wave === 'noise' ? osc.noise() : wave === 'square' ? osc.square(ph, duty) : osc[wave](ph);
    b[s0 + i] += v * vol * env;
  }
}

for (const name of ['bgm_title','bell','box','click','coin','register','pop','jingle','unlock']) {
  const file = name + '.wav';
  fs.copyFileSync(path.join(__dirname,'../../gumeong/audio', file), path.join(OUT,file));
}

// 낮 곡의 화성과 선율을 느린 전자 피아노로 연주한다.
{
  const E = 0.4, BAR = 8 * E;
  const CH = ['F', 'Am', 'Bb', 'C', 'F', 'Am', 'Bb', 'C', 'Dm', 'Am', 'Bb', 'F', 'Gm', 'C', 'F', 'C'];
  const ROOT = { F: 41, Am: 45, Bb: 46, C: 48, Dm: 50, Gm: 43 };
  const TONES = { F: [65, 69, 72], Am: [64, 69, 72], Bb: [65, 70, 74], C: [64, 67, 72], Dm: [65, 69, 74], Gm: [62, 67, 70] };
  const MEL = [
    [[72, 2], [69, 1], [72, 1], [77, 3], [76, 1]], [[76, 2], [72, 2], [69, 3], [-1, 1]],
    [[70, 2], [74, 1], [77, 1], [74, 2], [70, 2]], [[72, 3], [74, 1], [76, 4]],
    [[72, 2], [69, 1], [72, 1], [77, 3], [79, 1]], [[81, 2], [79, 1], [76, 1], [72, 4]],
    [[74, 2], [77, 2], [79, 2], [77, 2]], [[76, 2], [74, 2], [72, 4]],
    [[74, 1], [77, 1], [81, 2], [79, 2], [77, 2]], [[76, 1], [72, 1], [76, 2], [69, 4]],
    [[74, 1], [77, 1], [82, 2], [81, 2], [79, 2]], [[77, 3], [76, 1], [77, 4]],
    [[79, 2], [77, 2], [74, 2], [70, 2]], [[72, 2], [76, 2], [79, 2], [82, 2]],
    [[81, 3], [79, 1], [77, 4]], [[72, 2], [74, 2], [76, 2], [79, 2]],
  ];
  const b = buf(BAR * 16);
  function key(t, n, len, gain) {
    tone(b,t,len,midi(n),'sine',gain,{attack:.024,decay:.91,release:.32});
    tone(b,t,len,midi(n+12),'sine',gain*.21,{attack:.012,decay:.32,release:.2});
  }
  CH.forEach((ch,i)=>{
    const t = BAR*i;
    key(t,ROOT[ch],BAR,.21);
    TONES[ch].forEach((n,j)=>key(t+.12+j*E,n-12,BAR-.12-j*E,.10));
    let beat = 0;
    for (const [n,len] of MEL[i]) {
      if (n>0 && len>=2) key(t+beat*E,n-12,len*E,.20);
      beat += len;
    }
  });
  writeWav('night',b);
}

for (const platform of [false,true]) {
  const b = buf(.75);
  (platform ? [72,79,84] : [81,88]).forEach((n,i)=>{
    tone(b,i*.078,.54,midi(n),'sine',.33,{decay:.14});
    tone(b,i*.078,.30,midi(n+12),'sine',.12,{decay:.085});
  });
  writeWav(platform?'platform':'gem',b);
}

// 차가 정차할 때까지 걸리는 시간에 맞춰 엔진 회전수와 노면 소리를 변화시킨다.
let seed = 177;
const noise = () => (seed = seed * 16807 % 2147483647) / 1073741824 - 1;
for (const truck of [false,true]) for (const arrival of [false,true]) {
  const dur = truck ? (arrival?4.5:3.1) : 3;
  const b = buf(dur);
  let phase = 0, road = 0;
  for (let i=0;i<b.length;i++) {
    const t=i/SR, u=t/dur, speed=arrival?1-u:u;
    const rpm = truck ? 55+56*speed : 77+175*speed-48/(1+Math.exp(-80*(speed-.52)));
    phase += rpm*(1+.012*osc.sine(t*8))/SR;
    const growl = .42*osc.sine(phase)+.29*osc.sine(phase*2)+.16*osc.sine(phase*3.01)
      + (truck?.12:.23)*osc.sine(phase*4)+.10*osc.sine(phase*6);
    road += .18*(noise()-road);
    const near = Math.exp(-4*speed*speed);
    const env = Math.min(1,t/.15,(dur-t)/.32);
    const motor = growl*(.74+.22*osc.sine(phase/(truck?6:4)));
    b[i] = env*near*((.32+speed*.48)*motor+road*speed*.58);
    if (arrival && t>dur-.68) {
      const h=t-dur+.68;
      b[i] += (truck?.14:.05)*noise()*Math.min(1,h/.065)*Math.exp(-h*6)*env;
    }
  }
  writeWav((truck?'truck':'sport')+(arrival?'_in':'_out'),b);
}
