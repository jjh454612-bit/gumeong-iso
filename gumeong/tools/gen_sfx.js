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

// ---- 효과음 ----
{ const b = buf(0.9); // 문 종소리 "딸랑딸랑"
  for (const st of [0, 0.13]) { tone(b, st, 0.7, 2350, 'sine', 0.35, { decay: 0.18, vib: 0.004 }); tone(b, st, 0.7, 3130, 'sine', 0.2, { decay: 0.14 }); tone(b, st, 0.5, 4700, 'sine', 0.08, { decay: 0.06 }); }
  writeWav('bell', b); }
{ const b = buf(0.35); // 동전
  tone(b, 0, 0.06, midi(83), 'square', 0.25, { duty: 0.25 }); tone(b, 0.06, 0.28, midi(88), 'square', 0.25, { duty: 0.25, decay: 0.1 });
  writeWav('coin', b); }
{ const b = buf(0.6); // 계산 "철컹-띵"
  tone(b, 0, 0.05, 0, 'noise', 0.35, { decay: 0.02 }); tone(b, 0.04, 0.05, 160, 'square', 0.2, { decay: 0.02 });
  tone(b, 0.07, 0.5, 2093, 'sine', 0.35, { decay: 0.12 }); tone(b, 0.07, 0.5, 2637, 'sine', 0.25, { decay: 0.1 });
  tone(b, 0.07, 0.3, midi(88), 'square', 0.08, { duty: 0.25, decay: 0.08 });
  writeWav('register', b); }
{ const b = buf(0.3); // 상자 "툭-뽁"
  tone(b, 0, 0.12, (t) => 180 - 900 * t, 'sine', 0.6, { decay: 0.06 }); tone(b, 0, 0.04, 0, 'noise', 0.2, { decay: 0.015 });
  tone(b, 0.1, 0.1, (t) => 600 + 4000 * t, 'square', 0.12, { duty: 0.25, decay: 0.04 });
  writeWav('box', b); }
{ const b = buf(0.06); tone(b, 0, 0.04, 1250, 'square', 0.18, { duty: 0.25, decay: 0.015 }); writeWav('click', b); }
{ const b = buf(0.8); // 해금 팡파레
  [72, 76, 79, 84].forEach((n, i) => tone(b, i * 0.07, 0.09, midi(n), 'square', 0.22, { duty: 0.25 }));
  tone(b, 0.28, 0.45, midi(84), 'square', 0.22, { duty: 0.25, vib: 0.01, decay: 0.3 }); tone(b, 0.28, 0.45, midi(76), 'tri', 0.25, { decay: 0.3 });
  writeWav('unlock', b); }
{ const b = buf(0.32); tone(b, 0, 0.12, midi(52), 'square', 0.2, { duty: 0.5 }); tone(b, 0.13, 0.18, midi(47), 'square', 0.2, { duty: 0.5, decay: 0.1 }); writeWav('fail', b); }
{ const b = buf(1.3); // 목표 달성 / 하루 마감 징글
  const seq = [[79, 0], [84, 0.1], [88, 0.2], [91, 0.3]];
  seq.forEach(([n, t]) => tone(b, t, 0.12, midi(n), 'square', 0.2, { duty: 0.25 }));
  [[84, 88, 91]].forEach((ch) => ch.forEach((n) => tone(b, 0.45, 0.8, midi(n), 'square', 0.12, { duty: 0.25, decay: 0.4, vib: 0.008 })));
  tone(b, 0.45, 0.8, midi(60), 'tri', 0.3, { decay: 0.5 });
  writeWav('jingle', b); }
{ const b = buf(0.12); tone(b, 0, 0.1, (t) => 300 + 2500 * t, 'square', 0.1, { duty: 0.125, decay: 0.05 }); writeWav('pop', b); }
// 택배 트럭: 휴대폰 스피커로도 들리게 저음 대신 배음 많은 "부르릉" 엔진음 (사각파 + 떨림)
function engine(b, start, dur, f0, f1, vol, fadeIn, fadeOut) {
  const s0 = Math.floor(start * SR), n = Math.floor(dur * SR);
  let ph = 0, ph2 = 0;
  for (let i = 0; i < n && s0 + i < b.length; i++) {
    const t = i / SR, k = t / dur;
    const f = f0 + (f1 - f0) * k;
    ph += f / SR; ph2 += (f * 0.5) / SR;
    const chug = 0.55 + 0.45 * Math.max(0, Math.sin(2 * Math.PI * ph2 * 0.25));    // 피스톤 "두두두"
    let env = Math.min(1, t / fadeIn) * Math.min(1, (dur - t) / fadeOut);
    const v = osc.square(ph, 0.3) * 0.6 + osc.square(ph * 2.01, 0.5) * 0.25 + (Math.random() * 2 - 1) * 0.25;
    b[s0 + i] += v * vol * env * chug;
  }
}
{ const b = buf(2.0); // 트럭이 들어옴: 엔진이 커지다가 "치익" 브레이크 + "빵빵"
  engine(b, 0, 1.55, 95, 70, 0.4, 0.9, 0.25);
  tone(b, 1.35, 0.35, 0, 'noise', 0.12, { attack: 0.02, decay: 0.15 });                  // 브레이크 공기 소리
  for (const st of [1.55, 1.75]) { tone(b, st, 0.13, 415, 'square', 0.22, { duty: 0.5 }); tone(b, st, 0.13, 523, 'square', 0.16, { duty: 0.5 }); }
  writeWav('truck_in', b); }
{ const b = buf(1.8); // 트럭이 떠남: 시동이 붙어 속도를 내며 멀어짐
  engine(b, 0, 1.75, 70, 140, 0.4, 0.08, 1.1);
  writeWav('truck_out', b); }

// ---- BGM: 다장조 칩튠 16마디 루프 ----
{
  const E = 0.22;            // 8분음표 길이(초)
  const BAR = 8 * E;
  const chords = ['C', 'Am', 'F', 'G', 'C', 'Am', 'F', 'G', 'F', 'G', 'Em', 'Am', 'F', 'G', 'C', 'C'];
  const ROOT = { C: 48, Am: 45, F: 41, G: 43, Em: 40 };
  const TRI = { C: [60, 64, 67], Am: [57, 60, 64], F: [53, 57, 60], G: [55, 59, 62], Em: [52, 55, 59] };
  const MEL = [
    [[76, 2], [79, 2], [84, 2], [79, 1], [76, 1]], [[81, 2], [79, 1], [76, 1], [72, 2], [76, 2]],
    [[77, 2], [81, 2], [84, 2], [81, 1], [77, 1]], [[79, 3], [77, 1], [76, 2], [74, 2]],
    [[76, 1], [76, 1], [79, 2], [84, 1], [83, 1], [81, 1], [79, 1]], [[81, 2], [84, 2], [81, 1], [79, 1], [76, 2]],
    [[77, 1], [79, 1], [81, 2], [77, 2], [74, 2]], [[79, 4], [-1, 2], [74, 1], [76, 1]],
    [[81, 3], [79, 1], [77, 2], [76, 2]], [[74, 2], [77, 2], [79, 2], [83, 2]],
    [[79, 3], [76, 1], [71, 2], [76, 2]], [[72, 2], [76, 2], [81, 4]],
    [[77, 2], [81, 2], [84, 3], [81, 1]], [[83, 2], [79, 2], [74, 2], [77, 2]],
    [[76, 4], [79, 2], [76, 2]], [[72, 6], [-1, 2]],
  ];
  const total = BAR * 16;
  const b = buf(total);
  chords.forEach((ch, bar) => {
    const t0 = bar * BAR;
    // 베이스 (삼각파): 근음-근음-5도-근음 패턴
    const r = ROOT[ch];
    [r, r, r + 7, r, r, r + 12, r + 7, r].forEach((n, i) => tone(b, t0 + i * E, E * 0.9, midi(n), 'tri', 0.32, { release: 0.03 }));
    // 아르페지오 (얇은 사각파, 작게)
    for (let i = 0; i < 16; i++) tone(b, t0 + i * E / 2, E / 2 * 0.8, midi(TRI[ch][i % 3] + 12), 'square', 0.045, { duty: 0.125, decay: 0.08 });
    // 드럼: 킥(1,3박) 스네어(2,4박) 하이햇(8분)
    for (let beat = 0; beat < 4; beat++) {
      const tb = t0 + beat * 2 * E;
      if (beat % 2 === 0) tone(b, tb, 0.12, (t) => 140 - 700 * t, 'sine', 0.5, { decay: 0.05 });
      else tone(b, tb, 0.1, 0, 'noise', 0.18, { decay: 0.035 });
      tone(b, tb + E, 0.03, 0, 'noise', 0.06, { decay: 0.01 });
    }
    // 멜로디 (사각파 25%, 살짝 비브라토)
    let t = t0;
    for (const [n, len] of MEL[bar]) {
      if (n > 0) tone(b, t, len * E * 0.92, midi(n), 'square', 0.13, { duty: 0.25, vib: len >= 3 ? 0.006 : 0, release: 0.03 });
      t += len * E;
    }
  });
  writeWav('bgm', b);
}
// ---- 오프닝 음악: 바장조, 거리를 걸어가는 느낌의 경쾌한 16마디 루프 ----
// 게임 BGM(다장조 사각파)과 다르게 실로폰 같은 종소리 멜로디 + 쿵짝 베이스 + 셰이커
{
  const BPM = 112, E = 60 / BPM / 2, BAR = E * 8;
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
  const bell = (t, len, n, vol) => {      // 실로폰: 사인파 + 두 옥타브 위 배음, 빨리 줄어듦
    tone(b, t, len, midi(n), 'sine', vol, { decay: 0.35, release: 0.04 });
    tone(b, t, Math.min(len, 0.25), midi(n + 24), 'sine', vol * 0.25, { decay: 0.06 });
    tone(b, t, len, midi(n), 'tri', vol * 0.35, { decay: 0.5, release: 0.04 });
  };
  CH.forEach((ch, bar) => {
    const t0 = bar * BAR, r = ROOT[ch];
    // 쿵짝 베이스: 1·3박 근음, 2·4박 5도 (걷는 발걸음)
    [r, r + 7, r + 12, r + 7].forEach((n, i) => tone(b, t0 + i * 2 * E, E * 1.1, midi(n), 'tri', 0.34, { decay: 0.25 }));
    // 화음 반주: 2·4박 뒤에 짧게 "짝"
    for (const beat of [1, 3]) TONES[ch].forEach((n) => tone(b, t0 + beat * 2 * E, E * 0.7, midi(n - 12), 'square', 0.035, { duty: 0.5, decay: 0.08 }));
    // 깔리는 소리 (부드러운 삼각파 화음)
    TONES[ch].forEach((n) => tone(b, t0, BAR * 0.98, midi(n), 'tri', 0.03, { attack: 0.15, release: 0.2 }));
    // 타악기: 1·3박 작은 킥, 8분 셰이커, 4박 손뼉
    for (let i = 0; i < 8; i++) tone(b, t0 + i * E, 0.04, 0, 'noise', i % 2 ? 0.05 : 0.025, { decay: 0.012 });
    for (const beat of [0, 2]) tone(b, t0 + beat * 2 * E, 0.1, (t) => 120 - 500 * t, 'sine', 0.38, { decay: 0.04 });
    tone(b, t0 + 6 * E, 0.08, 0, 'noise', 0.12, { decay: 0.025 });
    // 멜로디 + 한 박 반 늦은 메아리
    let t = t0;
    for (const [n, len] of MEL[bar]) {
      if (n > 0) { bell(t, len * E * 0.95, n, 0.24); bell(t + 3 * E, len * E * 0.9, n, 0.07); }
      t += len * E;
    }
  });
  writeWav('bgm_title', b);
}

console.log('done →', OUT);

