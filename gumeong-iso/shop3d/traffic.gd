extends Node3D
# 가끔 가게 앞 도로를 지나가는 차 (대표님 2026-12-26). 손님 차와 비싼 차 모형을 다시 쓰고 한 번에 한 대만, 바깥 차선으로만 다닌다.
const KINDS := ["car_mini","car_sedan","car_suv","car_van","car_pickup","car_coupe","car_camper"]
const STREET := ["street_trike","street_taxi","street_icecream","street_limo","street_schoolbus"]   # 길에서만 보이는 차, 색 그대로 (대표님 그림 2026-12-26, 뚜껑 없는 차는 빈 차로 보여 뺌)
const SOUND := {"car_coupe":"sport_pass","street_schoolbus":"heavy_pass","street_icecream":"heavy_pass","car_camper":"heavy_pass"}   # 나머지는 car_pass
const HEARD := 2.5         # 지나가는 소리가 가장 커지는 때(초)
const LUXURY := ["lux_suv_gold","lux_suv_emerald","lux_suv_ruby","lux_sedan_pearl","lux_sedan_graphite"]
const PAINTS := ["f4f1ea","aab2bd","3b4252","d9534a","f2b63c","5d8a5f","4f8fc9","58b5a8","e58fa3","8a68c4"]
const USED := 2            # 한 번 켤 때 쓰는 손님 차 종류 수. 모형을 다 올리지 않아 가볍다
const USED_STREET := 3
const WAIT := Vector2(22,55)   # 다음 차까지(초)
const EDGE := 88.0
const CRUISE := 15.0
const CLEAR := 12.0        # 앞뒤로 이만큼 떨어져 있으면 안 닿는다
const LANE := 6.8          # 도로 시작선에서 바깥 차선 가운데까지
var shop
var car: Node3D
var kinds := []
var garage := {}
var speed := 0.0
var clock := 12.0
var threaded := DisplayServer.get_name() != "headless"

func setup(game) -> void:
	shop = game
	name = "Traffic"
	shop.add_child(self)
	kinds = KINDS.duplicate()
	kinds.shuffle()
	kinds.resize(USED)
	var street := STREET.duplicate()
	street.shuffle()
	kinds.append_array(street.slice(0,USED_STREET))
	kinds.shuffle()
	kinds.insert(randi_range(1,kinds.size()),LUXURY.pick_random())   # 비싼 차도 한 종류 (대표님 2026-12-26)

func _path(kind: String) -> String: return "res://shop3d/models/%s.glb" % kind

func _kind() -> String: return garage.find_key(car)

func _bring(kind: String) -> void:
	if not garage.has(kind):
		if not shop.cache.has(kind):
			shop.cache[kind] = ResourceLoader.load_threaded_get(_path(kind)) if ResourceLoader.load_threaded_get_status(_path(kind)) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE else load(_path(kind))
		var made: Node3D = shop.model(kind,self)
		shop.weather_fx.lighting.add_headlights(made,["fffdee"],["d8202c"])
		var body: MeshInstance3D = made.get_node("Body")
		var paint := Color(PAINTS.pick_random())
		for i in body.mesh.get_surface_count():
			var mat: Material = body.mesh.surface_get_material(i)
			if mat.resource_name != "paint": continue
			var coat: StandardMaterial3D = mat.duplicate()
			coat.albedo_color = paint
			body.set_surface_override_material(i,coat)
		garage[kind] = made
	car = garage[kind]

## 지금 보이는 다른 차들
func others() -> Array:
	var sim = shop.sim
	var list := [sim.investor.car,sim.merchant.car,shop.post.truck,shop.delivery.van]
	if shop.front.underground: list.append(shop.front.underground.car)
	return list.filter(func(c): return c != null and is_instance_valid(c) and c.is_visible_in_tree())

## 바깥 차선에 나와 있거나, 서 있다가 도로 쪽에서 움직이기 시작한 차
var was := {}
func _moving(c: Node3D) -> bool:
	var road: float = shop.front.sidewalk.road
	var at := c.global_position
	return at.z > road+3.2 or (at.z > road-9.0 and was.has(c) and was[c].distance_to(at) > 0.004)

## 도로로 나오려는 차가 먼저 보내야 할 차가 오고 있는지
func passing(x: float) -> bool: return car != null and car.visible and car.position.x > x-maxf(30.0,speed*2.2) and car.position.x < x+CLEAR

## 이 자리를 아직 안 지나간 차가 있는지
func coming(x: float) -> bool: return car != null and car.visible and car.position.x < x+CLEAR

## 길 끝에서 막 나타나는 차와 같은 자리면 그 순간 비켜 사라진다
func clear_for(c: Node3D) -> void:
	if car == null or not car.visible or absf(c.global_position.x-car.position.x) >= CLEAR or c.global_position.z < shop.front.sidewalk.road+3.2: return
	car.hide()
	clock = randf_range(WAIT.x,WAIT.y)

func _process(dt: float) -> void:
	if car == null or not car.visible:
		clock -= dt
		if clock > 0.0: return
		var kind: String = kinds[0]
		if threaded and not shop.cache.has(kind) and ResourceLoader.load_threaded_get_status(_path(kind)) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_request(_path(kind))   # 뒤에서 미리 읽어 첫 차가 올 때 멈칫하지 않게
			clock = 3.0
			return
		if others().any(_moving) or (shop.delivery.van.visible and not shop.delivery.at_mart):   # 길가에서 너구리가 짐을 내리는 동안은 안 지나간다
			clock = 2.0
			return
		kinds.push_back(kinds.pop_front())
		_bring(kind)
		car.scale = Vector3.ONE*(0.7 if shop.sim.merchant.mart else 0.92)
		car.position = Vector3(-EDGE,0.015,shop.front.sidewalk.road+LANE)
		car.rotation = Vector3(0,PI,0)
		speed = CRUISE
		was.clear()   # 쉬는 동안 다녀간 차를 아까 본 차로 착각하지 않게
		car.show()
	var want := CRUISE
	var hold := false
	var near := others()
	for c in was.keys(): if not c in near: was.erase(c)
	for c in near:
		var fresh: bool = not was.has(c)
		var moving := _moving(c)
		var rush: float = 0.0 if fresh or dt <= 0.0 else (c.global_position.x-was[c].x)/dt
		was[c] = c.global_position
		if not moving: continue
		var ahead: float = c.global_position.x-car.position.x
		# 길 끝에서 막 나타난 빠른 차: 바로 뒤면 곧장 속도를 내고, 같은 자리면 비켜 사라진다
		if fresh and absf(ahead) < 8.2:
			car.hide()
			clock = randf_range(WAIT.x,WAIT.y)
			return
		if ahead <= -8.2 and ahead > -16.0: speed = maxf(speed,CRUISE*2.4)
		# 앞에서 끼어들면 기다려 준다. 아직 차선에 안 나온 바로 옆 차만 먼저 지나친다
		var out: bool = c.global_position.z > shop.front.sidewalk.road+3.2
		if ahead > (0.0 if out else 8.2) and ahead < CLEAR+12.0: hold = true
		elif ahead <= CLEAR and ahead > -26.0:   # 뒤에서 오면 그 차보다 빠르게 먼저 비켜 준다
			want = maxf(want,maxf(CRUISE*2.2,rush*1.15))
			if ahead < 0.0 and rush > speed: speed = want
	if hold: want = 0.0
	speed = move_toward(speed,want,dt*(90.0 if want != CRUISE else 14.0))
	var before := car.position.x
	car.position.x += speed*dt
	if before < -CRUISE*HEARD and car.position.x >= -CRUISE*HEARD and shop.visible: ShopAudio.play(SOUND.get(_kind(),"car_pass"))
	for wheel in car.get_children():
		if wheel.name.begins_with("Wheel"): wheel.rotation.z += speed*dt/(car.scale.x*wheel.position.y)
	if car.position.x > EDGE:
		car.hide()
		clock = randf_range(WAIT.x,WAIT.y)
