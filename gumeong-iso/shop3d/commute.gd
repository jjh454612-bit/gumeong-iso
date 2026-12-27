extends RefCounted
# 퇴근한 밤에만 만들어진다. 집의 고양이와 가게의 영업 상태는 각각 원래 장면이 관리한다.
const Goods = preload("res://shop3d/home/goods.gd")
const Text = preload("res://shop3d/corner_text.gd")
const DUSK := 3.1    # 눕고 나서 완전히 깜깜해질 때까지(초)
const NIGHT := 3.35
const WALK := 2.65
var town
var shop
var sim
var skip: Button
var skipped := false
var walking := false

func _init(owner_town) -> void:
	town = owner_town
	shop = town.shop
	sim = town.sim

func bed_at(home) -> Dictionary:
	var bed := {}
	var quilt := {}
	for it in home.items:
		if it.id == "bedding": quilt = it
		if not (it.id.begins_with("bed_") or it.id == "sunbed"): continue
		if bed.is_empty() or Goods.GOODS[it.id].price > Goods.GOODS[bed.id].price: bed = it
	if not bed.is_empty(): return bed
	if not quilt.is_empty(): return quilt
	if not town.state.box.has("bedding"): return {}
	var slot: Array = home.vacancy("bedding")
	if slot.is_empty(): return {}
	# 임시 이불은 집의 items에 넣지 않는다. 도중에 저장해도 보관함에만 남는다.
	var node := Goods.make("bedding")
	home.add_child(node)
	var temp := {"id":"bedding","node":node,"x":slot[0],"z":slot[1],"turn":slot[2]}
	home.pose(temp)
	return temp

func lie_down(home, bed: Dictionary) -> Vector3:
	var cat: Node3D = home.hero
	var walk = cat.get_node("Walk")
	walk.weight = 0.0
	walk.advance(0,0)
	walk.torso.rotation = Vector3.ZERO
	walk.torso.position = Vector3.UP*0.58
	var frame: Transform3D = bed.node.transform
	var size: Vector3 = Goods.GOODS[bed.id].size
	# 천장을 보고 눕는다 (대표님 2026-12-27). 머리 가운데의 높이, 눕힌 기울기, 머리판에서 머리 가운데까지
	var fit: Vector3 = {
		"bed_single": Vector3(1.98,18,1.18),
		"bed_double": Vector3(1.98,18,1.22),
		"bed_navy": Vector3(1.98,18,1.22),
		"bed_king": Vector3(1.98,18,1.45),
		"bed_round": Vector3(2.0,18,1.56),
		"bed_bear": Vector3(1.98,18,1.55),
		"sunbed": Vector3(1.95,30,1.1),
		"bedding": Vector3(1.17,10,1.15),
	}[bed.id]
	var side := 0.0
	match bed.id:
		"bed_double","bed_king": side = -(size.x-0.6)*0.25
		"bed_round": side = -0.84
		"bedding":
			frame.basis = frame.basis.rotated(Vector3.UP,PI/2)
			size.z = spread(bed.node)
			# 펴면 접었을 때보다 길다. 벽에 붙여 둔 이불은 방 안쪽으로 밀어 편다
			var along: Vector3 = (frame.basis.z*Vector3(1,0,1)).abs()*size.z*0.5
			var room := Vector3(home.info.w,0,home.info.d)*0.5-along
			for axis in [Vector3.AXIS_X,Vector3.AXIS_Z]:
				if along[axis] > 0.1 and room[axis] > 0: frame.origin[axis] = clampf(frame.origin[axis],-room[axis],room[axis])
			bed.node.position = frame.origin
	var pose := Basis(Vector3.RIGHT,deg_to_rad(fit.y-90.0))
	var head := Vector3(side,fit.x,-size.z*0.5+fit.z)
	cat.transform = frame*Transform3D(pose,head-pose.y*1.95)
	cat.show()
	return frame*Vector3(side,fit.x-0.6,0)

## 모델은 한 덩어리로 합쳐져 있고 UV에 색 번호가 있다(bake_colors.gd). 조각마다 색 이름과 자리로 꼭짓점을 옮겨 새로 만든다
func reshape(model: Node3D, body: MeshInstance3D, move: Callable) -> void:
	var names: PackedStringArray = model.get_meta(&"color_names")
	var mesh := ArrayMesh.new()
	for i in body.mesh.get_surface_count():
		var data: Array = body.mesh.surface_get_arrays(i)
		var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
		for k in points.size():
			points[k] = move.call(names[clampi(floori(uv[k].x*names.size()),0,names.size()-1)].left(6),points[k])
		data[Mesh.ARRAY_VERTEX] = points
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		mesh.surface_set_material(i,body.get_active_material(i))
	body.mesh = mesh

## 접힌 이불을 편다: 요를 길게 깔고, 베개는 머리맡에, 이불은 그 아래쪽에 납작하게. 깔린 길이를 돌려준다
func spread(node: Node3D) -> float:
	var long := 4.4
	var body: MeshInstance3D = node.find_children("*","MeshInstance3D",true,false)[0]
	reshape(node,body,func(color: String, p: Vector3) -> Vector3:
		match color:
			"FFF4E2": return p*Vector3(long/3.1,0.62,1.0)                              # 요
			"FBF8F1":                                                                 # 베개: 옆으로 길게 돌린다
				p -= Vector3(0.1,1.53,-0.2)
				return Vector3(-long/2+0.9+p.z,0.40+p.y*0.85,-p.x)
		p.y = 0.26+(p.y-0.42)*0.27                                                     # 이불과 꽃무늬
		return Vector3(0.7+p.x*0.99,p.y,p.z*1.06))
	return long

## 눈과 입만 몸에서 떼어 따로 둔다. 감는 동안 몸 전체를 다시 만들지 않는다
var face: MeshInstance3D
var face_data := []
var face_open: PackedVector3Array
var sparks: PackedByteArray
func _lift_eyes(cat: Node3D) -> void:
	var body: MeshInstance3D = cat.find_child("Body",true,false)
	var names: PackedStringArray = cat.get_meta(&"color_names")
	var data: Array = body.mesh.surface_get_arrays(0)
	var skin := body.get_active_material(0)
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
	var place := {}
	var face_normals := PackedVector3Array()
	var face_uv := PackedVector2Array()
	for k in points.size():
		var color := names[clampi(floori(uv[k].x*names.size()),0,names.size()-1)].left(6)
		if color != "38212A" and color != "FFFFFF": continue
		place[k] = face_open.size()
		face_open.append(points[k])
		face_normals.append(normals[k])
		face_uv.append(uv[k])
		sparks.append(int(color == "FFFFFF"))
	var rest := PackedInt32Array()
	var mine := PackedInt32Array()
	for k: int in data[Mesh.ARRAY_INDEX]:
		if place.has(k): mine.append(place[k])
		else: rest.append(k)
	data[Mesh.ARRAY_INDEX] = rest
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	mesh.surface_set_material(0,skin)
	for i in range(1,body.mesh.get_surface_count()):
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,body.mesh.surface_get_arrays(i))
		mesh.surface_set_material(i,body.get_active_material(i))
	body.mesh = mesh
	face_data.resize(Mesh.ARRAY_MAX)
	face_data[Mesh.ARRAY_NORMAL] = face_normals
	face_data[Mesh.ARRAY_TEX_UV] = face_uv
	face_data[Mesh.ARRAY_INDEX] = mine
	face = MeshInstance3D.new()
	face.mesh = ArrayMesh.new()
	face.material_override = skin
	body.add_child(face)

## 눈을 아래로 휜 가는 줄까지 누르고 반짝임은 줄인다. 입은 그대로. shut 0은 뜬 눈, 1은 감은 눈
func close_eyes(cat: Node3D, shut: float) -> void:
	if face == null: _lift_eyes(cat)
	var points := face_open.duplicate()
	for k in points.size():
		var p := points[k]
		if sparks[k]: points[k] = p.lerp(Vector3(signf(p.x)*0.42,1.84,0.7),minf(1.0,shut*2.0))
		elif p.y > 1.74:
			var x := absf(p.x)-0.42
			points[k] = p.lerp(Vector3(signf(p.x)*(0.42+x*1.5),1.83+(p.y-1.9)*0.16+x*x*7.0,p.z),shut)
	face_data[Mesh.ARRAY_VERTEX] = points
	face.mesh.clear_surfaces()
	face.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,face_data)

func sleep_at_home() -> void:
	var home = town.home
	town.home_hud.hide()
	home.process_mode = Node.PROCESS_MODE_DISABLED
	var bed := bed_at(home)
	if bed.is_empty(): return
	var target := lie_down(home,bed)
	var start: Vector3 = home.pan
	var zoom: float = home.zoom
	var pitch: float = home.pitch
	var lids := [-1.0]
	var t: Tween = town.create_tween().set_ignore_time_scale(true)
	t.tween_method(func(now: float):
		var u := minf(1.0,now/2.1)
		# 눈이 감기면서 화면도 스르륵 어두워진다 (대표님 2026-12-27)
		town.shade.modulate.a = smoothstep(1.35,DUSK,now)
		if now >= 1.35 and skip == null: _skip_button()
		# 눕고 나서 스르륵 감긴다: 반쯤 감겼다 살짝 뜨고, 그다음 끝까지 (대표님 2026-12-27)
		var shut := 0.55*smoothstep(0.12,0.32,u)-0.25*smoothstep(0.34,0.44,u)+0.70*smoothstep(0.46,0.78,u)
		if absf(shut-lids[0]) > 0.02 or shut >= 1.0 and lids[0] < 1.0:
			lids[0] = shut
			close_eyes(home.hero,clampf(shut,0.0,1.0))
		var ease := smoothstep(0,0.84,u)
		home.pan = start.lerp(target,ease)
		home.pitch = lerpf(pitch,51.0,ease)
		home.zoom = lerpf(zoom,minf(zoom,clampf(zoom*0.76,8,16)),ease)
		home.place()
		home.hero.get_node("Walk").torso.position.z = 0.018*sin(PI*u)
	,0.0,DUSK,DUSK)
	while t.is_running() and not skipped: await town.get_tree().process_frame
	t.kill()

func _skip_button() -> void:
	skip = Button.new()
	skip.name = "Skip"
	skip.accessibility_name = "건너뛰기"
	skip.theme = sim.mode_btn.theme
	skip.focus_mode = Control.FOCUS_NONE
	for state in ["normal","pressed","hover","hover_pressed","disabled"]:
		skip.add_theme_stylebox_override(state,sim.Storefront.hud_pill())
	town.add_child(skip)
	skip.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	skip.offset_left = -44
	skip.offset_right = 44
	skip.offset_top = -50
	skip.offset_bottom = -20
	var label: Label = sim._caption(skip,"SKIP",Rect2(12,0,40,30),15)
	label.add_theme_color_override("font_color",Color.WHITE)
	label.set_meta("even_ink",true)
	var icon: TextureRect = sim._art(skip,"skip",Rect2(56,8,20,14))
	skip.pressed.connect(func(): skipped = true)
	_center_skip(label,icon)

func _center_skip(label: Label, icon: TextureRect) -> void:
	await Text.center(skip)
	if not is_instance_valid(label) or not label.has_node("Ink"): return
	# 글씨 왼쪽의 실제 여백을 그림 오른쪽에도 똑같이 둔다.
	var ink: TextureRect = label.get_node("Ink")
	var left: float = label.position.x+ink.get_meta("at").x
	var texture := icon.texture
	icon.texture = null
	icon.position = Vector2.ZERO
	icon.draw.connect(func():
		icon.draw_texture_rect(texture,Rect2(skip.size.x-left-icon.size.x,8,20,14),false))

func _clock(u: float, start: int) -> void:
	var minute := roundi(lerpf(start,31*60,u))%(24*60)
	town.night_clock.text = "%02d:%02d" % [minute/60,minute%60]

func pass_night(work: bool) -> void:
	town.state.off = false
	var tree: SceneTree = town.get_tree()
	var speed := Engine.time_scale
	var sound: bool = ShopAudio.effects_on
	var month: int = sim.investor.month_id()
	var half: float = sim.DAY_LEN/2
	var morning := (floorf(sim.day_t/half)+1)*half
	var rate: float = maxf(0.01,(morning-sim.day_t)/NIGHT)
	ShopAudio.effects_on = false
	sim.closed = true
	# 12배속 60프레임 때와 같은 0.2초 간격으로 돈·손님·배송을 함께 계산한다.
	# 건너뛰면 한 화면에서 처리하는 횟수만 늘린다.
	var delivery = shop.delivery
	var workers := [sim,sim.staff.view,delivery.stocker,delivery.stocker.cleaner,shop.traffic,shop.front.bus_line,shop.post]
	workers = workers.filter(func(node): return node.is_processing())
	for node in workers: node.set_process(false)
	if delivery.motion and delivery.motion.is_valid(): delivery.motion.pause()
	var budget := 0.0
	if work and skip == null: _skip_button()
	town.night_clock.show()
	var start := floori(sim.hour()*60)
	_clock(0,start)
	town.night_clock.modulate.a = 0.0
	town.night_clock.create_tween().set_ignore_time_scale(true).tween_property(town.night_clock,"modulate:a",1.0,0.4)
	var clock: Tween = town.create_tween().set_ignore_time_scale(true)
	clock.tween_method(_clock.bind(start),0.0,1.0,NIGHT)
	clock.tween_interval(0.22)
	while sim.investor.month_id() == month and sim.day_t < morning and not tree.paused and not town.waiting_home():
		Engine.time_scale = 72.0 if skipped else rate
		await tree.process_frame
		budget += town.get_process_delta_time()
		while budget >= 0.2 or budget >= morning-sim.day_t:
			if tree.paused or town.waiting_home() or sim.investor.month_id() != month or sim.day_t >= morning: break
			var dt := minf(0.2,morning-sim.day_t)
			for node in workers: node._process(dt)
			if delivery.motion and delivery.motion.is_valid(): delivery.motion.custom_step(dt)
			budget -= dt
	Engine.time_scale = speed
	for node in workers: node.set_process(true)
	if delivery.motion and delivery.motion.is_valid(): delivery.motion.play()
	ShopAudio.effects_on = sound
	shop.process_mode = Node.PROCESS_MODE_DISABLED
	var interrupted: bool = town.waiting_home() or tree.paused
	if not interrupted:
		await tree.process_frame   # 가속된 마지막 프레임을 영업에 넘기지 않는다
		while clock.is_running() and not skipped: await tree.process_frame
		sim._save_stock()
	clock.kill()
	town.night_clock.hide()
	if work and not interrupted and not skipped:
		await walk_to_work()
	elif not skipped:
		await town._fade(0.0,0.3)
	town.shade.modulate.a = 0
	if skip:
		skip.hide()
		skip.queue_free()
	sim.closed = false
	await tree.create_timer(0.0,true,false,true).timeout
	shop.process_mode = Node.PROCESS_MODE_INHERIT

# 바깥은 평상과 차도 사이 보행로, 안은 현재 1층 가구를 반영한 직원 통로다.
func route() -> PackedVector3Array:
	var x: float = sim.door_x()
	var lane: float = sim.MIDDLE+1.35
	var path := PackedVector3Array([Vector3(x-7,0,lane),Vector3(x-0.55,0,lane),Vector3(x,0,lane-0.55),shop.cell_position(sim.DOOR)])
	var grid: AStarGrid2D = sim.grids[1]
	var desk = sim._counter()
	if not desk:
		path.append(shop.cell_position(sim.DOOR+Vector2i.UP))
		return path
	var goal: Vector2i = sim._owner_cell()
	var solid := grid.is_point_solid(goal)
	grid.set_point_solid(goal,false)
	var cells := grid.get_id_path(sim.DOOR,goal)
	grid.set_point_solid(goal,solid)
	for cell in cells:
		if cell != sim.DOOR: path.append(shop.cell_position(cell))
	if cells.is_empty():
		# 옛 배치에 계산대 뒤가 막혀 있으면 계산대 앞까지만 걷고 장면을 전환한다.
		for cell in grid.get_id_path(sim.DOOR,sim._stand_cell(desk)):
			if cell != sim.DOOR: path.append(shop.cell_position(cell))
	elif desk.kind == sim.BELT: path.append(shop.stand_behind(path[-1],desk,1.0))
	return path

func _near_path(p: Vector3, path: PackedVector3Array) -> bool:
	p.y = 0
	for i in range(1,path.size()):
		if Geometry3D.get_closest_point_to_segment(p,path[i-1],path[i]).distance_to(p) < 2.35: return true
	return false

func walk_to_work() -> void:
	var path := route()
	var front = shop.front
	var was_up: bool = front.shown_up
	var opened: float = front.openness
	var floor_before: int = sim.current_floor
	sim.current_floor = 1
	var hidden := []
	for layer in shop.find_children("*","CanvasLayer",true,false):
		if layer != town and layer.visible: hidden.append(layer)
	# 화면에 걸리는 행인과 배송만 잠시 가린다. 손님의 위치와 줄은 바꾸지 않는다.
	var people: Array = shop.actors.values()
	for staff in sim.staff.view.actors.values()+sim.staff.view.leaving: people.append(staff.actor)
	people.append_array([shop.courier,shop.post.gull,sim.merchant.eagle,sim.investor.aide,sim.investor.boss,
		shop.delivery.cart,shop.delivery.stocker.cart])
	people.append_array(shop.delivery.stocker.boxes.values())
	for actor in people:
		if is_instance_valid(actor) and actor.visible and _near_path(actor.global_position,path): hidden.append(actor)
	if shop.clerk.visible: hidden.append(shop.clerk)
	for item in hidden: item.hide()
	var fixtures := {}
	for f in sim.furniture:
		fixtures[f.model] = f.model.visible
		f.model.visible = sim.occupies(f,1)
	front._place(true)
	front.update_levels()
	shop.weather_fx.update_light()
	var cat: Node3D = shop.model("cat")
	var walk = preload("res://shop3d/walk.gd").new()
	walk.bind(cat,"cat")
	walk.stride = 1.85
	cat.position = path[0]
	cat.rotation.y = PI/2
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	shop.add_child(camera)
	camera.make_current()
	var elapsed := 0.0
	var length := 0.0
	for i in range(1,path.size()): length += path[i-1].distance_to(path[i])
	var next := 1
	var door := Vector3(sim.door_x(),0,front.DOOR_AT.z)
	walking = true
	while elapsed < WALK and not skipped:
		var dt := minf(town.get_process_delta_time()/maxf(Engine.time_scale,0.01),WALK-elapsed)
		elapsed += dt
		var travel := length*dt/WALK
		var left := travel
		while left > 0 and next < path.size():
			var dir := path[next]-cat.position
			cat.rotation.y = lerp_angle(cat.rotation.y,atan2(dir.x,dir.z),1.0-exp(-22*dt))
			cat.position = cat.position.move_toward(path[next],left)
			left -= dir.length()
			if left >= 0: next += 1
		walk.advance(travel,dt)
		var gap := cat.position.distance_to(door)
		front.openness = 1.0-smoothstep(1.5,4.6,gap)
		front._move_door()
		var inside := smoothstep(-2.0,1.8,door.z-cat.position.z)
		if inside > 0 and front.shown_up:
			front.shown_up = false
			front.update_levels()
			front.rise.show()
		front.rise.position.y = front.DOWN_Y*inside
		if inside >= 1.0: front.rise.hide()
		var back := smoothstep(0.70,1.0,elapsed/WALK)
		var focus := cat.position.lerp(door,0.28*(1.0-inside))+Vector3.UP*1.5
		var angle := Basis.from_euler(Vector3(deg_to_rad(-26-20*inside),0.55,0))
		camera.transform = Transform3D(angle,focus+angle.z*45).interpolate_with(shop.camera.transform,back)
		camera.size = lerpf(12.0,shop.camera.size,back)
		town.shade.modulate.a = 1.0-smoothstep(0.0,0.28,elapsed)
		await town.get_tree().process_frame
	walking = false
	shop.camera.make_current()
	camera.free()
	cat.free()
	sim.current_floor = floor_before
	for model in fixtures: model.visible = fixtures[model]
	front._place(was_up)
	front.update_levels()
	front.openness = opened
	front._move_door()
	for item in hidden:
		if is_instance_valid(item): item.show()

