extends Node

const Variants = preload("res://shop3d/guest_variants.gd")
const Walk = preload("res://shop3d/walk.gd")
const UIArt = preload("res://shop3d/ui_art.gd")
# 코너마다 알바가 서는 자리(코너 모델 로컬 좌표). 모델 바닥 배치를 재서 가구와 안 겹치는 빈 곳으로 (대표님 2026-12-21)
const CORNER_SPOT := {
	"corner_meat": Vector3(1.25,0,-1.6),
	"corner_produce": Vector3(0.25,0,-0.5),
	"corner_fish": Vector3(1.0,0,-2.2),
	"corner_bakery": Vector3(1.25,0,-3.7),
	"corner_deli": Vector3(1.25,0,-3.6),
	"corner_dairy": Vector3(0.25,0,-1.0),
	"corner_snacks": Vector3(1.0,0,-1.5),
	"corner_home": Vector3(1.0,0,-1.5),
}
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

## 만족도 색: 75부터 초록, 25 밑은 빨강, 그 사이는 주황 (대표님 2026-12-25)
static func mood_color(value: float) -> String:
	var percent := roundi(value*100)
	return "72c05a" if percent>=75 else "f7a035" if percent>=25 else "e5604d"

func meter(parent: Control, rect: Rect2, value: float, tint: String) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.001
	bar.value = value
	# 제미나이 그림 막대 (대표님 2026-12-21: 코드로 그린 꾸밈 말고 그림): 알약 그림에 색을 곱해 바탕과 채움을 같은 굵기로 (시안 2026-12-22). 예전: 샌드 홈 + 흰 알약에 색을 곱함
	bar.texture_filter = UIArt.FILTER
	bar.add_theme_stylebox_override("background",UIArt.pill(Color("e6dccf")))
	bar.add_theme_stylebox_override("fill",UIArt.pill(Color(tint),0.01))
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
				drop_bar(a)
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
		a.bar = meter(overlay,Rect2(0,0,34,7),p.progress,mood_color(p.progress))
		a.tint = mood_color(p.progress)
	actors[p.title] = a
	return a

## 문에서 계산대 뒤까지. 손님에게 막아 둔 직원 자리는 길을 구할 때만 연다
func _desk_path(desk: Dictionary) -> Array:
	var spot: Vector2i = desk.cell-sim._ffront(desk)
	var shut: bool = sim.astar.is_point_solid(spot)
	if shut: sim.astar.set_point_solid(spot,false)
	var cells: Array = sim._path(sim.DOOR,spot)
	if shut: sim.astar.set_point_solid(spot,true)
	return cells

## 문에서 코너 앞까지. 위층은 직원 통로로 다녀 문에서 바로 오간다
func _corner_path(f: Dictionary) -> Array:
	if f.get("floor",1) != 1: return []
	return sim.stalls._way(sim,{"cell":sim.DOOR},f,0.0)

func go_off(p: Dictionary, back: Array, upstairs := false) -> void:
	p.off = true
	if not actors.has(p.title): return
	var a: Dictionary = actors[p.title]
	actors.erase(p.title)
	a.interview = false
	a.title = p.title
	if upstairs:
		a.work_floor = 1
		a.cell = sim.DOOR
		a.actor.position = shop.cell_position(sim.DOOR)
	a.path = back.duplicate()
	a.path.reverse()
	a.path.append_array([sim.DOOR,sim.DOOR+Vector2i(12,1)])
	leaving.append(a)

## 아침이 되어 돌아올 사람인지. 밤에 퇴근해 있으면 true
func _resting(p: Dictionary) -> bool:
	if not p.get("off",false): return false
	if staff.night(): return true
	p.erase("off")
	p.returning = true
	return false

func drop_bar(a: Dictionary) -> void:
	if a.bar: a.bar.queue_free()
	a.bar = null

func follow_bar(a: Dictionary) -> void:
	var tint := mood_color(a.bar.value)
	if tint!=a.get("tint",""):   # 색이 바뀔 때만 새로 칠한다
		a.tint = tint
		a.bar.add_theme_stylebox_override("fill",UIArt.pill(Color(tint),0.01))
	a.bar.visible = sim.current_floor==1
	a.bar.position = shop.camera.unproject_position(a.actor.position+Vector3.UP*3.25)-Vector2(17,7)

func release(p: Dictionary) -> void:
	if not actors.has(p.title): return
	var a: Dictionary = actors[p.title]
	a.interview = a.bar != null   # 지원자는 막대를 머리에 띄운 채 나간다 (대표님 2026-12-25)
	a.title = p.title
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
			drop_bar(a)
			leaving.erase(a)

func vacancy(f: Dictionary) -> Button:
	var b := Button.new()
	b.size = Vector2(30,30)
	b.flat = true
	b.accessibility_name = sim.label_of(f.kind)+" 직원 없음, 고용"
	# 대표님이 주신 회색 곰 그림 (2026-12-22)
	preload("res://shop3d/ui_art.gd").picture(b,preload("res://shop3d/ui_art/n_vacancy.png"),Rect2(1,1,28,28))
	b.pressed.connect(staff.recruit.bind(f))
	overlay.add_child(b)
	return b

const CROWN := 2.6   # 진열대 바로 위. 간판 높이까지 올리면 간판을 가리고 뒤로 물러나 보인다
## 코너 한가운데의 바로 위. 모형마다 크기가 달라 한 번 재서 적어 둔다 (대표님 2026-12-24: 어중간하지 않게 정확히 위에)
func _crown(model: Node3D) -> Vector3:
	if not model.has_meta(&"crown"):
		var box := AABB()
		for part in model.find_children("*","MeshInstance3D",true,false):
			if part.name == &"Blob" or part.mesh == null: continue
			var at: Transform3D = part.transform
			var up: Node = part.get_parent()
			while up != model:
				at = up.transform * at
				up = up.get_parent()
			var own: AABB = at * part.get_aabb()
			box = box.merge(own) if box.has_volume() else own
		model.set_meta(&"crown",Vector3(box.get_center().x,CROWN,box.get_center().z))
	return model.get_meta(&"crown")

func update_corners(dt: float) -> void:
	var inside: bool = not shop.front.shown_up and shop.town.view == null \
		and not shop.town.at_home() and shop.town.dept == null
	for f in sim.furniture:
		if not f.has("employee"): continue
		if f.employee.is_empty():
			if not f.has("vacancy"): f.vacancy = vacancy(f)
			if not inside or f.get("floor",1) != sim.current_floor:
				f.vacancy.hide()
				continue
			var above: Vector3 = f.model.transform * _crown(f.model)
			f.vacancy.visible = not shop.camera.is_position_behind(above)
			f.vacancy.position = (shop.camera.unproject_position(above)-Vector2(15,30)).round()
			# 위층까지 줌을 뺐을 때 채용 버튼이 상단 잔액 칸 뒤로 들어가지 않게 한다.
			if f.vacancy.position.y > -30:
				var here := Rect2(f.vacancy.position,f.vacancy.size)
				for label in [sim.date_label,sim.money_label,sim.gem_label]:   # 정말 겹칠 때만 비킨다
					var bar: Rect2 = label.get_parent().get_global_rect()
					if label == sim.gem_label: bar.end.x = sim.SW   # 메뉴 단추까지
					if here.intersects(bar): f.vacancy.position.y = maxf(f.vacancy.position.y,bar.end.y+2)
			continue
		if f.has("vacancy"): f.vacancy.hide()
		var p: Dictionary = f.employee
		if _resting(p): continue
		var upstairs: bool = f.get("floor",1) != 1
		if staff.night():
			p.erase("returning")
			go_off(p,_corner_path(f),upstairs)
			continue
		var a: Dictionary = actors.get(p.title,{})
		if a.is_empty(): a = spawn(p,false,0)
		var actor: Node3D = a.actor
		if p.get("returning",false):
			actor.visible = sim.current_floor==1
			move(a,dt)
			if not a.path.is_empty(): continue
			if a.cell==sim.DOOR and not upstairs and not a.has("walked"):
				a.walked = true
				a.path = _corner_path(f).slice(1)
				if not a.path.is_empty(): continue
			p.erase("returning")
			a.erase("walked")
			a.settle = not upstairs
		# 코너 모델 로컬 좌표에서 정면(+Z)을 보고 쇼케이스 뒤에 선다.
		# 일반 직원과 같은 크기 (대표님 2026-12-21)
		actor.visible=f.get("floor",1)==sim.current_floor
		if not actor.visible: continue
		actor.scale = Vector3.ONE * Variants.size_for(p.look)
		var spot: Vector3 = f.model.transform * CORNER_SPOT.get(f.kind,Vector3(1.25,0,-2.05))
		if a.get("settle",false):   # 출근해서 제자리까지 마저 걷는다
			var gone: Vector3 = spot-actor.position
			var stepped := minf(gone.length(),dt*4.1)
			actor.rotation.y = lerp_angle(actor.rotation.y,atan2(gone.x,gone.z),1-exp(-14*dt))
			actor.position = actor.position.move_toward(spot,stepped)
			a.settle = not actor.position.is_equal_approx(spot)
			actor.get_node("Walk").advance(stepped/actor.scale.x,dt)
			continue
		actor.position = spot
		actor.rotation.y = f.model.rotation.y
		actor.get_node("Walk").advance(0,dt)

func reset_routes() -> void:
	for a in actors.values()+leaving: a.actor.queue_free()
	for a in actors.values()+leaving: drop_bar(a)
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
		var target: Vector3 = shop.cell_position(a.path.front())+Vector3.UP*6.81*(a.get("work_floor",1)-1)
		# 걷는 자리(at)는 곧은 길이고, 회전문에서는 몸만 기둥을 비켜 돈다
		var at: Vector3 = a.get("at",actor.position)
		if not a.get("shown",Vector3.INF).is_equal_approx(actor.position): at = actor.position
		var delta := target-at
		at = at.move_toward(target,dt*4.1)
		var seen: Vector3 = shop.front.through(at,delta.z>0)
		var step := seen-actor.position
		travel = step.length()
		if travel>0:
			actor.rotation.y = lerp_angle(actor.rotation.y,atan2(step.x,step.z),1-exp(-14*dt))
			actor.position = seen
		a.at = at
		a.shown = seen
		if at.is_equal_approx(target):
			a.cell = a.path.pop_front()
			if sim.in_room(a.cell): a.inside = true
	if actor.visible: actor.get_node("Walk").advance(travel/actor.scale.x,dt)

func _process(dt: float) -> void:
	if not staff: return
	overlay.visible = not sim.edit_mode
	for a in actors.values()+leaving: a.actor.visible = not sim.edit_mode and sim.current_floor==1
	if sim.edit_mode: return
	for a in leaving.duplicate():
		move(a,dt)
		if a.path.is_empty():
			a.actor.queue_free()
			drop_bar(a)
			leaving.erase(a)
		elif a.bar: follow_bar(a)
	var desks: Array = staff.desks()
	for i in staff.workers.size():
		var p: Dictionary = staff.workers[i]
		if _resting(p): continue
		if staff.night() and not shop.delivery.stocker.assigned(p):
			var own: Dictionary = desks[i+1] if i+1<desks.size() else {}
			if own.is_empty() or not sim.customers.any(func(c): return is_same(c.get("register"),own)):
				var here: Dictionary = actors.get(p.title,{})
				var way := []
				var upstairs: bool = not own.is_empty() and own.get("floor",1) != 1
				if p.get("returning",false) or here.is_empty(): pass
				elif own.is_empty(): way = sim._path(sim.DOOR,here.cell)
				elif not upstairs: way = _desk_path(own)
				p.erase("returning")
				go_off(p,way,upstairs)
				continue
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
		if shop.delivery.stocker.assigned(p):
			a.actor.visible=a.get("work_floor",1)==sim.current_floor
			continue
		if i+1>=desks.size():
			stroll(a,dt)
			continue
		var desk: Dictionary = desks[i+1]
		var actor: Node3D = a.actor
		a.cell = desk.cell-sim._ffront(desk)
		actor.visible=desk.get("floor",1)==sim.current_floor
		if not actor.visible: continue
		actor.position = shop.stand_behind(actor.position,desk,dt,shop.floor_height())
		actor.rotation.y = desk.turn*PI/2+0.16
		actor.get_node("Walk").advance(0,dt)
		for cu in sim.customers:
			if cu.state=="pay" and is_same(cu.get("register"),desk):
				for arm in actor.get_node("Walk").arms: arm.rotation.x = -0.85+sin(cu.wait*13)*0.23
				break
	update_corners(dt)
	if staff.applicants.is_empty() or staff.results_ready: return
	if staff.finished():
		var guide = sim.get_parent().tutorial
		if not staff.visible and guide.sim and not guide._calm(): return   # 다른 창을 쓰는 중에는 끼어들지 않는다 (2026-12-27)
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
				a.bar.value = p.progress
				release(p)
				checkpoint = 1.0
				continue
		a.bar.value = p.progress
		follow_bar(a)
	if checkpoint>=1.0:
		checkpoint = 0.0
		sim.decor.save()
