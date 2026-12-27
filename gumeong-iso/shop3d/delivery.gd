extends Node3D

const Lot := preload("res://shop3d/mart_parking.gd")

const Road := preload("res://shop3d/road.gd")
const SPEED := 4.15
const CART_AISLE := 13.24
const SHUTTER_TIME := 0.42
const TRANSFER_TIME := 0.47
const TURN_TIME := 0.7
const PARK := Vector3(-1.75,0.18,19.1)
const SEAT := Vector3(2.08,0.70,0)
const STEP := Vector3(1.86,0,3.58)
const DOOR_OPEN := 1.7        # 문을 활짝 열어야 내리는 너구리가 안 걸린다
const DOOR_CLEAR := 0.24      # 문을 피해 살짝 뒤로 비켜 내리는 거리
const LOAD := Vector3(-1.33,0,3.58)
const CORNER := Vector3(3.82,0,22.82)
const CURB := Vector3(3.82,0,16.28)
var truck := false
var wheeled := false   # 편의점부터는 너구리가 늘 엘카로 나른다 (대표님 2026-12-24)
var vehicles := []
var body: Node3D
var cart := preload("res://shop3d/delivery_cart.gd").new()
var shop
var sim
var driver: Node3D
var parcel: Node3D
var walk
var van := Node3D.new()
var door: Node3D
var shutter: Node3D
var wheels: Array[Node3D] = []
var blinkers: Array[Node3D] = []
var shoulders: Array[Node3D] = []
var waiting := {}
var batch := {}
var stocker := preload("res://shop3d/stocker.gd").new()
var running := false
var busy: bool:
	get: return running or not stocker.boxes.is_empty() or stocker.active()
var driving := false
var at_mart := false
var stage := ""
var carrying := false
var clock := 0.0

func setup(game) -> void:
	shop = game
	sim = shop.sim
	driver = shop.courier
	driver.hide()
	walk = driver.get_node("Walk")
	parcel = walk.torso.get_node("Parcel")
	for side in [-1,1]:
		var pivot := Node3D.new()
		walk.torso.add_child(pivot)
		pivot.position = Vector3(side*0.49,0.44,0.065)
		walk.torso.get_node("CarryL" if side<0 else "CarryR").reparent(pivot,true)
		shoulders.append(pivot)
	add_child(van)
	van.hide()
	for large in [false,true]:
		build_van(large)
		shop.weather_fx.lighting.add_headlights(body,["fff7dc"],["fd3029"])
		vehicles.append([body,door,shutter,wheels,blinkers])
		body.hide()
	select_vehicle(false)
	shop.weather_fx.track_car(van,1.406)
	add_child(cart)
	cart.build(shop)
	stocker.cleaner = preload("res://shop3d/trash.gd").new()
	stocker.cleaner.setup(self)
	add_child(stocker)
	stocker.setup(self)
	stocker.cart = preload("res://shop3d/delivery_cart.gd").new()
	add_child(stocker.cart)
	stocker.cart.build(shop)
	stocker.rest_cart.call_deferred()
	add_child(stocker.cleaner)

func block(p: Node, at: Vector3, size: Vector3, color: String) -> void:
	shop.block(p,at,size,color)

func select_vehicle(large: bool) -> void:
	body.hide()
	truck = large
	var parts: Array = vehicles[int(truck)]
	body = parts[0]
	door = parts[1]
	shutter = parts[2]
	wheels = parts[3]
	blinkers = parts[4]
	body.show()

func build_van(large: bool) -> void:
	body = Node3D.new()
	van.add_child(body)
	body.position.x = 0.74 if large else -0.36
	var shade: MeshInstance3D = shop.blob(body,Vector2(11.3 if large else 8.8,4.0),Vector2(-body.position.x,0))
	shade.position.y -= PARK.y
	shutter = Node3D.new()
	wheels = []
	blinkers = []
	var red := "dc5034"
	var cream := "fff0c8"
	var ink := "313340"
	var vehicle: Node3D = shop.model("delivery_truck" if large else "delivery_van",body)
	door = vehicle.get_node("Door") as Node3D
	door.rotation.y = 0.0
	var glass := MeshInstance3D.new()
	var pane := BoxMesh.new()
	pane.size = Vector3(0.036,2.06,2.55)
	var tint := StandardMaterial3D.new()
	tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tint.albedo_color = Color(0.46,0.82,0.89,0.19)
	pane.material = tint
	glass.mesh = pane
	glass.position = Vector3(3.90,2.78,0)
	body.add_child(glass)
	for side in [-1,1]:
		block(body,Vector3(4.18,0.93,side*1.02),Vector3(0.056,0.128,0.32),"ffbb18")
		blinkers.append(body.get_child(-1))
		for x in ([-4.28,-2.94,2.84] if large else [-2.08,2.84]):
			var wheel: Node3D = shop.model("van_tire",body)
			wheel.position = Vector3(x,0.419,side*1.406)
			wheels.append(wheel)
	var cargo_x := -2.43 if large else -1.33
	block(body,Vector3(cargo_x,2.22,1.4),Vector3(4.72 if large else 2.52,2.27,0.07),"67422e")
	body.add_child(shutter)
	shutter.position = Vector3(cargo_x,2.22,1.55)
	if large: shutter.scale.x = 4.75/2.55
	for j in range(1,10):
		block(shutter,Vector3(0,1.14-j*0.228,0.046),Vector3(2.48,0.018,0.006),"d6b37f")
	block(shutter,Vector3.ZERO,Vector3(2.55,2.28,0.09),cream)
	block(shutter,Vector3(0,-0.85,0.05),Vector3(2.56,0.32,0.022),red)
	block(shutter,Vector3(0,0.15,0.06),Vector3(1.04/shutter.scale.x,0.78,0.05),"c17a44")
	block(shutter,Vector3(0,0.36,0.09),Vector3(0.2/shutter.scale.x,0.35,0.04),cream)
	block(shutter,Vector3(0,-0.49,0.09),Vector3(0.57/shutter.scale.x,0.09,0.06),ink)

func focus() -> Vector3:
	if stocker.active(): return stocker.person.actor.position
	if not running: return Vector3.ZERO
	if driving: return Vector3(clampf(van.position.x,-10,10),0,19.1)
	return driver.position

func enqueue() -> void:
	for id in sim.pending:
		if sim.pending[id].has("box_cell"):
			if not stocker.boxes.has(id): stocker.add_box(id)
			continue
		if waiting.has(id) or batch.has(id): continue
		waiting[id] = sim.pending[id]
	if not running and not waiting.is_empty():
		running = true
		run.call_deferred()

func _process(dt: float) -> void:
	if not running: return
	clock += dt
	for light in blinkers: light.visible = not driving and fmod(clock,0.8)<0.42

# 퇴근한 밤에는 출근 연출에서 게임 시간에 맞춰 한 걸음씩 진행한다.
var motion: Tween

func animate(seconds: float, action := Callable()) -> void:
	motion = create_tween()
	if action.is_valid(): motion.tween_method(action,0.0,1.0,seconds)
	else: motion.tween_interval(seconds)
	if sim.closed: motion.pause()
	await motion.finished
	motion = null

func pose(angle: float) -> void:
	for arm in shoulders: arm.rotation.x = angle

func _wait_road() -> void:
	if sim.closed: await animate(0.2)
	else: await get_tree().process_frame

func drive(x: float, arriving: bool) -> void:
	var bay: float = PARK.x
	if at_mart: bay = Lot.TRUCK if truck else Lot.VAN
	while shop.traffic and not Road.clear(shop,van,bay): await _wait_road()   # 움직이는 차를 먼저 보낸다
	driving = true
	ShopAudio.play("truck_in" if arriving else "truck_out")
	var start := van.position.x
	var back := 2.6 if not arriving and not at_mart and (sim.merchant.car.visible or sim.investor.car.visible or shop.post.truck.visible) else 0.0   # 앞에 차가 서 있으면 조금 후진했다가 나간다
	await animate(4.5 if arriving else (4.0 if back > 0.0 else 3.1),func(t):
		var u: float = 1.0-(1.0-t)**2 if arriving else t*t
		if at_mart:
			var distance := Lot.drive(van, Lot.TRUCK if truck else Lot.VAN, 1.0-t if arriving else t, arriving, false, van.scale.x)
			van.position.y += PARK.y * van.scale.x
			driver.position = _seat()
			driver.rotation.y = PI/2 + van.rotation.y
			for wheel in wheels: wheel.rotation.z = -distance / (0.60 * van.scale.x)
			if arriving and t < 0.05 and shop.traffic: shop.traffic.clear_for(van)
			return
		van.position.x = lerpf(start,x,u)
		if back > 0.0: van.position.x = start-back*smoothstep(0.0,0.25,t) if t < 0.25 else lerpf(start-back,x,((t-0.25)/0.75)**2)
		if not arriving:   # 앞에 다른 차가 서 있을 수 있어 늘 바깥 차선으로 나간다
			var out := smoothstep(start-back,-0.6,van.position.x) if back > 0.0 else smoothstep(start,1.0,van.position.x)
			if back > 0.0 and t < 0.25: out = 0.0
			van.position.z = PARK.z+4.1*out
			van.rotation.y = -0.22*sin(PI*out)
		driver.position = _seat()
		for wheel in wheels: wheel.rotation.z = -(van.position.x-start)/(0.60*van.scale.x)
		if arriving and t < 0.05 and shop.traffic: shop.traffic.clear_for(van)
	)
	driving = false

func _seat() -> Vector3:
	return van.position + van.basis * (body.position + SEAT)

func _beside_van(point: Vector3) -> Vector3:
	var offset := point
	if wheeled and point == LOAD:
		if at_mart: offset.x = shutter.position.x - cart.DECK.z/van.scale.x
		else: offset.z = 4.15   # 길가에서는 짐칸 문과 너구리 사이에 엘카가 들어갈 만큼
	var pos := van.position + van.basis * (body.position + offset)
	pos.y = 0
	return pos

func board(leaving: bool) -> void:
	while not at_mart and shop.traffic and shop.traffic.coming(van.global_position.x): await _wait_road()   # 도로 쪽에서 타고 내리니 오는 차를 먼저 보낸다
	await animate(0.35,func(t): door.rotation.y = smoothstep(0,1,t)*DOOR_OPEN)
	await animate(0.71,func(t):
		var u: float = smoothstep(0,1,t if leaving else 1.0-t)
		# 모자가 문틀을 완전히 지난 뒤 몸을 펴고 돌아선다.
		var outside := smoothstep(0.86,1.0,u)
		driver.position = _seat().lerp(_beside_van(STEP),u)
		driver.position -= van.basis*Vector3(DOOR_CLEAR*smoothstep(0,0.35,u)*(1.0-outside),0,0)
		driver.position.y = _seat().y*(1.0-smoothstep(0.68,1.0,u))
		driver.scale = Vector3.ONE*lerpf(0.8,1.0,outside)
		driver.rotation.y = lerpf(PI/2,0,outside) + van.rotation.y
		pose(lerpf(0.0,1.01,outside))
	)
	await animate(0.35,func(t): door.rotation.y = (1.0-smoothstep(0,1,t))*DOOR_OPEN)

func face(point: Vector3) -> void:
	var v := point-driver.position
	var yaw := driver.rotation.y
	await animate(0.24,func(t):
		driver.rotation.y = lerp_angle(yaw,atan2(v.x,v.z),smoothstep(0,1,t))
		if cart.visible: cart.push(driver,shoulders)
	)

func go(dest: Vector3, seconds := 0.0) -> void:
	var start := driver.position
	var d := dest-start
	if d.length()<0.01: return
	var yaw := driver.rotation.y
	var duration := seconds if seconds > 0 else d.length()/SPEED
	await animate(duration,func(t):
		var old := driver.position
		driver.position = start.lerp(dest,t)
		driver.rotation.y = lerp_angle(yaw,atan2(d.x,d.z),smoothstep(0,1,minf(1,t*duration/0.21)))
		walk.advance(old.distance_to(driver.position),get_process_delta_time())
		if cart.visible:
			cart.push(driver,shoulders)
		elif not carrying:
			shoulders[0].rotation.x = 1.01+0.28*cos(TAU*walk.phase)
			shoulders[1].rotation.x = 1.01-0.28*cos(TAU*walk.phase)
	)

func settle() -> void:
	await animate(0.16,func(_t):
		walk.advance(0.0,get_process_delta_time())
		if cart.visible: cart.push(driver,shoulders)
		else: pose(0.0 if carrying else 1.01)
	)

func cart_transfer(stowing: bool) -> void:
	var inside := body.to_global(Vector3(shutter.position.x,0.92,1.48))
	var outside := driver.position
	cart.rotation.y = driver.rotation.y
	cart.show()
	await animate(TRANSFER_TIME,func(t):
		var u := smoothstep(0,1,t if stowing else 1.0-t)
		cart.position = outside.lerp(inside-cart.basis*cart.DECK, u)
		cart.position.y += sin(PI*u)*0.32
		pose(1.01*u)
	)
	if stowing: cart.hide()
	else: cart.push(driver,shoulders)

func pickup() -> void:
	stage = "상자 꺼내는 중"
	if wheeled: await face(driver.position+Vector3.FORWARD)
	else: await face(body.to_global(Vector3(shutter.position.x,0,0)))
	if not cart.visible: await animate(SHUTTER_TIME,func(t): roll_up(smoothstep(0,1,t)))
	var origin := body.global_position + body.global_basis * Vector3(shutter.position.x,1.08,1.57)
	if wheeled:
		if not cart.visible: await cart_transfer(false)
		parcel.reparent(cart)
		parcel.rotation = Vector3.ZERO
	parcel.show()
	parcel.global_position = origin - parcel.global_basis*Vector3(0,0.794,0.964)
	var initial := parcel.position
	await animate(TRANSFER_TIME,func(t):
		if not wheeled: pose(1.01*(1-t))
		parcel.position = initial.lerp(cart.DECK-stocker.CENTER if wheeled else Vector3.ZERO,smoothstep(0,1,t))
	)
	carrying = true
	if not wheeled: await animate(SHUTTER_TIME,func(t): roll_up(1-smoothstep(0,1,t)))

func roll_up(amount: float) -> void:
	shutter.scale.y = 1.0-0.96*amount
	shutter.position.y = 2.22+1.14*(1-shutter.scale.y)

## 발주하고 배송차가 출발하기까지 기다리는 시간(게임 초)
## 차에 실을 물건은 준비 시작할 때 정해진다. 그 뒤에 더 시킨 건 이 차가 다녀간 다음 차로 따로 온다
var prep_time := 12.0
func run() -> void:
	while not waiting.is_empty():
		batch = waiting
		waiting = {}
		select_vehicle(sim.merchant.stage() >= 3)
		wheeled = sim.merchant.expanded or sim.merchant.mart
		stage = "준비 중"
		if prep_time > 0.0: await animate(prep_time)
		stage = "가게로 오는 중"
		at_mart = sim.merchant.mart
		van.rotation = Vector3.ZERO
		van.scale = Vector3.ONE * ((0.96 if truck else 0.92) if at_mart else 1.04)
		van.position = Vector3(-38,PARK.y*van.scale.x,PARK.z)
		van.show()
		driver.position = _seat()
		driver.scale = Vector3.ONE*0.8
		driver.rotation.y = PI/2
		pose(0)
		parcel.hide()
		driver.show()
		await drive(PARK.x,true)
		stage = "하차 중"
		await board(true)
		while not batch.is_empty():
			await unload()
		var to_door := (Lot.STOP-1.75*Lot.SIZE-Lot.AISLE) if at_mart else 2.55
		await go(_beside_van(STEP),to_door/SPEED)
		await settle()
		await face(driver.position+van.basis*Vector3.BACK)
		await board(false)
		stage = "출발"
		await drive(40,false)
		van.hide()
		driver.hide()
	stage = ""
	running = false

# 준비·주행·인계 시점은 기존 4.15 속도의 동선 기준으로 유지한다.
# 주차면에서 쌓는 자리까지의 시간을 새 동선과 수레 승하차에 나눠 쓴다.
func _aisle_seconds(spot: Vector3) -> float:
	var start := Vector3(Lot.VAN+2.59*Lot.SIZE,0,Lot.AISLE)
	return start.distance_to(spot+Vector3.BACK*1.18)/SPEED

func _cart_route(bend: Vector3, finish: Vector3, seconds: float) -> void:
	var first := driver.position.distance_to(bend)
	var split := first/(first+bend.distance_to(finish))
	await go(bend,seconds*split)
	await go(finish,seconds*(1.0-split))

func unload() -> void:
	var first_trip := driver.position.distance_to(_beside_van(STEP)) < 0.01
	var side_time := (Lot.STOP+1.25*Lot.SIZE-Lot.AISLE)/SPEED
	var pickup_time := (3.0*Lot.SIZE/SPEED if first_trip else side_time) if at_mart else (3.0 if first_trip else 5.55)/SPEED
	var walked := 1.42 if truck else pickup_time
	if not cart.visible or not at_mart:
		# 탑차의 긴 옆면은 수레를 밀 때보다 빠르게 걷는다.
		await go(_beside_van(LOAD),walked)
	await settle()
	var load_ids := batch.keys().slice(0,stocker.CART if wheeled else stocker.HANDS)
	var extra := []
	for i in range(1,load_ids.size()):
		var box: Node3D = parcel.duplicate()
		box.position = Vector3.UP*i*stocker.HEIGHT
		box.show()
		extra.append(box)
	for box in extra: parcel.add_child(box)
	await pickup()
	stage = "매장으로 이동 중"
	if not at_mart:
		await go(CORNER,5.55/SPEED)
		await go(CURB,4.29/SPEED)
		await go(Vector3(2.55,0,16.09),0.89/SPEED)
	elif not wheeled:
		await go(Vector3(driver.position.x,0,Lot.AISLE),side_time)
	var spot: Vector3 = stocker.pile_position()
	var stand := spot+Vector3.BACK*1.18
	var aisle_time := _aisle_seconds(spot) if at_mart else stand.distance_to(Vector3(2.55,0,16.51))/SPEED
	var bend := Vector3(driver.position.x,0,CART_AISLE)
	if wheeled and not at_mart:
		await go(Vector3(spot.x,0,16.09))
		await go(Vector3(spot.x,0,13.92))
	elif wheeled:
		var travel := side_time+aisle_time
		if first_trip:
			travel += pickup_time-walked + SHUTTER_TIME-TRANSFER_TIME
		else:
			travel += 2*SHUTTER_TIME
		await _cart_route(bend,Vector3(spot.x,0,13.92),travel)
	else:
		await go(stand,aisle_time)
	await settle()
	await face(spot)
	var start := parcel.global_position
	await animate(0.35,func(t):
		parcel.global_position = start.lerp(spot-parcel.global_basis*stocker.CENTER,smoothstep(0,1,t))
		if not wheeled: pose(0.65*t)
	)
	parcel.hide()
	if wheeled:
		parcel.reparent(walk.torso,false)
		parcel.rotation = Vector3.ZERO
	parcel.position = Vector3.ZERO
	carrying = false
	for box in extra:
		parcel.remove_child(box)
		box.free()
	for id in load_ids:
		batch.erase(id)
		sim.pending[id].box_cell = sim.DOOR
		stocker.add_box(id)
	sim._save_stock()
	sim._refresh_ui()
	stage = "배송 완료 · 복귀 중"
	if wheeled and at_mart:
		var dock := _beside_van(LOAD)-Vector3.BACK*cart.DECK.z*2
		if batch.is_empty():
			await _cart_route(bend,dock,aisle_time-TRANSFER_TIME-SHUTTER_TIME)
			cart.release(shoulders)
			await cart_transfer(true)
			await animate(SHUTTER_TIME,func(t): roll_up(1-smoothstep(0,1,t)))
		else:
			await _cart_route(bend,dock,aisle_time+side_time-TURN_TIME)
			# 수레와 기사가 함께 돌아 옆 칸을 침범하지 않는다.
			await animate(TURN_TIME,func(t):
				var old := driver.position
				driver.position = dock+Vector3(-0.79*sin(PI*t),0,cart.DECK.z*(1-cos(PI*t)))
				driver.rotation.y = PI*t
				walk.advance(old.distance_to(driver.position),get_process_delta_time())
				cart.push(driver,shoulders)
			)
	elif at_mart:
		await go(Vector3(_beside_van(LOAD).x,0,Lot.AISLE),aisle_time)
	else:
		await go(Vector3(2.55,0,16.09),aisle_time)
		await go(CURB,0.89/SPEED)
		await go(CORNER,4.29/SPEED)
		if wheeled and batch.is_empty():
			await go(_beside_van(LOAD))
			await face(driver.position+Vector3.FORWARD)
			cart.release(shoulders)
			await cart_transfer(true)
			await animate(SHUTTER_TIME,func(t): roll_up(1-smoothstep(0,1,t)))
