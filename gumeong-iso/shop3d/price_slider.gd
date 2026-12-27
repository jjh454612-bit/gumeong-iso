extends Control
## 가격 조절 막대 (대표님 2026-12-21): 5%씩 -30~+30%. 가운데가 0%, 올리면 오른쪽(주황), 내리면 왼쪽(초록).
## 손가락으로 끌거나 눌러서 바꾼다. 바뀔 때마다 changed(퍼센트)를 보낸다.

signal changed(pct: int)

const STEP := 5
const RANGE := 30
const KNOB := 8.0   # 손잡이 반지름 (시안과 같은 크기, 잡는 넓이는 막대 칸 전체)
const TRACK := 4.0
const UIArt = preload("res://shop3d/ui_art.gd")

var value := 0
var held := false

## 막대를 끄는 동안에는 목록 끌기 스크롤이 움직이지 않게 한다
static var dragging := false

func _init(start := 0) -> void:
	value = clampi(start, -RANGE, RANGE)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	accessibility_name = "가격 조절"

func _ready() -> void:
	texture_filter = UIArt.FILTER
	draw.connect(_paint)

func x_of(pct: int) -> float:
	var span := size.x - KNOB * 2.0
	return KNOB + span * (pct + RANGE) / (RANGE * 2.0)

## 막대와 눈금은 코드로 (대표님 2026-12-22: 선 위치가 정확해야 하니 코드로), 손잡이만 그림
func _paint() -> void:
	var mid := roundf(size.y / 2.0)
	var from := x_of(-RANGE)
	var to := x_of(RANGE)
	var here := x_of(value)
	var top := mid - TRACK / 2.0
	draw_rect(Rect2(from, top, to - from, TRACK), Color("cdb9a5"))
	draw_rect(Rect2(from, top, here - from, TRACK), Color("f4ae3d"))
	# 눈금 다섯 개: 양 끝 눈금이 막대의 끝, 나머지는 똑같은 간격
	for i in 5:
		var x := roundf(lerpf(from, to, i / 4.0))
		draw_rect(Rect2(x - 0.5, mid - 5.0, 1.0, 10.0), Color("a5855f"))
	draw_texture_rect(UIArt.KNOB, Rect2(here - KNOB, mid - KNOB, KNOB * 2.0, KNOB * 2.0), false)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		held = e.pressed
		dragging = e.pressed
		if e.pressed: _pick(e.position.x)
		accept_event()
	elif e is InputEventMouseMotion and held:
		_pick(e.position.x)
		accept_event()

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and not held: return
	if what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_EXIT_TREE:
		held = false
		dragging = false

func _pick(x: float) -> void:
	var span := size.x - KNOB * 2.0
	var raw := (x - KNOB) / maxf(span, 1.0) * RANGE * 2.0 - RANGE
	var pct := clampi(roundi(raw / STEP) * STEP, -RANGE, RANGE)
	if pct == value: return
	value = pct
	queue_redraw()
	changed.emit(value)

static func text_of(pct: int) -> String:
	return ("+%d%%" % pct) if pct > 0 else ("%d%%" % pct)
