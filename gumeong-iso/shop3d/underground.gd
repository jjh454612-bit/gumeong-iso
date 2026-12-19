extends Node3D

# GLB의 경사로 중앙은 x=31.986, 시작점은 1층 원점에서 +Z로 4.
# 평상·우편함 바깥에 두고 인도부터는 평지로 이어진다.
const CENTER := 35.0
const MOUTH := 10.8
const GRADE := 4.8 / 20.0
const LANE := 2.12
const RADIUS := 5.5
const TURN := 4.0
const ARC := PI * RADIUS / 2.0
const BOTTOM := -22.0
const ROAD := 40.0
const SIZE := 0.54
var car: Node3D
var drivers: Array[WeakRef] = []
var arriving := false
var distance := 0.0

func install(shop, ramp: Node3D) -> void:
	shop.front.underground = self
	shop.sim.investor.car.set_meta("curb_stop",10.0)
	shop.sim.merchant.car.set_meta("curb_stop",14.5)
	shop.sim.investor.tick(0)
	shop.sim.merchant.pose(0)
	shop.add_child(self)
	ramp.global_position = Vector3(CENTER-31.986,0.13,MOUTH-4.0)
	car = shop.model("luxury_sedan",self)
	car.scale = Vector3.ONE * SIZE
	shop.weather_fx.lighting.add_headlights(car,["fffdee"],["ff4635"])
	car.hide()
	# 저장에서 바로 진입할 때는 shop._ready 마지막에 원경 평면이 추가된다.
	_open_ramp.call_deferred(shop)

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
uniform vec4 grass : source_color;
varying vec2 world_xz;
void vertex() { world_xz = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz; }
void fragment() {
	if (all(greaterThan(world_xz,ramp.xy)) && all(lessThan(world_xz,ramp.zw))) discard;
	ALBEDO = grass.rgb;
	SPECULAR = 0.0;
}
"""
	cut.set_shader_parameter("grass",grass.albedo_color)
	cut.set_shader_parameter("ramp",opening)
	lawn.set_surface_override_material(0,cut)
	for ground in shop.get_children():
		if ground is MeshInstance3D and ground.mesh is PlaneMesh and ground.material_overlay == shop.weather_fx.grass:
			ground.material_override = cut
	shop.weather_fx.grass.set_shader_parameter("ramp",opening)

# 차량 한 대만 진입로를 쓰며, 그 손님이 떠나면 반대 차선으로 출차한다.
func arrive(guest: Node) -> void:
	if car.visible: return
	drivers.append(weakref(guest))
	arriving = true
	distance = ROAD
	_pose()
	car.show()

func _process(dt: float) -> void:
	if not car.visible:
		var index := drivers.find_custom(func(driver): return driver.get_ref() == null)
		if index < 0: return
		drivers.remove_at(index)
		arriving = false
		distance = BOTTOM
		car.show()
	var end := BOTTOM if arriving else ROAD
	distance = move_toward(distance,end,dt*(6.0+maxf(0.0,distance-TURN-ARC)))
	_pose()
	if distance == end: car.hide()

func _pose() -> void:
	var angle := clampf((distance-TURN)/RADIUS,0,PI/2)
	var x := CENTER + (LANE if arriving else -LANE)
	x += RADIUS*(1.0-cos(angle)) + maxf(0,distance-TURN-ARC)
	var z := MOUTH + minf(distance,TURN) + RADIUS*sin(angle)
	var slope := GRADE * (1.0-smoothstep(-1.5,1.5,distance))
	car.position = Vector3(x,0.015+minf(distance,0)*GRADE,z)
	car.rotation = Vector3(0,angle-PI/2 if arriving else angle+PI/2,atan(slope) if arriving else -atan(slope))
	for wheel in car.get_children():
		if wheel.name.begins_with("Wheel"):
			wheel.rotation.z = distance * (-1 if arriving else 1) / (SIZE*wheel.position.y)
