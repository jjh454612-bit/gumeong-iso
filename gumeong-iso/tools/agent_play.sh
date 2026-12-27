# 에이전트용 게임 조종
#   켜기: bash tools/agent_play.sh <이름> 켜기        (뒤에서 계속 돌게)
#   하기: bash tools/agent_play.sh <이름> 누르기 x y | 끌기 x1 y1 x2 y2 | 기다리기 초 | 끝
n=$1; what=$2; shift 2; d="$(pwd -W)/.godot/agent/$n"
if [ "$what" = 켜기 ]; then
	mkdir -p "$d/save"; rm -f "$d/cmd.txt" "$d/done.txt" "$d/shot.png"
	APPDATA="$(cygpath -w "$d/save")" SEC=${SEC:-3300} bash .godot/hid.sh "agent_$n" --resolution 1280x720 -s tools/agent_play.gd -- "$d" $MORE
	exit
fi
i=$(( $(cat "$d/n.txt" 2>/dev/null || echo 0) + 1 )); echo $i > "$d/n.txt"
printf '%s %s %s\n' "$i" "$what" "$*" > "$d/cmd.txt"
for k in $(seq 400); do
	[ "$(cut -d' ' -f1 "$d/done.txt" 2>/dev/null)" = "$i" ] && { echo "$(cat "$d/done.txt") → $d/shot.png"; exit; }
	sleep 0.1
done
echo "대답 없음 (게임이 멈췄거나 꺼짐). 기록: .godot/hidlog/agent_$n.log"
