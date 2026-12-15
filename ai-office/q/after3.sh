#!/bin/bash
cd "C:/Users/jjh45/Documents/Codex/2026-12-13/gumeong-iso"
while ps -ef | grep -q "[c]odex_store3"; do sleep 5; done
bash ai-office/q/run_one.sh codex_store4 "편의점 바닥·벽 색 조금 어둡게 하는 중"
