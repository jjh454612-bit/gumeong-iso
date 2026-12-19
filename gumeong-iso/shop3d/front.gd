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
var building: Node3D
var installed_stage := 0
var underground: Node3D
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
	# 천장이 있다고 보고 앞벽·옆벽·문이 가게 바닥에 그림자를 드리우지 않게 (대표님 2026-12-17)
	for part in find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	wanted_up = sim.merchant.mart
	if cfg.load(SAVE) == OK: wanted_up = cfg.get_value("front", _wall_key(), wanted_up)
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
	if not facade: return
	var target: int = sim.merchant.stage()
	if target > installed_stage and width >= target * sim.merchant.EXTRA_COLS * shop.CELL:
		_install_store(target)
		return
	if sliding_left:
		return
	# 공사 중 사용하는 원본 앞벽의 최대 변형은 2칸, 오른벽은 11칸 길이.
	facade.set_blend_shape_value(0, width / (2 * shop.CELL))
	right_short.visible = depth <= 0.0
	right_long.visible = depth > 0.0
	right_long.position.x = 10.916 + width
	right_long.scale.z = (21.6 + depth) / (11 * shop.CELL)

func _install_store(target: int) -> void:
	if building:
		for id in ["통유리와간판", "오른벽", "ConvenienceExterior", "앞기둥", "정면", "구멍마트", "아치차양", "카트차양", "매장소품"]:
			if rise.has_node(id): rise.get_node(id).free()
		building.free()
	installed_stage = target
	var scene: PackedScene
	match target:
		1: scene = preload("res://shop3d/models/store/확장매장.glb")
		2: scene = preload("res://shop3d/models/store/중형마트.glb")
		3: scene = preload("res://shop3d/models/store/대형마트.glb")
	building = scene.instantiate()
	add_child(building)
	if target == 2:
		# 차양 안쪽 끝을 정면 유리에 맞추고 카트도 같은 거리만큼 옮긴다.
		for id in ["카트차양", "카트한줄"]:
			building.get_node(id).position.z -= 1.95
		# 주차면 윗면(-0.0905)을 기존 인도 경계석(0) 바로 위에 맞춘다.
		for id in ["보도와주차장", "전기차충전기"]:
			building.get_node(id).position.y += 0.1
	for part in rise.get_children(): part.hide()
	for part in [$DoorFrame, leaf, $"../Floor", $"../LeftWall", $"../BackWall"]:
		part.hide()
	var level := building
	if target == 3:
		level = building.get_node("1층")
		for upper in ["2층","3층","지붕 장식"]: building.get_node(upper).hide()
		_fit_large_mart(level)
	for part in level.find_children("*", "MeshInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shop.indoor_surface(level)
	if target == 2:
		for id in ["정면", "구멍마트", "아치차양", "카트차양", "오른벽", "매장소품"]:
			building.get_node(id).reparent(rise, false)
	elif target == 1:
		for id in ["통유리와간판", "오른벽"]: building.get_node(id).reparent(rise, false)
		_split_front_pillars()
		preload("res://shop3d/cvs_exterior.gd").new().install(rise)
	else:
		for id in ["정면과오른벽","아치차양"]:
			var part: Node3D = level.get_node(id)
			part.transform = level.transform * part.transform
			part.reparent(rise,false)
	sliding_left = level.get_node("왼문")
	sliding_right = level.get_node("오른문")
	_move_door()

# 원본 1층은 출입문을 원점으로 하는 16×14칸. 문과 기존 가구는 제자리에 둔다.
func _fit_large_mart(level: Node3D) -> void:
	for id in ["보도와주차장","매장소품","쇼핑카트","카트차양","청과진열대"]:
		level.get_node(id).hide()
	var floor_node: MeshInstance3D = level.get_node("실내바닥")
	var bounds := floor_node.get_aabb()
	floor_node.scale.x = sim.COLS * shop.CELL / bounds.size.x
	floor_node.scale.z = (sim.ROWS - sim.first_row) * shop.CELL / bounds.size.z
	floor_node.position.x = shop.extension_x * 0.5
	var moving := MeshInstance3D.new()
	moving.name = "정면과오른벽"
	level.add_child(moving)
	# 외벽이 통짜라서 숨길 면만 분류한다. GLB 원본은 그대로 두고 인스턴스에서만 축척을 맞춘다.
	for id in ["외벽","아치차양"]:
		var part: MeshInstance3D = level.get_node(id)
		var fixed := ArrayMesh.new()
		var front := ArrayMesh.new()
		part.scale.z = floor_node.scale.z
		for s in part.mesh.get_surface_count():
			var arrays := part.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var ids: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(verts.size()))
			var stay := PackedInt32Array()
			var move := PackedInt32Array()
			for j in range(0,ids.size(),3):
				var center := (verts[ids[j]] + verts[ids[j+1]] + verts[ids[j+2]]) / 3.0
				var on_front := center.z > -0.6 and center.x > bounds.position.x+0.6
				var on_right := center.x > bounds.end.x-0.6 and center.z > bounds.position.z+0.6
				var group := move if id == "외벽" and (on_front or on_right) else stay
				group.append_array(ids.slice(j,j+3))
			# 자동문 좌우 유리 끝(±4.1)부터 양쪽 벽까지 각기 다른 비율로 줄인다.
			for i in verts.size():
				var x := verts[i].x
				if absf(x) <= 4.1: continue
				var edge: float = 10.8 + (shop.extension_x if x > 0 else 0.0)
				verts[i].x = signf(x) * remap(absf(x),4.1,bounds.end.x,4.1,edge)
			arrays[Mesh.ARRAY_VERTEX] = verts
			for pair in [[fixed,stay],[front,move]]:
				if pair[1].is_empty(): continue
				var mesh: ArrayMesh = pair[0]
				arrays[Mesh.ARRAY_INDEX] = pair[1]
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
				mesh.surface_set_material(mesh.get_surface_count()-1,part.mesh.surface_get_material(s))
		part.mesh = fixed
		if id == "외벽":
			moving.mesh = front
			moving.scale.z = part.scale.z
	preload("res://shop3d/underground.gd").new().install(shop,level.get_node("지하주차장"))

# 확장매장의 벽과 기둥은 같은 표면 안에 각각 닫힌 덩어리로 들어 있다.
# 모서리에서 법선 때문에 인덱스가 갈라지므로 위치로 연결해 벽 끝과 띠까지 함께 남긴다.
func _fixed_wall_vertices(verts: PackedVector3Array, ids: PackedInt32Array) -> Dictionary:
	var neighbors := {}
	var fixed := {}
	var pending: Array[Vector3] = []
	for j in range(0, ids.size(), 3):
		for k in 3:
			var p := verts[ids[j + k]]
			if not neighbors.has(p):
				neighbors[p] = []
				# 앞 기둥은 z >= 10.56, 오른쪽 기둥은 x >= 13.68에서 시작한다.
				if p.z < 10.0 and p.x < 13.0:
					fixed[p] = true
					pending.append(p)
			neighbors[p].append(verts[ids[j + (k + 1) % 3]])
	while not pending.is_empty():
		var point: Vector3 = pending.pop_back()
		for next in neighbors[point]:
			if not fixed.has(next):
				fixed[next] = true
				pending.append(next)
	return fixed

# 확장매장 GLB의 벽체·민트 벽·걸레받이는 끝면이 일치한다.
# 끝에서 0.05 이내의 모따기까지 길이 방향으로 함께 옮겨 단면을 유지한다.
func _offset_trim_ends(verts: PackedVector3Array, offset: float) -> void:
	for i in verts.size():
		var p := verts[i]
		if p.y > 1.5: continue
		if absf(p.x - 15.124) < 0.05 or absf(p.x + 11.225) < 0.05:
			p.x += offset  # 뒷벽 오른끝, 왼쪽 앞기둥
		elif (-12.04 <= p.x and p.x <= -12.0) or absf(p.x - 14.310) < 0.05:
			p.x -= offset  # 뒷벽 왼끝, 오른쪽 앞기둥
		elif absf(p.z - 11.630) < 0.05:
			p.z += offset
		elif absf(p.z + 17.802) < 0.05:
			p.z -= offset
		verts[i] = p

func _split_front_pillars() -> void:
	var base: MeshInstance3D = building.get_node("바닥과벽")
	var src: Mesh = base.mesh
	var keep := ArrayMesh.new()
	var front := ArrayMesh.new()
	for s in src.get_surface_count():
		var arrays := src.surface_get_arrays(s)
		var mat := base.get_active_material(s)
		if s < 3:
			keep.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			keep.surface_set_material(keep.get_surface_count() - 1, mat)
			continue
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var ids: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(verts.size()))
		var stay := PackedInt32Array()
		var move := PackedInt32Array()
		var fixed := _fixed_wall_vertices(verts, ids)
		for j in range(0, ids.size(), 3):
			var target := stay if fixed.has(verts[ids[j]]) else move
			target.append_array(ids.slice(j, j + 3))
		if s == 4 or s == 5:
			_offset_trim_ends(verts, 0.006 if s == 4 else 0.012)
		for pair in [[keep, stay], [front, move]]:
			if pair[1].is_empty(): continue
			var part := arrays.duplicate()
			part[Mesh.ARRAY_INDEX] = pair[1]
			pair[0].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, part)
			pair[0].surface_set_material(pair[0].get_surface_count() - 1, mat)
	base.mesh = keep
	var right: MeshInstance3D = rise.get_node("오른벽")
	var side := ArrayMesh.new()
	for s in right.mesh.get_surface_count():
		var arrays := right.mesh.surface_get_arrays(s)
		# 뒷벽 띠 안쪽(z=-16.9714)과도 겹쳐 벽체 뒤끝은 안으로, 두 띠는 앞으로 옮긴다.
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in verts.size():
			if s == 0 and verts[i].z < 0.0:
				verts[i].z -= 0.006
			elif (s == 1 or s == 2) and verts[i].y <= 1.5:
				verts[i].z += 0.006 if s == 1 else 0.012
		side.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		side.surface_set_material(s, right.get_active_material(s))
	right.mesh = side
	if front.get_surface_count() == 0: return
	var pillars := MeshInstance3D.new()
	pillars.name = "앞기둥"
	pillars.mesh = front
	pillars.transform = building.transform * base.transform
	pillars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rise.add_child(pillars)

func _move_door() -> void:
	var amount := smoothstep(0.0, 1.0, openness)
	if sliding_left:
		sliding_left.position.x = -1.62 * amount
		sliding_right.position.x = 1.62 * amount
	else:
		leaf.rotation.y = OPEN_ANGLE * amount

func _wall_key() -> String:
	if sim.merchant.large_mart: return "large_mart_up"
	return "mart_up" if sim.merchant.mart else "up"

# 바깥/안 터치 (shop.focus_tap에서 다른 것이 안 눌렸을 때만 부름)
func tap_floor(inside: bool) -> void:
	if inside == not wanted_up: return
	wanted_up = not inside
	var cfg := ConfigFile.new()
	cfg.load(SAVE)
	cfg.set_value("front", _wall_key(), wanted_up)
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
