// AI 사무실: 기록 파일(log.jsonl)을 읽어 사무실 화면에 보여 주는 작은 서버 (내 컴퓨터 안에서만)
const http = require("http");
const fs = require("fs");
const path = require("path");

const ROOT = __dirname;
const LOG = path.join(ROOT, "log.jsonl");
const PORT = Number(process.env.PORT || 8770);
const TYPES = { ".html": "text/html; charset=utf-8", ".png": "image/png", ".jpg": "image/jpeg", ".js": "text/javascript; charset=utf-8", ".css": "text/css; charset=utf-8" };

function readLog() {
  if (!fs.existsSync(LOG)) return [];
  return fs.readFileSync(LOG, "utf8").split("\n").filter(Boolean).map((l, i) => {
    try { return Object.assign({ id: i }, JSON.parse(l)); } catch { return null; }
  }).filter(Boolean);
}

// 코덱스가 남기는 대화 기록(~/.codex/sessions)의 가장 최근 한도 정보
function codexLimits() {
  const root = path.join(require("os").homedir(), ".codex", "sessions");
  const files = [];
  (function walk(d, depth) {
    for (const n of fs.readdirSync(d)) {
      const p = path.join(d, n), st = fs.statSync(p);
      if (st.isDirectory() && depth < 3) walk(p, depth + 1);
      else if (n.endsWith(".jsonl")) files.push({ p, m: st.mtimeMs });
    }
  })(root, 0);
  files.sort((a, b) => b.m - a.m);
  for (const f of files.slice(0, 5)) {
    const lines = fs.readFileSync(f.p, "utf8").split("\n");
    for (let i = lines.length - 1; i >= 0; i--) {
      if (!lines[i].includes('"rate_limits"')) continue;
      const m = lines[i].match(/"rate_limits":(\{.*?"secondary":\{[^}]*\})/);
      if (!m) continue;
      const rl = JSON.parse(m[1] + "}");
      const w = (x, label) => x && { label, used: x.used_percent, resetsAt: new Date(x.resets_at * 1000).toISOString() };
      return { checked: new Date(f.m).toISOString(), windows: [w(rl.primary, "5시간"), w(rl.secondary, "주간")].filter(Boolean) };
    }
  }
  return null;
}

http.createServer((req, res) => {
  const url = new URL(req.url, "http://localhost");
  if (url.pathname === "/log") {
    const since = Number(url.searchParams.get("since") || -1);
    const rows = readLog().filter(r => r.id > since);
    res.writeHead(200, { "Content-Type": "application/json; charset=utf-8", "Cache-Control": "no-store" });
    return res.end(JSON.stringify(rows));
  }
  if (url.pathname === "/limits") {
    // 한도: 클로드·제미나이는 클로드가 limits.json 에 적고, 코덱스는 코덱스 자체 기록에서 바로 읽는다
    let out = {};
    try { out = JSON.parse(fs.readFileSync(path.join(ROOT, "limits.json"), "utf8")); } catch {}
    try { out.codex = codexLimits(); } catch {}
    res.writeHead(200, { "Content-Type": "application/json; charset=utf-8", "Cache-Control": "no-store" });
    return res.end(JSON.stringify(out));
  }
  if (url.pathname === "/todo") {
    // 할 일 목록 (클로드가 todo.json 에 적음)
    const f = path.join(ROOT, "todo.json");
    res.writeHead(200, { "Content-Type": "application/json; charset=utf-8", "Cache-Control": "no-store" });
    let list = [];
    try { list = JSON.parse(fs.readFileSync(f, "utf8")); } catch {}
    // 코덱스 요청서(q 폴더)가 붙은 항목은 파일을 보고 상태를 저절로 맞춤
    for (const t of list) {
      if (!t.q) continue;
      const a = path.join(ROOT, "q", t.q + "_a.txt"), l = path.join(ROOT, "q", t.q + ".log");
      if (fs.existsSync(a) && fs.statSync(a).size > 0) t.state = "done";
      else if (fs.existsSync(l)) t.state = "doing";
    }
    return res.end(JSON.stringify(list));
  }
  if (url.pathname === "/status") {
    // 훅이 적어 두는 지금 하는 일 (책상 상태만, 회의록 아님)
    const f = path.join(ROOT, "status.json");
    res.writeHead(200, { "Content-Type": "application/json; charset=utf-8", "Cache-Control": "no-store" });
    return res.end(fs.existsSync(f) ? fs.readFileSync(f) : "{}");
  }
  if (url.pathname === "/upload") {
    // 제미나이 그림 저장용 (내 컴퓨터 브라우저에서만): ?name=파일이름.png, 몸통 = 그림 바이트
    const cors = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Methods": "POST, OPTIONS", "Access-Control-Allow-Headers": "*", "Access-Control-Allow-Private-Network": "true" };
    if (req.method === "OPTIONS") { res.writeHead(204, cors); return res.end(); }
    const name = path.basename(String(url.searchParams.get("name") || "")).replace(/[^\w.\-가-힣]/g, "_");
    if (req.method !== "POST" || !/\.(png|jpg|jpeg|webp)$/i.test(name)) { res.writeHead(400, cors); return res.end("bad"); }
    const chunks = []; let size = 0;
    req.on("data", d => { size += d.length; if (size > 30e6) req.destroy(); else chunks.push(d); });
    req.on("end", () => {
      const dir = path.join(ROOT, "..", "gumeong-iso", "art", "ref3d");
      fs.writeFileSync(path.join(dir, name), Buffer.concat(chunks));
      res.writeHead(200, cors); res.end("ok " + size);
    });
    return;
  }
  if (url.pathname === "/say" && req.method === "POST") {
    // 사무실 채팅창에서 대표님이 친 말 → 기록에 남김 (from: office 표시, 클로드 감시기가 이걸 보고 깨어남)
    let body = "";
    req.on("data", d => { body += d; if (body.length > 20000) req.destroy(); });
    req.on("end", () => {
      let text = "";
      try { text = String(JSON.parse(body).text || "").trim(); } catch {}
      if (!text) { res.writeHead(400); return res.end("빈 말"); }
      const row = { t: new Date().toISOString(), who: "ceo", type: "say", text: text.slice(0, 4000), from: "office" };
      fs.appendFileSync(LOG, JSON.stringify(row) + "\n");
      res.writeHead(200, { "Content-Type": "application/json; charset=utf-8" });
      res.end('{"ok":true}');
    });
    return;
  }
  let file = url.pathname === "/" ? "/index.html" : decodeURIComponent(url.pathname);
  const full = path.normalize(path.join(ROOT, file));
  if (!full.startsWith(ROOT) || !fs.existsSync(full) || fs.statSync(full).isDirectory()) {
    res.writeHead(404); return res.end("없음");
  }
  res.writeHead(200, { "Content-Type": TYPES[path.extname(full)] || "application/octet-stream", "Cache-Control": "no-store" });
  fs.createReadStream(full).pipe(res);
}).listen(PORT, "0.0.0.0", () => {
  // 같은 와이파이의 휴대폰에서도 열리게 (공용 와이파이에서는 켜지 말 것)
  const nets = Object.values(require("os").networkInterfaces()).flat().filter(n => n && n.family === "IPv4" && !n.internal);
  console.log("AI 사무실 열림: http://localhost:" + PORT);
  for (const n of nets) console.log("휴대폰에서: http://" + n.address + ":" + PORT);
});
