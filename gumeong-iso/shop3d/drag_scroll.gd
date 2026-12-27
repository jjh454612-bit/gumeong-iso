extends Node
## 목록 창 손가락 끌기 스크롤 (대표님 2026-12-19: 연구 탭 스크롤 안 됨). 부모 ScrollContainer에 붙인다.
## 옆으로 넘기는 한 줄(건설·집 가구·백화점 매장)도 같은 방식으로 민다 (2026-12-27: 손가락으로 안 넘어가서 뒤 칸을 못 눌렀음)
## 스크롤 막대는 숨기고, 떠 있는 창 어디를 위아래로 끌어도 목록이 움직인다 (대표님 2026-12-21).
var scroll: ScrollContainer
var area: Control   # 끌기를 받는 범위: 따로 안 주면 목록을 담은 창 전체
var touching := false
var side := false   # 옆으로 넘기는 줄
var dragged := false
var from := Vector2.ZERO
var snap := 0.0   # 0보다 크면 이 간격(한 줄 높이)에 맞춰 멈춘다: 줄이 잘려 보이지 않게
var settle: Tween

## 어느 ScrollContainer에든 붙인다. 이미 붙어 있으면 그대로 둔다.
static func attach(target: ScrollContainer, on: Control = null, step := 0.0) -> void:
	for child in target.get_children(true):
		if child.get_script() == load("res://shop3d/drag_scroll.gd"): return
	var drag = load("res://shop3d/drag_scroll.gd").new()
	drag.area = on
	drag.snap = step
	target.add_child(drag)

func _ready() -> void:
	scroll = get_parent()
	scroll.scroll_deadzone = 100000   # 기본 끌기는 끄고 여기서 직접 처리
	side = scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED
	if side: area = scroll
	else:
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER

func _input(e: InputEvent) -> void:
	if not scroll.is_visible_in_tree(): return
	if e is InputEventScreenTouch and e.index == 0:
		if e.pressed:
			var box: Control = area if is_instance_valid(area) else _window()
			touching = box.get_global_rect().has_point(e.position)
			dragged = false
			from = e.position
			if touching and settle: settle.kill()
		else:
			if touching: _settle(scroll.scroll_vertical)
			touching = false
	elif e is InputEventScreenDrag and e.index == 0 and touching:
		if preload("res://shop3d/price_slider.gd").dragging: return
		var gone: Vector2 = e.position - from
		if not dragged and absf(gone.x if side else gone.y) > 9.0:
			dragged = true
			_cancel_press()
		if dragged:
			var ratio := maxf(scroll.get_global_transform().get_scale().y, 0.01)
			if side: scroll.scroll_horizontal -= int(round(e.relative.x / ratio))
			else: scroll.scroll_vertical -= int(round(e.relative.y / ratio))

	elif snap > 0.0 and e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		_settle(scroll.scroll_vertical + snap * (1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1))
		get_viewport().set_input_as_handled()

func _settle(goal: float) -> void:
	if snap <= 0.0: return
	var last := maxf(0.0,scroll.get_v_scroll_bar().max_value-scroll.size.y)
	if settle: settle.kill()
	settle = create_tween().set_ignore_time_scale(true)
	settle.tween_property(scroll,"scroll_vertical",int(clampf(roundf(goal/snap)*snap,0.0,last)),0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

## 끌기 시작한 손가락 밑의 버튼이 손을 뗄 때 눌리지 않게
func _cancel_press() -> void:
	for b in scroll.find_children("*","BaseButton",true,false):
		if not b.disabled and b.is_pressed() and not b.toggle_mode:
			b.disabled = true
			b.disabled = false

## 목록을 담은 떠 있는 창: 화면 전체를 덮는 어둡게 깔린 판 바로 아래까지 올라간다
func _window() -> Control:
	var node: Control = scroll
	var screen := scroll.get_viewport_rect().size
	while node.get_parent() is Control:
		var up: Control = node.get_parent()
		if up.get_global_rect().size.x >= screen.x - 1.0 and up.get_global_rect().size.y >= screen.y - 1.0: break
		node = up
	return node
