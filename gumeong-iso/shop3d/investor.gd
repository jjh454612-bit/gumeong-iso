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

func new_month() -> void:
	if checked >= month_id(): return
	checked = month_id()
	if sim.year < 1 or sim.month == 3 or checked - visit <= 3: return
	if randf() < 0.2:
		visit = checked
		depart_at = READY_AT + sim.DAY_LEN

func march_delay() -> float:
	if visit != month_id()-1: return 0.0
	return maxf(0, depart_at + READY_AT - sim.DAY_LEN)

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

func recent_sales() -> int:
	var total := int(sim.records.cur.get("sales",0))
	for entry in sim.records.months.slice(-11):
		total += int(entry.sales)
	return total

func open() -> void:
	if not waiting or panel.visible: return
	for child in panel.get_children():
		panel.remove_child(child)
		child.queue_free()
	var card: Panel = sim._dialog(panel,Vector2(336,236))
	sim._sheet_header(card,"부엉이 투자자",panel.hide)
	sim._catalog_caption(card,"가게가 참 예뻐서 발길이 멈췄어요.\n이런 가게라면 저도 투자하고 싶어요.\n사장님, 제 투자를 받아 주시겠어요?",Rect2(10,55,316,76),15)
	choices.clear()
	for i in 2:
		var title := "받기" if i == 0 else "▶ 광고  두 배 받기"
		var button: Button = sim.decor.action_button(card,Rect2(14+i*157,145,151,74),"")
		choices.append(button)
		button.name = "Receive" if i == 0 else "Double"
		sim._catalog_caption(button,title,Rect2(0,6,151,22),14)
		sim._price_row(button,Rect2(0,29,151,23),0,"coin","",15)
		sim._catalog_caption(button,"최근 12개월 매출 %d%%" % (20*(i+1)),Rect2(0,51,151,18),11)
		button.pressed.connect(accept.bind(i+1))
	panel.show()
	refresh_prices()
	mark.hide()
	card.pivot_offset = card.size/2
	card.scale = Vector2.ONE*0.62
	card.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(card,"scale",Vector2.ONE,0.22)

func refresh_prices() -> void:
	if not panel.visible: return
	var sales := recent_sales()
	for i in choices.size():
		var button := choices[i]
		var value: String = sim._comma(floori(sales*(i+1)/5.0))
		button.get_node("Price/Amount").text = value
		button.get_node("Price").accessibility_name = "동전 " + value
		button.accessibility_name = ("받기" if i == 0 else "광고 두 배 받기") + " 동전 " + value

func accept(multiplier: int) -> void:
	if not waiting or not panel.visible or age() >= depart_at: return
	panel.hide()
	depart_at = age()
	sim.money += floori(recent_sales()*multiplier/5.0)
	sim._refresh_money_label()
	tick(0)
	sim._save_stock()

func setup(shop) -> void:
	sim = shop.sim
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
	mark.font = preload("res://fonts/NanumGothicBold.ttf")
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
