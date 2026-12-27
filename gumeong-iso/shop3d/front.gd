extends Node3D
# 가게 앞쪽 벽과 유리문 (대표님 요청).
# 바깥 빈 바닥을 누르면 앞쪽 벽이 솟아오르고, 가게 안을 누르면 내려간다. 뒤쪽 두 벽은 고정.
# 유리문은 늘 보이고, 손님·직원이 드나들 때 열렸다 닫힌다. 밤에 벽이 서 있으면 유리문으로 안쪽 불빛이 샌다.

const DIR := "res://shop3d/models/front/"
var SAVE := "user://front.cfg"   # 보여 주는 판과 시험은 다른 곳에 적는다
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
var bus_line := preload("res://shop3d/bus_line.gd").new()
var sidewalk := preload("res://shop3d/sidewalk.gd").new()
var sliding_left: Node3D
var sliding_right: Node3D

func setup(game) -> void:
	shop = game
	sim = game.sim
	sidewalk.setup(shop.get_node("Yard"), shop.weather_fx.grass)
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
	update_levels()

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
	if target > installed_stage and width >= sim.merchant.extra(target).x:
		_install_store(target)
		return
	if installed_stage>0:
		return
	# 공사 중 사용하는 원본 앞벽의 최대 변형은 2칸, 오른벽은 11칸 길이.
	facade.set_blend_shape_value(0, width / (2 * shop.CELL))
	right_short.visible = is_zero_approx(depth)
	right_long.visible = not right_short.visible
	right_long.position.x = 10.916 + width
	# 11칸에서 7칸까지 줄이는 동안에도 양끝의 기둥 폭은 일정하다.
	var side: MeshInstance3D = right_long.get_node("RightWall7x11")
	side.set_blend_shape_value(0, 1.0 - depth / (4 * shop.CELL))

func _install_store(target: int) -> void:
	if building:
		levels.clear()
		roof=null
		if shade: shade.free()
		shade=null
		lid=null
		sliding_left=null
		sliding_right=null
		for id in ["통유리와간판", "오른벽", "ConvenienceExterior", "앞기둥", "정면", "구멍마트", "아치차양", "카트차양", "매장소품","정면과오른벽"]:
			if rise.has_node(id): rise.get_node(id).free()
		building.free()
	installed_stage = target
	preload("res://shop3d/mart_parking.gd").fit(target)
	var scene: PackedScene
	match target:
		1: scene = load("res://shop3d/models/store/%s.glb" % ("확장매장" if sim.merchant.roomy else "확장매장_8x8"))   # 가로 8 세로 9는 줄이기 전 가게만
		2: scene = preload("res://shop3d/models/store/중형마트.glb")
		3: scene = preload("res://shop3d/models/store/대형마트.glb")
		4: scene = preload("res://shop3d/models/store/백화점_바닥층.glb")
	building = scene.instantiate()
	add_child(building)
	if target == 2:
		sidewalk.fit_parking(building)
		bus_line.place(shop)
	for part in rise.get_children(): part.hide()
	for part in [$DoorFrame, leaf, $"../Floor", $"../LeftWall", $"../BackWall"]:
		part.hide()
	var level := building
	if target==4:
		level = building.get_node("바닥층")
		_share_finishes(level)
		var ramp := MeshInstance3D.new()
		ramp.name="지하주차장"
		ramp.mesh=load("res://shop3d/models/store/백화점_경사로.res")
		level.add_child(ramp)
		if not underground:
			preload("res://shop3d/underground.gd").new().install(shop,ramp)
		ramp.global_position=Vector3(35.0-28.9,0.13,6.8)
		sidewalk.fit_ramp(ramp,true)
		bus_line.place(shop)
		underground.meet_road(sidewalk.road-sidewalk.ROAD)
		shop._shadows_off(ramp)
		# 회전문: 반은 안, 반은 밖. 틀은 가만히 있고 날개만 돈다 (대표님 2026-12-27)
		var drum: Node3D = load("res://shop3d/models/store/회전문_틀.glb").instantiate()
		rotor = load("res://shop3d/models/store/회전문_날개.glb").instantiate()
		for part in [drum,rotor]:
			level.add_child(part)
			part.position = Vector3(sim.door_x(),0,DOOR_MID)
			_share_finishes(part)
		var sides: Node3D = load("res://shop3d/models/store/회전문_옆틀.glb").instantiate()
		sides.name = "옆문"
		level.add_child(sides)
		sides.position = Vector3(sim.door_x(),0,DOOR_MID)
		leaves.clear()
		for at in [-4.28,-1.86,1.86,4.28]:
			var one: Node3D = load("res://shop3d/models/store/회전문_옆문.glb").instantiate()
			sides.add_child(one)
			one.position = Vector3(at,0,0.09)
			one.set_meta("shut",0.0 if at in [-4.28,1.86] else PI)
			one.rotation.y = one.get_meta("shut")
			leaves.append(one)
		_share_finishes(sides)
		glow.position.x=sim.door_x()
		shop.get_node("Yard/Doormat").position.x=sim.door_x()
		stack()
		return
	if target == 3:
		level = building.get_node("1층")
		for upper in ["2층","3층","지붕 장식"]: building.get_node(upper).hide()
		_fit_large_mart(level)
		sidewalk.fit_ramp(level.get_node("지하주차장"))
		bus_line.place(shop)
		underground.meet_road(sidewalk.road-sidewalk.ROAD)
	for part in level.find_children("*", "MeshInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shop.indoor_surface(level)
	_seat(level,target)
	if target == 2:
		for id in ["정면", "구멍마트", "아치차양", "카트차양", "오른벽", "매장소품"]:
			building.get_node(id).reparent(rise, false)
	elif target == 1:
		for id in ["통유리와간판", "오른벽", "앞기둥"]: building.get_node(id).reparent(rise, false)
		preload("res://shop3d/cvs_exterior.gd").new().install(rise,sim.merchant.extra(1).y)
	else:
		for id in ["정면과오른벽","아치차양"]:
			var part: Node3D = level.get_node(id)
			part.transform = level.transform * part.transform
			part.reparent(rise,false)
	sliding_left = level.get_node("왼문")
	sliding_right = level.get_node("오른문")
	if target==3: stack()
	_move_door()

## 같은 높이에서 서로 깜빡이던 면을 떼어 놓는다 (대표님 2026-12-24)
const LIFT := 0.012   # 눈에는 안 보이고 겹치지는 않는 높이
func _seat(level: Node3D, target: int) -> void:
	# 문턱과 인도, 벽 윗면과 위층 바닥
	for id in ["정면","아치차양","정면과오른벽","외벽","오른벽"]:
		if target>1 and level.has_node(id): level.get_node(id).position.y += LIFT if id!="아치차양" else LIFT*0.5
	if target==2: level.get_node("아치차양").position.z += LIFT   # 간판 벽과 차양 앞면
	var tiles: MeshInstance3D = level.get_node("바닥과벽" if target==1 else "실내바닥")
	# 타일 줄눈 사이로 마당 잔디가 비쳐 깜빡이지 않게 줄눈 색 판을 받친다
	var area := AABB()
	var grout: Material
	for i in tiles.mesh.get_surface_count():
		var tint: String = tiles.mesh.surface_get_material(i).resource_name.trim_prefix("실내_")
		if tint in ["C6D2CE","C1B8AC"]: grout = tiles.get_active_material(i)
		if not tint in ["DFDDD6","ECE6DA"]: continue
		var points: PackedVector3Array = tiles.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		area = AABB(points[0],Vector3.ZERO)
		for p in points: area = area.expand(p)
	var plate := MeshInstance3D.new()
	plate.name = "줄눈판"
	plate.mesh = PlaneMesh.new()
	plate.mesh.size = Vector2(area.size.x,area.size.z)
	plate.material_override = grout
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tiles.add_child(plate)
	plate.position = Vector3(area.get_center().x,-0.005,area.get_center().z)
	if target==1:
		var world: AABB = tiles.global_transform*area
		sidewalk.fit_floor(world.position.x,world.end.x,world.end.z)

# 원본 1층은 출입문을 원점으로 하는 16×14칸. 문과 기존 가구는 제자리에 둔다.
func _fit_large_mart(level: Node3D) -> void:
	for id in ["보도와주차장","매장소품","쇼핑카트","카트차양","청과진열대"]:
		level.get_node(id).hide()
	var floor_node: MeshInstance3D = level.get_node("실내바닥")
	var bounds := floor_node.get_aabb()
	floor_node.scale.x = sim.COLS * shop.CELL / bounds.size.x
	floor_node.scale.z = (sim.ROWS - sim.first_row) * shop.CELL / bounds.size.z
	floor_node.position.x = shop.extension_x * 0.5
	# 모델에서 고정벽과 가동벽의 끝을 각각 닫아 두었다. 두 벽과 차양에 같은 좌표 변환을 쓴다.
	for id in ["외벽", "정면과오른벽", "아치차양"]:
		var part: MeshInstance3D = level.get_node(id)
		var fitted := ArrayMesh.new()
		part.scale.z = floor_node.scale.z
		for s in part.mesh.get_surface_count():
			var arrays := part.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			# 자동문 좌우 유리 끝(±4.1)부터 양쪽 벽까지 각기 다른 비율로 줄인다.
			for i in verts.size():
				var x := verts[i].x
				if absf(x) <= 4.1: continue
				var edge: float = 10.8 + (shop.extension_x if x > 0 else 0.0)
				verts[i].x = signf(x) * remap(absf(x),4.1,bounds.end.x,4.1,edge)
			arrays[Mesh.ARRAY_VERTEX] = verts
			fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			fitted.surface_set_material(s, part.mesh.surface_get_material(s))
		part.mesh = fitted
	preload("res://shop3d/underground.gd").new().install(shop,level.get_node("지하주차장"))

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

func _garden() -> bool: return shown_up and not (installed_stage==4 and sim.merchant.adding_floor)   # 백화점 옥상 정원은 층을 올리는 동안 치운다

# 가게 안을 봐야 하는 화면에서는 벽을 잠깐 내림
func _busy() -> bool:
	return sim.edit_mode or sim.decor.modal.visible or sim.staff.visible or sim.order_panel.visible

# 대형마트 위층을 볼 때 1층 앞벽·차양까지 내리면 위층이 떠 보여서 그대로 세워 둔다 (대표님 2026-12-22)
func _hold_front() -> bool:
	return installed_stage == 3 and sim.current_floor > 1

func _place(up: bool) -> void:
	shown_up = up
	up = up or _hold_front()
	rise.visible = up
	rise.position.y = 0.0 if up else DOWN_Y

func _animate(up: bool) -> void:
	shown_up = up
	if tween: tween.kill()
	if _hold_front():
		rise.visible = true
		rise.position.y = 0.0
		return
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

var levels := []
var lid: Node3D
var roof: Node3D
var rotor: Node3D
const H := 6.81
const DOOR_MID := 0.2   # 벽 앞면에서 회전축까지

## 회전문 칸을 따라 가운데 기둥을 비켜 돌아가는 자리. 들어올 때와 나갈 때가 반대쪽이라 문은 늘 한 방향으로 돈다
func through(p: Vector3, leaving: bool) -> Vector3:
	if not rotor or p.y > 3.0: return p
	var away := p-rotor.global_position
	if absf(away.z) >= 2.0 or absf(away.x) > 1.9: return p
	return Vector3(lerpf(p.x,rotor.global_position.x+(-0.95 if leaving else 0.95),(0.5+0.5*cos(PI*away.z/2.0))*(1.0-smoothstep(1.0,1.9,absf(away.x)))),p.y,p.z)

func _turn(dt: float) -> void:
	var rider := Vector3.INF
	for body in _passers():
		var away: Vector3 = body.position-rotor.global_position
		away.y = 0
		if away.length() < minf(rider.length(),2.6): rider = away
	if rider == Vector3.INF:
		if hold > 0: rotor.rotation.y += dt*0.9
		return
	# 사람이 날개 사이 한가운데 오게, 뒤로는 돌지 않는다
	var gap := wrapf(atan2(rider.x,rider.z)+PI/3-rotor.rotation.y,-PI/3,PI/3)
	if gap < -0.35 and rider.length() > 1.1: gap += TAU/3   # 날개가 너무 앞서 있으면 다음 칸을 내준다
	rotor.rotation.y += clampf(gap,0.0,dt*4.2)

var leaves: Array[Node3D] = []
var swing := [0.0,0.0]   # 왼쪽 옆문, 오른쪽 옆문. 들어올 때는 안으로(-), 나갈 때는 밖으로(+)
func _swing(dt: float) -> void:
	for i in 2:
		var push := 0.0
		for cu in sim.customers:
			if cu.get("gate",0) != i*2-1 or cu.get("floor",1) != 1: continue
			var away: Vector3 = shop.world_point(cu.pos)-rotor.global_position
			if absf(absf(away.x)-2.7) < 1.0 and signf(away.x) == signf(cu.gate) and absf(away.z) < 2.8:
				push = 1.0 if cu.state in ["exit","away"] else -1.0
				if signf(swing[i]) == push: break
		if swing[i]*push < 0.0: push = signf(swing[i])   # 이미 반대쪽으로 열려 있으면 그대로 잡아 둔다
		swing[i] = move_toward(swing[i],push,dt/(0.4 if push != 0.0 else 0.7))
		var turn: float = signf(swing[i])*smoothstep(0,1,absf(swing[i]))*1.4
		leaves[i*2].rotation.y = leaves[i*2].get_meta("shut")-turn
		leaves[i*2+1].rotation.y = leaves[i*2+1].get_meta("shut")+turn

func _passers() -> Array:
	var bodies := []
	for cu in sim.customers:
		if cu.get("floor",1)==1 and not cu.has("gate") and cu.state in ["enter","in","exit"]:
			var body = shop.actors.get(cu.node.get_instance_id())
			if body and _at_threshold(body.position): bodies.append(body)
	for a in sim.staff.view.actors.values()+sim.staff.view.leaving:
		if a.actor.is_visible_in_tree() and _at_threshold(a.actor.position): bodies.append(a.actor)
	return bodies

# 대형마트 위층: 모델을 가게 크기에 맞춰 늘린다
func fit_shell(level: Node3D) -> void:
	var bounds: AABB = level.get_child(0).get_aabb()
	for part in level.get_children():
		part.scale.x=sim.COLS*shop.CELL/bounds.size.x
		part.position.x=shop.extension_x*0.5
		part.scale.z=(sim.ROWS-sim.first_row)*shop.CELL/bounds.size.z
	shop._shadows_off(level)
	shop.indoor_surface(level)
	# 왼쪽·뒤쪽 벽만 바닥 끝선에 맞춰 미리 잘라 둔 벽 (tools/cut_walls.gd, 대표님 2026-12-22)
	var wall: MeshInstance3D = level.get_child(1)
	var cut: ArrayMesh = load("res://shop3d/models/store/대형마트_실내벽.res")
	var back := MeshInstance3D.new()
	back.name="실내벽"
	back.mesh=cut
	var source: Array=cut.get_meta("source")
	for s in source.size(): back.set_surface_override_material(s,wall.get_active_material(source[s]))
	back.transform=wall.transform
	back.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	level.add_child(back)

# 백화점은 층마다 같은 재질을 한 벌만 나눠 쓴다. 그림자는 실내처럼 받지 않는다
var finishes := {}
func _share_finishes(root: Node) -> void:
	for part: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		for s in part.mesh.get_surface_count():
			var mat: BaseMaterial3D=part.mesh.surface_get_material(s)
			if not finishes.has(mat.resource_name):
				var own: BaseMaterial3D=mat.duplicate()
				own.disable_receive_shadows=true
				finishes[mat.resource_name]=own
			part.set_surface_override_material(s,finishes[mat.resource_name])
	shop._shadows_off(root)

func stack() -> void:
	if installed_stage<3: return
	if installed_stage==3:
		while levels.size()<sim.merchant.floors-1:
			var upper := building.get_node("%d층" % (levels.size()+2))
			fit_shell(upper)
			levels.append(upper)
		roof=building.get_node("지붕 장식")
	else:
		while levels.size()<sim.merchant.floors-1:
			var scene := preload("res://shop3d/models/store/백화점_중간층.glb").instantiate()
			building.add_child(scene)
			var upper := scene.get_node("중간층")
			upper.position.y=H*(levels.size()+1)
			_share_finishes(scene)
			levels.append(upper)
		if not roof:
			roof=preload("res://shop3d/models/store/백화점_꼭대기.glb").instantiate()
			building.add_child(roof)
			_share_finishes(roof)
	if installed_stage==3 and not lid:   # 백화점은 옥상 바닥이 꼭대기 모델에 있다
		var ground: Node3D=building.get_node("1층")
		lid=ground.get_node("실내바닥").duplicate()
		ground.add_child(lid)
	if lid: lid.position.y=H*sim.merchant.floors
	roof.position.y=H*sim.merchant.floors
	hang_ad()
	update_levels()

# 외벽 광고: 5층 백화점의 두 탑 앞에 거는 장식 (대표님 2026-12-22)
var posters: Node3D
func hang_ad() -> void:
	if posters: posters.queue_free()
	posters=null
	if installed_stage!=4 or sim.merchant.ad=="" or sim.merchant.floors<sim.merchant.floor_limit(): return
	posters=load("res://shop3d/models/store/백화점_광고.glb").instantiate()
	building.add_child(posters)
	for part: MeshInstance3D in posters.find_children("*","MeshInstance3D",true,false):
		for s in part.mesh.get_surface_count():
			var side: String=part.mesh.surface_get_material(s).resource_name
			if not side.begins_with("광고_"): continue
			var paint := StandardMaterial3D.new()
			paint.albedo_texture=sim.merchant.ad_art(sim.merchant.ad,"left" if side=="광고_왼쪽" else "right")
			paint.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			paint.roughness=0.85
			part.set_surface_override_material(s,paint)
	shop._shadows_off(posters)
	posters.visible=shown_up

# 건물 그림자: 벽은 실내가 어두워지지 않게 그림자를 꺼 두고, 보이는 층 높이만큼의 네모 덩어리가 대신 드리운다 (대표님 2026-12-22)
var shade: MeshInstance3D
func _fit_shadow(stories: int) -> void:
	if not shade:
		shade=MeshInstance3D.new()
		shade.mesh=BoxMesh.new()
		shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		add_child(shade)
		shop._shadows_off(roof)
	shade.visible=stories>0
	if stories<=0: return
	# 바닥보다 살짝 낮게 두어 맨 위 바닥·지붕에는 그림자가 지지 않는다
	var height := H*stories-0.5
	var depth: float = (sim.ROWS-sim.first_row)*shop.CELL
	shade.mesh.size=Vector3(21.6+shop.extension_x,height,depth)
	shade.position=Vector3(shop.extension_x*0.5,height*0.5,10.8-depth*0.5)

func update_levels() -> void:
	if not roof: return
	var index: int=sim.current_floor
	_fit_shadow(sim.merchant.floors if shown_up else index-1)
	roof.visible=_garden()
	if posters: posters.visible=shown_up
	if lid: lid.visible=shown_up
	if not shown_up and rise.visible != _hold_front() and not (tween and tween.is_running()): _place(false)
	if rotor:
		var base := building.get_node("바닥층")
		for id in ["앞오른벽","둥근유리지붕","옆문"]: base.get_node(id).visible=shown_up or index>1
	for i in levels.size():
		var upper: Node3D=levels[i]
		upper.visible=i+2<=sim.merchant.floors and (shown_up or i+2<=index)
		for part in upper.get_children():
			if part.name=="실내벽": part.visible=not shown_up and i+2==index
			else: part.visible=shown_up or i+2<index or part.name=="왼뒤벽" or str(part.name).begins_with("실내바닥")

func _process(dt: float) -> void:
	var up := wanted_up and not _busy()
	if up != shown_up:
		_animate(up)
		update_levels()
	# 층 올리는 공사의 가림막은 겉을 볼 때만. 가게 안에서는 매장을 가로질러 보인다 (대표님 2026-12-27)
	if sim.merchant.scaffolding: sim.merchant.scaffolding.visible = shown_up or not sim.merchant.adding_floor
	sim.merchant.works.crane.outside = shown_up
	if roof and installed_stage==4 and roof.visible != _garden(): roof.visible = _garden()
	# 문: 누가 문 가까이에 있으면 열림
	if rotor and (hold > 0 or openness > 0) and not sim.edit_mode: _turn(dt)
	if rotor: _swing(dt)
	hold = 0.32 if _near_door() else maxf(0.0, hold - dt)
	openness = move_toward(openness, 1.0 if hold > 0 else 0.0, dt / (0.29 if hold > 0 else 0.55))
	_move_door()
	# 밤 불빛: 벽이 서 있을 때 유리문으로
	var night: float = shop.weather_fx.lighting._car_glow
	glow.visible = shown_up and night > 0.02
	glow.light_energy = night * 2.4
	if finishes.has("불빛창"): finishes["불빛창"].emission_energy_multiplier = 0.6+night*1.6   # 밤에는 창이 환해진다

func _near_door() -> bool:
	if sim.edit_mode: return false
	# 입장 상태는 문 바깥에서 끝나므로 안으로 걷는 동안에도 문턱을 확인한다.
	for cu in sim.customers:
		if cu.get("floor",1)==1 and not cu.has("gate") and cu.state in ["enter", "in", "exit"] and _at_threshold(shop.world_point(cu.pos)):
			return true
	for a in sim.staff.view.actors.values() + sim.staff.view.leaving:
		var body: Node3D = a.actor
		if body.is_visible_in_tree() and _at_threshold(body.position): return true
	return false

func _at_threshold(point: Vector3) -> bool:
	return absf(point.x - DOOR_AT.x - sim.door_x()) < 1.55 and absf(point.z - DOOR_AT.z) < OPEN_RANGE
