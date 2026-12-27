extends "res://shop3d/stocker.gd"
# 테이블 쓰레기 (대표님 2026-12-21 확정): 손님이 테이블에서 일어날 때 18%, 테이블당 1개·층당 6개까지.
# 누르면 노는 알바가, 없으면 사장님이 가서 줍고 하나당 200원. 3개 이상이면 매력이 조금 줄고 "지저분해요" 리뷰.
# 걷기와 자리로 돌아가기는 진열 직원(stocker.gd) 것을 그대로 쓴다.

const KINDS := ["trash_cup","trash_bag","trash_tissue"]
const CHANCE := 0.18
const LIMIT := 6
const REWARD := 200
const MESSY := 3
const CHARM_LOSS := 5
const CLEAN_TIME := 0.7
const SIZE := 1.5   # 가게 전체를 볼 때도 눈에 띄게 (대표님 2026-12-23)
const SPOT := Vector3(0,1.2,0.31)   # 상판 윗면 앞쪽

var jobs: Array = []   # 눌러서 치우기로 한 테이블
var table := {}
var loaded := false

func dirty(level := 1) -> Array:
	return sim.furniture.filter(func(f): return f.has("trash") and f.get("floor",1)==level)

func messy() -> bool:
	return dirty().size() >= MESSY

func charm_loss() -> int:
	return CHARM_LOSS if messy() else 0

func leave(f: Dictionary) -> void:
	if f.has("trash") or dirty(f.get("floor",1)).size() >= LIMIT or randf() >= CHANCE: return
	put(f,KINDS.pick_random())
	sim.records.save()

func put(f: Dictionary, kind: String) -> void:
	f.trash = kind
	f.trash_turn = randf_range(-0.5,0.5)
	_show(f)

func _show(f: Dictionary) -> void:
	f.trash_node = shop.model(f.trash,f.model)
	f.trash_node.position = SPOT
	f.trash_node.scale = Vector3.ONE*SIZE
	f.trash_node.rotation.y = f.get("trash_turn",0.0)

func snapshot() -> Dictionary:
	var result := {}
	for i in sim.furniture.size():
		if sim.furniture[i].has("trash"): result[i] = sim.furniture[i].trash
	return result

func _restore() -> void:
	loaded = true
	var saved: Dictionary = sim.records.trash
	for i in saved:
		if i < sim.furniture.size() and sim.furniture[i].kind == "snack_table" and saved[i] in KINDS:
			put(sim.furniture[i],saved[i])

# ---------- 누르기 ----------
func hit(point: Vector2) -> bool:
	if sim.current_floor != 1: return false
	var chosen := {}
	var limit := maxf(20.0,sim.SH*1.3/shop.camera.size)
	for f in dirty():
		if _asked(f) or not is_instance_valid(f.get("trash_node")): continue
		var at: Vector3 = f.trash_node.global_position+Vector3.UP*0.15
		if shop.camera.is_position_behind(at): continue
		var distance: float = shop.camera.unproject_position(at).distance_to(point)
		if distance < limit:
			limit = distance
			chosen = f
	if chosen.is_empty(): return false
	ask(chosen)
	return true

func _asked(f: Dictionary) -> bool:
	return is_same(f,table) or jobs.any(func(j): return is_same(j,f))

func ask(f: Dictionary) -> void:
	if _asked(f): return
	jobs.append(f)
	ShopAudio.play("click")
	var node: Node3D = f.trash_node
	var tween := node.create_tween()
	tween.tween_property(node,"scale",Vector3.ONE*SIZE*1.25,0.09)
	tween.tween_property(node,"scale",Vector3.ONE*SIZE,0.14)

# ---------- 치우기 ----------
func start() -> void:
	var stocker = delivery.stocker
	var desks: Array = sim.staff.desks()
	var nearest := INF
	worker = {}
	for i in sim.staff.workers.size():
		var p: Dictionary = sim.staff.workers[i]
		if sim.staff.away(p) or stocker.mine(p) or not sim.staff.view.actors.has(p.title): continue
		if i+1 < desks.size():
			if desks[i+1].get("floor",1) != 1: continue
			if sim.customers.any(func(c): return is_same(c.get("register"),desks[i+1])): continue
		var away: float = sim.staff.view.actors[p.title].actor.position.distance_to(jobs[0].model.position)
		if away < nearest:
			nearest = away
			worker = p
	if not worker.is_empty():
		person = sim.staff.view.actors[worker.title]
	else:
		# 노는 알바가 없으면 사장님. 계산하던 손님은 끝내고 간다.
		if stocker.owner_out() or (not sim.checkout.is_empty() and sim.checkout[0].state == "pay"): return
		person = {"actor":shop.clerk,"cell":sim._owner_cell(),"path":[]}
	next_job()

func next_job() -> void:
	table = jobs.pop_front()
	route(sim._stand_cell(table),"fetch")

func release() -> void:
	super()
	table = {}

func _give_back() -> void:
	if table.has("trash"):
		# 집어 올리던 중 일손이 바뀌어도 다음 사람이 도착할 때까지 상판에 둔다.
		if is_instance_valid(table.get("trash_node")):
			table.trash_node.position = SPOT
			table.trash_node.scale = Vector3.ONE*SIZE
		jobs.push_front(table)
	release()

func dismiss(p: Dictionary) -> void:
	if mine(p): _give_back()

# 배치를 바꾸면 직원들이 새로 서므로 처음부터 다시 간다
func after_edit() -> void:
	_give_back()

func _finish() -> void:
	var f := table
	table = {}
	f.trash_node.queue_free()
	for key in ["trash","trash_node","trash_turn"]: f.erase(key)
	sim.money += REWARD
	sim.goals.missions.add("trash")
	sim._refresh_money_label()
	shop.fly_reward(Vector2(f.cell),sim.money_label,REWARD,Color("ffd447"),ShopAudio.play.bind("coin"))
	sim._save_stock()
	if jobs.is_empty(): go_home()
	else: next_job()

func _process(dt: float) -> void:
	if sim.edit_mode: return
	if not loaded: _restore()
	for f in dirty():
		if not is_instance_valid(f.get("trash_node")): _show(f)
	jobs = jobs.filter(func(j): return j.has("trash") and sim.furniture.any(func(f): return is_same(f,j)))
	if not active():
		if not jobs.is_empty(): start()
		return
	if phase == "return" and not jobs.is_empty(): next_job()
	sim.staff.view.move(person,dt)
	match phase:
		"return":
			if person.path.is_empty(): release()
		"fetch":
			if person.path.is_empty():
				phase = "clean"
				timer = 0.0
		"clean":
			timer += dt
			face(table.model.position,dt)
			var walk = person.actor.get_node("Walk")
			var t := clampf(timer/CLEAN_TIME,0,1)
			for arm in walk.arms: arm.rotation.x = -1.25*sin(PI*minf(1.0,t*1.25))
			var from: Vector3 = table.model.to_global(SPOT)
			var hand: Vector3 = walk.torso.to_global(Vector3(0,0.1,0.8))
			var lift := smoothstep(0.35,1.0,t)
			table.trash_node.global_position = from.lerp(hand,lift)+Vector3.UP*sin(PI*lift)*0.35
			table.trash_node.scale = Vector3.ONE*SIZE*(1.0-0.75*smoothstep(0.7,1.0,t))
			if t >= 1.0: _finish()
