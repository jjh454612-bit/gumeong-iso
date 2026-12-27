extends Node3D

# Parcel is authored in the courier's body coordinates.
const CENTER := Vector3(0,0.462,0.964)
const HEIGHT := 0.68
var delivery
var shop
var sim
var boxes := {}
var person := {}
var worker := {}
var id := ""        # 지금 풀 상자 (나르는 것 가운데 맨 위)
var cargo: Array = []  # 한 번에 나르는 상자들. 먼저 온 것부터 (대표님 2026-12-24)
var cart: Node3D    # 편의점부터 쓰는 엘카. 뒤에 끌고 다닌다
var out := 0.0      # 엘카가 나와 있는 정도 (0이면 치워 둠)
var tail := Vector3.ZERO   # 엘카 짐칸 자리
var left_at := NOWHERE     # 짐을 실은 채 세워 둔 칸 (사장님이 계산하러 갔을 때)
var origins := {}
const NOWHERE := Vector2i(-99,-99)
const HANDS := 3
const CART := 4
var phase := ""
var plan := {}
var product: Node3D
var timer := 0.0
var origin := Vector3.ZERO
var cleaner   # 테이블 쓰레기를 치우는 일 (trash.gd)

func setup(source) -> void:
	delivery = source
	shop = source.shop
	sim = source.sim

func rolling() -> bool:
	return cart != null and sim.merchant.expanded

func most() -> int: return CART if rolling() else HANDS

## 엘카를 쉬게 두는 자리: 문 옆, 상자 더미 반대쪽
func rest_spot() -> Vector3:
	return Vector3(2*sim.door_x()-pile_position(0).x,0,11.38)

func rest_cart() -> void:
	left_at = NOWHERE
	if cart == null: return
	tail = rest_spot()
	cart.place(tail+Vector3.LEFT*cart.DECK.z,tail)

## 엘카 짐칸은 걸어온 길을 그대로 따라온다 (진열대를 뚫지 않게 앞에서 밀지 않고 뒤로 끈다)
func pull_cart() -> void:
	var at: Vector3 = person.actor.position
	var d := tail-at
	if d.length()>4.0 or d.length()<0.1: d = -person.actor.basis.z   # 층을 옮긴 직후
	tail = at+d.normalized()*cart.DECK.z
	cart.place(at,tail)

func active() -> bool:
	return not person.is_empty()

func owner_out() -> bool:
	return active() and worker.is_empty()

func mine(p: Dictionary) -> bool:
	return is_same(worker,p)

# 진열이나 청소로 자리를 비웠는지
func owner_away() -> bool:
	return owner_out() or (cleaner != null and cleaner.owner_out())

func assigned(p: Dictionary) -> bool:
	return mine(p) or (cleaner != null and cleaner.mine(p))

func pile_position(index := -1) -> Vector3:
	if index<0:
		index = 0
		for key in boxes:
			if sim.pending[key].box_cell==sim.DOOR and not held(key): index += 1
	var side := 1
	for f in sim.furniture:
		if f.cell==sim.DOOR+Vector2i.RIGHT: side = -1
	return Vector3(sim.door_x()+side*(2.24+1.34*(index/4)),HEIGHT*(index%4),11.38)

func held(key: String) -> bool:
	return key in cargo and phase in ["lift","carry","fill","drop"]

func add_box(key: String) -> void:
	var box := Node3D.new()
	add_child(box)
	var mesh: Node3D = delivery.parcel.duplicate()
	box.add_child(mesh)
	mesh.position = -CENTER
	mesh.show()
	boxes[key] = box
	var cell: Vector2i = sim.pending[key].box_cell
	if not sim.astar.is_in_boundsv(cell) or sim.astar.is_point_solid(cell) or sim._path(sim.DOOR,cell).is_empty():
		sim.pending[key].box_cell = sim.DOOR
	stack()

func stack() -> void:
	var i := 0
	var piled := {}
	for key in boxes:
		if held(key): continue
		var cell: Vector2i = sim.pending[key].box_cell
		if cell==sim.DOOR:
			boxes[key].position = pile_position(i)
			i += 1
		else:
			var n: int = piled.get(cell,0)
			piled[cell] = n+1
			if rolling() and cell==left_at:
				boxes[key].transform = cart.slot(n)
				continue
			boxes[key].position = shop.cell_position(cell)+Vector3(0.81,HEIGHT*n,0)
		boxes[key].rotation = Vector3.ZERO
		boxes[key].scale = Vector3.ONE

func desk_cell() -> Vector2i:
	if worker.is_empty(): return sim._owner_cell()
	var desks: Array = sim.staff.desks()
	var i: int = sim.staff.workers.find(worker)+1
	if i>=desks.size(): return sim.DOOR
	return desks[i].cell-sim._ffront(desks[i])

# 직원은 납품용 통로로 층을 전환하고 각 층의 도착 지점에서부터 걷는다.
func work_on(level: int) -> void:
	if person.get("work_floor",1)==level: return
	person.work_floor=level
	person.cell=sim.DOOR
	var link: Dictionary=sim.transit.link(sim,level-1)
	if not link.is_empty(): person.cell=sim.landing(link,level)
	person.actor.position=shop.cell_position(person.cell)+Vector3.UP*6.81*(level-1)
	person.path=[]

func route(goal: Vector2i, next: String) -> void:
	if next!="carry": work_on(1)
	# Cashier squares stay closed to customers outside this synchronous query.
	var desk := desk_cell()
	var closed: bool = sim.astar.is_point_solid(desk)
	if closed: sim.astar.set_point_solid(desk,false)
	var cells: Array = sim._path(person.cell,goal)
	if cells.is_empty():
		# Legacy layouts can enclose a cashier on every side.
		var desks: Array = sim.staff.desks()
		var mine: int = 0 if worker.is_empty() else sim.staff.workers.find(worker)+1
		if mine < desks.size():   # 발주 담당 알바는 자기 계산대가 없다
			var counter = sim._counter() if worker.is_empty() else desks[mine]
			sim.astar.set_point_solid(counter.cell,false)
			cells = sim._path(person.cell,goal)
			sim.astar.set_point_solid(counter.cell,true)
	if closed: sim.astar.set_point_solid(desk,true)
	person.path = cells
	phase = next

## 배치를 바꾼 뒤: 막힌 자리의 상자는 입구로, 들고 있던 상자는 내려놓고 처음부터 다시 진열
func _reachable(cell: Vector2i) -> bool:
	return sim.astar.is_in_boundsv(cell) and not sim.astar.is_point_solid(cell) and not sim._path(sim.DOOR,cell).is_empty()

func after_edit() -> void:
	cleaner.after_edit()
	if active():
		if not _reachable(person.cell): person.cell = sim.DOOR
		if held(id):
			var c := nearest_cell()
			for key in cargo: sim.pending[key].box_cell = c if _reachable(c) else sim.DOOR
			sim.pending[id].progress = 0.0
		clear_plan()
		rest_cart()
		# 배치 변경으로 사라진 알바는 새로 생성된 뒤 남은 상자를 다시 맡는다.
		if not worker.is_empty() and not is_same(sim.staff.view.actors.get(worker.title),person):
			release()
		else:
			go_home()
	else: rest_cart()
	for key in boxes:
		if not held(key) and not _reachable(sim.pending[key].box_cell): sim.pending[key].box_cell = sim.DOOR
	stack()
	sim._save_stock()

func start() -> void:
	var staff = sim.staff
	if staff.workers.all(staff.away):   # 알바가 없거나 다 퇴근했으면 사장님이
		if not sim.checkout.is_empty() or cleaner.owner_out(): return
		person = {"actor":shop.clerk,"cell":sim._owner_cell(),"path":[]}
	else:
		var desks: Array = staff.desks()
		for i in staff.workers.size():
			var p: Dictionary = staff.workers[i]
			if staff.away(p) or cleaner.mine(p) or not staff.view.actors.has(p.title): continue
			if i+1<desks.size() and sim.customers.any(func(c): return is_same(c.get("register"),desks[i+1])): continue
			if worker.is_empty() or p.stats[3]>worker.stats[3]: worker = p
		if worker.is_empty(): return
		person = staff.view.actors[worker.title]
		var index: int=staff.workers.find(worker)+1
		if index<desks.size(): person.work_floor=desks[index].get("floor",1)
	choose()

## 다음에 나를 상자들: 나르다 만 것이 먼저, 그다음은 먼저 온 순서. 같은 자리에 있는 것을 한꺼번에
func choose() -> void:
	var at: Vector2i = sim.DOOR
	for key in boxes:
		if sim.pending[key].box_cell!=sim.DOOR:
			at = sim.pending[key].box_cell
			break
	cargo = boxes.keys().filter(func(key): return sim.pending[key].box_cell==at).slice(0,most())
	id = cargo[0]
	route(at,"fetch")

func release() -> void:
	person = {}
	worker = {}
	id = ""
	cargo = []
	phase = ""

func go_home() -> void:
	id = ""
	cargo = []
	if rolling() and left_at==NOWHERE and not boxes.is_empty(): rest_cart()
	if not worker.is_empty() and desk_cell()==sim.DOOR:
		person.path = []
		release()
	else:
		route(desk_cell(),"return")

func clear_plan() -> void:
	if is_instance_valid(product): product.queue_free()
	product = null
	if not plan.is_empty():
		plan.fixture.restocking = false
		plan.fixture.erase("loading")
		plan = {}

# 채우는 중에 강화로 칸이 늘면 번호만 옮긴다. 채우는 개수는 발주한 그대로 (대표님 2026-12-23)
func widened(f: Dictionary, old_width: int) -> void:
	if plan.is_empty() or not is_same(plan.fixture,f) or old_width<=0 or f.width==old_width: return
	plan.start = plan.start/old_width*f.width
	for entry in plan.entries: entry[1] = entry[1]/old_width*f.width+entry[1]%old_width

func dismiss(p: Dictionary) -> void:
	cleaner.dismiss(p)
	if not mine(p): return
	if held(id):
		for key in cargo: sim.pending[key].box_cell = nearest_cell()
		clear_plan()
		sim._save_stock()
	rest_cart()
	release()
	stack()

func section() -> void:
	clear_plan()
	plan = sim.next_section(id,sim.pending[id].remaining)
	if plan.is_empty():
		finish_box()
		return
	plan.fixture.loading = plan.start
	var level: int=plan.fixture.get("floor",1)
	work_on(level)
	sim.astar=sim.grids[level]
	if level>1:
		person.path=sim._path(person.cell,sim._stand_cell(plan.fixture)).slice(1)
		phase="carry"
	else: route(sim._stand_cell(plan.fixture),"carry")
	sim.astar=sim.grids[1]

func finish_box() -> void:
	clear_plan()
	boxes[id].queue_free()
	boxes.erase(id)
	sim._receive(id)
	cargo.pop_front()
	if not cargo.is_empty():   # 실은 것 가운데 다음 상자
		id = cargo[0]
		section()
	elif not boxes.is_empty(): choose()
	else: go_home()

func face(target: Vector3, dt: float) -> void:
	var actor: Node3D = person.actor
	var d := target-actor.position
	actor.rotation.y = lerp_angle(actor.rotation.y,atan2(d.x,d.z),1-exp(-16*dt))

func hold_box(lift := 0.0) -> void:
	var actor: Node3D = person.actor
	var walk = actor.get_node("Walk")
	if rolling():
		var filling := phase=="fill"
		for arm in walk.arms: arm.rotation.x = -1.25-lift*0.35 if filling else 0.62   # 끌 때는 손을 뒤로
		if not filling: pull_cart()
		for i in cargo.size(): boxes[cargo[i]].transform = cart.slot(cargo.size()-1-i)
		return
	for arm in walk.arms: arm.rotation.x = -1.25-lift*0.35
	for i in cargo.size():
		var box: Node3D = boxes[cargo[i]]
		box.transform = walk.torso.global_transform
		box.position = walk.torso.to_global(Vector3(0,-0.12+lift*0.13+HEIGHT*(cargo.size()-1-i),0.95))

func fill(dt: float) -> void:
	var f: Dictionary = plan.fixture
	face(f.model.position,dt)
	if f.model.visible and f.has("doors") and f.openness<0.65: return
	var j: int = plan.entries[0][1]
	var index: int = shop.product_index(f,j)
	if f.goods[index] == null: shop.ensure_cold_item(f,index)
	if not product: product = shop.model(id)
	product.visible=f.model.visible
	var order: Dictionary = sim.pending[id]
	var factor: float = 1.0 if worker.is_empty() else sim.staff.fill_factor(worker)
	var t := minf(1,order.get("progress",0.0)+dt/(0.34*factor))
	order.progress = t
	hold_box(sin(PI*t))
	var start: Vector3 = boxes[id].position+Vector3.UP*0.6
	product.position = start.lerp(f.goods[index].global_position,t)+Vector3.UP*sin(PI*t)*0.72
	product.rotation.y = f.model.rotation.y
	if t<1: return
	product.queue_free()
	product = null
	order.progress = 0.0
	f.slots[j] = id
	f.goods[index].show()
	order.remaining -= 1
	plan.entries.pop_front()
	if order.remaining==0:
		finish_box()
		return
	sim._refresh_ui()
	sim._save_stock()
	if plan.entries.is_empty(): section()

func nearest_cell() -> Vector2i:
	if person.get("work_floor",1)>1: return sim.DOOR
	var p: Vector3 = person.actor.position
	var cell: Vector2i = Vector2i(roundi(p.x/shop.CELL),roundi(p.z/shop.CELL))+shop.CENTER
	if sim.astar.is_in_boundsv(cell) and not sim.astar.is_point_solid(cell): return cell
	return person.cell

const LIFT := 0.38
var swing := Vector3.INF

func remember() -> void:
	origins.clear()
	for key in cargo: origins[key] = boxes[key].position

## 빈 엘카를 끌고 다음 짐을 가지러 가는 중
func towing() -> bool:
	return rolling() and left_at==NOWHERE and tail.distance_to(rest_spot())>0.01

func _process(dt: float) -> void:
	if cart:
		# 옮길 상자가 있을 때만 꺼내 쓰고, 다 옮기면 치운다 (대표님 2026-12-24: 왜 저기 있는지 모르겠음)
		var needed := rolling() and not boxes.is_empty()
		if needed and out==0.0 and left_at==NOWHERE: rest_cart()
		out = move_toward(out,float(needed),dt*5)
		cart.scale = Vector3.ONE*maxf(out,0.01)
		cart.visible = out>0.0 and not sim.edit_mode and sim.current_floor==(person.get("work_floor",1) if active() else 1)
	if sim.edit_mode: return
	if not active():
		for key in boxes: boxes[key].visible=sim.current_floor==1
		if not boxes.is_empty(): start()
		return
	for key in boxes:
		boxes[key].visible=sim.current_floor==(person.get("work_floor",1) if held(key) else 1)
	if owner_out() and (not sim.checkout.is_empty() or not sim.staff.workers.all(sim.staff.away)):
		if phase=="fetch":
			go_home()
		elif phase in ["lift","carry","fill"]:
			clear_plan()
			remember()
			timer = 0.0
			phase = "drop"
			person.path = []
			person.cell = nearest_cell()
			work_on(1)
	sim.staff.view.move(person,dt)
	match phase:
		"return":
			if person.path.is_empty(): release()
		"fetch":
			if towing(): pull_cart()
			if person.path.is_empty():
				remember()
				origin = boxes[id].position
				swing = tail if rolling() and left_at==NOWHERE and person.cell==sim.DOOR else Vector3.INF
				left_at = NOWHERE
				phase = "lift"
				timer = 0.0
		"lift":
			timer += dt
			var t := smoothstep(0,LIFT,timer)
			face(origin,dt)
			if swing!=Vector3.INF:   # 엘카를 문밖 쪽으로 돌려 놓고 싣는다
				var at: Vector3 = person.actor.position
				var from := swing-at
				var angle := lerp_angle(atan2(from.x,from.z),0.0,t)
				tail = at+Vector3(sin(angle),0,cos(angle))*lerpf(from.length(),cart.DECK.z,t)
			hold_box()
			for key in cargo: boxes[key].position = origins[key].lerp(boxes[key].position,t)
			if timer>=LIFT:
				stack()
				section()
		"carry":
			for key in cargo: sim.pending[key].box_cell = nearest_cell()
			hold_box()
			if person.path.is_empty():
				phase = "fill"
				plan.fixture.restocking = true
		"fill":
			hold_box()
			fill(dt)
		"drop":
			timer += dt
			var cell: Vector2i = person.cell
			if rolling():   # 엘카째 세워 두고 계산하러 간다
				left_at = cell
				timer = 0.23
			else:
				var foot: Vector3 = pile_position() if cell==sim.DOOR else shop.cell_position(cell)+Vector3.RIGHT*0.81
				for i in cargo.size():
					boxes[cargo[i]].position = origins[cargo[i]].lerp(foot+Vector3.UP*HEIGHT*i,smoothstep(0,0.23,timer))
			if timer>=0.23:
				for key in cargo: sim.pending[key].box_cell = cell
				go_home()
				stack()
				sim._save_stock()
