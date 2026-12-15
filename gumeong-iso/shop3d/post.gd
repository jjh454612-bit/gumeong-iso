extends Node3D
# 우편함과 갈매기 집배원 (대표님).
# 가게 앞에 막대 우편함이 늘 서 있고, 8월이 되면 갈매기 집배원이 인도로 걸어와
# 우편함에 대회 참가 신청서를 넣고 간다. 그러면 우편함 위에 느낌표가 뜨고,
# 우편함을 누르면 신청서가 열린다. 8월이 지나도록 안 열면 그해 대회는 넘어간다.

const DIR := "res://shop3d/models/works/"
# 평상 앞 잔디에 세우고 오른쪽 좌석 진입로를 비워 둔다.
const MAILBOX_AT := Vector3(12.8, 0, 10.85)
const LANE_Z := 14.8          # 갈매기가 걷는 인도 줄
const START_X := 34.0         # 오른쪽 끝에서 걸어와서
const END_X := -34.0          # 왼쪽 끝으로 나감
const SPEED := 3.2
const DROP_TIME := 1.6        # 우편함 앞에서 편지 넣는 시간

var shop
var sim
var mailbox: Node3D
var mark := Label3D.new()     # 느낌표
var gull: Node3D
var gull_walk
var letter: Node3D
var stage := ""               # "" | "coming" | "drop" | "going"
var stage_t := 0.0
var bob := 0.0

func setup(game) -> void:
	shop = game
	sim = game.sim
	name = "Post"
	shop.add_child(self)
	mailbox = load(DIR + "Mailbox.glb").instantiate()
	mailbox.position = MAILBOX_AT
	mailbox.rotation.y = 0.0   # 투입구가 인도(+z) 쪽을 보게
	add_child(mailbox)
	mark.text = "!"
	mark.font = preload("res://fonts/NanumGothicBold.ttf")
	mark.font_size = 150
	mark.outline_size = 34
	mark.modulate = Color("ff4b3e")
	mark.outline_modulate = Color("ffffff")
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.no_depth_test = true
	mark.pixel_size = 0.02
	mark.position = MAILBOX_AT + Vector3(0, 4.1, 0)
	mark.visible = false
	add_child(mark)
	gull = load(DIR + "Seagull.glb").instantiate()
	gull.visible = false
	add_child(gull)
	gull_walk = preload("res://shop3d/walk.gd").new()
	gull_walk.bind(gull, "seagull")
	letter = load(DIR + "Letter.glb").instantiate()
	letter.visible = false
	add_child(letter)

# contest.start_day(8월)에서 부름
func deliver() -> void:
	if stage != "": return
	stage = "coming"
	gull.visible = true
	gull.position = Vector3(START_X, 0, LANE_Z)
	gull.rotation.y = -PI * 0.5

func has_mail() -> bool:
	return sim.contest.data.get("phase", "") == "apply" and stage in ["", "step_out", "going"]

func _process(dt: float) -> void:
	_move_gull(dt)
	var mail := has_mail()
	mark.visible = mail and not sim.edit_mode
	if mail:
		bob += dt
		mark.position.y = MAILBOX_AT.y + 4.1 + sin(bob * 4.0) * 0.18
		mark.scale = Vector3.ONE * (1.0 + 0.08 * sin(bob * 8.0))
	# 8월이 지나도록 안 열었으면 그해 대회는 넘어감
	if sim.contest.data.get("phase", "") == "apply" and sim.month != 8:
		sim.contest.enter(sim, [])

func _move_gull(dt: float) -> void:
	if stage == "": return
	var before := gull.position
	match stage:
		"coming":
			var stop_x := MAILBOX_AT.x + 0.76
			gull.position.x = move_toward(gull.position.x, stop_x, SPEED * dt)
			gull.position.z = move_toward(gull.position.z, LANE_Z, dt)
			if is_equal_approx(gull.position.x, stop_x):
				stage = "step_in"
		"step_in":
			# 인도에서 마당으로 들어가 우편함 앞에 섬
			gull.rotation.y = lerp_angle(gull.rotation.y, PI, 1.0 - exp(-10.0 * dt))
			gull.position.z = move_toward(gull.position.z, MAILBOX_AT.z + 2.08, SPEED * dt)
			if is_equal_approx(gull.position.z, MAILBOX_AT.z + 2.08):
				stage = "drop"
				stage_t = 0.0
		"drop":
			stage_t += dt
			# 우편함 쪽으로 돌아서 편지를 넣음
			gull.rotation.y = lerp_angle(gull.rotation.y, PI, 1.0 - exp(-10.0 * dt))
			var k := clampf(stage_t / DROP_TIME, 0.0, 1.0)
			# 가방에서 꺼내 투입구 폭에 맞춰 눕힌 뒤 밀어 넣는다.
			var lift := smoothstep(0.0, 0.51, k)
			var push := smoothstep(0.51, 0.84, k)
			var reach := lift - smoothstep(0.81, 1.0, k)
			gull_walk.advance(0.0, dt)
			gull_walk.arms[1].rotation.x = -1.86 * reach
			gull_walk.torso.rotation.x = 0.12 * reach
			letter.visible = k < 0.84
			letter.position = MAILBOX_AT + Vector3(0.04, 1.02, 1.7).lerp(Vector3(0, 2.005, 1.04), lift)
			letter.position.z -= push * 0.56
			letter.rotation.x = -PI * 0.5 * smoothstep(0.22, 0.51, k)
			letter.scale = Vector3.ONE.lerp(Vector3(0.57, 1, 0.46), lift)
			if stage_t >= DROP_TIME:
				letter.visible = false
				ShopAudio.play("bell")
				stage = "step_out"
		"step_out":
			gull.rotation.y = lerp_angle(gull.rotation.y, 0.0, 1.0 - exp(-10.0 * dt))
			gull.position.z = move_toward(gull.position.z, LANE_Z, SPEED * dt)
			if is_equal_approx(gull.position.z, LANE_Z): stage = "going"
		"going":
			gull.rotation.y = lerp_angle(gull.rotation.y, -PI * 0.5, 1.0 - exp(-8.0 * dt))
			gull.position.x = move_toward(gull.position.x, END_X, SPEED * dt)
			if is_equal_approx(gull.position.x, END_X):
				gull.visible = false
				stage = ""
	if before != gull.position and stage != "drop":
		gull_walk.advance(before.distance_to(gull.position), dt)

# shop.focus_tap에서 부름: 우편함을 누르면 신청서
func hit(point: Vector2) -> bool:
	if not mailbox.is_visible_in_tree(): return false
	var center: Vector2 = shop.camera.unproject_position(mailbox.global_position + Vector3.UP * 1.6)
	var radius := maxf(18.0, shop.get_viewport().get_visible_rect().size.y * 1.6 / shop.camera.size)
	if point.distance_to(center) > radius:
		if not mark.visible or point.distance_to(shop.camera.unproject_position(mark.global_position)) > radius: return false
	if not has_mail(): return true
	sim.contest.window.show_form()
	return true
