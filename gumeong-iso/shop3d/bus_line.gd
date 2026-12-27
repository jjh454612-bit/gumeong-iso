extends Node3D
# 버스정류장·지하철역 (대표님 2026-12-24). 중형마트부터 버스, 대형마트부터 지하철역.
# 손님 일부가 버스·지하철을 타고 오가고, 손님 수와 매출은 그대로다. 모델: tools/build_bus.py, tools/build_transit.py
const Lot := preload("res://shop3d/mart_parking.gd")
const Road := preload("res://shop3d/road.gd")
const GAP_TIME := 42.0      # 버스가 떠나고 다음 버스까지
const DWELL := 7.5          # 정류장에 서 있는 시간
const FROM := 74.0
const TO := -92.0
const NOSE := 6.7           # 버스 앞머리까지
const SEATS := 3            # 정류장에서 기다리는 손님 수
const DEPTH := 4.2
var shop
var bus: Node3D
var doors: Array[Node3D] = []
var spin: Array[Node3D] = []
var stage := ""             # "" 쉬는 중, "ready" 출발 준비, "in", "stop", "out"
var clock := 16.0
var speed := 0.0
var open := 0.0
var riders := 0             # 이번 버스에서 더 내릴 손님
var owed := 0               # 미리 내린 손님 수만큼 다음 손님을 건너뛴다
var waiting := {}           # 자리 → 손님 몸
var coming := false         # 버스가 진입로 앞을 지나는 동안 주차장 차는 기다린다

func place(to) -> void:
	if shop == null:
		shop = to
		shop.add_child(self)
	for old in get_children():   # 버스는 불빛까지 그대로 다시 쓴다
		if old != bus: old.free()
	stage = ""
	clock = 16.0
	coming = false
	waiting.clear()
	var walk = shop.front.sidewalk
	var shelter: Node3D = load("res://shop3d/models/transit/bus_stop.glb").instantiate()
	add_child(shelter)
	shelter.position = Vector3(walk.stop_x,walk.TOP,walk.road-4.7)
	if bus == null:
		bus = load("res://shop3d/models/transit/bus.glb").instantiate()
		add_child(bus)
		shop.weather_fx.lighting.add_headlights(bus,["fffdee"],["d8202c"])
		for id in ["DoorFront","DoorMidL","DoorMidR"]: doors.append(bus.get_node(id))
		for part in bus.get_children():
			if part.name.begins_with("Wheel"): spin.append(part)
	bus.position = Vector3(FROM,0.01,walk.road+2.55)
	bus.hide()
	open = 0.0
	_pose_doors()
	if walk.subway_x == 0.0: return
	var station: Node3D = load("res://shop3d/models/transit/subway.glb").instantiate()
	add_child(station)
	station.position = Vector3(walk.subway_x,walk.TOP,walk.SUBWAY_Z)
	station.rotation.y = PI/2

func stop() -> float: return shop.front.sidewalk.stop_x

func hole() -> Vector4:
	var x: float = shop.front.sidewalk.subway_x
	var z: float = shop.front.sidewalk.SUBWAY_Z
	return Vector4(x-3.9,z-2.4,x+4.5,z+2.4) if x != 0.0 else Vector4.ZERO

func has_subway() -> bool: return shop != null and shop.front.sidewalk.subway_x != 0.0

## 왼쪽에서 오는 손님 일부는 지하철에서 올라온다
func pick_arrival() -> String:
	return "subway" if has_subway() and randf() < 0.22 else ""

func pick_leaving(cu: Dictionary) -> String:
	if shop == null: return ""
	if randf() < 0.3:
		for i in SEATS:
			if waiting.has(i) and is_instance_valid(waiting[i]): continue
			waiting[i] = cu.node
			cu.bus_seat = i   # 평상 자리(seat)와 섞이지 않게 따로 적는다
			return "bus"
	return "subway" if has_subway() and randf() < 0.45 else ""

func gate(via: String) -> float:
	return (shop.front.sidewalk.stop_x+6.5) if via == "bus" else (shop.front.sidewalk.subway_x+6.1)

## 인도에서 갈라져 나와 버스 문이나 계단 끝까지. 오는 길이면 나중에 뒤집힌다
func steps(cu: Dictionary, arriving: bool) -> Array:
	var walk = shop.front.sidewalk
	if cu.via == "subway":
		var z: float = walk.SUBWAY_Z+(1.15 if arriving else -1.15)
		return [Vector2(gate("subway"),z),Vector2(walk.subway_x-3.4,z)]
	var curb: float = walk.road-1.25
	if arriving:   # 가운데 문에서 내린다
		return [Vector2(gate("bus"),curb),Vector2(walk.stop_x+0.7,curb),Vector2(walk.stop_x+0.7,walk.road+1.6)]
	var spot := Vector2(walk.stop_x-2.6+cu.get("bus_seat",0)*2.1,walk.road-2.3)
	return [Vector2(gate("bus")-0.4,spot.y),spot,Vector2(walk.stop_x-3.25,curb),Vector2(walk.stop_x-3.25,walk.road+1.6)]

func on_pad(p: Vector2) -> bool:
	var walk = shop.front.sidewalk
	if p.y < 15.5: return false
	if absf(p.x-walk.stop_x-0.9) < 6.4 and p.y < walk.road+1.9:
		return p.x > walk.stop_x+5.6 or p.y > walk.road-3.1   # 쉼터는 비켜 간다
	return walk.subway_x != 0.0 and p.x > walk.subway_x-3.8 and p.x < walk.subway_x+7.1 and p.y < walk.SUBWAY_Z+2.3 \
		and (p.x > walk.subway_x+4.6 or p.y > walk.SUBWAY_Z-2.3)

## 계단 높이
func height(at: Vector3) -> float:
	var walk = shop.front.sidewalk
	if walk.subway_x == 0.0 or at.z < walk.ROAD: return at.y
	return at.y-clampf((walk.subway_x+4.4-at.x)*0.5,0.0,DEPTH)

## 정류장 자리에서 문이 열릴 때까지 기다린다
func hold(cu: Dictionary) -> bool:
	if cu.path.size() > 2: return false
	if cu.has("boarding"): return false
	if stage == "stop" and open > 0.95 and riders == 0 and clock > 2.4 and _turn(cu):
		cu.boarding = true
		waiting.erase(cu.get("bus_seat",-1))
		return false
	return true

## 문에 가까운 자리부터 한 명씩 탄다. 둘이 같이 타면 문 앞에서 서로 밀려 버스가 못 떠난다
func _turn(cu: Dictionary) -> bool:
	for other in shop.sim.customers:
		if is_same(other,cu) or other.get("via","") != "bus" or other.state != "away": continue
		if other.has("boarding"): return false
		if other.path.size() <= 2 and other.get("bus_seat",9) < cu.get("bus_seat",9): return false
	return true

func _process(dt: float) -> void:
	if bus == null: return
	for i in waiting.keys():
		if not is_instance_valid(waiting[i]): waiting.erase(i)
	var walk = shop.front.sidewalk
	var halt: float = walk.stop_x+2.0
	match stage:
		"":
			clock -= dt
			if clock <= 0.0: stage = "ready"
		"ready":
			coming = true
			if not _road_busy() and not Road.moving(shop,null):
				stage = "in"
				bus.position = Vector3(FROM,0.01,walk.road+2.55)
				speed = 15.0
				bus.show()
		"in":
			# 부엉이가 떠나는 중이면 서지 않고 지나간다
			var skip: bool = shop.sim.investor.leaving and shop.sim.investor.car.visible
			if skip and bus.position.x-halt > 25.0:
				stage = "out"
				return
			var left := bus.position.x-halt
			_drive(minf(15.0,sqrt(2.0*6.0*maxf(left,0.0))+0.15),dt,left)
			if left < 0.03:
				stage = "stop"
				clock = DWELL
				riders = randi_range(1,3)
		"stop":
			var closing: bool = clock < 1.0
			open = move_toward(open,0.0 if closing else 1.0,dt*1.5)
			_pose_doors()
			clock -= dt
			if open > 0.98 and riders > 0 and clock < DWELL-1.0-(3-riders)*1.1:
				riders -= 1
				if shop.sim.mode == "" and owed < 6:
					var before: int = shop.sim.customers.size()
					shop.sim._new_guest("bus")
					owed += shop.sim.customers.size()-before
			if clock <= 0.0:
				# 타는 중인 손님이 다 타야 떠난다
				if shop.sim.customers.any(func(cu): return cu.has("boarding")): clock = 0.0
				elif open <= 0.0: stage = "out"
			if shop.sim.customers.any(func(cu): return cu.has("boarding")): clock = maxf(clock,2.5)   # 다음 사람이 이어 탈 틈
		"out":
			_drive(minf(speed+5.0*dt,15.0),dt,INF)
			if bus.position.x < TO:
				bus.hide()
				speed = 0.0
				stage = ""
				clock = GAP_TIME
	if stage in ["in","out"] and bus.position.x < 22.0: coming = false

func _drive(want: float, dt: float, left: float) -> void:
	speed = want if want < speed or left < INF else want
	if _blocked(): speed = 0.0
	var step := minf(speed*dt,left)
	bus.position.x -= step
	for wheel in spin: wheel.rotation.z += step/wheel.position.y

func _pose_doors() -> void:
	# 문짝이 살짝 나왔다가 옆으로 밀린다
	var out := 0.09*smoothstep(0.0,0.25,open)
	var side := smoothstep(0.2,1.0,open)*0.86
	doors[0].position = Vector3(side,0,-out)
	doors[1].position = Vector3(-side,0,-out)
	doors[2].position = Vector3(side,0,-out)

func _cars() -> Array:
	var sim = shop.sim
	var list := [sim.investor.car,sim.merchant.car,shop.post.truck,shop.delivery.van]
	if shop.front.underground: list.append(shop.front.underground.car)
	# 지나가는 차는 바깥 차선이라 버스와 안 만난다 (traffic.gd)
	return list.filter(func(c): return c != null and is_instance_valid(c) and c.is_visible_in_tree())

func _road_busy() -> bool:
	return _cars().any(func(c): return c.global_position.z > Lot.STOP+0.8) or (shop.sim.investor.leaving and shop.sim.investor.car.visible)

func _blocked() -> bool:
	var nose: float = bus.position.x-NOSE
	for c in _cars():
		var at: Vector3 = c.global_position
		if at.z > shop.front.sidewalk.road-2.5 and at.z < shop.front.sidewalk.road+5.6 and at.x < nose+1.0 and at.x > nose-7.5: return true
	return false
