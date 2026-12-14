extends Node3D
# 가게 앞쪽 벽과 유리문 (대표님 요청).
# 바깥 빈 바닥을 누르면 앞쪽 벽이 솟아오르고, 가게 안을 누르면 내려간다. 뒤쪽 두 벽은 고정.
# 유리문은 늘 보이고, 손님·직원이 드나들 때 열렸다 닫힌다. 밤에 벽이 서 있으면 유리문으로 안쪽 불빛이 샌다.

const DIR := "res://shop3d/models/front/"
const SAVE := "user://front.cfg"
const DOWN_Y := -6.6          # 내려간 벽 높이 (바닥 아래)
const DOOR_AT := Vector3(0, 0, 10.916)
const OPEN_ANGLE := -1.5      # 문짝이 바깥으로 약 86도 열림
const OPEN_RANGE := 2.2       # 이 거리 안에 누가 있으면 문이 열림

var shop
var sim
var rise := Node3D.new()      # 솟고 내려가는 부분: 앞벽, 오른쪽 벽, 간판
var right_short: Node3D
var right_long: Node3D
var leaf: Node3D
var glow := OmniLight3D.new()
var dust := CPUParticles3D.new()
var wanted_up := false        # 대표님이 마지막으로 고른 상태 (저장)
var shown_up := false         # 지금 화면에 보이는 상태
var tween: Tween
var scan := 0.0
var someone_near := false

func setup(game) -> void:
	shop = game
	sim = game.sim
	name = "Front"
	shop.get_node("Store").add_child(self)
	add_child(rise)
	for id in ["FrontWall", "ShopSign"]:
		rise.add_child(_load(id))
	right_short = _load("RightWall7x7")
	right_long = _load("RightWall7x11")
	rise.add_child(right_short)
	rise.add_child(right_long)
	add_child(_load("DoorFrame"))
	leaf = _load("DoorLeaf")
	add_child(leaf)
	# 밤 불빛: 문 바로 안쪽의 따뜻한 빛
	glow.position = DOOR_AT + Vector3(0, 2.6, -1.6)
	glow.light_color = Color("ffc982")
	glow.omni_range = 7.0
	glow.shadow_enabled = false
	glow.visible = false
	add_child(glow)
	# 벽이 솟을 때 바닥에서 이는 먼지·반짝이
	var puff := StandardMaterial3D.new()
	puff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff.vertex_color_use_as_albedo = true
	puff.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var dot := SphereMesh.new()
	dot.radius = 0.16
	dot.height = 0.32
	dot.material = puff
	dust.mesh = dot
	dust.emitting = false
	dust.one_shot = true
	dust.amount = 70
	dust.lifetime = 0.9
	dust.explosiveness = 0.85
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.direction = Vector3.UP
	dust.spread = 55.0
	dust.initial_velocity_min = 1.2
	dust.initial_velocity_max = 3.4
	dust.gravity = Vector3(0, -3.0, 0)
	dust.scale_amount_min = 0.5
	dust.scale_amount_max = 1.3
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.95, 0.82, 0.9))
	fade.set_color(1, Color(1.0, 0.9, 0.7, 0.0))
	dust.color_ramp = fade
	add_child(dust)
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) == OK: wanted_up = cfg.get_value("front", "up", false)
	_fit_size()
	_place(wanted_up and not _busy())

func _load(id: String) -> Node3D:
	var node: Node3D = load(DIR + id + ".glb").instantiate()
	node.name = id
	match id:
		"FrontWall", "ShopSign", "DoorFrame": node.position = DOOR_AT
		"RightWall7x7", "RightWall7x11": node.position = Vector3(10.916, 0, 10.8)
		"DoorLeaf": node.position = Vector3(-1.715, 0, 11.006)
	return node

# 편의점 확장 뒤에는 긴 오른쪽 벽
func _fit_size() -> void:
	var expanded: bool = sim.merchant.expanded
	right_short.visible = not expanded
	right_long.visible = expanded

# 바깥/안 터치 (shop.focus_tap에서 다른 것이 안 눌렸을 때만 부름)
func tap_floor(inside: bool) -> void:
	if inside == not wanted_up: return
	wanted_up = not inside
	var cfg := ConfigFile.new()
	cfg.set_value("front", "up", wanted_up)
	cfg.save(SAVE)

# 가게 안을 봐야 하는 화면에서는 벽을 잠깐 내림
func _busy() -> bool:
	return sim.edit_mode or sim.decor.modal.visible or sim.staff.visible or sim.order_panel.visible

func _place(up: bool) -> void:
	shown_up = up
	rise.visible = up
	rise.position.y = 0.0 if up else DOWN_Y

func _animate(up: bool) -> void:
	shown_up = up
	if tween: tween.kill()
	tween = create_tween()
	if up:
		rise.visible = true
		rise.position.y = DOWN_Y
		_puff()
		tween.tween_property(rise, "position:y", 0.0, 0.62).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		tween.tween_property(rise, "position:y", DOWN_Y, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tween.tween_callback(func(): rise.visible = false)

func _puff() -> void:
	# 앞벽과 오른쪽 벽 아래를 따라 먼지 두 번
	for spot in [[Vector3(0, 0.2, 10.95), Vector3(11.0, 0.3, 0.6)], [Vector3(10.95, 0.2, 10.8 - (17.0 if sim.merchant.expanded else 10.9)), Vector3(0.6, 0.3, 34.0 if sim.merchant.expanded else 21.8)]]:
		var burst: CPUParticles3D = dust.duplicate()
		add_child(burst)
		burst.position = spot[0]
		burst.emission_box_extents = spot[1]
		burst.emitting = true
		get_tree().create_timer(1.6).timeout.connect(burst.queue_free)

func _process(dt: float) -> void:
	_fit_size()
	var up := wanted_up and not _busy()
	if up != shown_up: _animate(up)
	# 문: 누가 문 가까이에 있으면 열림
	scan -= dt
	if scan <= 0.0:
		scan = 0.12
		someone_near = _near_door()
	var target := OPEN_ANGLE if someone_near else 0.0
	leaf.rotation.y = move_toward(leaf.rotation.y, target, dt * (4.2 if someone_near else 2.6))
	# 밤 불빛: 벽이 서 있을 때 유리문으로
	var night: float = shop.weather_fx.lighting._car_glow
	glow.visible = shown_up and night > 0.02
	glow.light_energy = night * 2.4

func _near_door() -> bool:
	# 손님: 격자 위치로 (문 칸 (3,6)~(3,7) 근처)
	for cu in sim.customers:
		if cu.state not in ["enter","exit"]: continue   # 인도로 지나가는 손님은 문을 안 엶
		var p: Vector2 = cu.pos
		if absf(p.x-sim.DOOR.x) < 0.75 and p.y > sim.DOOR.y-1.35 and p.y < sim.DOOR.y+0.6: return true
	# 알바 지원자·직원 등 다른 동물: 실제 위치로
	var door := global_transform * DOOR_AT
	for a in sim.staff.view.actors.values():
		var body: Node3D = a.get("actor")
		if body and body.is_visible_in_tree():
			var q := body.global_position
			if Vector2(q.x-door.x,q.z-door.z).length() < OPEN_RANGE: return true
	return false
