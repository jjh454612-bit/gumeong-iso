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
var id := ""
var phase := ""
var plan := {}
var product: Node3D
var timer := 0.0
var origin := Vector3.ZERO

func setup(source) -> void:
	delivery = source
	shop = source.shop
	sim = source.sim

func active() -> bool:
	return not person.is_empty()

func owner_away() -> bool:
	return active() and worker.is_empty()

func assigned(p: Dictionary) -> bool:
	return is_same(worker,p)

func pile_position(index := -1) -> Vector3:
	if index<0:
		index = 0
		for key in boxes:
			if sim.pending[key].box_cell==sim.DOOR and not held(key): index += 1
	var side := 1
	for f in sim.furniture:
		if f.cell==sim.DOOR+Vector2i.RIGHT: side = -1
	return Vector3(side*(2.24+1.34*(index/4)),HEIGHT*(index%4),11.38)

func held(key: String) -> bool:
	return key==id and phase in ["lift","carry","fill","drop"]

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
	for key in boxes:
		if held(key): continue
		var cell: Vector2i = sim.pending[key].box_cell
		if cell==sim.DOOR:
			boxes[key].position = pile_position(i)
			i += 1
		else:
			boxes[key].position = shop.cell_position(cell)+Vector3.RIGHT*0.81
		boxes[key].rotation = Vector3.ZERO
		boxes[key].scale = Vector3.ONE

func desk_cell() -> Vector2i:
	if worker.is_empty(): return sim._owner_cell()
	var desks: Array = sim.staff.desks()
	var i: int = sim.staff.workers.find(worker)+1
	if i>=desks.size(): return sim.DOOR
	return desks[i].cell-sim._ffront(desks[i])

func route(goal: Vector2i, next: String) -> void:
	# Cashier squares stay closed to customers outside this synchronous query.
	var desk := desk_cell()
	var closed: bool = sim.astar.is_point_solid(desk)
	if closed: sim.astar.set_point_solid(desk,false)
	var cells: Array = sim._path(person.cell,goal)
	if cells.is_empty():
		# Legacy layouts can enclose a cashier on every side.
		var counter = sim._counter() if worker.is_empty() else sim.staff.desks()[sim.staff.workers.find(worker)+1]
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
	if active():
		if not _reachable(person.cell): person.cell = sim.DOOR
		if held(id):
			var c := nearest_cell()
			sim.pending[id].box_cell = c if _reachable(c) else sim.DOOR
			sim.pending[id].progress = 0.0
		clear_plan()
		go_home()
	for key in boxes:
		if not held(key) and not _reachable(sim.pending[key].box_cell): sim.pending[key].box_cell = sim.DOOR
	stack()
	sim._save_stock()

func start() -> void:
	var staff = sim.staff
	if staff.workers.is_empty():
		if not sim.checkout.is_empty(): return
		person = {"actor":shop.clerk,"cell":sim._owner_cell(),"path":[]}
	else:
		var desks: Array = staff.desks()
		for i in staff.workers.size():
			var p: Dictionary = staff.workers[i]
			if p.get("returning",false) or not staff.view.actors.has(p.title): continue
			if i+1<desks.size() and sim.customers.any(func(c): return is_same(c.get("register"),desks[i+1])): continue
			if worker.is_empty() or p.stats[3]>worker.stats[3]: worker = p
		if worker.is_empty(): return
		person = staff.view.actors[worker.title]
	# Resume interrupted work before taking the top parcel.
	id = boxes.keys().back()
	for key in boxes:
		if sim.pending[key].box_cell!=sim.DOOR:
			id = key
			break
	route(sim.pending[id].box_cell,"fetch")

func release() -> void:
	person = {}
	worker = {}
	id = ""
	phase = ""

func go_home() -> void:
	id = ""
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

func dismiss(p: Dictionary) -> void:
	if not assigned(p): return
	if held(id):
		sim.pending[id].box_cell = nearest_cell()
		clear_plan()
		sim._save_stock()
	release()
	stack()

func section() -> void:
	clear_plan()
	plan = sim.next_section(id,sim.pending[id].remaining)
	if plan.is_empty():
		finish_box()
		return
	plan.fixture.loading = plan.start
	route(sim._stand_cell(plan.fixture),"carry")

func finish_box() -> void:
	clear_plan()
	boxes[id].queue_free()
	boxes.erase(id)
	sim._receive(id)
	if boxes.is_empty(): go_home()
	else:
		id = boxes.keys().back()
		route(sim.pending[id].box_cell,"fetch")

func face(target: Vector3, dt: float) -> void:
	var actor: Node3D = person.actor
	var d := target-actor.position
	actor.rotation.y = lerp_angle(actor.rotation.y,atan2(d.x,d.z),1-exp(-16*dt))

func hold_box(lift := 0.0) -> void:
	var actor: Node3D = person.actor
	var walk = actor.get_node("Walk")
	for arm in walk.arms: arm.rotation.x = -1.25-lift*0.35
	var box: Node3D = boxes[id]
	box.transform = walk.torso.global_transform
	box.position = walk.torso.to_global(Vector3(0,-0.12+lift*0.13,0.95))

func fill(dt: float) -> void:
	var f: Dictionary = plan.fixture
	face(f.model.position,dt)
	if f.has("doors") and f.openness<0.65: return
	var j: int = plan.entries[0][1]
	var index: int = shop.product_index(f,j)
	if f.goods[index] == null: shop.ensure_cold_item(f,index)
	if not product: product = shop.model(id)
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
	var p: Vector3 = person.actor.position
	var cell: Vector2i = Vector2i(roundi(p.x/shop.CELL),roundi(p.z/shop.CELL))+shop.CENTER
	if sim.astar.is_in_boundsv(cell) and not sim.astar.is_point_solid(cell): return cell
	return person.cell

func _process(dt: float) -> void:
	if sim.edit_mode: return
	if not active():
		if not boxes.is_empty(): start()
		return
	if owner_away() and (not sim.checkout.is_empty() or not sim.staff.workers.is_empty()):
		if phase=="fetch":
			go_home()
		elif phase in ["lift","carry","fill"]:
			clear_plan()
			origin = boxes[id].position
			timer = 0.0
			phase = "drop"
			person.path = []
			person.cell = nearest_cell()
	sim.staff.view.move(person,dt)
	match phase:
		"return":
			if person.path.is_empty(): release()
		"fetch":
			if person.path.is_empty():
				origin = boxes[id].position
				phase = "lift"
				timer = 0.0
		"lift":
			timer += dt
			face(origin,dt)
			hold_box()
			boxes[id].position = origin.lerp(boxes[id].position,smoothstep(0,0.38,timer))
			if timer>=0.38:
				stack()
				section()
		"carry":
			sim.pending[id].box_cell = nearest_cell()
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
			var dest: Vector3 = pile_position() if cell==sim.DOOR else shop.cell_position(cell)+Vector3.RIGHT*0.81
			boxes[id].position = origin.lerp(dest,smoothstep(0,0.23,timer))
			if timer>=0.23:
				sim.pending[id].box_cell = cell
				go_home()
				stack()
				sim._save_stock()
