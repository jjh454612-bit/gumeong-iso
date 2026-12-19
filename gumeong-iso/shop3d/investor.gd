extends Node3D

const Lot := preload("res://shop3d/mart_parking.gd")

const Walk := preload("res://shop3d/walk.gd")
const PARK := Vector3(7.8, 0, 19.22)
const STAND := Vector3(8.75, 0, 13.75)
const BESIDE := STAND + Vector3(-2.5, 0, 0.25)
const DRIVER_OUT := Vector3(0.36, 0, 3.04)
const HANDLE := Vector3(-0.12, 0, -2.34)
const ASIDE := Vector3(-1.13, 0, -3.66)
const REAR_OUT := Vector3(0.45, 0, -3.5)
const BOSS_ARRIVAL := 12.94

var car: Node3D
var aide: Node3D
var boss: Node3D
var driver_door: Node3D
var rear_door: Node3D
var wheels: Array[Node3D] = []
var route := Curve3D.new()
var sim
var mark := Label3D.new()
var mark_height := 0.0
var mark_bob := 0.0
const READY_AT := 13.45
var checked := -1
var visit := -1
var depart_at := 0.0
var leaving := false
var waiting := false
var panel := ColorRect.new()
var camera: Camera3D
var choices: Array[Button] = []

func restore(cfg: ConfigFile) -> void:
	checked = cfg.get_value("investor","checked",-1)
	visit = cfg.get_value("investor","visit",-1)
	depart_at = cfg.get_value("investor","depart_at",0.0)

func write(cfg: ConfigFile) -> void:
	for key in ["checked","visit","depart_at"]:
		cfg.set_value("investor",key,get(key))

func month_id() -> int:
	return sim.year * 12 + sim.month

# 1년에 3번: 1~4월, 5~8월, 9~12월마다 한 번씩, 그 기간 안의 아무 달에 온다 (장사꾼 달은 뺌). 대표님 2026-12-18
func _term(id: int) -> int:
	return ((id - 1) / 12) * 3 + ((id - 1) % 12) / 4

func new_month() -> void:
	if checked >= month_id(): return
	checked = month_id()
	if sim.year < 1 or sim.month == sim.merchant.VISIT_MONTH: return
	if visit >= 0 and _term(visit) == _term(checked): return
	var left := 0
	for m in range(sim.month, ((sim.month - 1) / 4 + 1) * 4 + 1):
		if m != sim.merchant.VISIT_MONTH: left += 1
	if randf() < 1.0 / left:
		visit = checked
		depart_at = READY_AT + sim.DAY_LEN

# 장사꾼은 부엉이 차가 완전히 떠난 뒤에 온다 (대표님 2026-12-19: 차 겹침 금지)
func march_delay() -> float:
	var gone := depart_at + READY_AT + (2.5 if sim.merchant.mart else 0.0)
	if visit == month_id(): return maxf(0, gone)
	if visit != month_id()-1: return 0.0
	return maxf(0, gone - sim.DAY_LEN)

func age() -> float:
	return (month_id()-visit)*sim.DAY_LEN + sim.day_t

func hit(point: Vector2) -> bool:
	if not waiting or sim.edit_mode: return false
	var center := camera.unproject_position(boss.position + Vector3.UP * mark_height * 0.5)
	var radius := maxf(19,sim.SH*1.65/camera.size)
	if point.distance_to(center)>radius and point.distance_to(camera.unproject_position(mark.position))>radius: return false
	if sim.drop_open: sim._toggle_drop()
	open()
	return true

# 투자금 = 지난달 매출 그대로 (광고면 두 배). 대표님 2026-12-18
func last_month_sales() -> int:
	if sim.records.months.is_empty(): return int(sim.records.cur.get("sales",0))
	return int(sim.records.months.back().sales)

func recent_sales() -> int:
	var total := int(sim.records.cur.get("sales",0))
	for entry in sim.records.months.slice(-11):
		total += int(entry.sales)
	return total

# ---------- 대화창 (대표님 2026-12-18: 게임에서 흔히 쓰는 대화창 느낌으로) ----------
const LINE := "가게가 참 예뻐서 발길이 멈췄어요.\n이런 가게라면 저도 투자하고 싶네요.\n사장님, 제 투자를 받아 주시겠어요?"
var shop_ref
var portrait_tex: Texture2D
var talk: Label
var talk_tween: Tween
var more: Label
var choice_box: Control

func _flat(fill: Color, radius: int, edge := Color.TRANSPARENT, border := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.set_corner_radius_all(radius)
	s.border_color = edge
	s.set_border_width_all(border)
	s.anti_aliasing = true
	return s

func _portrait() -> Texture2D:
	if portrait_tex: return portrait_tex
	var view := SubViewport.new()
	view.size = Vector2i(320,360)
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(view)
	var owl: Node3D = shop_ref.model("investor_owl", view)
	owl.rotation.y = 0.35
	var cam := Camera3D.new()
	view.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.rotation_degrees = Vector3(-6,0,0)
	var bounds := AABB()
	var first := true
	for part in view.find_children("*","MeshInstance3D",true,false):
		var box: AABB = (cam.transform.inverse()*part.global_transform)*part.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	cam.size = bounds.size.y*1.04
	cam.position = cam.basis*(bounds.get_center()+Vector3.BACK*20)
	cam.environment = Environment.new()
	cam.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color = Color.WHITE
	cam.environment.ambient_light_energy = 0.72
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-40,-30,0)
	key.light_energy = 0.5
	view.add_child(key)
	portrait_tex = view.get_texture()
	return portrait_tex

func _tw() -> Tween:
	return panel.create_tween().set_ignore_time_scale(true)

func open() -> void:
	if not waiting or panel.visible: return
	for child in panel.get_children():
		panel.remove_child(child)
		child.queue_free()
	var off: float = floorf((sim.SW-360.0)*0.5)
	var sw: float = sim.SW
	var sh: float = sim.SH
	var root := Control.new()
	root.position = Vector2(-off,0)
	root.size = Vector2(sw,sh)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(root)
	# 대화 상자: 화면 아래쪽에 넓게
	var bh := 84.0
	var bw := minf(sw-28, 400.0)  # 대화 상자 크기 줄임 (대표님 2026-12-19)
	var box := Panel.new()
	box.position = Vector2(round((sw-bw)/2), sh-bh-12)
	box.size = Vector2(bw, bh)
	box.add_theme_stylebox_override("panel",sim.Storefront.box(sim.Storefront.PAPER,18,4,Color("4a3426")))
	root.add_child(box)
	var inner := Panel.new()
	inner.position = Vector2(5,5)
	inner.size = box.size-Vector2(10,10)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_stylebox_override("panel",_flat(Color.TRANSPARENT,14,Color("ead8bd"),2))
	box.add_child(inner)
	box.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: _skip())
	# 부엉이 얼굴: 상자 왼쪽에 서서 위로 솟음
	var face := TextureRect.new()
	face.texture = _portrait()
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.size = Vector2(124,140)
	face.position = Vector2(box.position.x-21, box.position.y-face.size.y+56)  # 왼쪽 끝을 상자에 맞춤 (대표님 2026-12-19)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 상자 왼쪽 끝 밖으로 나온 팔은 잘라 낸다 (대표님 2026-12-19)
	var frame := Control.new()
	frame.clip_contents = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.position = Vector2(box.position.x, face.position.y-20)
	frame.size = Vector2(face.size.x+40, box.position.y-frame.position.y+20)
	root.add_child(frame)
	root.move_child(frame, 0)
	face.position -= frame.position
	frame.add_child(face)
	# 이름표
	var tag := Panel.new()
	tag.size = Vector2(96,24)
	tag.position = Vector2(box.position.x, box.position.y-12)  # 이름표는 부엉이 밑 (대표님 2026-12-19)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_theme_stylebox_override("panel",_flat(Color("4a3426"),12))
	root.add_child(tag)
	var name_label: Label = sim._catalog_caption(tag,"부엉이 투자자",Rect2(0,0,96,24),12)
	name_label.add_theme_color_override("font_color",Color("ffe9b8"))
	# 대사: 한 글자씩
	talk = sim._catalog_caption(box,LINE,Rect2(28,16,box.size.x-56,bh-24),15)
	sim._speech(talk,15)
	talk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	talk.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	talk.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	talk.visible_ratio = 0.0
	more = sim._catalog_caption(box,"▼",Rect2(box.size.x-28,bh-26,20,20),12)
	more.add_theme_color_override("font_color",Color("c07a3a"))
	more.hide()
	# 고르기: 오른쪽에 쌓아서
	choice_box = Control.new()
	choice_box.size = Vector2(122, 88)
	choice_box.position = Vector2(box.position.x+box.size.x-choice_box.size.x, box.position.y-choice_box.size.y-10)
	choice_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	choice_box.hide()
	root.add_child(choice_box)
	choices.clear()
	for i in 2:
		var button: Button = sim.decor.action_button(choice_box,Rect2(0,i*32,122,28),"")
		# 색은 대화 상자와 같은 크림·갈색 (대표님 2026-12-19)
		var ink := Color("4a3426")
		var fills := [Color("fff7ea"),Color("fdebc8"),Color("f3dcb4")] if i == 0 else [Color("ffe3a8"),Color("ffeabb"),Color("f5cf86")]
		button.add_theme_stylebox_override("normal",sim.Storefront.box(fills[0],11,2,ink))
		button.add_theme_stylebox_override("hover",sim.Storefront.box(fills[1],11,2,ink))
		button.add_theme_stylebox_override("pressed",sim.Storefront.box(fills[2],11,1,ink))
		for k in ["font_color","font_hover_color","font_pressed_color"]: button.add_theme_color_override(k,ink)
		choices.append(button)
		button.name = "Receive" if i == 0 else "Double"
		var title: Label = sim._catalog_caption(button,"받을게요" if i == 0 else "▶ 광고 x2",Rect2(9,0,56,28),10)
		title.add_theme_color_override("font_color",ink)
		title.name = "Title"
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		# 금액은 버튼 안 작은 흰 칸에 (대표님 2026-12-19: 글씨 줄이고 게임과 어울리게)
		var tag_box := Panel.new()
		tag_box.position = Vector2(64,4)
		tag_box.size = Vector2(52,20)
		tag_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag_box.add_theme_stylebox_override("panel",_flat(Color.TRANSPARENT,10))  # 금액 뒤 칸은 없앰 (대표님 2026-12-19)
		button.add_child(tag_box)
		var price: HBoxContainer = sim._price_row(tag_box,Rect2(0,0,52,20),0,"coin","",10)
		price.name = "Price"
		sim._catalog_price(price,12)
		button.pressed.connect(accept.bind(i+1))
	var later := Button.new()
	sim.Storefront.button(later)
	later.name = "Later"
	later.position = Vector2(60,66)
	later.size = Vector2(62,22)
	choice_box.add_child(later)
	sim._catalog_caption(later,"거절하기",Rect2(0,0,62,22),10).add_theme_color_override("font_color",sim.Storefront.MUTED)
	later.pressed.connect(decline)
	panel.show()
	refresh_prices()
	mark.hide()
	# 등장: 상자는 아래에서, 얼굴은 옆에서
	var box_y := box.position.y
	box.position.y += 40
	box.modulate.a = 0
	face.position.x -= 50
	face.modulate.a = 0
	tag.modulate.a = 0
	var t := _tw().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(box,"position:y",box_y,0.28)
	t.tween_property(box,"modulate:a",1.0,0.15)
	t.tween_property(face,"position:x",face.position.x+50,0.32).set_delay(0.06)
	t.tween_property(face,"modulate:a",1.0,0.15).set_delay(0.06)
	t.tween_property(tag,"modulate:a",1.0,0.15).set_delay(0.18)
	t.chain().tween_callback(_type)

func _type() -> void:
	if not is_instance_valid(talk): return
	talk_tween = _tw()
	talk_tween.tween_property(talk,"visible_ratio",1.0,LINE.length()*0.035)
	talk_tween.tween_callback(_done)

func _skip() -> void:
	if not is_instance_valid(talk) or talk.visible_ratio >= 1.0: return
	if talk_tween: talk_tween.kill()
	talk.visible_ratio = 1.0
	_done()

func _done() -> void:
	if not is_instance_valid(more) or choice_box.visible: return
	more.show()
	var blink := more.create_tween().set_ignore_time_scale(true).set_loops()
	blink.tween_property(more,"position:y",more.position.y+3,0.35)
	blink.tween_property(more,"position:y",more.position.y,0.35)
	choice_box.show()
	var bx := choice_box.position.x
	choice_box.position.x += 30
	choice_box.modulate.a = 0
	var t := _tw().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(choice_box,"position:x",bx,0.25)
	t.tween_property(choice_box,"modulate:a",1.0,0.15)

func refresh_prices() -> void:
	if not panel.visible: return
	var sales := last_month_sales()
	for i in choices.size():
		var button := choices[i]
		var value: String = sim._comma(sales*(i+1))
		var row: Node = button.find_child("Price",true,false)
		row.get_node("Amount").text = value
		row.accessibility_name = "동전 " + value
		button.accessibility_name = ("받기" if i == 0 else "광고 두 배 받기") + " 동전 " + value
	_fit_choices()

# 버튼 폭을 글씨에 딱 맞춰 가운데 빈 곳을 줄인다 (대표님 2026-12-19)
func _fit_choices() -> void:
	const PAD := 9.0
	const GAP := 10.0
	var title_w := 0.0
	var price_w := 0.0
	for button in choices:
		var title: Label = button.get_node("Title")
		var row: HBoxContainer = button.find_child("Price",true,false)
		var amount: Label = row.get_node("Amount")
		title_w = maxf(title_w, title.get_theme_font("font").get_string_size(title.text,HORIZONTAL_ALIGNMENT_LEFT,-1,title.get_theme_font_size("font_size")).x)
		price_w = maxf(price_w, row.get_node("Icon").custom_minimum_size.x + row.get_theme_constant("separation") + amount.get_theme_font("font").get_string_size(amount.text,HORIZONTAL_ALIGNMENT_LEFT,-1,amount.get_theme_font_size("font_size")).x)
	var w := ceilf(PAD + title_w + GAP + price_w + PAD)
	var right := choice_box.position.x + choice_box.size.x
	choice_box.size.x = w
	choice_box.position.x = right - w
	for button in choices:
		button.size.x = w
		var title: Label = button.get_node("Title")
		title.position.x = PAD
		title.size.x = title_w + 2
		var box: Control = button.find_child("Price",true,false).get_parent()
		box.position.x = w - PAD - price_w
		box.size.x = price_w
		var row: HBoxContainer = box.get_node("Price")
		row.size.x = price_w
		row.alignment = BoxContainer.ALIGNMENT_END
	var later: Control = choice_box.get_node("Later")
	later.position.x = w - later.size.x

# 거절하면 돈 없이 돌아간다 (대표님 2026-12-19)
func decline() -> void:
	if not waiting or not panel.visible or age() >= depart_at: return
	panel.hide()
	depart_at = age()
	tick(0)
	sim._save_stock()

func accept(multiplier: int) -> void:
	if not waiting or not panel.visible or age() >= depart_at: return
	panel.hide()
	depart_at = age()
	sim.money += last_month_sales()*multiplier
	sim._refresh_money_label()
	tick(0)
	sim._save_stock()

func setup(shop) -> void:
	sim = shop.sim
	shop_ref = shop
	camera = shop.camera
	panel.theme = sim.decor.modal.theme
	panel.color = sim.Storefront.DIM
	panel.hide()
	sim.decor.modal.get_parent().add_child(panel)
	sim.center_overlay(panel)
	car = shop.model("luxury_sedan", self)
	shop.weather_fx.lighting.add_headlights(car,["fffdee"],["ff4635"])
	shop.weather_fx.track_car(car, shop.weather_fx.lighting._aabb_of(car).size.z*0.36)
	driver_door = car.get_node("Door")
	rear_door = car.get_node("RearDoor")
	for part in car.get_children():
		if part.name.begins_with("Wheel"):
			wheels.append(part)
	aide = shop.model("secretary_owl", self)
	boss = shop.model("investor_owl", self)
	Walk.new().bind(aide, "eagle")
	Walk.new().bind(boss, "eagle")
	mark.text = "!"
	mark.font = preload("res://fonts/jua_centered.tres")
	mark.font_size = 150
	mark.outline_size = 34
	mark.modulate = Color("ff4b3e")
	mark.outline_modulate = Color("ffffff")
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.no_depth_test = true
	mark.pixel_size = 0.013
	mark.visible = false
	add_child(mark)
	mark_height = shop.weather_fx.lighting._aabb_of(boss).end.y
	# 차 앞 범퍼(-X)를 돌아 인도(-Z) 쪽으로. 거리를 기준으로 걸음을 맞춘다.
	route.add_point(DRIVER_OUT, Vector3.ZERO, Vector3.LEFT * 2.0)
	route.add_point(Vector3(-3.85, 0, 3.04), Vector3.RIGHT, Vector3.LEFT * 1.45)
	route.add_point(Vector3(-5.8, 0, 0), Vector3.BACK * 2.2, Vector3.FORWARD * 2.2)
	route.add_point(Vector3(-3.85, 0, -2.85), Vector3.LEFT * 1.45, Vector3.RIGHT)
	route.add_point(HANDLE, Vector3.LEFT * 1.5)
	# 기존 저장 파일을 월중에 열면 다음 달부터 추첨한다.
	if sim.year >= 1 and checked < month_id() and sim.day_t == 0:
		new_month()
		sim.decor.save()
	# 확인용: 치트 실행에 owl 을 붙이면 부엉이가 바로 온다
	if sim.cheat and "owl" in OS.get_cmdline_user_args():
		visit = month_id()
		depart_at = READY_AT + sim.DAY_LEN
	tick(0)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if is_instance_valid(car) and car.visible:
			sim._save_stock()

func tick(dt: float) -> void:
	var elapsed := age()
	leaving = elapsed >= depart_at
	var duration := READY_AT + (2.5 if sim.merchant.mart else 0.0)
	waiting = elapsed >= duration and not leaving
	if not waiting: panel.hide()
	car.visible = visit >= 0 and elapsed < depart_at + duration
	if not car.visible:
		aide.hide()
		boss.hide()
		mark.hide()
		return
	var t := duration - (elapsed-depart_at) if leaving else minf(elapsed,duration)
	# 뒷문을 닫은 뒤 보도를 걷는 구간만 늘린다.
	if sim.merchant.mart and t > 12.3:
		t = remap(t, 12.3, duration, 12.3, READY_AT)
	var travel := 49.0 * pow(1.0 - minf(t / 3.2, 1.0), 2)
	if sim.merchant.mart:
		travel = Lot.drive(car, Lot.SEDAN, 1.0-minf(t/3.2,1.0), not leaving, true) / Lot.SIZE
	else:
		car.position = PARK + Vector3.RIGHT * (-travel if leaving else travel)
	for wheel in wheels:
		wheel.rotation.z = (travel if sim.merchant.mart or leaving else -travel) / wheel.position.y
	driver_door.rotation.y = -1.18 * (smoothstep(3.35, 3.9, t) - smoothstep(4.6, 5.12, t))
	# 투자자가 내리면 비서가 뒷문을 닫는다 (대표님 2026-12-17)
	rear_door.rotation.y = -1.22 * (smoothstep(9.8, 10.54, t) - smoothstep(11.75, 12.3, t))
	_pose_aide(t, dt)
	_pose_boss(t, dt)
	_pose_mark(dt)

func _exit_seat(owl: Node3D, seat: Vector3, outside: Vector3, progress: float) -> void:
	owl.position = car.position + car.basis * seat.lerp(outside, progress)
	owl.position.y += 0.32 * sin(PI * progress)
	owl.scale = Vector3.ONE * lerpf(0.45, 1.0, progress)

func _pose_aide(t: float, dt: float) -> void:
	aide.visible = t >= 3.79
	if not aide.visible: return
	var before := aide.position
	_exit_seat(aide, Vector3(-0.52, 0.65, 1.12), DRIVER_OUT, smoothstep(3.79, 4.6, t))
	if t < 5.14:
		aide.rotation.y = (PI if leaving else -PI) * 0.5 * smoothstep(4.6, 5.14, t)
	elif t < 9.45:
		var length := route.get_baked_length()
		var d := length * inverse_lerp(5.14, 9.45, t)
		aide.position = car.position + car.basis * route.sample_baked(d)
		var dir := route.sample_baked(minf(length, d + 0.3)) - route.sample_baked(maxf(0, d - 0.3))
		if leaving:
			dir = -dir
		aide.rotation.y = lerp_angle(atan2(dir.x, dir.z), 0, smoothstep(9.1, 9.45, t))
	else:
		# 문이 뒤쪽 경첩을 중심으로 열리는 동안 한 발 물러서 통로를 비운다.
		var pull := smoothstep(9.8, 10.54, t)
		var follow := clampf(inverse_lerp(12.3, 13.32, t), 0, 1) if sim.merchant.mart else smoothstep(12.25, 13.12, t)
		var start := car.position + car.basis * HANDLE.lerp(ASIDE, pull)
		aide.position = Lot.walk(start, Vector3(4.6,0,13.4), follow) if sim.merchant.mart else start.lerp(BESIDE, follow)
		aide.rotation.y = 1.45 * pull + 1.46 * smoothstep(12.0, 12.45, t)
		aide.rotation.y = lerp_angle(aide.rotation.y, 0.24, smoothstep(12.85, 13.45, t))
	if leaving and t > 12.25:
		aide.rotation.y = lerp_angle(1.45,0.24,smoothstep(12.9,13.45,t))
	if sim.merchant.mart:
		if t < 12.25:
			aide.rotation.y += car.rotation.y
		else:
			aide.rotation.y = _walk_yaw(aide, t, 0.24)
	var walk: Walk = aide.get_node("Walk")
	walk.advance(before.distance_to(aide.position) if t >= 5.14 else 0.0, dt)
	var reach := smoothstep(9.44, 9.8, t) - smoothstep(10.05, 10.47, t) + smoothstep(11.5, 11.75, t) - smoothstep(12.1, 12.4, t)
	if reach > 0:
		for arm in walk.arms:
			if arm.position.x > 0:
				arm.rotation.x = -2.05 * reach

func _walk_yaw(owl: Node3D, t: float, final: float) -> float:
	var yaw := PI if owl.position.z > Lot.AISLE + 0.05 else -PI/2
	return lerp_angle(yaw + (PI if leaving else 0), final, smoothstep(12.96, READY_AT, t))

func _pose_boss(t: float, dt: float) -> void:
	boss.visible = t >= 10.64
	if not boss.visible: return
	var before := boss.position
	_exit_seat(boss, Vector3(1.02, 0.65, -1.12), REAR_OUT, smoothstep(10.64, 11.56, t))
	var progress := smoothstep(11.72, BOSS_ARRIVAL, t)
	if sim.merchant.mart:
		progress = clampf(inverse_lerp(11.72, 13.18, t), 0, 1)
		boss.position = Lot.walk(boss.position, Vector3(7.1,0,13.4), progress)
	else:
		boss.position = boss.position.lerp(STAND, progress)
	boss.rotation.y = PI - 0.25 * smoothstep(11.5, 11.85, t)
	boss.rotation.y = lerp_angle(boss.rotation.y, -0.22, smoothstep(12.66, 13.36, t))
	if leaving:
		boss.rotation.y = lerp_angle(0.24,-0.22,smoothstep(12.8,13.45,t))
	if sim.merchant.mart:
		boss.rotation.y = _walk_yaw(boss, t, -0.22) if t >= 11.72 else PI + car.rotation.y
	boss.get_node("Walk").advance(before.distance_to(boss.position) if t >= 11.72 else 0.0, dt)

func _pose_mark(dt: float) -> void:
	mark.visible = waiting and not panel.visible and not sim.edit_mode
	if not mark.visible: return
	mark_bob += dt
	mark.position = boss.position + Vector3.UP*(mark_height*boss.scale.y + 0.9 + sin(mark_bob*4.0)*0.14)
	mark.scale = Vector3.ONE*(1.0 + 0.08*sin(mark_bob*8.0))
