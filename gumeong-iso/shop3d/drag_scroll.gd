extends Node
## 목록 창 손가락 끌기 스크롤 (대표님 2026-12-19: 연구 탭 스크롤 안 됨). 부모 ScrollContainer에 붙인다.
var scroll: ScrollContainer
var touching := false
var dragged := false
var from := Vector2.ZERO

func _ready() -> void:
	scroll = get_parent()
	scroll.scroll_deadzone = 100000   # 기본 끌기는 끄고 여기서 직접 처리

func _input(e: InputEvent) -> void:
	if not scroll.is_visible_in_tree(): return
	if e is InputEventScreenTouch and e.index == 0:
		if e.pressed:
			touching = scroll.get_global_rect().has_point(e.position)
			dragged = false
			from = e.position
		else:
			touching = false
	elif e is InputEventScreenDrag and e.index == 0 and touching:
		if not dragged and absf(e.position.y - from.y) > 9.0: dragged = true
		if dragged:
			var ratio := scroll.get_global_transform().get_scale().y
			scroll.scroll_vertical -= int(round(e.relative.y / maxf(ratio, 0.01)))
