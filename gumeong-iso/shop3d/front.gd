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
var facade: MeshInstance3D
var right_short: Node3D
var right_long: Node3D
var leaf: Node3D
var glow := OmniLight3D.new()
var dust := CPUParticles3D.new()
var wanted_up := false        # 대표님이 마지막으로 고른 상태 (저장)
var shown_up := false         # 지금 화면에 보이는 상태
var tween: Tween
var hold := 0.0
var openness := 0.0
var sliding_left: Node3D
var sliding_right: Node3D

func setup(game) -> void:
	shop = game
	sim = game.sim
	name = "Front"
	shop.get_node("Store").add_child(self)
	add_child(rise)
	for id in ["FrontWall", "ShopSign"]:
		rise.add_child(_load(id))
	facade = rise.get_node("FrontWall").find_children("*", "MeshInstance3D", true, false)[0]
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
	fit_size(shop.extension_x, shop.extension)
	_place(wanted_up and not _busy())

func _load(id: String) -> Node3D:
	var node: Node3D = load(DIR + id + ".glb").instantiate()
	node.name = id
	match id:
		"FrontWall", "ShopSign", "DoorFrame": node.position = DOOR_AT
		"RightWall7x7", "RightWall7x11": node.position = Vector3(10.916, 0, 10.8)
		"DoorLeaf": node.position = Vector3(-1.715, 0, 11.006)
	return node

# 문과 간판은 고정하고 앞벽 오른쪽 끝을 바닥과 함께 늘린다.
func fit_size(width: float, depth: float) -> void:
	if not facade or sliding_left: return
	if sim.merchant.expanded and width >= sim.merchant.EXTRA_COLS * shop.CELL:
		_install_store()
		return
	facade.set_blend_shape_value(0, width / (sim.merchant.EXTRA_COLS * shop.CELL))
	right_short.visible = depth <= 0.0
	right_long.visible = depth > 0.0
	right_long.position.x = 10.916 + width
	right_long.scale.z = (21.6 + depth) / (21.6 + sim.merchant.EXTRA_ROWS * shop.CELL)

func _install_store() -> void:
	var building := preload("res://shop3d/models/store/확장매장.glb").instantiate()
	add_child(building)
	for part in building.find_children("*", "MeshInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for part in rise.get_children(): part.hide()
	for part in [$DoorFrame, leaf, $"../Floor", $"../LeftWall", $"../BackWall"]:
		part.hide()
	for id in ["통유리와간판", "오른벽"]:
		building.get_node(id).reparent(rise, false)
	sliding_left = building.get_node("왼문")
	sliding_right = building.get_node("오른문")
	_move_door()

func _move_door() -> void:
	var amount := smoothstep(0.0, 1.0, openness)
	if sliding_left:
		sliding_left.position.x = -1.62 * amount
		sliding_right.position.x = 1.62 * amount
	else:
		leaf.rotation.y = OPEN_ANGLE * amount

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
	var half_width: float = (21.6 + shop.extension_x) * 0.5
	var half_depth: float = (21.6 + shop.extension) * 0.5
	for spot in [
		[Vector3(shop.extension_x * 0.5, 0.2, 10.95), Vector3(half_width, 0.3, 0.6)],
		[Vector3(10.95 + shop.extension_x, 0.2, 10.8 - half_depth), Vector3(0.6, 0.3, half_depth)]
	]:
		var burst: CPUParticles3D = dust.duplicate()
		add_child(burst)
		burst.position = spot[0]
		burst.emission_box_extents = spot[1]
		burst.emitting = true
		get_tree().create_timer(1.6).timeout.connect(burst.queue_free)

func _process(dt: float) -> void:
	var up := wanted_up and not _busy()
	if up != shown_up: _animate(up)
	# 문: 누가 문 가까이에 있으면 열림
	hold = 0.32 if _near_door() else maxf(0.0, hold - dt)
	openness = move_toward(openness, 1.0 if hold > 0 else 0.0, dt / (0.29 if hold > 0 else 0.55))
	_move_door()
	# 밤 불빛: 벽이 서 있을 때 유리문으로
	var night: float = shop.weather_fx.lighting._car_glow
	glow.visible = shown_up and night > 0.02
	glow.light_energy = night * 2.4

func _near_door() -> bool:
	if sim.edit_mode: return false
	# 입장 상태는 문 바깥에서 끝나므로 안으로 걷는 동안에도 문턱을 확인한다.
	for cu in sim.customers:
		if cu.state in ["enter", "in", "exit"] and _at_threshold(shop.world_point(cu.pos)):
			return true
	for a in sim.staff.view.actors.values() + sim.staff.view.leaving:
		var body: Node3D = a.actor
		if body.is_visible_in_tree() and _at_threshold(body.position): return true
	return false

func _at_threshold(point: Vector3) -> bool:
	return absf(point.x - DOOR_AT.x) < 1.55 and absf(point.z - DOOR_AT.z) < OPEN_RANGE
