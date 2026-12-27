extends Node3D

const GRID := 7
const CELL := 21.6 / GRID
const CENTER := Vector2i(3, 3)
@onready var courier: Node3D = $Courier
@onready var camera: Camera3D = $Camera
var sim := preload("res://shop3d/simulation.gd").new()
var weather_fx := preload("res://shop3d/weather.gd").new()
var front := preload("res://shop3d/front.gd").new()
var post := preload("res://shop3d/post.gd").new()
var traffic := preload("res://shop3d/traffic.gd").new()
var tutorial := preload("res://shop3d/tutorial.gd").new()
var delivery := preload("res://shop3d/delivery.gd").new()
var town := preload("res://shop3d/town.gd").new()
var layout := preload("res://shop3d/layout.gd").new()
var clerk: Node3D
var actors := {}
var cache := {}
var pan := Vector3.ZERO
var free_pan := Vector3.ZERO   # 한 손가락으로 끌어 옆·앞뒤로 옮긴 만큼 (대표님)
var twist_angle := 0.0
const PAN_LIMIT := 30.0
var press := Vector2.ZERO
var moved := false
var yard_shift := 0.0
var yard_z := 0.0
var site_width := 0.0
var extension := 0.0
var extension_x := 0.0   # 오른쪽으로 넓어진 만큼
var elapsed := 0.0
var close := false
var orbit_yaw := 45.0
var orbit_pitch := 38.0
var orbit_distance := 59.0
var touch_points := {}
var pinch_distance := 0.0
var orbiting := false
var previous_view := Vector3.ZERO
var orbit_start := Vector2.ZERO
var panning := false

## 화질: 0 낮음(그림자 없음·해상도 70%), 1 중간(그림자·MSAA 2배), 2 높음(부드러운 그림자·MSAA 4배)
func apply_quality(level: int) -> void:
	var vp := get_viewport()
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][level]
	vp.scaling_3d_scale = [0.7, 0.85, 1.0][level]
	var sun := get_node_or_null("Sun") as DirectionalLight3D
	if sun:
		sun.shadow_enabled = level > 0
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if level < 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][level])

func _ready() -> void:
	preload("res://shop3d/tail_motion.gd").new().attach(courier, "raccoon")
	apply_quality(ShopAudio.quality)
	preload("res://shop3d/auto_quality.gd").new().setup(self)
	for part in $Store.find_children("*", "MeshInstance3D"):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for part in [$Store/Floor, $Store/LeftWall, $Store/BackWall]: indoor_surface(part)
	for part in courier.find_children("*", "MeshInstance3D"):
		if part.name == "Head":
			var fur := ShaderMaterial.new()
			fur.shader = Shader.new()
			fur.shader.code = """
shader_type spatial;
void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? pow(COLOR.rgb, vec3(0.454545)) : COLOR.rgb;
	ROUGHNESS = 0.9;
}
"""
			part.material_override = fur
	preload("res://shop3d/walk.gd").new().bind(courier,"raccoon")
	# Keep the way to the chairs and the view of the platform clear.
	$Yard/Flowerpot_001.position = Vector3(13.85,0,11.75)
	$Yard/Streetlamp_001.position = Vector3(18.1,0,11.85)
	build_left_sidewalk()
	add_child(sim)
	if "--rain-preview" in OS.get_cmdline_args():
		sim.weather = "rain"
	elif "--snow-preview" in OS.get_cmdline_args():
		sim.weather = "snow"
	$HUD.layer = 0
	$HUD/Hint.hide()
	$HUD/Controls.offset_top = -151
	$HUD/Controls.offset_bottom = -107
	for button in $HUD/Controls.get_children():
		button.theme = sim.mode_btn.theme
		sim._gold_btn(button)
	for f in sim.furniture:
		build_fixture(f)
	clerk = model("cat")
	preload("res://shop3d/walk.gd").new().bind(clerk,"cat")
	clerk.get_node("Walk").landed.connect(weather_fx.footfall)
	add_child(layout)
	layout.setup(self)
	add_child(delivery)
	delivery.setup(self)
	add_child(weather_fx)
	weather_fx.setup(sim, $Yard, $Environment.environment, $Sun)
	add_child(sim.investor)
	sim.investor.setup(self)
	sim.regular_talk.setup(sim)
	add_child(sim.merchant)
	sim.merchant.setup(self)
	sim.side.setup(sim)
	add_child(town)
	town.setup(self)
	front.setup(self)
	post.setup(self)
	add_child(sim.decor.outdoor)
	sim.decor.outdoor.setup(self)
	post.dress(sim.decor.built.has("Mailbox"))
	traffic.setup(self)
	warm_up.call_deferred()
	_far_ground()
	tutorial.setup.call_deferred(sim)
	courier.get_node("Walk").landed.connect(weather_fx.footfall)
	get_viewport().size_changed.connect(frame_shop)
	frame_shop()

# 착공 때 마당을 먼저 비우고 완공 뒤에도 그 위치를 유지한다.
func move_right_yard(width: float) -> void:
	site_width = width
	# 바닥 끝에서 편의점 외장재는 2.73, 마트 설비는 1.88 돌출된다.
	# 벽 바로 옆에 붙이되 겹치지 않게 0.4쯤만 띄운다 (대표님 2026-12-18).
	var offset := width + (1.8 if width > sim.merchant.EXTRA_COLS * CELL else 2.6)
	if width <= 0.0: offset = width
	# 우편함 앞끝(z=11.69)이 인도(z=10.8)를 넘지 않도록 좌석도 함께 뒤로 옮긴다.
	var dz := (-1.1 if width > 0.0 else 0.0) - yard_z
	var shift := offset - yard_shift
	if is_zero_approx(shift): return
	yard_shift = offset
	yard_z += dz
	for prop in $Yard.get_children():
		if prop is MeshInstance3D and prop.mesh == $Yard/Lawn.mesh: continue
		if prop.position.x >= 10.0:
			prop.position.x += shift
			if prop.position.z < 10.8:
				prop.position.z += dz
	# 집배원이 서는 자리를 비우고 선택 장식 화분은 평상 왼편 잔디에 둔다.
	$Yard/Flowerpot_001.position = Vector3(offset + 10.0,0,8.9) if width > 0.0 else Vector3(13.85,0,11.75)
	post.position.x = offset
	if post.mailbox: post.place_mailbox()
	sim.decor.outdoor.apply()
	if close and previous_view.z > 0:
		pan += Vector3(shift, 0, dz)
	frame_shop()
	sim.decor.move_seats(shift, dz)

func build_left_sidewalk() -> void:
	# Continue the three courses of Yard/Lawn around the corner.
	for prop in $Yard.get_children():
		if prop.position.x < -11 and (prop.name.begins_with("Tree") or prop.name.begins_with("Bush")):
			prop.position.x -= 6.7
	$Yard/Streetlamp.position.x = -18.0
	var sidewalk := Node3D.new()
	sidewalk.name = "LeftSidewalk"
	$Yard.add_child(sidewalk)
	var lawn: Mesh = $Yard/Lawn.mesh
	var finishes := {}
	for i in lawn.get_surface_count():
		var finish := lawn.surface_get_material(i)
		finishes[finish.resource_name] = finish
	block(sidewalk,Vector3(-13.75,-0.106,-34.2),Vector3(5.9,0.2,90),"b5a998")
	sidewalk.get_child(0).material_override=finishes["B5A998"]
	block(sidewalk,Vector3(-16.9,-0.1,-34.2),Vector3(0.4,0.2,90),"f8ebd4")
	sidewalk.get_child(1).material_override=finishes["F8EBD4"]
	for shade in 3:
		var tiles := MultiMesh.new()
		tiles.transform_format = MultiMesh.TRANSFORM_3D
		var slab := BoxMesh.new()
		slab.size = Vector3(5.9/3-0.045,0.1,2.455)
		slab.material = finishes[["E6D7BE","EADCC5","E5D6C0"][shade]]
		tiles.mesh = slab
		tiles.instance_count = 36
		for i in 36:
			var x := -10.8-5.9/3*((i+shade)%3+0.5)
			tiles.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(x,-0.052,9.55-2.5*i)))
		var paving := MultiMeshInstance3D.new()
		paving.multimesh = tiles
		sidewalk.add_child(paving)

func fixture_yaw(kind: String, turn: int) -> float:
	# 의자 축의 기울기를 보정해 한 칸의 대각선에 맞춘다.
	if kind == "snack_table": return turn*PI/2 + PI/4 - 0.15
	return turn*PI/2 + (PI if kind=="cvs_counter" else 0.0)

func build_fixture(f: Dictionary, parent: Node = self) -> void:
	_build_fixture_model(f, parent)
	_indoor_fixture(f)

func _build_fixture_model(f: Dictionary, parent: Node = self) -> void:
	var deluxe: bool = f.kind=="counter" and is_same(f,sim._counter()) and sim.decor.built.has("counter_deluxe")
	if f.kind in sim.STORE_FIXTURES or f.kind in sim.merchant.FURNITURE:
		var store: bool = f.kind in sim.STORE_FIXTURES
		f.model = model(sim.STORE_FIXTURES[f.kind].model if store else "furniture/"+f.kind,parent)
		if f.kind == "snack_table": f.model.scale = Vector3.ONE * 1.22
		if sim.is_counter(f): return
		f.goods = []
		f.goods.resize(f.slots.size())
		if store:
			f.markers = []
			for prefix in (["앞칸","뒤칸"] if f.storage=="shelf" else ["음료"]):
				for row in range(1,5):
					for col in range(1,6):
						f.markers.append(f.model.get_node("%s_%d_%d" % [prefix,row,col]))
			if f.storage=="fridge":
				var hinge := Node3D.new()
				f.model.add_child(hinge)
				hinge.position = Vector3(1.0,0,0.76)
				f.model.get_node("냉장고문").reparent(hinge)
				f.doors = [hinge]
				f.openness = 0.0
		elif f.storage in sim.AUTO_STORAGE:
			return  # 잡지·우산·슬러시는 가구 모델에 이미 있어 따로 안 그림
		else:
			f.markers = f.model.find_children("*_Slot_*","Node3D",true,false)
			if f.markers.is_empty() and f.slots.size() > 0: f.markers = _top_markers(f.model,f.slots.size())
		for start in range(0,f.slots.size(),sim.PER_PRODUCT):
			if f.want[start]!="": fill_section(f,start)
		return
	f.model = model("furniture/counter_deluxe" if deluxe else "store/레일계산대" if f.kind==sim.BELT else f.kind,parent)
	if f.kind in ["fridge","freezer"]:
		f.goods = []
		f.goods.resize(f.slots.size())
		if f.kind=="fridge": build_fridge(f)
		for j in f.slots.size():
			if f.slots[j] != "": ensure_cold_item(f,j)
	if f.kind == "shelf":
		f.model.scale=Vector3((CELL-0.015)/2.894,1,1.38)
		f.goods = []
		f.goods.resize(f.slots.size())
		for start in [0,sim.PER_PRODUCT]:
			if f.want[start]!="": fill_section(f,start)

# 빈 가구와 미리보기에는 상품을 만들지 않고, 배송할 때 한 칸씩 준비한다.
func ensure_cold_item(f: Dictionary, j: int) -> void:
	if f.goods[j] != null: return
	var item: Node3D
	if f.kind=="freezer":
		item = _batch(f.model,"icecream").new_slot()
		var side := -1 if j < 10 else 1
		item.position=Vector3(side*(0.51+0.53*(j%2)),1.392,(floori(j/2.0)%5-2)*0.34)
		item.scale*=0.72
	elif f.kind=="fridge":
		item = _batch(f.model,"drink").new_slot()
		var row := floori(j/4.0)
		var x := (-0.59 if j%4<2 else 0.59) + (-0.24 if j%2==0 else 0.24)
		item.position=Vector3(x,0.572+row*0.63,0.70)
		item.scale.y=0.91
		_batch(f.model,"drink",["ee6041","ffb924","5baa53","4ba8db","d96185"][row]).watch(item)   # 병에 붙은 색 딱지
	else: return
	item.visible = f.slots[j] != ""
	f.goods[j] = item

## 진열 자리 표시가 없는 기계(커피·슬러시): 윗면 앞쪽에 컵을 한 줄로 놓을 자리를 만든다
func _top_markers(root: Node3D, count: int) -> Array:
	var box := AABB()
	var first := true
	for mesh in root.find_children("*","MeshInstance3D",true,false):
		var b: AABB = root.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var marks := []
	var per_row := ceili(count/2.0)
	for j in count:
		var m := Node3D.new()
		root.add_child(m)
		var row := j / per_row
		var t := (j % per_row + 0.5) / per_row
		m.position = Vector3(lerpf(box.position.x+0.15,box.end.x-0.15,t), box.position.y + box.size.y*0.48, box.end.z - 0.12 - row*0.28)
		marks.append(m)
	return marks

## 가구 하나 안의 같은 물건 묶음. tag가 있으면 그 색 딱지 묶음
func _batch(root: Node3D, id: String, tag := "") -> GoodsBatch:
	if not root.has_meta(&"batches"): root.set_meta(&"batches",{})
	var batches: Dictionary = root.get_meta(&"batches")
	var old = batches.get(id+tag)
	if is_instance_valid(old) and not old.is_queued_for_deletion(): return old
	var batch := GoodsBatch.new()
	if tag == "":
		var shape := _shape(id)
		batch.setup(shape[0],shape[1])
	else:
		var cube := BoxMesh.new()
		cube.size = Vector3(0.19,0.12,0.026)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(tag)
		cube.material = mat
		batch.setup(cube,Transform3D(Basis.IDENTITY,Vector3(0,0.21,0.144)))
	root.add_child(batch)
	batches[id+tag] = batch
	return batch

## 물건 모델의 모양과 그 위치 (물건은 모두 한 부위)
var shapes := {}
func _shape(id: String) -> Array:
	if not shapes.has(id):
		var sample: Node3D = load("res://shop3d/models/"+id+".glb").instantiate()
		var part: MeshInstance3D = sample.find_children("*","MeshInstance3D",true,false)[0]
		var at := part.transform
		var up := part.get_parent()
		while up != sample and up is Node3D:
			at = up.transform*at
			up = up.get_parent()
		if part == sample: at = Transform3D.IDENTITY
		shapes[id] = [part.mesh,at]
		sample.free()
	return shapes[id]

func fill_section(f: Dictionary,start: int) -> void:
	var batch: GoodsBatch
	for j in range(start,mini(f.slots.size(),start+sim.PER_PRODUCT)):
		var cell := floori(j/2.0)
		var row := floori(cell/7.0)
		var n := 6 if row==2 else 7
		if batch == null:
			var shape := _shape(f.want[j])
			batch = GoodsBatch.new()
			batch.setup(shape[0],shape[1])
			f.model.add_child(batch)
		var item := batch.new_slot()
		item.position=Vector3((cell%7-(n-1)*0.5)*2.48/n,0.26+row*0.871,0.35-0.42*(j%2))
		if f.has("markers"):
			var marker: Node3D = f.markers[j]
			item.position = f.model.global_transform.affine_inverse()*marker.global_position
			item.rotation = marker.rotation
			if f.storage=="freezer": item.scale*=.72
		item.visible=f.slots[j]!=""
		f.goods[j]=item

const Variants = preload("res://shop3d/guest_variants.gd")
const GoodsBatch = preload("res://shop3d/goods_batch.gd")

func model(guest_id: String, parent: Node = self, outfit := -1) -> Node3D:
	var id := Variants.model_id(guest_id)
	if not cache.has(id):
		cache[id] = load("res://shop3d/models/" + id + ".glb")
	var instance: Node3D = cache[id].instantiate()
	Variants.dress(instance, guest_id, outfit)
	parent.add_child(instance)
	if instance.has_node("Tail"):
		preload("res://shop3d/tail_motion.gd").new().attach(instance, id)
	return instance

func block(parent: Node, pos: Vector3, size: Vector3, color: String) -> void:
	var part := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	cube.material = mat
	part.mesh = cube
	part.position = pos
	parent.add_child(part)

func build_fridge(f) -> void:
	f.doors=[]
	f.openness=0.0
	for side in [-1,1]:
		var hinge := Node3D.new()
		f.model.add_child(hinge)
		f.doors.append(hinge)
		hinge.position=Vector3(side*1.19,2.09,1.12)
		for edge in [0.0,1.15]:
			block(hinge,Vector3(-side*edge,0,0),Vector3(0.074,3.14,0.089),"344950")
		for h in [-1.54,1.54]:
			block(hinge,Vector3(-side*0.575,h,0),Vector3(1.21,0.072,0.09),"344950")
		block(hinge,Vector3(-side*1.037,0,0.085),Vector3(0.086,0.86,0.111),"fff6cf")
		block(hinge,Vector3(-side*0.575,0,0),Vector3(1.10,3.02,0.018),"93dcf8")
		var glass: StandardMaterial3D=hinge.get_child(-1).mesh.material
		glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.albedo_color.a=0.22

func take_drink(cu: Dictionary,j: int) -> void:
	var bottle := model("drink")
	var start: Vector3=cu.shelf.goods[j].global_position
	var end := world_point(cu.pos)+Vector3.UP*0.83
	end+=(cu.shelf.model.position-world_point(cu.pos)).normalized()*0.72
	bottle.position=start
	var tween:=bottle.create_tween()
	tween.tween_property(bottle,"position",end,0.43).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(bottle.queue_free)

## 계산대 뒤 직원 자리. 레일 계산대는 두 칸 가운데라, 제 칸에 온 뒤 옆으로 반 칸 옮겨 선다
func stand_behind(from: Vector3, desk: Dictionary, delta: float, up := 0.0) -> Vector3:
	var spot := cell_position(desk.cell-sim._ffront(desk))+Vector3.UP*up
	if desk.kind!=sim.BELT: return spot
	var dir: Vector2i = sim._ffront(desk)
	var middle := spot-Vector3(dir.y,0,-dir.x)*CELL*0.5+Vector3(dir.x,0,dir.y)*0.45
	return from.move_toward(middle,delta*4.1) if from.distance_to(middle)<CELL else middle

func furniture_position(kind:String,c:Vector2i,turn:int) -> Vector3:
	var p:=cell_position(c)
	if kind==sim.BELT:
		var side: Vector2i=sim.DIRS[turn]
		return p-Vector3(side.y,0,-side.x)*CELL*0.5
	if kind=="shelf" or kind=="fridge":
		var back:=0.67*1.38 if kind=="shelf" else 1.025
		var direction: Vector2i=sim.DIRS[turn]
		p-=Vector3(direction.x,0,direction.y)*(CELL*0.5-back-0.005)
	if kind=="freezer" and c.y==7: p.z-=0.48
	return p

# 공사 중에도 완공될 부지 전체를 화면에 담는다.
func _yard_depth() -> float:
	return maxf(0.0,sim.merchant.extra(sim.merchant.stage()+int(sim.merchant.remaining > 0 and not sim.merchant.adding_floor)).y)

# 처음 화면에 나올 때 끊기지 않게 (대표님: 발주 트럭 들어올 때 뚝 끊김).
# 그래픽 카드는 처음 그리는 모양·재질에서 셰이더를 만드느라 한 번 멈춘다.
# 시작할 때 트럭·운전사·상자·장사꾼 차·갈매기·두더지를 카메라 앞에 아주 작게 몇 프레임 그려 미리 만들어 둔다.
# 카메라를 낮게 눕히면 땅 끝 너머 빈 배경이 보여서 (대표님), 아주 넓은 잔디를 깔아 둔다
func _far_ground() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1600,1600)
	# 마당 잔디(Yard/Lawn)와 같은 재질이라 이어 붙은 것처럼 보인다
	var lawn: StandardMaterial3D = $Yard/Lawn.get_active_material(0)
	# 눕혀 보면 반사광 때문에 잔디가 베이지로 바래 보여서 반사를 끈다
	lawn.metallic_specular = 0.0
	lawn.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	plane.material = lawn
	ground.mesh = plane
	ground.position = Vector3(0,-0.45,0)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.material_overlay = weather_fx.grass  # 눈 오면 먼 잔디도 같이 하얘지게
	add_child(ground)
	# 멀리 빠져도 인도·도로가 끊기지 않게 마당 바닥(잔디·인도·도로 한 덩어리)을 양옆으로 이어 붙인다 (대표님 2026-12-17)
	var lawn_node: MeshInstance3D = $Yard/Lawn
	for k in [-2,-1,1,2]:
		var strip := MeshInstance3D.new()
		strip.mesh = lawn_node.mesh
		strip.position = lawn_node.position + Vector3(160.0*k,0,0)
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		strip.material_overlay = weather_fx.grass
		$Yard.add_child(strip)

func warm_up() -> void:
	var holder := Node3D.new()
	add_child(holder)
	var sources: Array = [delivery.van, delivery.driver, delivery.parcel, sim.merchant.car, sim.merchant.eagle, post.gull, post.letter]
	var works = sim.merchant.works
	sources.append_array([sim.investor.car, sim.investor.aide, sim.investor.boss])
	if works.get("truck"): sources.append(works.truck)
	for mole in works.get("crew") if works.get("crew") else []: sources.append(mole)
	var i := 0
	for source in sources:
		if source == null: continue
		var copy: Node3D = source.duplicate()
		for child in copy.find_children("*","Node3D",true,false): child.visible = true
		copy.visible = true
		copy.scale = Vector3.ONE*0.02
		holder.add_child(copy)
		copy.set_meta("slot",i)
		i += 1
	for frame in 4:
		var forward := -camera.global_transform.basis.z
		for copy in holder.get_children():
			var slot: int = copy.get_meta("slot")
			copy.global_position = camera.global_position + forward*(camera.near+2.0) + camera.global_transform.basis.x*(slot-i*0.5)*0.05
		await get_tree().process_frame
	holder.queue_free()

func frame_shop() -> void:
	if sim.edit_mode and layout.visible:
		layout.fit_shop()
		return
	orbit_distance = minf(orbit_distance, max_dist())
	var extra := site_width + _yard_depth()
	if extra > 0.0:
		# 기본 사선 구도에서 간판 돌출부와 양쪽 모서리까지 화면 폭에 넣는다.
		var screen := get_viewport().get_visible_rect().size
		var span := (21.6 * 2.0 + extra) / sqrt(2.0) + 6.0
		extra = maxf(extra * 1.27, span * screen.y / maxf(screen.x, 1.0) - 59.0)
	camera.size = orbit_distance + extra * smoothstep(31,59,orbit_distance)

func show_completed_shop() -> void:
	previous_view = Vector3.ZERO
	pan = Vector3.ZERO
	free_pan = Vector3.ZERO
	close = false
	orbit_yaw = 45.0
	orbit_pitch = 38.0
	orbit_distance = max_dist()
	front.wanted_up = true
	frame_shop()

## 가장 멀리 뺄 수 있는 거리 (가로 화면은 옆이 넓게 보여서 덜 빠지게, 대표님 2026-12-17)
func far_dist() -> float:
	var screen := get_viewport().get_visible_rect().size
	return 36.0 if screen.x > screen.y else 59.0

## 층이 높으면 건물 전체가 들어오게 더 멀리 뺄 수 있다.
func max_dist() -> float:
	return far_dist() + maxi(sim.merchant.floors-1,0)*5.5 + (8.0 if sim.merchant.adding_floor else 0.0)   # 크레인까지 보이게

func toggle_zoom() -> void:
	close = not close
	pan = Vector3.ZERO
	free_pan = Vector3.ZERO
	orbit_distance = 22.0 if close else far_dist()
	frame_shop()

func cell_position(cell: Vector2i) -> Vector3:
	return world_point(Vector2(cell))

func world_point(p: Vector2) -> Vector3:
	return Vector3(p.x - CENTER.x, 0, p.y - CENTER.y) * CELL

func floor_hit(point: Vector2) -> Vector3:
	return Plane(Vector3.UP, 0).intersects_ray(camera.project_ray_origin(point), camera.project_ray_normal(point))

## 만지던 중에 대화나 창이 뜨면 손 뗀 것을 놓친다. 남은 손가락 때문에 다음 손길에 시점이 돌지 않게 잊는다 (대표님 2026-12-26)
func drop_touch() -> void:
	touch_points.clear()
	pinch_distance = 0.0
	orbiting = false
	panning = false

func _unhandled_input(event: InputEvent) -> void:
	if town.dept: return
	if sim.investor.panel.visible or sim.regular_talk.visible or sim.staff.visible or sim.order_panel.visible or sim.decor.modal.visible or sim.regulars.visible or sim.merchant.panel.visible:
		drop_touch()
		return
	if sim.edit_mode:
		if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			layout.zoom_edit(-2.0 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 2.0)
			return
		if event is InputEventScreenTouch and event.pressed: layout.start(event)
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			orbit_distance = clampf(orbit_distance-2.2,18.0,max_dist())
			close = orbit_distance < 31.0
			frame_shop()
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			orbit_distance = clampf(orbit_distance+2.2,18.0,max_dist())
			close = orbit_distance < 31.0
			frame_shop()
			return
		if event.button_index == MOUSE_BUTTON_MIDDLE:
			orbiting = event.pressed
			orbit_start = event.position
			return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		panning = event.pressed
		return
	if event is InputEventMouseMotion and panning:
		pan_camera(event.relative)
		return
	if event is InputEventMouseMotion and orbiting:
		orbit_camera(event.relative)
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.index == 0: drop_touch()   # 첫 손가락이면 남은 것은 모두 지난 손길
			press = event.position
			moved = not touch_points.is_empty()
			touch_points[event.index] = event.position
			if touch_points.size()==2:
				var ps=touch_points.values()
				pinch_distance=ps[0].distance_to(ps[1])
				twist_angle=(ps[1]-ps[0]).angle()
			return
		if not touch_points.erase(event.index): return   # 창에서 시작한 손길
		if touch_points.is_empty() and not moved and press.distance_to(event.position)<7:
			focus_tap(event.position)
		return
	if event is InputEventScreenDrag:
		if not touch_points.has(event.index): return
		if press.distance_to(event.position)>6: moved = true
		touch_points[event.index]=event.position
		if touch_points.size()>=2:
			var ps=touch_points.values()
			var d:float=ps[0].distance_to(ps[1])
			if pinch_distance>0:
				orbit_distance=clampf(orbit_distance-(d-pinch_distance)*0.055,18.0,max_dist())
				close=orbit_distance<31.0
				frame_shop()
			pinch_distance=d
			# 두 손가락 비틀기: 회전
			var a:float=(ps[1]-ps[0]).angle()
			orbit_yaw=wrapf(orbit_yaw+rad_to_deg(angle_difference(twist_angle,a)),-180,180)
			twist_angle=a
			# 두 손가락 함께 위아래로 쓸기: 카메라 각도 (벌리기·좁히기는 서로 반대로 움직여 상쇄됨)
			orbit_pitch=clampf(orbit_pitch+event.relative.y*0.12,10 if previous_view.z>0 else 12,62)
			return
		# 한 손가락 끌기: 옆·앞뒤로 이동
		pan_camera(event.relative)
		return

func focus_tap(point: Vector2) -> void:
	if sim.current_floor==0: return   # 지하에는 누를 것이 없다
	if delivery.stocker.cleaner.hit(point): return
	if sim.staff.hit(point): return
	if sim.investor.hit(point) or sim.merchant.hit(point): return
	if post.hit(point): return
	if previous_view.z>0:
		orbit_yaw = previous_view.x
		orbit_pitch = previous_view.y
		orbit_distance = previous_view.z
		previous_view = Vector3.ZERO
		close = orbit_distance<31
		pan = Vector3.ZERO
		free_pan = Vector3.ZERO
		frame_shop()
		return
	for id in ["Platform","ParasolSet"]:
		var prop: Node3D = $Yard.get_node(id)
		if not prop.visible: continue
		var center := prop.position+Vector3.UP*(3.0 if id=="ParasolSet" else 1.4)
		if camera.unproject_position(center).distance_to(point)<get_viewport().get_visible_rect().size.y*3.2/camera.size:
			close = true
			previous_view = Vector3(orbit_yaw,orbit_pitch,orbit_distance)
			free_pan = Vector3.ZERO
			var chair: bool = id=="ParasolSet"
			pan = prop.position + (Vector3(0,-0.55,0) if chair else Vector3(0.85,-0.8,0))
			orbit_distance = 13.6 if chair else 10.4
			orbit_yaw = -9 if chair else 102
			orbit_pitch = 18 if chair else 30
			frame_shop()
			return
	# 앞쪽 벽: 바깥 빈 바닥을 누르면 솟고, 가게 안을 누르면 내려감 (대표님)
	var tapped := floor_hit(point)
	front.tap_floor(sim.in_room(Vector2i(roundi(tapped.x/CELL)+3,roundi(tapped.z/CELL)+3)))
	if close:
		var hit := floor_hit(point)
		var cell := Vector2i(roundi(hit.x/CELL)+3,roundi(hit.z/CELL)+3)
		if sim.in_room(cell):
			pan = cell_position(cell)
			free_pan = Vector3.ZERO

func fly_reward(cell: Vector2, counter: Label, amount: int, color: Color, arrived: Callable = Callable(), level_up := false) -> void:
	# 돈·다이아 칸의 그림은 칸 왼쪽에 걸쳐 있도록 한 단계 위(칸)로 옮겨 두었다
	var target: TextureRect = counter.get_parent().get_node_or_null("Icon")
	if target == null: target = counter.get_parent().get_parent().get_node("Icon")
	var origin := camera.unproject_position(world_point(cell) + Vector3.UP * (3.3 + (get("camera_lift") if sim.current_floor==0 else 0.0)))
	if counter == sim.gem_label: origin.y -= 30
	var row := Control.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sim.hud_root.add_child(row)
	var price: HBoxContainer = sim._price_row(row,Rect2(0,0,0,25),amount,"diamond" if counter==sim.gem_label else "coin","",17)
	var icon: TextureRect = price.get_node("Icon")
	if level_up:
		icon.pivot_offset = icon.size * 0.5
		var flash := icon.create_tween()
		flash.tween_property(icon,"self_modulate",Color(1.6,1.5,1.2),0.12)
		flash.parallel().tween_property(icon,"scale",Vector2.ONE*1.22,0.12)
		flash.tween_property(icon,"self_modulate",Color.WHITE,0.22)
		flash.parallel().tween_property(icon,"scale",Vector2.ONE,0.22)
	var label: Label = price.get_node("Amount")
	label.add_theme_color_override("font_color",color)
	label.add_theme_color_override("font_outline_color",Color("18354a"))
	label.add_theme_constant_override("outline_size",4)
	row.global_position = origin - Vector2(25 + label.get_minimum_size().x, 25) * 0.5
	var rise := row.create_tween()
	rise.tween_property(row, "position:y", row.position.y - 36, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	rise.parallel().tween_property(row, "modulate:a", 0.0, 0.38).set_delay(0.52)
	rise.tween_callback(row.queue_free)
	if arrived.is_null():
		return

	var flyer: TextureRect = icon.duplicate()
	sim.hud_root.add_child(flyer)
	var start := icon.global_position
	var flight := flyer.create_tween()
	flight.tween_method(func(t: float):
		if not is_instance_valid(target): return   # 날아가는 중 목표가 사라지면 멈춤
		var end := target.get_global_rect().get_center() - flyer.size * 0.5
		var arc := Vector2(52 if start.x < 180 else -52, -18)
		flyer.global_position = start.lerp(end, t) + arc * (4.0 * t * (1.0 - t))
	, 0.0, 1.0, 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	flight.tween_callback(arrived)
	flight.tween_callback(flyer.queue_free)

func popup(t: String, cell: Vector2i, color: Color) -> void:
	var label := Label.new()
	label.theme = sim.mode_btn.theme
	label.text = t
	label.modulate = color
	label.add_theme_color_override("font_outline_color",Color("33211a"))
	label.add_theme_constant_override("outline_size",4)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(150,22)
	label.position = camera.unproject_position(cell_position(cell)+Vector3.UP*3.3)-Vector2(75,16)
	$HUD.add_child(label)
	var tween := label.create_tween()
	tween.tween_property(label,"position:y",label.position.y-22,0.65)
	tween.tween_property(label,"modulate:a",0.0,0.38)
	tween.tween_callback(label.queue_free)

func _process(delta: float) -> void:
	elapsed += delta
	$HUD/Controls.visible = false
	var desk = sim._counter()
	if not delivery.stocker.owner_away():
		clerk.visible = desk!=null
	if desk!=null and not delivery.stocker.owner_away():
		clerk.position = stand_behind(clerk.position,desk,delta)
		clerk.rotation.y = desk.turn*PI/2 + 0.22
		var walk = clerk.get_node("Walk")
		walk.advance(0,delta)
		if not sim.checkout.is_empty() and sim.checkout[0].state=="pay":
			for arm in walk.arms: arm.rotation.x = -0.85+sin(elapsed*13)*0.23
	var board_x := -3.08
	var left_clear := true
	var right_clear := true
	for f in sim.furniture:
		f.model.position = furniture_position(f.kind,f.cell,f.turn)
		f.model.rotation.y = fixture_yaw(f.kind,f.turn)
		if is_same(f,layout.selected): layout.preview()
		if f.kind == "freezer":
			var p: Vector3 = f.model.position
			if p.z>10:
				if absf(p.x+3.08)<3: board_x=3.08
				if absf(p.x+9.4)<=2.8: left_clear=false
				if absf(p.x-$Yard/RightPot.position.x)<=2.8: right_clear=false
		if f.has("goods"):
			for j in f.goods.size():
				if f.goods[j] == null and f.slots[j] != "": ensure_cold_item(f,j)
				if f.goods[j]!=null: f.goods[j].visible = f.slots[j] != ""
		if f.has("doors"):
			var opening: bool = f.get("restocking",false)
			for cu in sim.customers:
				if is_same(cu.shelf,f) and (cu.state=="pick" or cu.get("taking",0.0)>0): opening=true
			f.openness=move_toward(f.openness,1.0 if opening and not sim.edit_mode else 0.0,delta*2.25)
			var angle: float = 1.44*smoothstep(0,1,f.openness)
			f.doors[0].rotation.y = angle if f.doors.size()==1 else -angle
			if f.doors.size()==2: f.doors[1].rotation.y = angle
	var moved: Dictionary = sim.decor.outdoor.spots   # 직접 옮긴 것은 그 자리에 둔다
	if not moved.has("SandwichBoard"): $Yard/SandwichBoard.position.x=board_x
	$Yard/Flowerpot.visible=sim.decor.built.has("Flowerpot") and (left_clear or moved.has("Flowerpot"))
	$Yard/RightPot.visible=sim.decor.built.has("Flowerpot") and (right_clear or moved.has("RightPot"))
	var active := {}
	for cu in sim.customers:
		var id: int = cu.node.get_instance_id()
		active[id] = true
		var pos := world_point(cu.pos)
		if cu.get("via","") == "subway": pos.y = front.bus_line.height(pos)
		if cu.get("floor",1) == 1 and not cu.has("gate") and cu.state in ["enter","in","exit"]: pos = front.through(pos,cu.state=="exit")
		if not actors.has(id):
			if not cu.has("outfit"): cu.outfit = Variants.pick_outfit(cu.animal)   # 올 때마다 옷 색이 바뀐다 (대표님 2026-12-22)
			actors[id] = model(cu.animal,self,cu.outfit)
			actors[id].position = pos
			if not cu.path.is_empty():
				var dir := world_point(cu.path[0])-pos
				actors[id].rotation.y = atan2(dir.x,dir.z)
			preload("res://shop3d/walk.gd").new().bind(actors[id],Variants.model_id(cu.animal))
			actors[id].get_node("Walk").landed.connect(weather_fx.footfall)
			actors[id].scale = Vector3.ONE * Variants.size_for(cu.animal)
		var actor: Node3D = actors[id]
		_indoor_actor(actor, sim.in_room(Vector2i(cu.pos.round())))
		var heading := pos - actor.position
		heading.y = 0
		var travel := heading.length()
		var sit := 0.0
		var eating: bool = cu.state == "use" and cu.use.kind == "snack_table"
		var seconds: float = cu.get("rest_time",0.0)
		var gaming: bool = cu.state == "use" and cu.use.kind == "arcade"
		if eating or gaming or cu.state=="rest":
			var seat: Vector3
			if gaming:
				seconds = sim.play.seconds(cu)-cu.wait
				sit = smoothstep(0.0,0.55,minf(seconds,cu.wait))
				seat = cu.use.model.transform*sim.play.SEAT
				heading = cu.use.model.position-seat
				heading.y = 0
			elif eating:
				seconds = sim.MEAL_SECONDS - cu.wait
				sit = smoothstep(0.0,0.55,minf(seconds,cu.wait))
				var table: Node3D = cu.use.model
				var side: int = cu.get("chair",-1)
				# build_snack_table.py의 좌판 윗면 중심 (Blender Y → Godot -Z).
				seat = table.transform * Vector3(side*0.99,0.7075,-side*0.15)
				heading = table.position - seat
				# 앉아 있는 동안 산 물건을 앞 상판(높이 1.2)에 올려 둔다 (대표님 2026-12-17)
				if sit > 0.6 and not cu.has("meal") and cu.get("item") is Dictionary:
					cu.meal = model(cu.item.id, table)
					cu.meal.position = Vector3(side*0.38,1.2,-side*0.05)
					cu.meal.rotation.y = -side*PI/2
					actor.set_meta("meal", cu.meal)
				heading.y = 0
			else:
				sit = smoothstep(0.0,0.55,minf(seconds,6.0-seconds))
				seat = cu.goal
				heading = cu.facing
			var target_seat := seat-Vector3.UP*0.36*actor.scale.x
			if eating and cu.get("chair",-1) == 1:
				# 먼 의자는 상판 옆을 돌아서 앉는다.
				var via: Vector3 = cu.use.model.transform * Vector3(1.52,0,1.32)
				pos = pos.lerp(via,sit).lerp(via.lerp(target_seat,sit),sit)
			else:
				pos = pos.lerp(target_seat,sit)
			pos.y += sin(PI*sit)*0.41
			travel = 0
		if not eating and cu.has("meal"):
			if is_instance_valid(cu.meal): cu.meal.queue_free()
			cu.erase("meal")
		var walking := travel > 0.00001
		if not walking:
			if cu.state == "pick": heading = cell_position(cu.shelf.cell) - pos
			if cu.state == "browse" and cu.path.is_empty(): heading = cu.look
			if cu.state == "use" and sim.play.GAMES.has(cu.use.kind): heading = cu.use.model.position-pos
			if cu.state == "pay" and desk!=null: heading = cell_position(cu.get("register",desk).cell) - pos
			if cu.state == "topay" and cu.path.is_empty() and cu.get("ahead")!=null:   # 줄 선 손님은 앞사람을 본다
				heading = cell_position(cu.ahead) - pos
		if heading.length_squared() > 0.000001:
			var turn_rate := 8.0 if cu.state in ["pass","away","enter","to_seat","return_walk"] else 17.0
			actor.rotation.y = lerp_angle(actor.rotation.y,atan2(heading.x,heading.z),1.0-exp(-turn_rate*delta))
		actor.position = pos
		actor.visible = not sim.edit_mode and maxf(absf(pos.x),absf(pos.z))<37.0
		actor.get_node("Walk").advance(travel/actor.scale.x,delta,sit,seconds,eating)
	for id in actors.keys():
		if not active.has(id):
			var meal = actors[id].get_meta("meal") if actors[id].has_meta("meal") else null   # 먹다가 사라진 손님의 음식도 치움
			if is_instance_valid(meal): meal.queue_free()
			actors[id].queue_free()
			actors.erase(id)
	if sim.edit_mode: return
	var focus := Vector3(site_width*.5,0.55,-_yard_depth()*.5)
	if sim.merchant.adding_floor and front.shown_up: focus += Vector3(0,8.0,-3.0)   # 크레인 꼭대기까지
	if close:
		# 배송 트럭·알바를 따라가지 않고 대표님이 둔 자리에 그대로 (2026-12-17)
		focus = pan + Vector3.UP*1.5
	var yaw:=deg_to_rad(orbit_yaw)
	var pitch:=deg_to_rad(clampf(orbit_pitch,10 if previous_view.z>0 else 12,62))
	var target:=focus+free_pan+Vector3.UP*1.2
	# 낮게 눕히면 화면 아랫단이 땅 밑에서 시작해 잘려 보인다 (대표님). 정사영이라 뒤로 물러나도 크기는 같으니,
	# 화면 아래 끝이 땅 위에 오도록 필요한 만큼 물러나고 그만큼 그림자 거리도 늘린다.
	var reach:=maxf(orbit_distance,camera.size*0.5/maxf(tan(pitch),0.05)+3.0)
	# 높은 건물 앞 모서리가 카메라에 뚫려 보이지 않게 건물 바깥까지 물러난다 (대표님 2026-12-22)
	if sim.merchant.large_mart:
		var half:=Vector2(13.0+site_width*.5,16.0+_yard_depth()*.5)
		reach=maxf(reach,(absf(sin(yaw))*half.x+absf(cos(yaw))*half.y)*cos(pitch)+(sim.merchant.floors*6.81+9.0)*sin(pitch)+Vector2(free_pan.x,free_pan.z).length()+4.0)
	$Sun.directional_shadow_max_distance=70.0+(reach-orbit_distance)
	var desired:=target+Vector3(cos(pitch)*sin(yaw),sin(pitch),cos(pitch)*cos(yaw))*reach
	camera.position=camera.position.lerp(desired,1.0-exp(-7*delta))
	camera.look_at(target)

# 화면을 끈 만큼 땅이 따라 움직이게 (직교 카메라라 화면 1픽셀 = camera.size/화면높이)
func pan_camera(delta: Vector2) -> void:
	var per_pixel: float = camera.size / get_viewport().get_visible_rect().size.y
	var right := camera.global_transform.basis.x
	var forward := -camera.global_transform.basis.z
	right.y = 0
	forward.y = 0
	var move := (-right.normalized()*delta.x + forward.normalized()*delta.y/maxf(sin(deg_to_rad(orbit_pitch)),0.3)) * per_pixel
	free_pan += move
	free_pan = free_pan.limit_length(PAN_LIMIT)
	camera.position += move

func orbit_camera(delta: Vector2) -> void:
	orbit_yaw=wrapf(orbit_yaw-delta.x*0.32,-180,180)
	orbit_pitch=clampf(orbit_pitch+delta.y*0.24,10 if previous_view.z>0 else 12,62)

# ---------- 가게 안 그림자: 천장 형광등이라 해 그림자 대신 발밑에 옅은 동그란 그림자 (대표님 2026-12-17) ----------
var blob_mat: StandardMaterial3D

## 가게 바닥·안쪽 벽은 해 그림자를 받지 않는다
func indoor_surface(node: Node) -> void:
	var meshes: Array = node.find_children("*","MeshInstance3D",true,false)
	if node is MeshInstance3D: meshes.append(node)
	for m in meshes:
		if m.mesh == null: continue
		for i in m.mesh.get_surface_count():
			var mat = m.get_active_material(i)
			if mat is BaseMaterial3D:
				mat = mat.duplicate()
				mat.disable_receive_shadows = true
				m.set_surface_override_material(i, mat)

## 발밑 그림자 한 장 (평평한 그림이라 가볍다)
func blob(parent: Node3D, size: Vector2, center := Vector2.ZERO) -> MeshInstance3D:
	if blob_mat == null:
		var g := Gradient.new()
		g.set_color(0, Color(0,0,0,0.30))
		g.set_color(1, Color(0,0,0,0))
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5,0.5)
		tex.fill_to = Vector2(1.0,0.5)
		tex.width = 64
		tex.height = 64
		blob_mat = StandardMaterial3D.new()
		blob_mat.albedo_texture = tex
		blob_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		blob_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		blob_mat.disable_receive_shadows = true
	var plane := PlaneMesh.new()
	plane.size = size
	var shade := MeshInstance3D.new()
	shade.name = "Blob"
	shade.mesh = plane
	shade.material_override = blob_mat
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade.position = Vector3(center.x, 0.03, center.y)
	parent.add_child(shade)
	return shade

func _shadows_off(root: Node) -> void:
	for m in root.find_children("*","GeometryInstance3D",true,false):
		if m.name != "Blob": m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _shadows_on(root: Node) -> void:
	for m in root.find_children("*","GeometryInstance3D",true,false):
		if m.name != "Blob": m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

## 가구: 해 그림자 끄고 발밑 그림자
func _indoor_fixture(f: Dictionary) -> void:
	if not f.has("model") or not is_instance_valid(f.model): return
	_shadows_off(f.model)
	if f.model.has_node("Blob"): return
	var box: AABB = weather_fx.lighting._aabb_of(f.model)
	blob(f.model, Vector2(box.size.x, box.size.z) * 1.15, Vector2(box.get_center().x, box.get_center().z))

## 손님: 가게 안에 있는 동안만 해 그림자 대신 발밑 그림자
func _indoor_actor(actor: Node3D, inside: bool) -> void:
	if actor.has_meta("inside") and actor.get_meta("inside") == inside: return
	actor.set_meta("inside", inside)
	var shade: Node3D = actor.get_node_or_null("Blob")
	if shade == null: shade = blob(actor, Vector2(1.5,1.5))
	shade.visible = inside
	if inside: _shadows_off(actor)
	else: _shadows_on(actor)

## 손님 혼잣말: 머리 위에 짧게 떴다가 사라진다. 말풍선 없이 글씨만, 개구체 (대표님 2026-12-18)
const SAY_FONT := preload("res://fonts/Gaegu-Bold.ttf")
var say_cooldown := 0.0
func say(cu: Dictionary, text: String) -> void:
	var key = cu.get("node")  # 손님 cu.node는 2D 대리 노드, 실제 3D 모델은 actors에 있다
	var node = actors.get(key.get_instance_id()) if is_instance_valid(key) else null
	if not (node is Node3D) or not is_instance_valid(node): return
	var now := Time.get_ticks_msec() / 1000.0
	if now < say_cooldown: return  # 여러 명이 한꺼번에 떠들지 않게
	say_cooldown = now + 1.2
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font",SAY_FONT)
	label.add_theme_font_size_override("font_size",13)  # 대표님: 좀 작게
	label.add_theme_color_override("font_color",Color("fffaf0"))
	label.add_theme_color_override("font_outline_color",Color("33211a"))
	label.add_theme_constant_override("outline_size",5)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(120,22)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$HUD.add_child(label)
	var follow := func(rise: float) -> void:
		if not is_instance_valid(node) or not node.is_inside_tree():
			label.queue_free()
			return
		label.position = camera.unproject_position(node.global_position+Vector3.UP*2.6)-Vector2(60,18+rise)
	follow.call(0.0)
	var tween := label.create_tween().set_ignore_time_scale(true)  # 배속이어도 읽을 시간은 같게
	tween.tween_method(follow,0.0,8.0,1.3)
	tween.parallel().tween_property(label,"modulate:a",0.0,0.35).set_delay(0.95)
	tween.tween_callback(label.queue_free)
