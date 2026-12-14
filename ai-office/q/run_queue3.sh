#!/bin/bash
cd "C:/Users/jjh45/Documents/Codex/2026-12-13/gumeong-iso"
CODEX="/c/Program Files/WindowsApps/OpenAI.Codex_26.1209.5187.0_x64__2p2nqsd0c76g0/app/resources/codex.exe"
until [ -s ai-office/q/codex_variants_a.txt ] || grep -q "usage limit" ai-office/q/codex_*.log 2>/dev/null && ! powershell -NoProfile -Command "if (Get-CimInstance Win32_Process -Filter \"Name='codex.exe'\" | Where-Object { \$_.CommandLine -like '*exec -m*' }) { exit 0 } else { exit 1 }"; do sleep 30; done
sleep 20
n=codex_no_shop
node -e 'const fs=require("fs");const p="ai-office/status.json";const j=JSON.parse(fs.readFileSync(p,"utf8"));j.codex={t:new Date().toISOString(),text:"상점 없애고 장식을 물품 연구로",active:true};fs.writeFileSync(p,JSON.stringify(j));'
node ai-office/log.js claude say "@ai-office/q/$n.txt" >/dev/null
(cd gumeong-iso && "$CODEX" exec -m gpt-6.3-astra -c model_reasoning_effort=medium -s workspace-write --skip-git-repo-check -o "../ai-office/q/${n}_a.txt" - < "../ai-office/q/$n.txt" > "../ai-office/q/$n.log" 2>&1)
node ai-office/log.js codex say "@ai-office/q/${n}_a.txt" >/dev/null 2>&1
node -e 'const fs=require("fs");const p="ai-office/status.json";const j=JSON.parse(fs.readFileSync(p,"utf8"));j.codex={t:new Date().toISOString(),text:"쉬는 중",active:false};fs.writeFileSync(p,JSON.stringify(j));'
echo "끝: $n"; [ -s "ai-office/q/${n}_a.txt" ] || tail -3 "ai-office/q/$n.log"
