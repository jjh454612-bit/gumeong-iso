extends Node3D
# 지하 1층 주차장 (대표님 2026-12-24): 경사로로 내려온 손님 차가 실제로 주차하고, 손님은 엘리베이터로 오르내린다.
# 연구로 카센터를 열면 빈 정비대로 들어온 차를 고쳐 주고 돈을 번다. 자리는 정해져 있다.
# 화면은 층 버튼으로 내려왔을 때만 그린다. 안 보는 동안에는 차 자리와 시간만 계산한다.
const DEEP := -120.0        # 가게와 겹쳐 그려지지 않게 한참 아래에 둔다
const LAYER := 2            # 햇빛·밤낮과 따로 비춘다
const BAYS := [-5.0,-1.1,2.8,6.7,10.6,14.5,18.4]
const PARK_Z := -3.3
const LANE_IN := 4.2
const LANE_OUT := 7.2
const EDGE := 36.0          # 화면 밖 경사로
const R := 4.0
const CENTER_AT := Vector3(-17.6,0,-6.6)
const LIFT := Vector3(-17.35,0,-5.85)
const DOOR := Vector3(6.7,0,-13.7)
const LIFT_UP := 2.2
const SERVICE := 14.0
const FEE := 8000           # 차 한 대 고치고 받는 돈
const RESEARCH := 30        # 카센터 연구 다이아
const CAR := 0.70
const WALK := 3.4

var shop
var cars := []              # {driver, kind, paint, spot, state, t, ...}
var shown := false
var hall: Node3D
var center: Node3D
var fence: Node3D
var arms: Node3D
var disc: Node3D
var doors: Array[Node3D] = []
var mole: Node3D
var light: DirectionalLight3D
var lamps: Array = []
var open := 0.0
var raised := 0.0
var mole_t := 0.0
var clock := 0.0

func setup(game) -> void:
	shop = game
	shop.add_child(self)
	hide()

func opened() -> bool: return shop.sim.decor.owned.has("car_center")

## 처음 내려올 때 한 번만 만든다
func _build() -> void:
	if hall: return
	hall = load("res://shop3d/models/transit/basement.glb").instantiate()
	add_child(hall)
	doors = [hall.get_node("문왼쪽"),hall.get_node("문오른쪽")]
	for d in doors: d.set_meta("home",d.position)
	light = DirectionalLight3D.new()
	light.light_cull_mask = LAYER
	light.light_color = Color("fff0d8")
	light.light_energy = 0.85
	light.rotation_degrees = Vector3(-58,28,0)
	add_child(light)
	for mi in hall.find_children("*","MeshInstance3D",true,false):
		for i in mi.mesh.get_surface_count():
			var mat: Material = mi.mesh.surface_get_material(i)
			if mat and mat.resource_name == "lamp":
				var lit := mat.duplicate() as StandardMaterial3D
				lit.emission_enabled = true
				lit.emission = Color("ffe9b0")
				lit.emission_energy_multiplier = 0.9
				mi.set_surface_override_material(i,lit)
	_dress(hall)

func _dress(node: Node) -> void:
	for mi in node.find_children("*","GeometryInstance3D",true,false):
		mi.layers = LAYER
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _fit_center() -> void:
	if opened():
		if fence: fence.queue_free(); fence = null
		if center: return
		center = load("res://shop3d/models/transit/car_center.glb").instantiate()
		add_child(center)
		center.position = CENTER_AT
		arms = center.get_node("리프트팔")
		disc = center.get_node("회전판")
		mole = _guest_body("res://shop3d/models/works/Mole.glb","mole")
		mole.position = CENTER_AT+Vector3(-7.69,0,3.55)
		mole.rotation.y = PI/2
		_dress(center)
	elif fence == null:
		# 연구 전에는 빈자리에 공사 울타리만
		fence = Node3D.new()
		add_child(fence)
		for x in [-24.0,-20.4,-16.8,-13.2]: _prop("Barrier",Vector3(x,0,-0.6))
		for x in [-26.0,-22.2,-18.6,-15.0,-11.2]: _prop("Cone",Vector3(x,0,-0.4))
		for at in [Vector3(-24,0,-11.5),Vector3(-12,0,-11)]: _prop("Bricks",at)
		_dress(fence)

func _prop(id: String, at: Vector3) -> void:
	var part: Node3D = load("res://shop3d/models/works/"+id+".glb").instantiate()
	fence.add_child(part)
	part.position = at

func _guest_body(path: String, kind: String) -> Node3D:
	var body: Node3D = load(path).instantiate() if path != "" else shop.model(kind,self)
	if path != "": add_child(body)
	preload("res://shop3d/walk.gd").new().bind(body,"mole" if path != "" else shop.Variants.model_id(kind))
	return body

## 층 버튼으로 드나들 때
func show_level(on: bool) -> void:
	if on == shown: return
	shown = on
	visible = on
	if on:
		_build()
		position = Vector3(shop.site_width*0.5+2.6,DEEP,-shop._yard_depth()*0.5+2.6)
		_fit_center()
	else:
		for c in cars: _drop(c)
	shop.weather_fx.cellar = on

func _drop(c: Dictionary) -> void:
	for key in ["node","body"]:
		if c.has(key):
			c[key].queue_free()
			c.erase(key)

func full() -> bool: return cars.size() >= BAYS.size()

## 경사로를 다 내려온 차
func enter(driver: Array) -> void:
	var taken := cars.map(func(c): return c.spot)
	var spot := -1
	if opened() and not 7 in taken: spot = 7
	else:
		var free := range(BAYS.size()).filter(func(i): return not i in taken)
		if free.is_empty(): return
		spot = free.pick_random()
	var animal := "bear"
	for cu in shop.sim.customers:
		if cu.node == driver[0].get_ref(): animal = cu.animal
	cars.append({"driver":driver,"kind":driver[1],"paint":driver[2],"spot":spot,"animal":animal,"state":"wait_in","t":0.0,"fixed":false})

## 손님이 떠났을 때: 차가 지하를 다 빠져나갔으면 true
func ready_to_leave(driver: Array) -> bool:
	for c in cars:
		if not is_same(c.driver,driver): continue
		if c.state == "parked": _go(c,"back")
		return false
	return true

func _go(c: Dictionary, state: String) -> void:
	c.state = state
	c.t = 0.0

func _moving() -> bool: return cars.any(func(c): return c.state in ["in","out"])

func _process(dt: float) -> void:
	if shown: _animate(dt)

# 경사로(underground.gd)가 함께 돌린다
func tick(dt: float) -> void:
	for c in cars.duplicate():
		c.t += dt
		match c.state:
			"wait_in":
				if not _moving(): _go(c,"in")
			"in":
				if c.t >= _length(c,true)/7.0: _go(c,"walk")
			"walk":
				if c.t >= _path_length(c)/WALK: _go(c,"service" if c.spot == 7 else "parked")
			"service":
				if c.t >= SERVICE:
					_go(c,"parked")
					_pay()
			"back":
				if c.t >= _path_length(c)/WALK: _go(c,"wait_out")
			"wait_out":
				if not _moving(): _go(c,"out")
			"out":
				if c.t >= _length(c,false)/7.0:
					_drop(c)
					cars.erase(c)

func _pay() -> void:
	var sim = shop.sim
	sim.money += FEE
	sim.records.service(FEE)
	if shown:
		var at: Vector3 = to_global(LIFT)
		sim._sale_reward(FEE,Vector2(at.x,at.z)/shop.CELL+Vector2(3,3))
	sim._refresh_money_label()

func _bay(c: Dictionary) -> Vector3:
	return LIFT if c.spot == 7 else Vector3(BAYS[c.spot],0,PARK_Z)

func _length(c: Dictionary, arriving: bool) -> float:
	var at := _bay(c)
	return (EDGE-at.x-R if arriving else EDGE-at.x+R)+R*PI/2+(LANE_IN-R-at.z)

## 차 자리와 방향. d는 달린 거리
func _place(c: Dictionary, d: float, arriving: bool) -> Array:
	var at := _bay(c)
	var arc := R*PI/2
	if arriving:
		var run := EDGE-at.x-R
		if d < run: return [Vector3(EDGE-d,0,LANE_IN),0.0]
		if d < run+arc:
			var a := (d-run)/R
			return [Vector3(at.x+R-R*sin(a),0,LANE_IN-R+R*cos(a)),-a]
		return [Vector3(at.x,0,maxf(at.z,LANE_IN-R-(d-run-arc))),-PI/2]
	# 뒤로 빼면서 돌고, 나가는 차선으로 앞을 보고 나간다
	var back := LANE_IN-R-at.z
	if d < back: return [Vector3(at.x,0,at.z+d),-PI/2]
	if d < back+arc:
		var a := (d-back)/R
		return [Vector3(at.x-R+R*cos(a),0,LANE_IN-R+R*sin(a)),-PI/2-a]
	var on := d-back-arc
	var shift := smoothstep(0.0,9.0,on)
	return [Vector3(at.x-R+on,0,lerpf(LANE_IN,LANE_OUT,shift)),-PI-0.5*sin(PI*clampf(on/9.0,0,1))]

func _steps(c: Dictionary) -> Array:
	if c.spot == 7:
		return [LIFT+Vector3(1.7,0,3.4),Vector3(-14.6,0,1.7),Vector3(-7.9,0,1.7),Vector3(-7.9,0,-8.9),Vector3(6.7,0,-10.2),DOOR]
	var x: float = BAYS[c.spot]+1.95
	return [Vector3(x,0,-4.0),Vector3(x,0,-9.2),Vector3(6.7,0,-10.4),DOOR]

func _path_length(c: Dictionary) -> float:
	var p := _steps(c)
	var total := 0.0
	for i in p.size()-1: total += p[i].distance_to(p[i+1])
	return total

func _along(c: Dictionary, d: float) -> Vector3:
	var p := _steps(c)
	for i in p.size()-1:
		var leg: float = p[i].distance_to(p[i+1])
		if d <= leg: return p[i].move_toward(p[i+1],d)
		d -= leg
	return p.back()

# ---------- 보고 있을 때만 ----------
func _animate(dt: float) -> void:
	clock += dt
	if opened() and center == null:   # 내려와 있는 동안 연구가 끝났다
		_fit_center()
		center.scale = Vector3.ONE*0.92
		create_tween().tween_property(center,"scale",Vector3.ONE,0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var near := false
	var job := {}
	for c in cars:
		if c.state == "wait_in": continue
		if not c.has("node"): c.node = _car(c)
		var car: Node3D = c.node
		if c.state in ["in","out"]:
			var arriving: bool = c.state == "in"
			var total := _length(c,arriving)
			var k := clampf(c.t*7.0/total,0,1)
			# 들어올 때는 천천히 멈추고 나갈 때는 천천히 출발한다
			var d: float = total*(1.0-pow(1.0-k,1.7) if arriving else pow(k,1.5))
			var pose := _place(c,d,arriving)
			car.position = pose[0]
			car.rotation.y = pose[1]
			var turned: float = d if arriving else (-d if d < _backing(c) else d)
			for wheel in car.get_children():
				if wheel.name.begins_with("Wheel"): wheel.rotation.z = turned/(CAR*wheel.position.y)
		else:
			car.position = _bay(c)
			car.rotation.y = -PI/2
		if c.spot == 7 and c.state == "service": job = c
		if c.spot == 7: car.position.y = raised
		if c.state in ["walk","back"]:
			if not c.has("body"):
				c.body = _guest_body("",c.animal)
				c.body.scale = Vector3.ONE*shop.Variants.size_for(c.animal)
				_dress(c.body)
				c.body.position = _along(c,0.0 if c.state == "walk" else _path_length(c))
			var d: float = c.t*WALK
			_step(c.body,_along(c,d if c.state == "walk" else _path_length(c)-d),dt)
			if c.body.position.distance_to(DOOR) < 3.2: near = true
			c.body.visible = c.body.position.distance_to(DOOR) > 0.25
		elif c.has("body"):
			c.body.queue_free()
			c.erase("body")
	open = move_toward(open,1.0 if near else 0.0,dt*2.2)
	for i in 2: doors[i].position = doors[i].get_meta("home")+Vector3((-1.0 if i == 0 else 1.0)*1.12*smoothstep(0,1,open),0,0)
	if center == null: return
	var up: bool = not job.is_empty() and job.t < SERVICE-1.8
	raised = move_toward(raised,LIFT_UP if up else 0.0,dt*1.5)
	arms.position.y = raised + arms.get_meta("base",0.0)
	# 두더지 정비사: 차가 있으면 밑으로 가서 일하고, 없으면 계산대를 지킨다
	var road := [Vector3(-7.69,0,3.55),Vector3(-7.69,0,6.1),Vector3(-2.4,0,6.1),Vector3(0.25,0,4.6)]
	var far := 0.0
	for i in 3: far += road[i].distance_to(road[i+1])
	mole_t = move_toward(mole_t,far if up else 0.0,dt*WALK)
	var left := mole_t
	var at: Vector3 = road[3]
	for i in 3:
		var leg: float = road[i].distance_to(road[i+1])
		if left <= leg:
			at = road[i].move_toward(road[i+1],left)
			break
		left -= leg
	_step(mole,CENTER_AT+at,dt)
	if mole_t >= far:
		mole.rotation.y = lerp_angle(mole.rotation.y,PI,1.0-exp(-9*dt))
		mole.position.y = 0.10*absf(sin(clock*7.0))
		disc.rotation.y += dt*1.8
	elif mole_t <= 0.0: mole.rotation.y = lerp_angle(mole.rotation.y,PI/2,1.0-exp(-9*dt))

func _backing(c: Dictionary) -> float: return LANE_IN-R-_bay(c).z+R*PI/2

func _step(body: Node3D, to: Vector3, dt: float) -> void:
	var go := to-body.position
	go.y = 0
	body.position = to
	if go.length() > 0.0005: body.rotation.y = lerp_angle(body.rotation.y,atan2(go.x,go.z),1.0-exp(-11*dt))
	body.get_node("Walk").advance(go.length()/body.scale.x,dt)

func _car(c: Dictionary) -> Node3D:
	var car: Node3D = shop.model(c.kind,self)
	car.scale = Vector3.ONE*CAR
	shop.front.underground.paint_car(car,c.kind,c.paint)
	_dress(car)
	return car
