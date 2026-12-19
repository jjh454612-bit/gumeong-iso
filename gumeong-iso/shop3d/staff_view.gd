extends Node

const Variants = preload("res://shop3d/guest_variants.gd")
const Walk = preload("res://shop3d/walk.gd")
var staff
var sim
var shop
var actors := {}
var leaving := []
var checkpoint := 0.0
var overlay := Control.new()

func setup(owner_ui) -> void:
	staff = owner_ui
	sim = staff.sim
	shop = staff.shop
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	staff.get_parent().add_child(overlay)
	staff.get_parent().move_child(overlay,0)

func meter(parent: Control, rect: Rect2, value: float, tint: String) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.001
	bar.value = value
	bar.add_theme_stylebox_override("background",sim._sbox("eadbc5","835733",1,5))
	var fill: StyleBoxFlat = sim._sbox(tint,"835733",1,5)
	# Button padding would add 16 pixels even to a nearly empty meter.
	fill.set_content_margin_all(0)
	bar.add_theme_stylebox_override("fill",fill)
	bar.position = rect.position
	bar.size = rect.size
	parent.add_child(bar)
	return bar

func spawn(p: Dictionary, applicant: bool, index: int) -> Dictionary:
	# 문 밖에서 아직 걸어가는 중에 채용하면 같은 동물이 돌아선다.
	if p.get("returning",false):
		for a in leaving:
			if a.interview and a.title==p.title:
				leaving.erase(a)
				a.path = [sim.DOOR]
				Variants.set_employed(a.actor,true)
				actors[p.title] = a
				return a
	var actor: Node3D = shop.model(p.look)
	if not applicant: Variants.set_employed(actor,true)
	Walk.new().bind(actor,Variants.model_id(p.look))
	actor.scale = Vector3.ONE*Variants.size_for(p.look)
	var a := {"actor":actor,"cell":sim.DOOR,"path":[],"inside":false,"pause":0.0,"bar":null}
	actor.position = shop.cell_position(sim.DOOR)
	if applicant or p.get("returning",false):
		actor.position += Vector3(-4-index*2.8,0,1.2)
		a.path = [sim.DOOR]
	if applicant:
		a.bar = meter(overlay,Rect2(0,0,34,7),p.progress,"6ed29a")
	actors[p.title] = a
	return a

func release(p: Dictionary) -> void:
	if not actors.has(p.title): return
	var a: Dictionary = actors[p.title]
	if a.bar: a.bar.queue_free()
	a.interview = a.bar != null
	a.title = p.title
	a.bar = null
	actors.erase(p.title)
	Variants.set_employed(a.actor,false)
	a.path = sim._path(a.cell,sim.DOOR) if not sim.astar.is_point_solid(a.cell) else [sim.DOOR]
	a.path.append(sim.DOOR+Vector2i(12,1))
	leaving.append(a)

func clear_corner(p: Dictionary) -> void:
	if actors.has(p.title):
		actors[p.title].actor.queue_free()
		actors.erase(p.title)
	for a in leaving.duplicate():
		if a.title == p.title:
			a.actor.queue_free()
			leaving.erase(a)

func vacancy(f: Dictionary) -> Button:
	var b := Button.new()
	b.size = Vector2(36,36)
	b.flat = true
	b.accessibility_name = sim.label_of(f.kind)+" 직원 없음, 고용"
	sim._art(b,"menu_staff",Rect2(1,1,34,34))
	var slash := Line2D.new()
	slash.points = PackedVector2Array([Vector2(6,30),Vector2(30,6)])
	slash.width = 4
	slash.antialiased = true
	slash.default_color = Color("71777b")
	slash.begin_cap_mode = Line2D.LINE_CAP_ROUND
	slash.end_cap_mode = Line2D.LINE_CAP_ROUND
	b.add_child(slash)
	b.pressed.connect(staff.recruit.bind(f))
	overlay.add_child(b)
	return b

func update_corners(dt: float) -> void:
	for f in sim.furniture:
		if not f.has("employee"): continue
		if f.employee.is_empty():
			if not f.has("vacancy"): f.vacancy = vacancy(f)
			var above: Vector3 = f.model.transform * Vector3(0,5.9,-5.5)
			f.vacancy.visible = not shop.camera.is_position_behind(above)
			f.vacancy.position = (shop.camera.unproject_position(above)-Vector2(18,36)).round()
			continue
		if f.has("vacancy"): f.vacancy.hide()
		var p: Dictionary = f.employee
		var a: Dictionary = actors.get(p.title,{})
		if a.is_empty(): a = spawn(p,false,0)
		var actor: Node3D = a.actor
		# 코너 모델 로컬 좌표에서 정면(+Z)을 보고 쇼케이스 뒤에 선다.
		actor.scale = Vector3.ONE * maxf(1.24,Variants.size_for(p.look))
		actor.position = f.model.transform * Vector3(1.25,0,-2.05)
		actor.rotation.y = f.model.rotation.y
		actor.get_node("Walk").advance(0,dt)

func reset_routes() -> void:
	for a in actors.values()+leaving: a.actor.queue_free()
	for a in actors.values():
		if a.bar: a.bar.queue_free()
	actors.clear()
	leaving.clear()

func pick(point: Vector2) -> Dictionary:
	var selected := {}
	var limit := maxf(15.0,sim.SH*1.45/shop.camera.size)
	for p in staff.applicants+staff.workers:
		if not actors.has(p.title): continue
		var actor: Node3D = actors[p.title].actor
		if not actor.visible: continue
		var center: Vector2 = shop.camera.unproject_position(actor.position+Vector3.UP*1.4)
		var distance := center.distance_to(point)
		if distance<limit:
			limit = distance
			selected = p
	return selected

func stroll(a: Dictionary, dt: float) -> void:
	if a.path.is_empty():
		a.pause -= dt
		if a.pause<=0:
			for attempt in 24:
				var cell := Vector2i(randi_range(0,sim.COLS-1),randi_range(sim.first_row,sim.ROWS-1))
				if cell==a.cell or sim.astar.is_point_solid(cell): continue
				a.path = sim._path(a.cell,cell).slice(1)
				if not a.path.is_empty(): break
			a.pause = randf_range(0.7,1.7)
	move(a,dt)

func move(a: Dictionary, dt: float) -> void:
	var actor: Node3D = a.actor
	var travel := 0.0
	if not a.path.is_empty():
		var target: Vector3 = shop.cell_position(a.path.front())
		var delta := target-actor.position
		travel = minf(delta.length(),dt*4.1)
		if travel>0:
			actor.rotation.y = lerp_angle(actor.rotation.y,atan2(delta.x,delta.z),1-exp(-14*dt))
			actor.position = actor.position.move_toward(target,travel)
		if actor.position.is_equal_approx(target):
			a.cell = a.path.pop_front()
			if sim.in_room(a.cell): a.inside = true
	actor.get_node("Walk").advance(travel/actor.scale.x,dt)

func _process(dt: float) -> void:
	if not staff: return
	overlay.visible = not sim.edit_mode
	for a in actors.values()+leaving: a.actor.visible = not sim.edit_mode
	if sim.edit_mode: return
	for a in leaving.duplicate():
		move(a,dt)
		if a.path.is_empty():
			a.actor.queue_free()
			leaving.erase(a)
	var desks: Array = staff.desks()
	for i in staff.workers.size():
		var p: Dictionary = staff.workers[i]
		var a: Dictionary = actors.get(p.title,{})
		if a.is_empty(): a = spawn(p,false,i)
		if p.get("returning",false):
			if a.path.is_empty() and a.cell==sim.DOOR:
				var target: Vector2i = sim.DOOR+Vector2i.UP
				if i+1<desks.size():
					# 손님에게 막아 둔 직원 자리는 복귀 경로를 구할 때만 연다.
					target = desks[i+1].cell-sim._ffront(desks[i+1])
					sim.astar.set_point_solid(target,false)
					a.path = sim._path(sim.DOOR,target).slice(1)
					sim.astar.set_point_solid(target,true)
				if a.path.is_empty(): a.path = [sim.DOOR+Vector2i.UP]
			move(a,dt)
			if not a.path.is_empty() or a.cell==sim.DOOR: continue
			p.erase("returning")
			sim.decor.save()
		if shop.delivery.stocker.assigned(p): continue
		if i+1>=desks.size():
			stroll(a,dt)
			continue
		var desk: Dictionary = desks[i+1]
		var actor: Node3D = a.actor
		a.cell = desk.cell-sim._ffront(desk)
		actor.position = shop.cell_position(a.cell)
		actor.rotation.y = desk.turn*PI/2+0.16
		actor.get_node("Walk").advance(0,dt)
		for cu in sim.customers:
			if cu.state=="pay" and is_same(cu.get("register"),desk):
				for arm in actor.get_node("Walk").arms: arm.rotation.x = -0.85+sin(cu.wait*13)*0.23
				break
	update_corners(dt)
	if staff.applicants.is_empty() or staff.results_ready: return
	if staff.finished():
		if not leaving.any(func(a): return a.interview and a.cell!=sim.DOOR): staff.show_results()
		return
	checkpoint += dt
	var score: int = staff.attraction()
	for i in staff.applicants.size():
		var p: Dictionary = staff.applicants[i]
		if p.get("stay",0.0)>=staff.STAY: continue
		var a: Dictionary = actors.get(p.title,{})
		if a.is_empty(): a = spawn(p,true,i)
		stroll(a,dt)
		var need: int = staff.need(p)
		if a.inside:
			var goal := minf(1.0,float(score)/need) if need>0 else 1.0
			p.progress = move_toward(p.progress,goal,dt/4.0)
			p.stay = minf(staff.STAY,float(p.get("stay",0.0))+dt)
			if p.progress >= 1.0 or p.stay >= staff.STAY:
				p.stay = staff.STAY
				release(p)
				checkpoint = 1.0
				continue
		a.bar.value = p.progress
		a.bar.position = shop.camera.unproject_position(a.actor.position+Vector3.UP*3.25)-Vector2(17,7)
	if checkpoint>=1.0:
		checkpoint = 0.0
		sim.decor.save()
