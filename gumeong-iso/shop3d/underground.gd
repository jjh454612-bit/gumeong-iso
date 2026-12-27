extends Node3D

# GLB의 경사로 중앙은 x=31.986, 시작점은 1층 원점에서 +Z로 4.
# 평상·우편함 바깥에 두고 인도부터는 평지로 이어진다.
const Road := preload("res://shop3d/road.gd")
const CENTER := 35.0
const MOUTH := 10.8
const GRADE := 4.8 / 20.0
const LANE := 2.12
const RADIUS := 5.5
var TURN := 4.0   # 도로가 앞으로 가면 그만큼 더 나와서 돈다
const ARC := PI * RADIUS / 2.0
const BOTTOM := -22.0
var ROAD := 40.0

func meet_road(shift: float) -> void:
	TURN = 4.0+shift
	ROAD = 40.0+shift

const SIZE := 0.70   # 주차장에 서는 차들(0.74)과 비슷하게 (2026-12-24)
# 손님 차 (대표님 2026-12-24): 일곱 종류에 색 열 가지, 가끔 고급차. 만드는 스크립트는 tools/build_guest_cars.py
const KINDS := ["car_mini","car_sedan","car_suv","car_van","car_pickup","car_coupe","car_camper"]
const LUXURY := ["lux_suv_gold","lux_suv_emerald","lux_suv_ruby","lux_sedan_pearl","lux_sedan_graphite"]
const LUXURY_RATE := 0.12
const PAINTS := ["f4f1ea","aab2bd","3b4252","d9534a","f2b63c","5d8a5f","4f8fc9","58b5a8","e58fa3","8a68c4"]
var shop
var car: Node3D          # 지금 길에 있는 차. 한 번에 한 대만 보인다
var garage := {}         # 종류 → 차 (처음 올 때 한 번만 만들어 다시 쓴다)
var coats := {}          # 색 → 칠 재질
var last := ""
var drivers := []        # [손님, 차 종류, 색] 타고 온 차로 돌아간다
var arriving := false
var distance := 0.0
var riding := []         # 지금 내려가는 차
# 화면 없이 도는 시험에서는 뒤에서 읽기가 메모리를 깨뜨려 가끔 꺼진다. 실제 화면에서만 쓴다.
var threaded := DisplayServer.get_name() != "headless"
var basement := preload("res://shop3d/basement.gd").new()

func install(shop, ramp: Node3D) -> void:
	shop.front.underground = self
	shop.sim.investor.tick(0)
	shop.sim.merchant.pose(0)
	self.shop = shop
	shop.add_child(self)
	basement.setup(shop)
	for id in KINDS+LUXURY:   # 뒤에서 미리 읽어 두어 첫 차가 올 때 멈칫하지 않게
		if threaded and not shop.cache.has(id): ResourceLoader.load_threaded_request(_path(id))
	ramp.global_position = Vector3(CENTER-31.986,0.13,MOUTH-4.0)
	# 저장에서 바로 진입할 때는 shop._ready 마지막에 원경 평면이 추가된다.
	_open_ramp.call_deferred(shop)

func _path(id: String) -> String: return "res://shop3d/models/%s.glb" % id

## 고른 차를 꺼내 색을 입힌다
func _bring(kind: String, paint: String) -> void:
	if not garage.has(kind):
		if not shop.cache.has(kind): shop.cache[kind] = ResourceLoader.load_threaded_get(_path(kind)) if threaded else load(_path(kind))
		var made: Node3D = shop.model(kind,self)
		made.scale = Vector3.ONE * SIZE
		shop.weather_fx.lighting.add_headlights(made,["fffdee"],["d8202c"])
		garage[kind] = made
	car = garage[kind]
	paint_car(car,kind,paint)

func paint_car(car: Node3D, kind: String, paint: String) -> void:
	if kind in LUXURY: return
	if not coats.has(paint): coats[paint] = null
	var body: MeshInstance3D = car.get_node("Body")
	for i in body.mesh.get_surface_count():
		var mat: Material = body.mesh.surface_get_material(i)
		if mat.resource_name != "paint": continue
		if coats[paint] == null:
			coats[paint] = mat.duplicate()
			coats[paint].albedo_color = Color(paint)
		body.set_surface_override_material(i,coats[paint])

func _pick() -> Array:
	var from: Array = (LUXURY if randf() < LUXURY_RATE else KINDS).filter(func(k): return k != last)
	last = from.pick_random()
	return [last,PAINTS.pick_random()]

func _open_ramp(shop) -> void:
	# 잔디 원본·원경·눈 덮개에서 경사로 안쪽만 비운다.
	var opening := Vector4(CENTER-4.32,MOUTH-20.0,CENTER+4.32,MOUTH)
	var lawn: MeshInstance3D = shop.get_node("Yard/Lawn")
	var grass: StandardMaterial3D = lawn.get_active_material(0)
	var cut := ShaderMaterial.new()
	cut.shader = Shader.new()
	cut.shader.code = """
shader_type spatial;
uniform vec4 ramp;
uniform vec4 stairs;
uniform vec4 grass : source_color;
varying vec2 world_xz;
void vertex() { world_xz = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz; }
void fragment() {
	if (all(greaterThan(world_xz,ramp.xy)) && all(lessThan(world_xz,ramp.zw))) discard;
	if (all(greaterThan(world_xz,stairs.xy)) && all(lessThan(world_xz,stairs.zw))) discard;
	ALBEDO = grass.rgb;
	SPECULAR = 0.0;
}
"""
	cut.set_shader_parameter("grass",grass.albedo_color)
	cut.set_shader_parameter("ramp",opening)
	cut.set_shader_parameter("stairs",shop.front.bus_line.hole())
	lawn.set_surface_override_material(0,cut)
	for ground in shop.get_children():
		if ground is MeshInstance3D and ground.mesh is PlaneMesh and ground.material_overlay == shop.weather_fx.grass:
			ground.material_override = cut
	shop.weather_fx.grass.set_shader_parameter("ramp",opening)
	shop.weather_fx.grass.set_shader_parameter("stairs",shop.front.bus_line.hole())

# 차량 한 대만 진입로를 쓰며, 그 손님이 떠나면 반대 차선으로 출차한다.
func arrive(guest: Node) -> void:
	if car and car.visible or shop.front.bus_line.coming or drivers.size() >= basement.BAYS.size() or Road.moving(shop,car) or Road.bus_near(shop,CENTER): return   # 버스가 지나갈 때는 기다린다
	var pick := _pick()
	_bring(pick[0],pick[1])
	riding = [weakref(guest),pick[0],pick[1]]
	drivers.append(riding)
	arriving = true
	distance = ROAD
	_pose()
	car.show()

func _process(dt: float) -> void:
	basement.tick(dt)
	if car == null: return
	if not car.visible:
		var index := drivers.find_custom(func(driver): return driver[0].get_ref() == null and basement.ready_to_leave(driver))
		if index < 0 or shop.front.bus_line.coming: return
		_bring(drivers[index][1],drivers[index][2])
		drivers.remove_at(index)
		arriving = false
		distance = BOTTOM
		car.show()
	var edge: float = shop.front.sidewalk.road
	if not arriving and car.position.z > edge-3.5 and car.position.z < edge-2.9 and (shop.traffic.passing(car.global_position.x) or Road.moving(shop,car) or Road.bus_near(shop,CENTER)): return   # 지나가는 차를 먼저 보내고 나간다
	var end := BOTTOM if arriving else ROAD
	distance = move_toward(distance,end,dt*(6.0+(TURN-4.0)*0.5+maxf(0.0,distance-TURN-ARC)))
	_pose()
	if distance == end:
		car.hide()
		if arriving and not riding.is_empty(): basement.enter(riding)
		riding = []

func _pose() -> void:
	var turn := TURN if arriving else TURN+4.5   # 나갈 때는 바깥 차선으로
	var angle := clampf((distance-turn)/RADIUS,0,PI/2)
	var x := CENTER + (LANE if arriving else -LANE)
	x += RADIUS*(1.0-cos(angle)) + maxf(0,distance-turn-ARC)
	var z := MOUTH + minf(distance,turn) + RADIUS*sin(angle)
	var slope := GRADE * (1.0-smoothstep(-1.5,1.5,distance))
	car.position = Vector3(x,0.015+minf(distance,0)*GRADE,z)
	car.rotation = Vector3(0,angle-PI/2 if arriving else angle+PI/2,atan(slope) if arriving else -atan(slope))
	for wheel in car.get_children():
		if wheel.name.begins_with("Wheel"):
			wheel.rotation.z = distance * (-1 if arriving else 1) / (SIZE*wheel.position.y)
