extends Control
# 화면에 늘 떠 있는 작은 것들 (대표님 2026-12-25)
#  - 메뉴 왼쪽 선물상자: 일일보상, 그 왼쪽 트로피: 도전과제와 일일 미션 (대표님 2026-12-26)
#  - 왼쪽 벽 반원 손잡이: 누르면 다음 가게까지 할 일이 튀어나오고, 다시 누르면 들어간다
#  - 발주 버튼 위 얼굴: 부엉이 투자자·독수리 장사꾼이 와 있는 동안만
const UIArt = preload("res://shop3d/ui_art.gd")
const CornerText = preload("res://shop3d/corner_text.gd")
const ALERT = preload("res://art/blender_ui/09_alert.png")
const HANDLE := Vector2(20,40)
const TOP := 48.0   # 목록과 손잡이의 윗선. 목록 줄 수가 달라도 손잡이는 제자리
const FACE := 50.0
const BANG := Vector2(38,24)

var sim
var gift: Control
var gift_dot: TextureRect
var trophy: Control
var goal: Control        # 목록과 손잡이를 함께 담은 칸
var list: PanelContainer
var handle: Button
var unfolded := false
var sign := ""
var faces := {}
var tick := 0.0
var slide: Tween

func setup(game) -> void:
	sim = game
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(sim.SW,sim.SH)
	sim.hud_root.add_child(self)
	sim.hud_root.move_child(self,0)   # 펼친 메뉴보다 아래
	var b := UIArt.picture_button(self,load("res://art/blender_ui/gift.png"),Rect2(sim.SW-72,sim._hud_top(),26,26),"일일보상",3.0)
	b.name = "Gift"
	b.pressed.connect(func():
		_fold_menu()
		sim.daily_window.open())
	gift = b
	gift_dot = UIArt.picture(b,ALERT,Rect2(21,0,10,10))
	trophy = UIArt.picture_button(self,load("res://art/blender_ui/menu_goal.png"),Rect2(sim.SW-104,sim._hud_top(),26,26),"도전과제",3.0)
	trophy.name = "Trophy"
	trophy.pressed.connect(func():
		_fold_menu()
		if sim.order_panel.visible: sim._toggle_order()
		sim.goals.open(1 if sim.goals.missions.claimable() and not sim.goals.claimable() else 0))
	sim.goals.alert = UIArt.picture(trophy,ALERT,Rect2(21,0,10,10))
	sim.goals.alert.hide()
	goal = Control.new()
	goal.name = "Goal"
	goal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(goal)
	# 손잡이: 목록과 같은 어두운 반투명 반원에 메뉴 버튼과 같은 흰 줄 (대표님 2026-12-25)
	handle = Button.new()
	handle.name = "Handle"
	handle.accessibility_name = "다음 가게까지 할 일"
	handle.size = HANDLE+Vector2(10,16)   # 누르는 자리는 보이는 것보다 넓게
	handle.position.y = TOP-8
	for state in ["normal","hover","pressed","disabled","focus","hover_pressed"]: handle.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var half: StyleBoxFlat = sim.Storefront.hud_pill()
	half.set_corner_radius_all(0)
	half.corner_radius_top_right = int(HANDLE.y/2)
	half.corner_radius_bottom_right = int(HANDLE.y/2)
	half.corner_detail = 16
	handle.draw.connect(func():
		handle.draw_style_box(half,Rect2(0,8,HANDLE.x,HANDLE.y))
		var c := Vector2(9,8+HANDLE.y/2)
		var d := -2.5 if unfolded else 2.5
		handle.draw_polyline(PackedVector2Array([c+Vector2(-d,-5),c+Vector2(d,0),c+Vector2(-d,5)]),Color.WHITE,2.0,true))
	goal.add_child(handle)
	handle.pressed.connect(toggle)
	for one in [["owl","부엉이 투자자"],["eagle","독수리 장사꾼"]]:
		var face := UIArt.picture_button(self,load("res://art/blender_ui/face_%s.png" % one[0]),Rect2(46-FACE/2,sim.SH-86-FACE-2,FACE,FACE),one[1])
		face.name = "Face_"+one[0]
		# 손님 머리 위 느낌표와 같은 모양 (대표님 2026-12-25)
		var bang := Label.new()
		bang.name = "Bang"
		bang.text = "!"
		bang.add_theme_font_override("font",preload("res://fonts/jua_centered.tres"))
		bang.add_theme_font_size_override("font_size",26)
		bang.add_theme_color_override("font_color",Color("ff4b3e"))
		bang.add_theme_color_override("font_outline_color",Color.WHITE)
		bang.add_theme_constant_override("outline_size",7)
		bang.size = Vector2(14,28)
		bang.position = BANG
		bang.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bang.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		face.add_child(bang)
		face.hide()
		face.pressed.connect(func():
			_fold_menu()
			if one[0] == "owl": sim.investor.open()
			else: sim.merchant.open())
		faces[one[0]] = face
	_rebuild()

## 화면 크기가 바뀌었을 때
func reach() -> void:
	size = Vector2(sim.SW,sim.SH)
	gift.position = Vector2(sim.SW-75,sim._hud_top()-3)
	trophy.position = Vector2(sim.SW-107,sim._hud_top()-3)
	for who in faces: faces[who].position.y = sim.SH-88-FACE

func _fold_menu() -> void:
	if sim.drop_open: sim._toggle_drop()

func here(who: String) -> bool:
	if who == "owl": return sim.investor.waiting and not sim.investor.panel.visible
	return sim.merchant.trading and not sim.merchant.panel.visible

func _process(delta: float) -> void:
	tick -= delta
	if tick > 0: return
	tick = 0.2
	gift_dot.visible = sim.goals.daily.ready()
	var up := 0
	for who in faces:
		var face: Button = faces[who]
		var on := here(who)
		if on:
			face.position.y = sim.SH-88-FACE-(FACE+2)*up
			up += 1
		if on and not face.visible:   # 뿅 하고 나타난다
			face.scale = Vector2.ONE*0.4
			face.create_tween().set_ignore_time_scale(true).tween_property(face,"scale",Vector2.ONE,0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		face.visible = on
	if str([sim._store_title(),sim._store_rows()]) != sign: _rebuild()

func toggle() -> void:
	unfolded = not unfolded
	handle.queue_redraw()
	if slide: slide.kill()
	slide = create_tween().set_ignore_time_scale(true)
	slide.tween_property(goal,"position:x",_rest(),0.28 if unfolded else 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _rest() -> float: return 0.0 if unfolded else -list.size.x

func _rebuild() -> void:
	var lines: Array = sim._store_rows()
	sign = str([sim._store_title(),lines])
	if list:
		list.hide()
		list.queue_free()
	list = PanelContainer.new()
	list.name = "StoreBox"
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pill: StyleBoxFlat = sim.Storefront.hud_pill()
	pill.corner_radius_top_left = 0
	pill.corner_radius_bottom_left = 0
	pill.corner_radius_top_right = 0   # 손잡이가 윗선에 이어 붙는다 (대표님 2026-12-25)
	pill.content_margin_left = 22; pill.content_margin_right = 14; pill.content_margin_top = 8; pill.content_margin_bottom = 9
	list.add_theme_stylebox_override("panel",pill)
	goal.add_child(list)
	goal.move_child(list,0)
	goal.visible = not lines.is_empty()
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation",4)
	list.add_child(rows)
	var title := Label.new()
	title.text = sim._store_title()
	title.add_theme_font_size_override("font_size",15)
	title.add_theme_color_override("font_color",Color.WHITE)
	rows.add_child(title)
	for line in lines: rows.add_child(sim.decor._check_row(line[0],line[1]))
	list.size = list.get_combined_minimum_size().ceil()
	list.position.y = TOP
	list.accessibility_name = title.text
	handle.position.x = list.size.x
	if slide: slide.kill()
	goal.position.x = _rest()
	CornerText.center(list)
