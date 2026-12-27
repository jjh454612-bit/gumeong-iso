extends Node3D

const FALL := preload("res://shop3d/precipitation.gdshader")
const COVER := preload("res://shop3d/blanket.gdshader")
const WATER := preload("res://shop3d/puddle.gdshader")
const PAW := preload("res://shop3d/paw.gdshader")
const TIRE := preload("res://shop3d/tire.gdshader")
const TRACK_STEP := 1.0      # 바퀴 자국 한 토막 길이
const TRACK_LIFE := 4.0      # 3초 그대로 있다가 1초 동안 사라짐 (대표님 2026-12-19: 휴대폰 렉)
const PAW_LIFE := 3.0        # 발자국: 2초 그대로, 1초 동안 사라짐
const MAX_PRINTS := 50       # 동시에 남는 자국 상한, 넘으면 오래된 것부터 지움
var cars := []               # [차, 바퀴 사이 반폭, 마지막으로 찍은 자리]
var track_mesh := PlaneMesh.new()

## 눈 올 때 이 차가 도로를 지나가면 양쪽 바퀴 자리에 자국을 남긴다 (배송차·장사꾼 차·우편차)
func track_car(car: Node3D, half: float) -> void:
	cars.append([car, half, Vector3.INF])

func _car_tracks() -> void:
	for entry in cars:
		var car: Node3D = entry[0]
		if snow < 0.34 or not is_instance_valid(car) or not car.is_visible_in_tree():
			entry[2] = Vector3.INF
			continue
		var at := car.global_position
		if absf(at.z-19.15) > 2.0:
			entry[2] = Vector3.INF
			continue
		var last: Vector3 = entry[2]
		if last == Vector3.INF:
			entry[2] = at
			continue
		var gap := Vector2(at.x-last.x, at.z-last.z).length()
		if gap < TRACK_STEP: continue
		var mid := (at+last)*0.5
		var yaw := atan2(-(at.z-last.z), at.x-last.x)
		for side in [-1.0, 1.0]:
			var mark := MeshInstance3D.new()
			mark.mesh = track_mesh
			var across := Vector3(0,0,1).rotated(Vector3.UP, yaw)
			mark.position = Vector3(mid.x,0.06,mid.z) + across*side*float(entry[1])  # 도로 위 눈 덮개(최대 0.045)보다 위
			mark.rotation.y = yaw
			# 눌린 중심부 양옆에 눈이 밀려 쌓일 여유를 둔다.
			mark.scale = Vector3(gap+0.01, 1, 0.74)
			mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mark.material_override = material(TIRE,4)
			mark.set_meta("life",TRACK_LIFE)
			add_child(mark)
			prints.append(mark)
		_trim_prints()
		entry[2] = at

var sim
var sky: Environment
var sun: DirectionalLight3D
var daylight: Color
var ambient: Color
var background: Color
var lighting := preload("res://shop3d/lighting.gd").new()
var clouds := 0.0
var reflection := Color.WHITE
var sun_power: float
var ambient_power: float
var grass := material(COVER, 1)
var caps := material(COVER, 1)
var flakes: MultiMeshInstance3D
var drops: MultiMeshInstance3D
var snow := 0.0
var wet := 0.0
var rain := 0.0
var flurry := 0.0
var pools: Array[Pool] = []
var indoor := Rect2(-11.04,-11.04,22.08,22.08)  # 매장 바닥(벽 포함): 이 안에는 웅덩이·자국이 안 생김
var prints: Array[MeshInstance3D] = []
var rng := RandomNumberGenerator.new()
var stamp := PlaneMesh.new()

class Pool:
	var surface := MeshInstance3D.new()
	var full_size: Vector2
	var axes: Vector2
	var seed: float
	var rings := PackedVector3Array()
	var cursor := 0
	var interval := 0.0

	func hit(p: Vector2, foot: bool) -> void:
		rings[cursor] = Vector3(p.x,p.y,-0.001 if foot else 0.001)
		cursor = (cursor+1)%rings.size()

	# Same shoreline as puddle.gdshader, including during evaporation.
	func contains(p: Vector2) -> bool:
		var q := p/axes
		var a := q.angle()
		return q.length() < 0.8+0.13*sin(3*a+seed)+0.085*cos(5*a-seed)+0.045*sin(8*a+seed*1.7)

static func material(shader: Shader, priority: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.render_priority = priority
	return mat

func setup(game, yard: Node3D, env: Environment, light: DirectionalLight3D) -> void:
	sim = game
	sky = env
	sun = light
	daylight = sun.light_color
	ambient = sky.ambient_light_color
	background = sky.background_color
	sun_power = sun.light_energy
	ambient_power = sky.ambient_light_energy
	lighting.setup(yard.get_node("../Store"),yard)
	rng.seed = 3217
	grass.set_shader_parameter("lawn",true)
	for part in yard.find_children("*","MeshInstance3D",true,false):
		part.material_overlay = grass if part.name == &"Lawn" else caps
	for part in yard.get_node("LeftSidewalk").get_children():
		part.material_overlay = grass
	stamp.size = Vector2(0.76,0.89)
	track_mesh.size = Vector2.ONE
	flakes = precipitation(true)
	drops = precipitation(false)
	update_light()
	for point in [Vector2(-15,14),Vector2(-2,15.2),Vector2(11,15),
			Vector2(1.5,19),Vector2(-13.6,3.8),Vector2(18,6.7)]:
		add_pool(point)
	# 웅덩이는 가게 앞과 길가에만. 먼 풀밭에는 두지 않는다 (대표님 2026-12-26: 무거워짐)

func precipitation(is_snow: bool) -> MultiMeshInstance3D:
	var field := MultiMeshInstance3D.new()
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = QuadMesh.new()
	batch.instance_count = 5000 if is_snow else 8400
	for i in batch.instance_count:
		batch.set_instance_transform(i,Transform3D.IDENTITY)
		batch.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	field.multimesh = batch
	field.custom_aabb = AABB(Vector3(-64,-1,-64),Vector3(128,24,128))
	field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	field.material_override = material(FALL,4)
	field.material_override.set_shader_parameter("flakes",is_snow)
	add_child(field)
	return field

func add_pool(center: Vector2) -> void:
	var pool := Pool.new()
	pool.seed = rng.randf()*TAU
	# 웅덩이마다 길이·폭·방향을 다르게 해서 같은 타원 도장이 반복되지 않게 한다.
	pool.full_size = Vector2(rng.randf_range(1.75,3.55),rng.randf_range(0.95,2.05))
	pool.rings.resize(16)
	pool.rings.fill(Vector3(0,0,2))
	var plane := PlaneMesh.new()
	plane.size = pool.full_size*2
	var surface := pool.surface
	surface.mesh = plane
	surface.material_override = material(WATER,2)
	surface.material_override.set_shader_parameter("seed",pool.seed)
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface.position = Vector3(center.x,0.003,center.y)
	surface.rotation.y = rng.randf_range(-0.62,0.62)
	surface.visible = false
	add_child(surface)
	pools.append(pool)

func update_pool(pool: Pool, dt: float) -> void:
	var surface := pool.surface
	var amount := smoothstep(pool.seed*0.033,1.0,wet)
	if indoor.grow(pool.full_size.x).has_point(Vector2(surface.position.x,surface.position.z)):
		surface.visible = false
		return
	if surface.visible and amount<=0.004:
		pool.rings.fill(Vector3(0,0,2))
		pool.interval = 0.0
	surface.visible = amount>0.004
	if not surface.visible: return
	pool.axes = pool.full_size*sqrt(amount)
	for i in pool.rings.size():
		var age := pool.rings[i].z
		if absf(age)<1.0:
			pool.rings[i].z += dt*(-1.1 if age<0 else 1.85)
	pool.interval -= dt*rain*amount
	if pool.interval <= 0.0 and sim.weather == "rain":
		pool.interval = rng.randf_range(0.08,0.24)
		pool.hit(Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())*0.6*pool.axes,false)
	surface.material_override.set_shader_parameter("axes",pool.axes)
	surface.material_override.set_shader_parameter("tint",reflection)
	surface.material_override.set_shader_parameter("rings",pool.rings)

func footfall(point: Vector3, yaw: float, size: float) -> void:
	var p := Vector2(point.x,point.z)
	if indoor.has_point(p): return
	if absf(p.x)<1.55 and absf(p.y-11.72)<0.85: return
	if wet>0:
		for pool in pools:
			if not pool.surface.visible: continue
			var center := pool.surface.position
			var offset := p-Vector2(center.x,center.z)
			if pool.contains(offset):
				pool.hit(offset,true)
				return
	if snow < 0.34: return
	var mark := MeshInstance3D.new()
	mark.mesh = stamp
	mark.position = Vector3(p.x,0.008,p.y)
	mark.rotation.y = yaw
	mark.scale = Vector3.ONE*size
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.material_override = material(PAW,3)
	mark.set_meta("life",PAW_LIFE)
	add_child(mark)
	prints.append(mark)
	_trim_prints()

## 자국이 상한을 넘으면 가장 오래된 것부터 지운다
func _trim_prints() -> void:
	while prints.size() > MAX_PRINTS:
		prints.pop_front().queue_free()

var cellar := false:
	set(on):
		cellar = on
		sun.light_cull_mask = 0xFFFFF & ~2 if on else 0xFFFFF
		update_light()

func update_light() -> void:
	var h: float = sim.hour()
	var morning := 1.0-smoothstep(9.0,12.0,h)
	var dusk := smoothstep(16.0,18.0,h)
	var night := smoothstep(18.0,20.0,h)
	var overcast := clampf(clouds*0.6+rain+flurry*0.7,0.0,1.0)
	var warm := 1.0-overcast*0.58
	var key := daylight.lerp(Color("bdd4ed"),overcast).lerp(Color("e9f3ff"),flurry)
	var fill := ambient.lerp(Color("b3cee6"),overcast).lerp(Color("d6eaff"),flurry)
	var horizon := background.lerp(Color("849fb4"),overcast).lerp(Color("dcedf9"),flurry)
	sun.light_color = key.lerp(Color("ffe0ae"),morning*warm).lerp(Color("ff8048"),dusk*warm).lerp(Color("99baff"),night)
	sky.ambient_light_color = fill.lerp(Color("fff5ea"),morning*warm).lerp(Color("ffb3a1"),dusk*warm).lerp(Color("7185eb"),night)
	sky.background_color = horizon.lerp(Color("ffdfac"),morning*warm).lerp(Color("ff7856"),dusk*warm).lerp(Color("192652"),night)
	sun.rotation_degrees = Vector3(-54+morning*24+dusk*28-night*18,34+(h-13)*10,0)
	sun.light_energy = sun_power*(1.0-overcast*0.42)*lerpf(1.0+dusk*0.55,0.33,night)
	sky.ambient_light_energy = ambient_power*lerpf(1.0-dusk*0.19,0.38,night)
	lighting.update(sky.background_color,dusk,night)
	if cellar:   # 지하는 밤낮과 날씨가 없다
		sky.ambient_light_color = Color("fff4e4")
		sky.ambient_light_energy = ambient_power
		sky.background_color = Color("39343a")
	grass.set_shader_parameter("horizon",sky.background_color)
	grass.set_shader_parameter("grown",get_parent().site_width)
	reflection = Color.WHITE.lerp(Color("ffac8a"),dusk).lerp(Color("5869aa"),night)
	for field in [drops,flakes]:
		field.material_override.set_shader_parameter("tint",Color.WHITE.lerp(reflection,0.52))

func _process(dt: float) -> void:
	var raining: bool = sim.weather == "rain"
	var snowing: bool = sim.weather == "snow"
	rain = move_toward(rain,float(raining),dt*1.4)
	flurry = move_toward(flurry,float(snowing),dt)
	ShopAudio.set_rain(rain)
	wet = move_toward(wet,float(raining),dt/(5.0 if raining else (4.0 if snowing else 13.0)))
	snow = move_toward(snow,float(snowing),dt/(10.0 if snowing else (5.0 if raining else 24.0)))
	drops.visible = rain>0
	flakes.visible = flurry>0
	drops.material_override.set_shader_parameter("density",rain)
	flakes.material_override.set_shader_parameter("density",flurry)
	grass.set_shader_parameter("snow",snow)
	grass.set_shader_parameter("wet",wet)
	caps.set_shader_parameter("snow",snow)
	clouds = move_toward(clouds,float(sim.weather=="cloud"),dt)
	update_light()
	indoor = _indoor_rect()
	for pool in pools: update_pool(pool,dt)
	_car_tracks()
	for i in range(prints.size()-1,-1,-1):
		var mark := prints[i]
		var life: float = mark.get_meta("life")-dt
		if life<=0 or snow<=0.3:
			prints.remove_at(i)
			mark.queue_free()
		else:
			mark.set_meta("life",life)
			mark.material_override.set_shader_parameter("snow",snow)
			mark.material_override.set_shader_parameter("fade",smoothstep(0.0,1.0,life)*smoothstep(0.3,0.78,snow))


# 가게가 넓어지면 매장 칸 범위도 넓어지므로 그때그때 다시 잰다 (대표님 2026-12-19: 확장하면 가게 안에 웅덩이)
func _indoor_rect() -> Rect2:
	var shop = sim.get_parent()
	var half: float = shop.CELL*0.5 + 0.24
	var a: Vector3 = shop.cell_position(Vector2i(0,sim.first_row))
	var b: Vector3 = shop.cell_position(Vector2i(sim.COLS-1,sim.ROWS-1))
	return Rect2(a.x-half,a.z-half,b.x-a.x+half*2,b.z-a.z+half*2)
