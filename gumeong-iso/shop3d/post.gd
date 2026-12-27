extends Node3D

const Lot := preload("res://shop3d/mart_parking.gd")
const Road := preload("res://shop3d/road.gd")
# 우편함과 갈매기 집배원 (대표님).
# 가게 앞에 막대 우편함이 늘 서 있고, 8월이 되면 갈매기 집배원이 우편차로 와서
# 우편함에 대회 참가 신청서를 넣고 간다. 그러면 우편함 위에 느낌표가 뜨고,
# 우편함을 누르면 신청서가 열린다. 8월이 지나도록 안 열면 그해 대회는 넘어간다.
# 참가하면 갈매기가 한 번 더 와서 이번 종목을 알려 준다.

const DIR := "res://shop3d/models/works/"
# 평상 앞 잔디에 세우고 오른쪽 좌석 진입로를 비워 둔다.
const MAILBOX_AT := Vector3(12.8, 0, 10.85)
const PARK := Vector3(10.35, 0, 19.1)
const SEAT := Vector3(1.12, 1.39, -0.47)
const CURB := PARK + Vector3(0.48, 0, -3.08)
const STAND_OFFSET := Vector3(0.76, 0, 2.08)
const DRIVE_TIME := 3.3
const WALK_TIME := 2.35 # 문 열기부터 우편함 앞에 서기까지
const DROP_TIME := 1.6        # 우편함 앞에서 편지 넣는 시간

var shop
var sim
var mailbox: Node3D
var mark := Label3D.new()     # 느낌표
var gull: Node3D
var gull_walk
var letter: Node3D
var truck: Node3D
var door: Node3D
var wheels: Array[Node3D] = []
var stage := ""
var stage_t := 0.0
var bob := 0.0

func setup(game) -> void:
	shop = game
	sim = game.sim
	name = "Post"
	shop.add_child(self)
	mailbox = load(DIR + "Mailbox.glb").instantiate()
	place_mailbox()
	mailbox.rotation.y = 0.0   # 투입구가 인도(+z) 쪽을 보게
	add_child(mailbox)
	mark.text = "!"
	mark.font = preload("res://fonts/jua_centered.tres")
	mark.font_size = 150
	mark.outline_size = 34
	mark.modulate = Color("ff4b3e")
	mark.outline_modulate = Color("ffffff")
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.no_depth_test = true
	mark.pixel_size = 0.02
	mark.visible = false
	add_child(mark)
	truck = load(DIR + "MailTruck.glb").instantiate()
	truck.hide()
	add_child(truck)
	shop.weather_fx.track_car(truck, shop.weather_fx.lighting._aabb_of(truck).size.z*0.36)
	door = truck.get_node("Door")
	for part in truck.get_children():
		if part.name.begins_with("Wheel"):
			wheels.append(part)
	gull = load(DIR + "Seagull.glb").instantiate()
	gull.visible = false
	add_child(gull)
	gull_walk = preload("res://shop3d/walk.gd").new()
	gull_walk.bind(gull, "seagull")
	# 운전대를 잡거나 편지를 넣을 때 날개 윗부분을 축으로 쓴다.
	for wing in gull_walk.arms:
		wing.position.y += 0.34
		wing.get_child(0).position.y -= 0.34
	letter = load(DIR + "Letter.glb").instantiate()
	letter.visible = false
	add_child(letter)

# contest.start_day(8월)에서 부름
func place_mailbox() -> void:
	mailbox.position = MAILBOX_AT + Vector3.BACK * shop.yard_z
	var moved = sim.decor.outdoor.spots.get("Mailbox")
	if moved is Vector3: mailbox.position.x = moved.y
	mark.position = mailbox.position + Vector3.UP * 4.1

## 다이아로 연 빨간 우편함을 세우면 예전 우편함은 사라지고 그 자리에 선다 (대표님 2026-12-26)
var fancy := false
func dress(on: bool) -> void:
	if on == fancy or not mailbox: return
	fancy = on
	var next: Node3D = shop.get_node("Yard/Mailbox").duplicate() if on else load(DIR + "Mailbox.glb").instantiate()
	next.rotation = Vector3.ZERO
	next.show()
	mailbox.free()
	mailbox = next
	add_child(mailbox)
	place_mailbox()

func deliver() -> void:
	if stage not in ["","queued"]: return
	if not _curb_free() or not _road_clear():
		stage = "queued"
		return
	stage = "coming"
	stage_t = 0.0
	truck.show()
	gull.visible = true
	_deliver_step(0.0)

## 장사꾼이나 투자자 차가 서 있거나 곧 오면 떠난 뒤에 온다 (대표님 2026-12-26: 차 겹침 금지). 마트 주차장은 자리가 따로 있다
const VISIT := 14.0   # 갈매기가 와서 떠날 때까지
func _curb_free() -> bool:
	var m = sim.merchant
	if m.mart: return true
	if m.came >= 0 or (m.car and m.car.visible) or sim.investor.car.visible: return false
	if sim.month == m.VISIT_MONTH and m.skip_month != sim.investor.month_id() and sim.day_t < sim.DAY_LEN*0.5+6: return false
	return m._now() >= sim.investor.gone_at() and sim.day_t < sim.DAY_LEN-VISIT

func _road_clear() -> bool: return not shop.traffic or Road.clear(shop,truck,position.x+(Lot.MAIL if sim.merchant.mart else PARK.x))

func has_mail() -> bool:
	return sim.contest.data.get("phase", "") in ["apply","mail"] and stage in ["", "step_out", "going"]

func _process(dt: float) -> void:
	if stage == "queued": deliver()
	_deliver_step(dt)
	var mail := has_mail()
	mark.visible = mail and not sim.edit_mode
	if mail:
		bob += dt
		mark.position.y = MAILBOX_AT.y + 4.1 + sin(bob * 4.0) * 0.18
		mark.scale = Vector3.ONE * (1.0 + 0.08 * sin(bob * 8.0))
	# 8월이 지나도록 안 열었으면 그해 대회는 넘어감
	if sim.contest.data.get("phase", "") == "apply" and sim.month != 8 and stage in ["","queued"]:
		sim.contest.enter(sim, "")
	# 참가비를 내고 조금 뒤 갈매기가 다시 와서 이번 종목을 알려 준다 (대표님 2026-12-24)
	if sim.contest.data.get("phase", "") == "waiting" and stage == "":
		sim.contest.data.wait -= dt
		if sim.contest.data.wait <= 0.0:
			sim.contest.reveal(sim)
			deliver()

func _deliver_step(dt: float) -> void:
	if stage in ["","queued"]: return
	stage_t += dt
	match stage:
		"coming", "going":
			var arriving := stage == "coming"
			var t := minf(stage_t / DRIVE_TIME, 1.0)
			_drive(1.0 - t if arriving else t, arriving, dt)
			if t >= 1.0:
				stage_t = 0.0
				stage = "walk" if arriving else ""
				if not arriving:
					truck.hide()
					gull.hide()
		"walk", "step_out":
			var returning := stage == "step_out"
			var t := minf(stage_t, WALK_TIME)
			_walk_to_box(WALK_TIME - t if returning else t, returning, dt)
			if t >= WALK_TIME and (not returning or _road_clear()):   # 움직이는 차가 있으면 타고 기다린다
				stage_t = 0.0
				stage = "going" if returning else "drop"
		"drop":
			gull_walk.advance(0, dt)
			var k := clampf(stage_t / DROP_TIME, 0.0, 1.0)
			# 가방에서 꺼내 투입구 폭에 맞춰 눕힌 뒤 밀어 넣는다.
			var lift := smoothstep(0.0, 0.51, k)
			var push := smoothstep(0.51, 0.84, k)
			var reach := lift - smoothstep(0.81, 1.0, k)
			letter.visible = k < 0.84
			letter.position = mailbox.position + Vector3(0.04, 1.08, 1.7).lerp(Vector3(0, 2.005, 1.04), lift)
			letter.position.z -= push * 0.56
			letter.rotation.x = -PI * 0.5 * smoothstep(0.22, 0.51, k)
			letter.scale = Vector3.ONE.lerp(Vector3(0.57, 1, 0.46), lift)
			gull_walk.torso.rotation.x += 0.06 * reach
			for wing in gull_walk.arms:
				if wing.position.x > 0:
					wing.rotation.x = -2.22 * reach
			if stage_t >= DROP_TIME:
				letter.visible = false
				ShopAudio.play("bell")
				stage = "step_out"
				stage_t = 0.0

func _drive(t: float, arriving: bool, dt: float) -> void:
	# 왼쪽에서 바깥 차선으로 들어와 배송차를 지난 뒤 인도에 붙인다.
	var travel: float
	if sim.merchant.mart:
		travel = Lot.drive(truck, Lot.MAIL, t, arriving) / Lot.SIZE
		truck.position.x -= position.x
		truck.rotation.y += PI
	else:
		var start_x := -38.0 - position.x
		var x := lerpf(PARK.x, start_x if arriving else 46.0, t * t)
		var turn := smoothstep(2.6, PARK.x, x) if arriving else 1.0
		truck.position = Vector3(x, PARK.y, PARK.z + 4.1 * (1.0 - turn))
		truck.rotation.y = PI + 0.44 * sin(PI * turn)
		travel = x - PARK.x
	for wheel in wheels:
		wheel.rotation.z = travel / 0.705
	gull.position = truck.position + truck.basis * Vector3(-SEAT.x, SEAT.y, -SEAT.z)
	gull.rotation.y = truck.rotation.y - PI / 2
	_pose_driver(dt, 1.0)

func _pose_driver(dt: float, seated: float) -> void:
	gull.scale = Vector3.ONE * lerpf(1.0, 0.86, seated)
	gull_walk.advance(0, dt, seated)
	for wing in gull_walk.arms:
		wing.rotation.x = -1.45 * seated

func _walk_to_box(t: float, returning: bool, dt: float) -> void:
	# 같은 경로를 반대로 따라가 승차한다.
	door.rotation.y = -1.48 * (smoothstep(0, 0.45, t) - smoothstep(1.0, 1.43, t))
	var hop := smoothstep(0.39, 1.08, t)
	var walk := smoothstep(1.08, WALK_TIME, t)
	var before := gull.position
	var stand := mailbox.position + STAND_OFFSET
	if sim.merchant.mart:
		var seat := truck.position - truck.basis * SEAT
		var out := truck.position + truck.basis * Vector3(-.48,0,3.08)
		gull.position = Lot.walk(seat.lerp(out, hop), stand, walk)
	else:
		gull.position = (PARK + SEAT).lerp(CURB, hop).lerp(stand, walk)
	gull.position.y += 0.16 * sin(PI * hop)
	var heading := atan2(stand.x - CURB.x, stand.z - CURB.z)
	if sim.merchant.mart:
		heading = PI if gull.position.z > Lot.AISLE + .05 else PI/2
	var facing := heading - PI if returning else heading
	gull.rotation.y = lerp_angle(truck.rotation.y - PI/2, facing, smoothstep(0.14, 1.1, t))
	gull.rotation.y = lerp_angle(gull.rotation.y, PI, smoothstep(1.94, WALK_TIME, t))
	if t < 1.08:
		_pose_driver(dt, 1.0 - hop)
	else:
		gull_walk.advance(minf(before.distance_to(gull.position), dt * 5.5), dt)

# shop.focus_tap에서 부름: 우편함을 누르면 신청서
func hit(point: Vector2) -> bool:
	if not mailbox.is_visible_in_tree(): return false
	var center: Vector2 = shop.camera.unproject_position(mailbox.global_position + Vector3.UP * 1.6)
	var radius := maxf(18.0, shop.get_viewport().get_visible_rect().size.y * 1.6 / shop.camera.size)
	if point.distance_to(center) > radius:
		if not mark.visible or point.distance_to(shop.camera.unproject_position(mark.global_position)) > radius: return false
	# 편지가 없어도 참가 중이면 종목과 지금 기록을 다시 볼 수 있다
	if not has_mail() and sim.contest.data.get("phase", "") != "registered": return true
	sim.contest.window.show_form()
	return true
