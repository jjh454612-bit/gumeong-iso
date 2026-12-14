// AI 사무실 아이소메트릭 픽셀 화면 (코드로 대충 그린 그림)
// 바닥 한 칸 = 32x16 마름모. 캔버스는 작게 그리고 CSS 로 키운다(도트 느낌).
(function () {
  const W = 320, H = 216;               // 원본 도트 크기
  const COLS = 10, ROWS = 8;            // 바닥 칸 수
  const OX = 8 * 16 + 24, OY = 56;      // (0,0) 칸의 위쪽 꼭짓점 위치
  const cv = document.getElementById("officeCanvas");
  const ctx = cv.getContext("2d");
  cv.width = W; cv.height = H;
  ctx.imageSmoothingEnabled = false;

  // 칸 좌표(c, r) → 화면 좌표 (마름모 위 꼭짓점 기준)
  const iso = (c, r) => ({ x: Math.round(OX + (c - r) * 16), y: Math.round(OY + (c + r) * 8) });

  function px(x, y, w, h, col) { ctx.fillStyle = col; ctx.fillRect(Math.round(x), Math.round(y), w, h); }
  function poly(pts, col) {
    ctx.fillStyle = col; ctx.beginPath();
    pts.forEach((p, i) => i ? ctx.lineTo(p.x, p.y) : ctx.moveTo(p.x, p.y));
    ctx.closePath(); ctx.fill();
  }

  // 바닥 마름모 한 칸
  function tile(c, r, col) {
    const p = iso(c, r);
    poly([{ x: p.x, y: p.y }, { x: p.x + 16, y: p.y + 8 }, { x: p.x, y: p.y + 16 }, { x: p.x - 16, y: p.y + 8 }], col);
  }

  // 아이소 상자: 칸 (c, r) 에서 가로 w칸, 세로 d칸, 높이 h 도트
  function box(c, r, w, d, h, top, left, right) {
    const a = iso(c, r), b = iso(c + w, r), cc = iso(c + w, r + d), dd = iso(c, r + d);
    poly([{ x: dd.x, y: dd.y }, { x: cc.x, y: cc.y }, { x: cc.x, y: cc.y - h }, { x: dd.x, y: dd.y - h }], left);
    poly([{ x: cc.x, y: cc.y }, { x: b.x, y: b.y }, { x: b.x, y: b.y - h }, { x: cc.x, y: cc.y - h }], right);
    poly([{ x: a.x, y: a.y - h }, { x: b.x, y: b.y - h }, { x: cc.x, y: cc.y - h }, { x: dd.x, y: dd.y - h }], top);
  }

  // ---------- 고정된 가구 ----------
  const WOOD = ["#c98d5a", "#9a5f34", "#b07444"];
  const furniture = [];   // {depth, draw}
  function addFurn(c, r, w, d, fn) { furniture.push({ depth: c + w + r + d, fn }); }

  // 책상 + 모니터 (주인 색 띠)
  function desk(c, r, color) {
    addFurn(c, r, 1, 1, () => {
      box(c, r, 1, 1, 9, WOOD[0], WOOD[1], WOOD[2]);
      const t = iso(c + 0.5, r + 0.35);
      px(t.x - 5, t.y - 20, 10, 8, "#2a2638");        // 모니터
      px(t.x - 4, t.y - 19, 8, 6, color);
      px(t.x - 1, t.y - 12, 2, 3, "#2a2638");
    });
  }
  desk(2, 2, "#e08a5a");   // 클로드
  desk(4, 2, "#5fb4a8");   // 코덱스
  // 제미나이: 그림 그리는 이젤
  addFurn(6, 2, 1, 1, () => {
    box(6, 2, 1, 1, 9, WOOD[0], WOOD[1], WOOD[2]);
    const t = iso(6.5, 2.3);
    px(t.x - 1, t.y - 26, 2, 18, "#7a4426");
    px(t.x - 7, t.y - 28, 14, 11, "#fff8ec");
    px(t.x - 5, t.y - 26, 4, 3, "#7b8ff0"); px(t.x, t.y - 24, 4, 4, "#e8c45a"); px(t.x - 4, t.y - 22, 3, 3, "#e0453a");
  });
  // 대표님 큰 책상
  addFurn(7, 5, 2, 1, () => {
    box(7, 5, 2, 1, 10, "#8a5a8a", "#5e3a60", "#734a75");
    const t = iso(8, 5.4);
    px(t.x - 6, t.y - 21, 12, 8, "#2a2638"); px(t.x - 5, t.y - 20, 10, 6, "#e8c45a");
  });
  // 회의 테이블 (왼쪽 아래)
  addFurn(2, 5, 2, 1, () => box(2, 5, 2, 1, 7, "#fff8ec", "#c9c4cf", "#e0dce6"));
  // 커피 머신, 화분, 책장
  addFurn(0, 6, 1, 1, () => {
    box(0, 6, 1, 1, 16, "#6c6775", "#3d3946", "#524d5c");
    const t = iso(0.5, 6.3); px(t.x - 3, t.y - 12, 6, 3, "#e0453a");
  });
  addFurn(9, 1, 1, 1, () => {
    box(9.25, 1.25, 0.5, 0.5, 6, "#c98d5a", "#9a5f34", "#b07444");
    const t = iso(9.5, 1.5);
    px(t.x - 6, t.y - 18, 12, 10, "#4fae4f"); px(t.x - 4, t.y - 22, 8, 5, "#6cc46a"); px(t.x - 2, t.y - 16, 3, 3, "#3d8a3d");
  });
  addFurn(0, 1, 1, 2, () => {
    box(0, 1, 1, 2, 26, "#b07444", "#7a4426", "#9a5f34");
    for (let i = 0; i < 3; i++) {
      const t = iso(0.9, 1.2 + i * 0.6);
      px(t.x - 2, t.y - 20, 2, 7, ["#e0453a", "#4f8fe0", "#e8c45a"][i]);
      px(t.x + 1, t.y - 19, 2, 6, ["#5fb4a8", "#e08a5a", "#7b8ff0"][i]);
    }
  });

  // ---------- 캐릭터 ----------
  // spot: 칸 좌표. 책상 앞 자리, 회의 자리, 산책 자리
  const SPOTS = {
    claude: { desk: [2.5, 3.4], meet: [1.6, 5.6] },
    codex:  { desk: [4.5, 3.4], meet: [4.4, 5.6] },
    gemini: { desk: [6.5, 3.4], meet: [3.0, 6.6] },
    ceo:    { desk: [8.0, 6.4], meet: [3.0, 4.6] },
  };
  const WANDER = [[1.2, 6.6], [8.6, 2.2], [6.0, 6.8], [1.4, 3.6]];
  const LOOK = {
    claude: { body: "#e08a5a", dark: "#a8582f", ear: "cat" },
    codex:  { body: "#5fb4a8", dark: "#3a7d73", ear: "bear" },
    gemini: { body: "#7b8ff0", dark: "#4e5fb8", ear: "bunny" },
    ceo:    { body: "#e8c45a", dark: "#b08a2a", ear: "crown" },
  };
  const agents = {};
  for (const k of Object.keys(SPOTS)) {
    const [c, r] = SPOTS[k].desk;
    agents[k] = { k, c, r, tc: c, tr: r, walking: false, nextWander: performance.now() + 8000 + Math.random() * 20000, wanderUntil: 0 };
  }

  function drawAgent(a, t) {
    const L = LOOK[a.k];
    const p = iso(a.c, a.r);
    const x = p.x, y = p.y + 8;                            // 발 위치(마름모 가운데)
    const bob = a.walking ? (Math.floor(t / 140) % 2) : (a.busy ? (Math.floor(t / 300) % 2) : 0);
    ctx.fillStyle = "rgba(0,0,0,.25)"; ctx.beginPath(); ctx.ellipse(x, y, 6, 2.5, 0, 0, Math.PI * 2); ctx.fill();
    // 다리
    if (a.walking && bob) { px(x - 3, y - 3, 2, 3, L.dark); px(x + 1, y - 4, 2, 3, L.dark); }
    else { px(x - 3, y - 3, 2, 3, L.dark); px(x + 1, y - 3, 2, 3, L.dark); }
    const by = y - 3 - bob;
    px(x - 4, by - 7, 8, 7, L.body);                       // 몸
    px(x - 4, by - 7, 8, 1, "rgba(255,255,255,.25)");
    px(x - 5, by - 15, 10, 9, L.body);                     // 머리
    px(x - 5, by - 7, 10, 1, L.dark);
    px(x - 3, by - 12, 2, 2, "#1d1b26"); px(x + 1, by - 12, 2, 2, "#1d1b26");   // 눈
    px(x - 1, by - 10, 2, 1, L.dark);
    // 귀 / 장식
    if (L.ear === "cat") { px(x - 5, by - 18, 3, 3, L.body); px(x + 2, by - 18, 3, 3, L.body); px(x - 4, by - 17, 1, 1, "#ffd0b0"); px(x + 3, by - 17, 1, 1, "#ffd0b0"); }
    if (L.ear === "bear") { px(x - 6, by - 17, 4, 3, L.dark); px(x + 2, by - 17, 4, 3, L.dark); }
    if (L.ear === "bunny") { px(x - 4, by - 22, 2, 7, L.body); px(x + 2, by - 22, 2, 7, L.body); px(x - 4, by - 21, 1, 5, "#ffd0e0"); px(x + 3, by - 21, 1, 5, "#ffd0e0"); }
    if (L.ear === "crown") { px(x - 4, by - 18, 8, 3, "#ffd447"); px(x - 4, by - 20, 2, 2, "#ffd447"); px(x - 1, by - 21, 2, 3, "#ffd447"); px(x + 2, by - 20, 2, 2, "#ffd447"); px(x - 1, by - 17, 2, 1, "#e0453a"); }
    a.sx = x; a.sy = by - 22;                               // 말풍선 자리
  }

  // ---------- 상태 → 목표 자리 ----------
  // window.officeState 는 index.html 이 기록을 읽어 채운다: { last: {누가: 기록}, standupAt }
  function decide(now) {
    const st = window.officeState || { last: {} };
    const recent = (k, ms) => st.last[k] && (Date.now() - new Date(st.last[k].t).getTime() < ms) && st.last[k].type !== "done";
    const standup = st.standupAt && Date.now() - st.standupAt < 90000;
    const now2 = window.officeNow || (() => ({}));
    const meeting = !standup && ((recent("codex", 60000) && recent("claude", 60000)) || now2("codex").active);
    for (const k of Object.keys(agents)) {
      const a = agents[k];
      a.busy = window.officeNow ? !!officeNow(k).active : recent(k, 45000);
      let target = SPOTS[k].desk;
      if (a.busy) target = SPOTS[k].desk;   // 일하는 중이면 자리에 가만히
      else if (standup) target = SPOTS[k].meet;
      else if (meeting && (k === "claude" || k === "codex")) target = SPOTS[k].meet;
      else if (!a.busy) {
        // 한가하면 가끔 커피나 화분 쪽으로 산책
        if (now > a.nextWander && !a.wanderTo) { a.wanderTo = WANDER[Math.floor(Math.random() * WANDER.length)]; a.wanderUntil = now + 7000; }
        if (a.wanderTo && now < a.wanderUntil) target = a.wanderTo;
        else if (a.wanderTo) { a.wanderTo = null; a.nextWander = now + 15000 + Math.random() * 25000; }
      } else { a.wanderTo = null; }
      a.tc = target[0]; a.tr = target[1];
    }
  }

  // ---------- 길 찾기: 바닥을 반 칸 격자로 나누고 가구 칸은 막는다 ----------
  const BLOCKS = [[2,2,1,1],[4,2,1,1],[6,2,1,1],[7,5,2,1],[2,5,2,1],[0,6,1,1],[9,1,1,1],[0,1,1,2]];
  const GN = 2, GC = COLS * GN, GR = ROWS * GN;          // 한 칸을 2x2 로
  const blocked = new Uint8Array(GC * GR);
  for (let gy = 0; gy < GR; gy++) for (let gx = 0; gx < GC; gx++) {
    const c = (gx + 0.5) / GN, r = (gy + 0.5) / GN, m = 0.2;   // 가구 둘레 여유
    if (c < 0.3 || r < 0.3 || c > COLS - 0.2 || r > ROWS - 0.2) { blocked[gy * GC + gx] = 1; continue; }
    for (const [bc, br, bw, bd] of BLOCKS)
      if (c > bc - m && c < bc + bw + m && r > br - m && r < br + bd + m) { blocked[gy * GC + gx] = 1; break; }
  }
  const cell = v => Math.max(0, Math.min(GC - 1, Math.floor(v * GN)));
  function nearestFree(gx, gy) {
    if (!blocked[gy * GC + gx]) return [gx, gy];
    for (let rad = 1; rad < 6; rad++) for (let oy = -rad; oy <= rad; oy++) for (let ox = -rad; ox <= rad; ox++) {
      const x = gx + ox, y = gy + oy;
      if (x >= 0 && y >= 0 && x < GC && y < GR && !blocked[y * GC + x]) return [x, y];
    }
    return [gx, gy];
  }
  function findPath(c0, r0, c1, r1) {
    const [sx, sy] = nearestFree(cell(c0), Math.min(GR - 1, cell(r0)));
    const [ex, ey] = nearestFree(cell(c1), Math.min(GR - 1, cell(r1)));
    const prevIdx = new Int32Array(GC * GR).fill(-1), start = sy * GC + sx, end = ey * GC + ex;
    const q = [start]; prevIdx[start] = start;
    const dirs = [[1,0],[-1,0],[0,1],[0,-1],[1,1],[1,-1],[-1,1],[-1,-1]];
    while (q.length) {
      const cur = q.shift(); if (cur === end) break;
      const x = cur % GC, y = (cur / GC) | 0;
      for (const [ox, oy] of dirs) {
        const nx = x + ox, ny = y + oy;
        if (nx < 0 || ny < 0 || nx >= GC || ny >= GR) continue;
        const ni = ny * GC + nx;
        if (blocked[ni] || prevIdx[ni] !== -1) continue;
        if (ox && oy && (blocked[y * GC + nx] || blocked[ny * GC + x])) continue;   // 모서리 뚫기 금지
        prevIdx[ni] = cur; q.push(ni);
      }
    }
    if (prevIdx[end] === -1) return [[c1, r1]];
    const pts = [];
    for (let i = end; i !== start; i = prevIdx[i]) pts.push([(i % GC + 0.5) / GN, (((i / GC) | 0) + 0.5) / GN]);
    pts.reverse();
    pts.push([c1, r1]);
    return pts;
  }

  let prev = performance.now();
  function frame(t) {
    const dt = Math.min(0.05, (t - prev) / 1000); prev = t;
    decide(t);
    for (const a of Object.values(agents)) {
      // 목표가 바뀌면 가구를 돌아가는 길을 새로 찾는다
      if (a.goalKey !== a.tc + "," + a.tr) { a.goalKey = a.tc + "," + a.tr; a.path = findPath(a.c, a.r, a.tc, a.tr); }
      const wp = a.path && a.path[0];
      if (!wp) { a.walking = false; continue; }
      const dx = wp[0] - a.c, dy = wp[1] - a.r, dist = Math.hypot(dx, dy);
      a.walking = true;
      const s = Math.min(dist, 1.6 * dt);
      if (dist > 0.0001) { a.c += dx / dist * s; a.r += dy / dist * s; }
      if (dist - s < 0.02) a.path.shift();
    }
    // 배경
    ctx.fillStyle = "#1d1b26"; ctx.fillRect(0, 0, W, H);
    // 벽 (뒤쪽 두 면)
    const top0 = iso(0, 0), topC = iso(COLS, 0), topR = iso(0, ROWS);
    poly([{ x: top0.x, y: top0.y }, { x: topC.x, y: topC.y }, { x: topC.x, y: topC.y - 40 }, { x: top0.x, y: top0.y - 40 }], "#4a4560");
    poly([{ x: top0.x, y: top0.y }, { x: topR.x, y: topR.y }, { x: topR.x, y: topR.y - 40 }, { x: top0.x, y: top0.y - 40 }], "#3d3952");
    poly([{ x: top0.x, y: top0.y - 40 }, { x: topC.x, y: topC.y - 40 }, { x: topC.x, y: topC.y - 43 }, { x: top0.x, y: top0.y - 43 }], "#5b5575");
    poly([{ x: top0.x, y: top0.y - 40 }, { x: topR.x, y: topR.y - 40 }, { x: topR.x, y: topR.y - 43 }, { x: top0.x, y: top0.y - 43 }], "#5b5575");
    // 창문 두 개 (오른쪽 벽)
    for (const wc of [3, 6.5]) {
      const a = iso(wc, 0), b = iso(wc + 1.6, 0);
      poly([{ x: a.x, y: a.y - 30 }, { x: b.x, y: b.y - 30 }, { x: b.x, y: b.y - 14 }, { x: a.x, y: a.y - 14 }], "#8ecbff");
      poly([{ x: a.x + 2, y: a.y - 29 }, { x: a.x + 8, y: a.y - 26 }, { x: a.x + 8, y: a.y - 23 }, { x: a.x + 2, y: a.y - 26 }], "#d8f0ff");
    }
    // 화이트보드 (왼쪽 벽, 회의실 쪽)
    { const a = iso(0, 4), b = iso(0, 6.4);
      poly([{ x: a.x, y: a.y - 32 }, { x: b.x, y: b.y - 32 }, { x: b.x, y: b.y - 16 }, { x: a.x, y: a.y - 16 }], "#f4f1fa");
      poly([{ x: a.x - 4, y: a.y - 27 }, { x: a.x - 18, y: a.y - 20 }, { x: a.x - 18, y: a.y - 19 }, { x: a.x - 4, y: a.y - 26 }], "#e08a5a"); }
    // 바닥: 회의실 쪽은 카펫
    for (let r = 0; r < ROWS; r++) for (let c = 0; c < COLS; c++) {
      const carpet = c >= 1 && c <= 5 && r >= 4 && r <= 7;
      tile(c, r, carpet ? ((c + r) % 2 ? "#5a6f9a" : "#52668f") : ((c + r) % 2 ? "#d9c9a8" : "#cfbe9b"));
    }
    // 가구와 캐릭터를 깊이 순서대로
    const list = furniture.map(f => ({ depth: f.depth, fn: f.fn }));
    for (const a of Object.values(agents)) list.push({ depth: a.c + a.r + 0.6, fn: () => drawAgent(a, t) });
    list.sort((p, q) => p.depth - q.depth).forEach(o => o.fn());
    placeBubbles();
    requestAnimationFrame(frame);
  }

  // 말풍선은 글자가 또렷하게 HTML 로 캔버스 위에 띄운다
  function placeBubbles() {
    const st = window.officeState || { last: {} };
    const rect = cv.getBoundingClientRect(), wrap = cv.parentElement.getBoundingClientRect();
    const sx = rect.width / W, sy = rect.height / H;
    const shown = [];
    for (const [k, a] of Object.entries(agents)) {
      const el = document.getElementById("bub-" + k);
      if (!el) continue;
      const r = window.officeNow ? officeNow(k) : null;
      const show = r && r.text && (r.active || Date.now() - r.t < 45000);
      el.style.display = show ? "block" : "none";
      if (!show) continue;
      const text = r.text.replace(/\s+/g, " ");
      el.textContent = text.length > 40 ? text.slice(0, 40) + "…" : text;
      el._x = rect.left - wrap.left + a.sx * sx;
      el._y = rect.top - wrap.top + a.sy * sy;
      shown.push(el);
    }
    // 겹치는 말풍선은 위로 엇갈려 쌓는다 (아래쪽 캐릭터 것부터 자리를 잡음)
    shown.sort((p, q) => q._y - p._y);
    const placed = [];
    for (const el of shown) {
      const w = el.offsetWidth, h = el.offsetHeight;
      let y = el._y;
      for (let guard = 0; guard < 8; guard++) {
        const hit = placed.find(p => Math.abs(p.x - el._x) < (p.w + w) / 2 + 2 && y > p.y - p.h - 2 && y - h < p.y + 2);
        if (!hit) break;
        y = hit.y - hit.h - 6;
      }
      placed.push({ x: el._x, y, w, h });
      el.style.left = el._x + "px";
      el.style.top = y + "px";
    }
  }

  requestAnimationFrame(frame);
})();
