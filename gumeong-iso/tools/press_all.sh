# 여러 단계 한꺼번에: 조각을 줄 세워 열네 개씩
[ -n "$G" ] || { echo "고도 경로 G 를 먼저 정하기"; exit 1; }
mkdir -p .godot/pa; rm -f .godot/pa/*
N=16
for s in "$@"; do for r in 부자 가난; do for k in $(seq 0 $((N-1))); do echo "$s $r $k"; done; done; done |
xargs -P 14 -L 1 sh -c 'timeout 400 "$G" --headless --fixed-fps 32 --path . -s tools/test_press_all.gd -- $0 $1 $2 '$N' > .godot/pa/$0_$1_$2.log 2>&1; [ $? -gt 1 ] && echo "시간 넘김 $0 $1 $2"; true'
grep -ah "누른 단추" .godot/pa/*.log | wc -l
grep -ah "FAIL\|SCRIPT" .godot/pa/*.log | sort | uniq -c | cut -c1-210
