#!/bin/bash
# 코덱스 작업을 차례로 돌림
cd "C:/Users/jjh45/Documents/Codex/2026-12-13/gumeong-iso"
CODEX="/c/Program Files/WindowsApps/OpenAI.Codex_26.1209.5187.0_x64__2p2nqsd0c76g0/app/resources/codex.exe"
while powershell -NoProfile -Command "if (Get-CimInstance Win32_Process -Filter \"Name='codex.exe'\" | Where-Object { \$_.CommandLine -like '*exec -m*' }) { exit 0 } else { exit 1 }"; do sleep 20; done
for pair in "codex_menu_move:메뉴로 상점·평점 옮기는 중" "codex_research:물품 연구 탭 만드는 중" "codex_order_panel:발주 창 다시 꾸미는 중" "codex_new_items:새 물품 9종 3D 만드는 중" "codex_variants:동물 옷·색 변형 만드는 중"; do
  n="${pair%%:*}"; t="${pair#*:}"
  node -e 'const fs=require("fs");const p="ai-office/status.json";const j=JSON.parse(fs.readFileSync(p,"utf8"));j.codex={t:new Date().toISOString(),text:process.argv[1],active:true};fs.writeFileSync(p,JSON.stringify(j));' "$t"
  node ai-office/log.js claude say "@ai-office/q/$n.txt" >/dev/null
  (cd gumeong-iso && "$CODEX" exec -m gpt-6.3-astra -c model_reasoning_effort=medium -s workspace-write --skip-git-repo-check -o "../ai-office/q/${n}_a.txt" - < "../ai-office/q/$n.txt" > "../ai-office/q/$n.log" 2>&1)
  node ai-office/log.js codex say "@ai-office/q/${n}_a.txt" >/dev/null 2>&1
  echo "끝: $n"; if [ ! -s "ai-office/q/${n}_a.txt" ]; then echo "답 없음: $n"; tail -3 "ai-office/q/$n.log"; if grep -q "usage limit" "ai-office/q/$n.log"; then echo "한도 걸림, 멈춤"; break; fi; fi
done
node -e 'const fs=require("fs");const p="ai-office/status.json";const j=JSON.parse(fs.readFileSync(p,"utf8"));j.codex={t:new Date().toISOString(),text:"쉬는 중",active:false};fs.writeFileSync(p,JSON.stringify(j));'
