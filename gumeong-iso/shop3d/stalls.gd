extends RefCounted
# 손님이 코너 안 진열대 앞까지 걸어가 물건을 고른다. 계산은 계산대에서 (대표님 2026-12-24)
# 팔리는 확률은 예전과 같다: 손님 한 명이 코너마다 한 번. 길이 막힌 코너만 예전처럼 계산할 때 함께 산다.
const Corner = preload("res://shop3d/corner.gd")
const LOOK := 1.8        # 진열대 앞에서 고르는 시간(초)
const GATE := 6.75       # 코너 바로 앞 칸(모델 좌표)
const GATES := [-1.35,1.35,-4.05,4.05]
# 코너 모델 좌표에서 손님이 서는 자리와 보는 쪽. 직원 자리(staff_view.gd)와 진열장을 피해서 잰 값
const SPOTS := {
	"corner_meat":[[-3.2,3.0,0,-1],[-0.9,3.1,0,-1],[1.4,3.1,0,-1],[3.7,3.1,0,-1]],
	"corner_produce":[[-1.9,3.8,-1,0],[2.0,3.4,1,0],[-1.9,1.5,-1,0],[2.0,1.2,1,0]],
	"corner_fish":[[-1.4,2.9,0,-1],[1.2,2.9,0,-1],[-4.4,4.2,0,-1],[4.4,4.2,0,-1]],
	"corner_bakery":[[1.9,1.7,1,0],[1.9,4.2,1,0],[-1.2,0.9,0,-1],[-3.2,3.4,-1,0]],
	"corner_deli":[[2.5,1.6,1,0],[2.5,4.1,1,0],[-0.6,1.0,0,-1],[-2.1,3.4,-1,0]],
	"corner_dairy":[[-1.8,1.7,-1,0],[1.0,1.4,1,0],[-1.8,4.2,-1,0],[1.0,4.0,1,0]],
	"corner_snacks":[[-0.9,1.5,-1,0],[1.7,1.0,1,0],[-0.9,3.9,-1,0],[1.7,3.3,1,0]],
	"corner_home":[[-0.9,1.5,-1,0],[1.7,1.0,1,0],[-0.9,3.9,-1,0],[1.7,3.3,1,0]],
}

func _cell(sim, f: Dictionary, x: float, z: float) -> Vector2:
	var shop = sim.get_parent()
	var p: Vector3 = f.model.transform*Vector3(x,0,z)
	return Vector2(p.x,p.z)/shop.CELL+Vector2(shop.CENTER)

func _free(f: Dictionary, id: String) -> int: return f.stock.get(id,0)-f.get("held",{}).get(id,0)

## 코너 앞까지 갈 수 있는 칸. 없으면 빈 목록
func _way(sim, cu: Dictionary, f: Dictionary, x: float) -> Array:
	var order := GATES.duplicate()
	order.sort_custom(func(a,b): return absf(a-x)<absf(b-x))
	# 고기와 생선은 어느 쪽에서든, 나머지는 안쪽 통로로만 들어간다
	for gate in order.slice(0,4 if f.kind in ["corner_meat","corner_fish"] else 2):
		var cell := Vector2i(_cell(sim,f,gate,GATE).round())
		if not sim.in_room(cell) or not sim.astar.is_in_boundsv(cell) or sim.astar.is_point_solid(cell): continue
		var path: Array = sim._path(cu.cell,cell)
		if not path.is_empty(): return path
	return []

## 이 층의 코너 가운데 이번에 살 곳을 정하고 첫 곳으로 간다. 살 곳이 없으면 false
func begin(sim, cu: Dictionary) -> bool:
	var here: int = cu.get("floor",1)
	if here in cu.get("toured",[]) or cu.has("forced_exit"): return false
	if not (sim.merchant.large_mart or sim.merchant.mart or sim.cheat): return false
	cu.toured = cu.get("toured",[])+[here]
	cu.tour = []
	for f in sim.furniture:
		if f.get("floor",1)!=here or not Corner.GOODS.has(f.kind) or not sim.staff.manned(f) or not is_instance_valid(f.get("model")): continue
		if _way(sim,cu,f,0.0).is_empty(): continue
		cu.rolled = cu.get("rolled",[])+[f.kind]
		if randf()<Corner.sale_rate(f): cu.tour.append(f)
	return _next(sim,cu)

func _next(sim, cu: Dictionary) -> bool:
	while not cu.get("tour",[]).is_empty():
		var at: Vector2 = cu.pos
		cu.tour.sort_custom(func(a,b): return _cell(sim,a,0,0).distance_squared_to(at)<_cell(sim,b,0,0).distance_squared_to(at))
		var f: Dictionary = cu.tour.pop_front()
		var goods: Array = Corner.GOODS[f.kind].filter(func(item): return _free(f,item.id)>0)
		if goods.is_empty() or f.employee.is_empty(): continue
		var item: Dictionary = goods.pick_random()
		if not f.has("held"): f.held = {}
		f.held[item.id] = f.held.get(item.id,0)+1
		cu.stall_bag = cu.get("stall_bag",[])+[{"stall":f,"id":item.id,"cost":Corner.cost(item),"corner_price":Corner.price(item,f.stars,f.get("price_pct",0))}]
		var taken := []
		for other in sim.customers:
			if other.state=="browse" and not is_same(other,cu) and is_same(other.stall,f): taken.append(other.stall_spot)
		var open: Array = range(SPOTS[f.kind].size()).filter(func(i): return not i in taken)
		if open.is_empty(): continue   # 자리가 꽉 찼으면 지나는 길에 집은 것으로
		var i: int = open.pick_random()
		var spot: Array = SPOTS[f.kind][i]
		var path := _way(sim,cu,f,spot[0])
		if path.is_empty(): continue
		cu.state = "browse"
		cu.stall = f
		cu.stall_spot = i
		cu.stall_door = path.back()
		cu.look = f.model.basis*Vector3(spot[2],0,spot[3])
		cu.wait = LOOK*randf_range(0.8,1.3)
		path = path.slice(1).map(func(c): return Vector2(c))   # 칸 번호 목록에는 소수 자리를 못 넣는다
		if cu.has("stall_exit"): path.push_front(cu.stall_exit)
		path.append(_cell(sim,f,spot[0],spot[1]))
		cu.path = path
		return true
	cu.erase("tour")
	return false

## 코너 안을 드나드는 걸음. 바닥 칸으로는 막힌 자리라 곧장 걷는다
func inside(cu: Dictionary) -> bool:
	return cu.has("stall_exit") or (cu.state=="browse" and cu.path.size()==1)

func step(sim, cu: Dictionary, dt: float) -> void:
	if cu.has("stall_exit") and (cu.path.is_empty() or Vector2(cu.path[0])!=Vector2(cu.stall_exit)): cu.erase("stall_exit")
	if cu.state!="browse" or not cu.path.is_empty(): return
	cu.cell = cu.stall_door
	cu.wait -= dt
	if cu.wait>0: return
	cu.stall_exit = cu.stall_door
	if _next(sim,cu): return
	cu.erase("stall")
	cu.state = "topay"
	if cu.get("floor",1)>1: sim.transit.checkout(sim,cu)
	elif not (sim.merchant.floors>1 and sim.transit.plan(sim,cu,"pick")): sim._go(cu,sim._stand_cell(sim._counter()))
	cu.path = [Vector2(cu.stall_exit)]+cu.path.map(func(c): return Vector2(c))

func pay(sim, cu: Dictionary) -> void:
	for it in cu.get("stall_bag",[]):
		it.stall.held[it.id] -= 1
		it.stall.stock[it.id] = maxi(0,it.stall.stock[it.id]-1)
		sim._complete_sale(it,cu.pos)
	if cu.has("stall_bag"): sim._refresh_money_label()
	cu.erase("stall_bag")

## 못 사고 나가면 도로 내려놓는다
func drop(cu: Dictionary) -> void:
	for it in cu.get("stall_bag",[]): it.stall.held[it.id] -= 1
	for key in ["stall_bag","tour","stall","stall_exit"]: cu.erase(key)
