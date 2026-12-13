#!/bin/sh
# 코덱스에게 묻고, 질문과 답을 사무실 기록에 남긴다. 기본은 읽기 전용, CODEX_SANDBOX=workspace-write 면 작업 폴더 안 파일을 고칠 수 있다.
# 사용법: sh ask_codex.sh <질문 파일> [작업 폴더]
HERE="$(cd "$(dirname "$0")" && pwd)"
Q="$1"
DIR="${2:-$HERE/../gumeong}"
CODEX="/c/Program Files/WindowsApps/OpenAI.Codex_26.1209.5187.0_x64__2p2nqsd0c76g0/app/resources/codex.exe"
ANS="$HERE/tmp_answer_$$.txt"

node "$HERE/log.js" claude say "@$Q"
node "$HERE/log.js" codex work "질문을 받아 코드를 읽는 중"
cd "$DIR" && "$CODEX" exec -m "${CODEX_MODEL:-gpt-6.3-astra}" -c model_reasoning_effort="${CODEX_EFFORT:-low}" -s "${CODEX_SANDBOX:-read-only}" --skip-git-repo-check -o "$ANS" - < "$Q"
if [ -s "$ANS" ]; then
  node "$HERE/log.js" codex say "@$ANS"
  cat "$ANS"
else
  node "$HERE/log.js" codex done "답을 만들지 못했어요"
fi
rm -f "$ANS"
