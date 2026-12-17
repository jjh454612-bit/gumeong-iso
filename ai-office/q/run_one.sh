#!/bin/bash
cd "C:/Users/jjh45/Documents/Codex/2026-12-13/gumeong-iso"
CODEX="$(powershell -NoProfile -Command "(Get-AppxPackage OpenAI.Codex | Sort-Object Version | Select-Object -Last 1).InstallLocation" | tr -d "\r")"
CODEX="$(cygpath -u "$CODEX")/app/resources/codex.exe"  # 코덱스가 업데이트돼도 자동으로 찾음
n="$1"; t="$2"
node -e 'const fs=require("fs");const p="ai-office/status.json";const j=JSON.parse(fs.readFileSync(p,"utf8"));j.codex={t:new Date().toISOString(),text:process.argv[1],active:true};fs.writeFileSync(p,JSON.stringify(j));' "$t"
node ai-office/log.js claude say "@ai-office/q/$n.txt" >/dev/null
(cd gumeong-iso && "$CODEX" exec -m gpt-6.3-astra -c model_reasoning_effort=medium -s workspace-write --skip-git-repo-check -o "../ai-office/q/${n}_a.txt" - < "../ai-office/q/$n.txt" > "../ai-office/q/$n.log" 2>&1)
node ai-office/log.js codex say "@ai-office/q/${n}_a.txt" >/dev/null 2>&1
node -e 'const fs=require("fs");const p="ai-office/status.json";const j=JSON.parse(fs.readFileSync(p,"utf8"));j.codex={t:new Date().toISOString(),text:"쉬는 중",active:false};fs.writeFileSync(p,JSON.stringify(j));'
echo "끝: $n"; [ -s "ai-office/q/${n}_a.txt" ] && head -c 600 "ai-office/q/${n}_a.txt" || tail -3 "ai-office/q/$n.log"
