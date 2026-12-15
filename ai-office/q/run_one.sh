#!/bin/bash
cd "C:/Users/jjh45/Documents/Codex/2026-12-13/gumeong-iso"
CODEX="/c/Program Files/WindowsApps/OpenAI.Codex_26.1212.2500.0_x64__2p2nqsd0c76g0/app/resources/codex.exe"
n="$1"; t="$2"
node -e 'const fs=require("fs");const p="ai-office/status.json";const j=JSON.parse(fs.readFileSync(p,"utf8"));j.codex={t:new Date().toISOString(),text:process.argv[1],active:true};fs.writeFileSync(p,JSON.stringify(j));' "$t"
node ai-office/log.js claude say "@ai-office/q/$n.txt" >/dev/null
(cd gumeong-iso && "$CODEX" exec -m gpt-6.3-astra -c model_reasoning_effort=medium -s workspace-write --skip-git-repo-check -o "../ai-office/q/${n}_a.txt" - < "../ai-office/q/$n.txt" > "../ai-office/q/$n.log" 2>&1)
node ai-office/log.js codex say "@ai-office/q/${n}_a.txt" >/dev/null 2>&1
node -e 'const fs=require("fs");const p="ai-office/status.json";const j=JSON.parse(fs.readFileSync(p,"utf8"));j.codex={t:new Date().toISOString(),text:"쉬는 중",active:false};fs.writeFileSync(p,JSON.stringify(j));'
echo "끝: $n"; [ -s "ai-office/q/${n}_a.txt" ] && head -c 600 "ai-office/q/${n}_a.txt" || tail -3 "ai-office/q/$n.log"
