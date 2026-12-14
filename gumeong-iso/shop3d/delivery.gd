extends Node3D

const PARK := Vector3(-1.75,0.18,19.1)
const SEAT := Vector3(1.72,0.59,0)
const STEP := Vector3(0,0,21.69)
const LOAD := Vector3(-3,0,21.69)
const CORNER := Vector3(2.55,0,21.69)
const CURB := Vector3(2.55,0,17.4)
var shop
var sim
var driver: Node3D
var parcel: Node3D
var walk
var van := Node3D.new()
var door := Node3D.new()
var shutter := Node3D.new()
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
	build_van()
	shop.weather_fx.lighting.add_headlights(van,["fff7dc"],["fd3029"])
	add_child(stocker)
	stocker.setup(self)

func block(p: Node, at: Vector3, size: Vector3, color: String) -> void:
	shop.block(p,at,size,color)

func build_van() -> void:
	var red := "dc5034"
	var cream := "fff0c8"
	var ink := "313340"
	shop.model("delivery_van",van)
	var glass := MeshInstance3D.new()
	var pane := BoxMesh.new()
	pane.size = Vector3(0.036,1.64,2.55)
	var tint := StandardMaterial3D.new()
	tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tint.albedo_color = Color(0.46,0.82,0.89,0.19)
	pane.material = tint
	glass.mesh = pane
	glass.position = Vector3(3.18,2.57,0)
	van.add_child(glass)
	for side in [-1,1]:
		block(van,Vector3(3.46,0.93,side*1.02),Vector3(0.056,0.128,0.32),"ffbb18")
		blinkers.append(van.get_child(-1))
		for x in [-2.08,2.12]:
			var wheel: Node3D = shop.model("van_tire",van)
			wheel.position = Vector3(x,0.419,side*1.406)
			wheels.append(wheel)
	van.add_child(door)
	door.position = Vector3(3.05,1.31,1.41)
	block(door,Vector3(-1.18,0.04,0),Vector3(2.34,0.92,0.13),red)
	block(door,Vector3(-1.92,0.21,0.08),Vector3(0.44,0.091,0.075),ink)
	block(van,Vector3(-1.33,2.13,1.4),Vector3(2.52,2.45,0.07),"67422e")
	van.add_child(shutter)
	shutter.position = Vector3(-1.33,2.13,1.55)
	for j in range(1,10):
		block(shutter,Vector3(0,1.23-j*0.246,0.046),Vector3(2.48,0.018,0.006),"d6b37f")
	block(shutter,Vector3.ZERO,Vector3(2.55,2.46,0.09),cream)
	block(shutter,Vector3(0,-0.85,0.05),Vector3(2.56,0.32,0.022),red)
	block(shutter,Vector3(0,0.15,0.06),Vector3(1.04,0.78,0.05),"c17a44")
	block(shutter,Vector3(0,0.36,0.09),Vector3(0.2,0.35,0.04),cream)
	block(shutter,Vector3(0,-0.49,0.09),Vector3(0.57,0.09,0.06),ink)

func focus() -> Vector3:
	if stocker.active(): return stocker.person.actor.position
	if not running: return Vector3.ZERO
	if driving: return Vector3(clampf(van.position.x,-10,10),0,19.1)
	return driver.position

func status(id: String) -> String:
	if stocker.boxes.has(id): return "진열" if stocker.id==id else "도착"
	if batch.has(id): return "배송"
	return "대기" if not batch.is_empty() else "출발"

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

func animate(seconds: float, action: Callable) -> void:
	var tw := create_tween()
	tw.tween_method(action,0.0,1.0,seconds)
	await tw.finished

func pose(angle: float) -> void:
	for arm in shoulders: arm.rotation.x = angle

func drive(x: float, arriving: bool) -> void:
	driving = true
	ShopAudio.play("truck_in" if arriving else "truck_out")
	var start := van.position.x
	await animate(4.5 if arriving else 3.1,func(t):
		var u: float = 1.0-(1.0-t)**2 if arriving else t*t
		van.position.x = lerpf(start,x,u)
		if not arriving and sim.merchant.car.visible:
			van.position.z = PARK.z+4.1*smoothstep(start,1.0,van.position.x)
		driver.position = van.position+SEAT
		for wheel in wheels: wheel.rotation.z = -(van.position.x-start)/0.60
	)
	driving = false

func board(leaving: bool) -> void:
	await animate(0.35,func(t): door.rotation.y = smoothstep(0,1,t)*1.38)
	await animate(0.71,func(t):
		var u: float = smoothstep(0,1,t if leaving else 1.0-t)
		driver.position = (PARK+SEAT).lerp(STEP,u)+Vector3.UP*sin(u*PI)*0.53
		driver.scale = Vector3.ONE*lerpf(0.8,1.0,u)
		driver.rotation.y = lerpf(PI/2,0,u)
		pose(lerpf(0.0,1.01,u))
	)
	await animate(0.35,func(t): door.rotation.y = (1.0-smoothstep(0,1,t))*1.38)

func face(point: Vector3) -> void:
	var v := point-driver.position
	var yaw := driver.rotation.y
	await animate(0.24,func(t): driver.rotation.y = lerp_angle(yaw,atan2(v.x,v.z),smoothstep(0,1,t)))

func go(dest: Vector3) -> void:
	var start := driver.position
	var d := dest-start
	if d.length()<0.01: return
	var yaw := driver.rotation.y
	var duration := d.length()/4.15
	await animate(duration,func(t):
		var old := driver.position
		driver.position = start.lerp(dest,t)
		driver.rotation.y = lerp_angle(yaw,atan2(d.x,d.z),smoothstep(0,1,minf(1,t*duration/0.21)))
		walk.advance(old.distance_to(driver.position),get_process_delta_time())
		if not carrying:
			shoulders[0].rotation.x = 1.01+0.28*cos(TAU*walk.phase)
			shoulders[1].rotation.x = 1.01-0.28*cos(TAU*walk.phase)
	)

func settle() -> void:
	await animate(0.16,func(_t):
		walk.advance(0.0,get_process_delta_time())
		pose(0.0 if carrying else 1.01)
	)

func pickup() -> void:
	stage = "상자 꺼내는 중"
	await face(PARK+Vector3(-1.33,0,0))
	await animate(0.42,func(t): roll_up(smoothstep(0,1,t)))
	var origin := PARK + Vector3(-1.33,1.08,1.57)
	parcel.show()
	parcel.global_position = origin - parcel.global_basis*Vector3(0,0.794,0.964)
	var initial := parcel.position
	await animate(0.47,func(t):
		pose(1.01*(1-t))
		parcel.position = initial.lerp(Vector3.ZERO,smoothstep(0,1,t))
	)
	carrying = true
	await animate(0.42,func(t): roll_up(1-smoothstep(0,1,t)))

func roll_up(amount: float) -> void:
	shutter.scale.y = 1.0-0.96*amount
	shutter.position.y = 2.13+1.23*(1-shutter.scale.y)

func run() -> void:
	while not waiting.is_empty():
		stage = "가게로 오는 중"
		van.position = Vector3(-38,PARK.y,PARK.z)
		van.show()
		driver.position = van.position+SEAT
		driver.scale = Vector3.ONE*0.8
		driver.rotation.y = PI/2
		pose(0)
		parcel.hide()
		driver.show()
		await drive(PARK.x,true)
		batch = waiting
		waiting = {}
		stage = "하차 중"
		await board(true)
		while not batch.is_empty():
			await unload()
		await go(STEP)
		await settle()
		await face(STEP+Vector3.BACK)
		await board(false)
		stage = "출발"
		await drive(40,false)
		van.hide()
		driver.hide()
	stage = ""
	running = false

func unload() -> void:
	await go(LOAD)
	await settle()
	var load_ids := batch.keys().slice(0,3)
	var extra := []
	for i in range(1,load_ids.size()):
		var box: Node3D = parcel.duplicate()
		box.position = Vector3.UP*i*stocker.HEIGHT
		box.show()
		extra.append(box)
	for box in extra: parcel.add_child(box)
	await pickup()
	stage = "매장으로 이동 중"
	await go(CORNER)
	await go(CURB)
	await go(Vector3(2.55,0,16.51))
	var spot: Vector3 = stocker.pile_position()
	await go(spot+Vector3.BACK*1.18)
	await settle()
	await face(spot)
	var start := parcel.global_position
	await animate(0.35,func(t):
		parcel.global_position = start.lerp(spot-parcel.global_basis*stocker.CENTER,smoothstep(0,1,t))
		pose(0.65*t)
	)
	parcel.hide()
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
	await go(Vector3(2.55,0,16.51))
	await go(CURB)
	await go(CORNER)
