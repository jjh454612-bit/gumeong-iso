// 사무실 기록 한 줄 남기기
// 사용법: node log.js <누가: ceo|claude|codex|gemini> <종류: say|work|done|image|standup(회의 소집)> "내용" [그림 경로]
// 내용 자리에 @파일경로 를 주면 그 파일 내용을 그대로 기록한다 (긴 답변용)
const fs = require("fs");
const path = require("path");

const [who, type, textArg, imgArg] = process.argv.slice(2);
if (!who || !type || textArg === undefined) {
  console.error("사용법: node log.js 누가 종류 \"내용\" [그림]");
  process.exit(1);
}
const text = textArg.startsWith("@") ? fs.readFileSync(textArg.slice(1), "utf8").trim() : textArg;
const row = { t: new Date().toISOString(), who, type, text };
if (imgArg) {
  // 그림은 사무실 폴더 img/ 로 복사해서 화면에서 바로 보이게
  const imgDir = path.join(__dirname, "img");
  fs.mkdirSync(imgDir, { recursive: true });
  const name = Date.now() + "_" + path.basename(imgArg);
  fs.copyFileSync(imgArg, path.join(imgDir, name));
  row.img = "img/" + name;
}
fs.appendFileSync(path.join(__dirname, "log.jsonl"), JSON.stringify(row) + "\n");
console.log("기록함:", who, type);
