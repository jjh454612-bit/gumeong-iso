extends Node3D
const UIArt = preload("res://shop3d/ui_art.gd")

const Lot := preload("res://shop3d/mart_parking.gd")

const Walk := preload("res://shop3d/walk.gd")
const Road := preload("res://shop3d/road.gd")
const PARK := Vector3(7.8, 0, 19.22)
const STAND := Vector3(8.75, 0, 13.75)
const BESIDE := STAND + Vector3(-2.5, 0, 0.25)
const DRIVER_OUT := Vector3(0.36, 0, 3.04)
const HANDLE := Vector3(0.0, 0, -2.56)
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
const MAIL_MONTH := 8   # 갈매기가 대회 신청서를 들고 오는 달에는 안 온다 (대표님 2026-12-26: 차 겹침 금지)
var checked := -1
var visit := -1
var depart_at := 0.0
var began := 0.0      # 장사꾼이 와 있어 늦게 온 만큼 (대표님 2026-12-22)
var postponed := false
var regular := -1    # 해마다 세 번 오는 평소 방문
var rescue := -1     # 돈이 말라 한 번 더 온 방문 (대표님 2026-12-26)
var leaving := false
var rolling := false   # 차가 움직이는 중
var aside := false     # 길가의 배달차를 비켜 나가는 중
var waiting := false
var panel := ColorRect.new()
var camera: Camera3D
var choices: Array[Button] = []

func restore(cfg: ConfigFile) -> void:
	checked = cfg.get_value("investor","checked",-1)
	visit = cfg.get_value("investor","visit",-1)
	depart_at = cfg.get_value("investor","depart_at",0.0)
	began = cfg.get_value("investor","began",0.0)
	regular = cfg.get_value("investor","regular",visit)
	rescue = cfg.get_value("investor","rescue",-1)

func write(cfg: ConfigFile) -> void:
	for key in ["checked","visit","depart_at","began","regular","rescue"]:
		cfg.set_value("investor",key,get(key))

func month_id() -> int:
	return sim.year * 12 + sim.month

# 1년에 3번: 1~4월, 5~8월, 9~12월마다 한 번씩, 그 기간 안의 아무 달에 온다 (장사꾼 달은 뺌). 대표님 2026-12-18
func _term(id: int) -> int:
	return ((id - 1) / 12) * 3 + ((id - 1) % 12) / 4

func new_month() -> void:
	if checked >= month_id(): return
	# 불러서 온 장사꾼이 있으면 그 차가 떠난 뒤에 뽑는다 (차 겹침 금지)
	if sim.merchant.car and sim.merchant.busy():
		postponed = true
		return
	var late: float = sim.day_t if postponed else 0.0
	postponed = false
	checked = month_id()
	if sim.month in [sim.merchant.VISIT_MONTH,MAIL_MONTH]: return
	if _regular_turn():
		regular = checked
		visit = checked
		began = late
		depart_at = READY_AT + sim.DAY_LEN
	elif late < sim.DAY_LEN*0.5 and (_stuck() or _short_of_money()):
		rescue = checked
		visit = checked
		began = late
		depart_at = sim.DAY_LEN - late - READY_AT - 6.0   # 다음 달 평소 방문과 차가 겹치지 않게 그달 안에 떠난다

func _regular_turn() -> bool:
	if sim.year < 1 or (regular >= 0 and _term(regular) == _term(checked)): return false
	var left := 0
	for m in range(sim.month, ((sim.month - 1) / 4 + 1) * 4 + 1):
		if m not in [sim.merchant.VISIT_MONTH,MAIL_MONTH]: left += 1
	return randf() < 1.0 / left

# 달이 바뀔 때 가진 돈이 지난달 매출의 3분의 1도 안 되면 넉 달에 한 번까지 더 온다. 첫해에도 온다 (대표님 2026-12-26)
## 물건도 없고 가장 싼 물건 열 개도 못 살 만큼 돈이 없으면 막히지 않게 그달에 꼭 온다
func _stuck() -> bool:
	if gone_at() > checked*sim.DAY_LEN or not sim.pending.is_empty() or sim.ITEMS.any(func(it): return sim._stock_count(it.id) > 0): return false
	return sim.money < sim.ITEMS.map(func(it): return int(it.cost)*10).min()

func _short_of_money() -> bool:
	if rescue >= 0 and _term(rescue) == _term(checked): return false
	if sim.records.months.size() < 2 or gone_at() > checked*sim.DAY_LEN: return false
	return sim.money < last_month_sales()/3

# 장사꾼은 부엉이 차가 완전히 떠난 뒤에 온다 (대표님 2026-12-19: 차 겹침 금지)
func march_delay() -> float:
	var gone := began + depart_at + READY_AT + (2.5 if sim.merchant.mart else 0.0)
	if visit == month_id(): return maxf(0, gone)
	if visit != month_id()-1: return 0.0
	return maxf(0, gone - sim.DAY_LEN)

# 투자자 차가 완전히 떠나는 시각
func gone_at() -> float:
	return -1.0 if visit < 0 else visit*sim.DAY_LEN + began + depart_at + READY_AT + (2.5 if sim.merchant.mart else 0.0)

func age() -> float:
	return (month_id()-visit)*sim.DAY_LEN + sim.day_t - began

func hit(point: Vector2) -> bool:
	if not waiting or sim.edit_mode: return false
	var center := camera.unproject_position(boss.position + Vector3.UP * mark_height * 0.5)
	var radius := maxf(19,sim.SH*1.65/camera.size)
	if point.distance_to(center)>radius and point.distance_to(camera.unproject_position(mark.position))>radius: return false
	if sim.drop_open: sim._toggle_drop()
	open()
	return true

# 투자금 = 지난달 매출의 절반 (광고면 두 배). 대표님 2026-12-23
func offer() -> int:
	if rescue >= 0 and visit == rescue: return maxi(1000,last_month_sales()/4)
	return last_month_sales()/2   # 돈이 말라 온 방문은 절반만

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
const Talk = preload("res://shop3d/talk.gd")
var portrait_tex: Texture2D
var chat := Talk.new()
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
	if not portrait_tex: portrait_tex = Talk.portrait(shop_ref,self,"investor_owl").tex
	return portrait_tex

func open() -> void:
	if not waiting or panel.visible: return
	chat.build(sim,panel,_portrait(),"부엉이 투자자",-21.0)
	var box := chat.box
	var root := chat.root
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
		if i == 0: UIArt.segment(button,true)
		else: UIArt.button(button)
		choices.append(button)
		button.name = "Receive" if i == 0 else "Double"
		var title: Label = sim._catalog_caption(button,"받을게요" if i == 0 else "▶ 광고 x2",Rect2(9,0,56,24),10)
		title.add_theme_color_override("font_color",ink)
		title.name = "Title"
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		# 금액은 버튼 안 작은 흰 칸에 (대표님 2026-12-19: 글씨 줄이고 게임과 어울리게)
		var tag_box := Panel.new()
		tag_box.position = Vector2(64,2)
		tag_box.size = Vector2(52,20)
		tag_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag_box.add_theme_stylebox_override("panel",_flat(Color.TRANSPARENT,10))  # 금액 뒤 칸은 없앰 (대표님 2026-12-19)
		button.add_child(tag_box)
		var price: HBoxContainer = sim._price_row(tag_box,Rect2(0,0,52,20),0,"coin","",10)
		price.name = "Price"
		sim._catalog_price(price,12)
		price.bind_button(button,title)
		button.pressed.connect(accept.bind(i+1))
	var later := Button.new()
	UIArt.segment(later,true)
	later.name = "Later"
	later.position = Vector2(60,66)
	later.size = Vector2(62,22)
	choice_box.add_child(later)
	choice_box.visibility_changed.connect(func():
		if choice_box.is_visible_in_tree(): UIArt.CornerText.center(choice_box))
	sim._catalog_caption(later,"거절하기",Rect2(0,0,62,22),10).add_theme_color_override("font_color",sim.Storefront.MUTED)
	later.pressed.connect(decline)
	panel.show()
	refresh_prices()
	mark.hide()
	chat.enter(LINE,func(): chat.slide(choice_box))

func refresh_prices() -> void:
	if not panel.visible: return
	var amount := offer()
	for i in choices.size():
		var button := choices[i]
		var value: String = sim._comma(amount*(i+1))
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
	sim.money += offer()*multiplier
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
	panel.gui_input.connect(func(e: InputEvent): if Talk.tapped(e): chat.skip())
	sim.center_overlay(panel)
	car = shop.model("owl_limo", self)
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
	if postponed and not sim.merchant.busy():
		new_month()
		sim._save_stock()
	var elapsed := age()
	if dt > 0.0 and dt < 1.0 and visit >= 0 and elapsed >= 0.0 and elapsed <= dt+0.001 and not _road_clear():
		began += elapsed   # 움직이는 차가 있으면 조금 뒤에 온다
		elapsed = -1.0
	leaving = elapsed >= depart_at
	var duration := READY_AT + (2.5 if sim.merchant.mart else 0.0)
	waiting = elapsed >= duration and not leaving
	if not waiting: panel.hide()
	car.visible = visit >= 0 and elapsed >= 0.0 and elapsed < depart_at + duration
	rolling = false
	if not car.visible:
		aide.hide()
		boss.hide()
		mark.hide()
		return
	var t := duration - (elapsed-depart_at) if leaving else minf(elapsed,duration)
	# 뒷문을 닫은 뒤 보도를 걷는 구간만 늘린다.
	if sim.merchant.mart and t > 12.3:
		t = remap(t, 12.3, duration, 12.3, READY_AT)
	if leaving and dt > 0.0 and dt < 1.0 and t < 3.2 and t+dt >= 3.2:   # 이제 막 나갈 참
		aside = shop_ref.delivery != null and shop_ref.delivery.van.visible
		if not _road_clear():
			depart_at += 3.2001-t
			t = 3.2001
	rolling = t < 3.2
	var travel := 49.0 * pow(1.0 - minf(t / 3.2, 1.0), 2)
	if sim.merchant.mart:
		travel = Lot.drive(car, Lot.SEDAN, 1.0-minf(t/3.2,1.0), not leaving, true) / Lot.SIZE
	else:
		car.position = PARK + Vector3.RIGHT * (-travel if leaving else travel)
		car.rotation.y = 0.0
		if leaving and aside:   # 배달차가 서 있으면 바깥 차선으로 비켜 나간다
			var go := 1.0-minf(t/3.2,1.0)   # 조금 후진했다가 나간다
			var shift: float = 2.4*smoothstep(0.0,0.25,go) if go < 0.25 else 2.4-51.4*((go-0.25)/0.75)**2
			car.position.x = PARK.x+shift
			travel = -shift
			var out := 0.0 if go < 0.25 else 1.0-smoothstep(-0.6,2.4,shift)
			car.position.z += 4.1*out
			car.rotation.y = 0.3*sin(PI*out)
	for wheel in wheels:
		wheel.rotation.z = (travel if sim.merchant.mart or leaving else -travel) / wheel.position.y
	driver_door.rotation.y = -1.18 * (smoothstep(3.35, 3.9, t) - smoothstep(4.6, 5.12, t))
	# 투자자가 내리면 비서가 뒷문을 닫는다 (대표님 2026-12-17)
	rear_door.rotation.y = -1.22 * (smoothstep(9.8, 10.54, t) - smoothstep(11.75, 12.3, t))
	_pose_aide(t, dt)
	_pose_boss(t, dt)
	_pose_mark(dt)

func _road_clear() -> bool:
	return shop_ref == null or not shop_ref.traffic or Road.clear(shop_ref,car,Lot.SEDAN if sim.merchant.mart else PARK.x,sim.merchant.mart)

func _exit_seat(owl: Node3D, seat: Vector3, outside: Vector3, progress: float) -> void:
	owl.position = car.position + car.basis * seat.lerp(outside, progress)
	owl.position.y += 0.32 * sin(PI * progress)
	owl.scale = Vector3.ONE * lerpf(0.45, 1.0, progress)

func _pose_aide(t: float, dt: float) -> void:
	aide.visible = t >= 3.79
	if not aide.visible: return
	var before := aide.position
	_exit_seat(aide, Vector3(-0.52, 0.85, 1.12), DRIVER_OUT, smoothstep(3.79, 4.6, t))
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
	_exit_seat(boss, Vector3(1.02, 0.85, -1.12), REAR_OUT, smoothstep(10.64, 11.56, t))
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
