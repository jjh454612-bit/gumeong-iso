// Claude Code 훅: 클로드가 도구를 쓸 때마다 사무실 책상 상태(status.json)를 바꾼다.
// 회의록(log.jsonl)에는 남기지 않는다. 아무것도 출력하지 않는다(토큰 0).
// 사용: node hook.js <pre|prompt|stop>   (훅 정보는 표준입력 JSON)
const fs = require("fs");
const path = require("path");
const STATUS = path.join(__dirname, "status.json");
const mode = process.argv[2] || "pre";

let raw = "";
process.stdin.on("data", d => raw += d);
process.stdin.on("end", () => {
  try { run(raw ? JSON.parse(raw) : {}); } catch { /* 사무실 표시는 실패해도 작업엔 영향 없게 */ }
  process.exit(0);
});
setTimeout(() => process.exit(0), 1500);

function base(p) { return p ? path.basename(String(p)) : ""; }

function describe(name, inp) {
  inp = inp || {};
  if (name === "Read") return base(inp.file_path) + " 읽는 중";
  if (name === "Edit" || name === "Write" || name === "NotebookEdit") return base(inp.file_path) + " 고치는 중";
  if (name === "Grep" || name === "Glob") return "코드에서 찾는 중";
  if (name === "Bash" || name === "PowerShell") {
    const cmd = String(inp.command || "");
    if (/ask_codex/.test(cmd)) return { who: "codex", text: "질문 받아서 생각하는 중" };
    if (/Godot/i.test(cmd)) return "게임 시험 실행 중";
    return inp.description || "명령 실행 중";
  }
  if (name === "WebSearch" || name === "WebFetch") return "자료 찾는 중";
  if (name === "Agent") return "도우미에게 일 맡기는 중";
  if (name.startsWith("mcp__Claude_Browser__")) {
    const s = JSON.stringify(inp);
    if (/gemini|__gen|__ext|__shop|__wait/.test(s)) return { who: "gemini", text: "그림 그리는 중" };
    return "브라우저 보는 중";
  }
  if (/update_plan|ToolSearch|mark_chapter/.test(name)) return null;   // 표시할 만한 일이 아님
  return "일하는 중";
}

function run(h) {
  let st = {};
  try { st = JSON.parse(fs.readFileSync(STATUS, "utf8")); } catch {}
  const now = new Date().toISOString();
  if (mode === "prompt") {
    st.claude = { t: now, text: "대표님 지시 확인하는 중", active: true };
  } else if (mode === "stop") {
    st.claude = { t: now, text: "보고 마침", active: false };
    for (const k of ["codex", "gemini"]) if (st[k]) st[k].active = false;
  } else {
    const d = describe(h.tool_name || "", h.tool_input);
    if (d === null) return;
    const who = typeof d === "object" ? d.who : "claude";
    const text = typeof d === "object" ? d.text : d;
    st[who] = { t: now, text, active: true };
    if (who !== "claude") st.claude = { t: now, text: who === "codex" ? "코덱스와 토의 중" : "제미나이에게 그림 부탁하는 중", active: true };
    else for (const k of ["codex", "gemini"]) if (st[k]) st[k].active = false;   // 내 손으로 돌아오면 둘은 쉼
  }
  fs.writeFileSync(STATUS, JSON.stringify(st));
}
