extends "res://main.gd"

var GUESTS := preload("res://shop3d/regulars.gd").NAMES.keys()
var STAFF_CANDIDATES := GUESTS.filter(preload("res://shop3d/guest_variants.gd").can_hire)
var staff := preload("res://shop3d/staff.gd").new()
var merchant := preload("res://shop3d/merchant.gd").new()
var contest := preload("res://shop3d/contest.gd").new()
const Decor = preload("res://shop3d/decor.gd")
var decor: Decor
var decor_path := "user://shop_decor_v1.cfg"
const PATIENCE := 16.0
const REGULAR_RULES := [[3,30],[4,25],[5,20],[6,15],[8,10]]
const MILESTONES := {5:3,10:5,30:10}
var members := {}
var favorites := {}
var research_unread := false
var purchases := {}
var regular_unread := false
var regulars := preload("res://shop3d/regulars.gd").new()
var records := preload("res://shop3d/records.gd").new()
var saved_slots := []
var display_order := [] # 이전 저장 형식
const FIXTURE_COST := {"counter":1000,"shelf":500,"fridge":1000,"freezer":1500}
const PER_PRODUCT := 10 * 2

func _build_room() -> void:
	pass

func _unhandled_input(_event: InputEvent) -> void:
	pass

func _ready() -> void:
	super()
	decor = Decor.new()
	decor.save_path = decor_path
	add_child(decor)
	var stock := decor.setup(self,get_parent().get_node("Yard"))
	ShopAudio.set_night(hour() >= 19.0)
	_refresh_hud()
	_refresh_clock()
	hud_root.get_parent().add_child(regulars)
	regulars.setup(self)
	hud_root.get_parent().add_child(records)
	records.setup(self)
	hud_root.get_parent().add_child(staff)
	staff.setup(self)
	hide()
	cam.enabled = false
	restore_layout()
	_restore_slots(stock)
	# 이전 저장의 합산 재고 및 계산 전 손님이 집은 상품을 복원한다.
	var refund := 0
	for id in stock:
		if stock[id] > 0:
			refund += _put_stock(id, stock[id]) * _item(id).cost
	var deliveries := pending.duplicate()
	pending.clear()
	for id in deliveries:
		pending[id] = deliveries[id]
		var shipment: Dictionary = pending[id]
		var n := _order_amount(id, shipment.remaining)
		if not shipment.free: refund += (shipment.remaining - n) * _item(id).cost
		shipment.amount = n
		shipment.remaining = n
		if n == 0: pending.erase(id)
	money += refund
	if refund > 0 or decor.new_favorites:
		_save_stock()
	decor.refresh()
	_refresh_ui()
	if not pending.is_empty(): _send_truck.call_deferred()
	hint_label.hide()
	contest.setup(self)

func _initial_furniture() -> void:
	_add_furniture("counter",counter_cell).turn = 0

const EQUIPMENT := ["shelf","fridge","freezer","counter"]
const STORE_FIXTURES := {
	"cvs_counter":{"title":"편의점 계산대","cost":5000,"model":"store/계산대","role":"counter"},
	"cvs_shelf":{"title":"편의점 선반","cost":3000,"model":"store/양면선반","role":"shelf"},
	"cvs_fridge":{"title":"편의점 냉장고","cost":5000,"model":"store/음료냉장고","role":"fridge"},
}
const STORAGE := {"drink":"fridge","icecream":"freezer"}

func is_counter(f: Dictionary) -> bool:
	return f.kind in ["counter","cvs_counter"]

func installed(kind: String) -> bool:
	return furniture.any(func(f): return f.kind==kind)

func equipment(kind: String) -> bool:
	return kind in EQUIPMENT or kind in STORE_FIXTURES or kind in merchant.FURNITURE

func cost_of(kind: String) -> int:
	if kind in STORE_FIXTURES: return STORE_FIXTURES[kind].cost
	return merchant.FURNITURE[kind][1] if kind in merchant.FURNITURE else FIXTURE_COST[kind]

func label_of(kind: String) -> String:
	if kind in STORE_FIXTURES: return STORE_FIXTURES[kind].title
	return merchant.FURNITURE[kind][0] if kind in merchant.FURNITURE else NAMES[kind]

func make_fixture(kind: String) -> Dictionary:
	var id := kind
	if kind in STORE_FIXTURES: kind = STORE_FIXTURES[kind].role
	if kind=="counter": return {"kind":id,"cell":Vector2i.ZERO,"turn":0,"flip":false}
	var f := {"kind":id,"cell":Vector2i.ZERO,"turn":0,"flip":false,"want":[],"slots":[]}
	# 두 개씩 연속된 낱개 인덱스가 화면의 한 칸이다.
	var count := PER_PRODUCT * (2 if kind=="shelf" else 1)
	if kind in merchant.FURNITURE:
		count = merchant.FURNITURE[kind][3]
		kind = merchant.FURNITURE[kind][2]
	f.storage = kind
	f.want.resize(count)
	f.want.fill("" if kind=="shelf" else ("drink" if kind=="fridge" else "icecream"))
	f.slots.resize(f.want.size())
	f.slots.fill("")
	return f

func _refresh_shelf(_f) -> void:
	# The 3D view updates individual products each frame.
	pass

func _set_section(f: Dictionary, start: int, id: String) -> void:
	for j in range(start, mini(f.slots.size(), start + PER_PRODUCT)):
		f.want[j] = id
		if f.has("goods") and f.goods[j] != null:
			f.goods[j].queue_free()
			f.goods[j] = null
	if id != "" and f.has("model"): get_parent().fill_section(f, start)

func _restore_slots(stock: Dictionary) -> void:
	var section := 0
	for i in furniture.size():
		var f: Dictionary = furniture[i]
		if not f.has("slots"): continue
		var saved: Array = saved_slots[i] if i < saved_slots.size() else []
		for start in range(0, f.slots.size(), PER_PRODUCT):
			var cells := saved.slice(start, start + PER_PRODUCT)
			if f.get("storage","") == "shelf":
				if saved_slots.is_empty() and section < display_order.size():
					cells.resize(PER_PRODUCT)
					cells.fill(display_order[section])
				section += 1
			for offset in cells.size():
				var id: String = cells[offset]
				if stock.get(id, 0) <= 0 or STORAGE.get(id, "shelf") != f.storage: continue
				if f.want[start] == "": _set_section(f, start, id)
				if f.want[start] != id: continue
				f.slots[start + offset] = id
				stock[id] -= 1
	saved_slots.clear()
	display_order.clear()

# 다른 배송이 기존 묶음을 채운 뒤 추가로 쓸 묶음만 예약한다.
func _capacity(id: String) -> int:
	var capacity := super._max_count(id)
	if STORAGE.has(id): return capacity
	var available := []
	for f in furniture:
		if f.get("storage","") != "shelf": continue
		for start in range(0,f.want.size(),PER_PRODUCT):
			if f.want[start]=="": available.append(mini(PER_PRODUCT,f.want.size()-start))
	for other in pending:
		if other == id or STORAGE.has(other): continue
		var space := super._max_count(other) - _stock_count(other)
		var extra: int = pending[other].remaining - space
		while extra>0 and not available.is_empty(): extra -= available.pop_front()
	for size in available: capacity += size
	return capacity

func _max_count(id: String) -> int:
	return _capacity(id) if decor and decor.unlocked(id) else 0

# 배송과 저장 복원에서 같은 순서로 빈 낱개 자리를 찾는다.
func next_section(id: String, count: int) -> Dictionary:
	for wanted in [id, ""]:
		if wanted == "" and STORAGE.has(id): break
		for f in furniture:
			if f.get("storage","") != STORAGE.get(id, "shelf"): continue
			for start in range(0, f.slots.size(), PER_PRODUCT):
				if f.want[start] != wanted: continue
				var entries := []
				for j in range(start, mini(f.slots.size(), start + PER_PRODUCT)):
					if f.slots[j] == "": entries.append([id, j])
					if entries.size() == count: break
				if entries.is_empty(): continue
				if wanted == "": _set_section(f, start, id)
				return {"fixture":f, "start":start, "entries":entries}
	return {}

func _put_stock(id: String, count: int) -> int:
	while count > 0:
		var plan := next_section(id, count)
		if plan.is_empty(): break
		for pair in plan.entries:
			plan.fixture.slots[pair[1]] = id
			count -= 1
	return count

func _process(dt: float) -> void:
	# 고배속에서도 손님이 한 번에 경유지나 대기열을 지나치지 않게 한다.
	var steps := maxi(1,ceili(dt*20))
	for i in steps:
		if get_tree().paused: break
		super(dt/steps)

func _tick_calendar(dt: float) -> void:
	var previous := month
	if day_t+dt >= DAY_LEN:
		contest.finish_day(self)
		if month == 12 and contest.data.get("phase") == "registered":
			day_t = DAY_LEN
			_refresh_clock()
			contest.settle(self)
			return
	super(dt)
	ShopAudio.set_night(hour() >= 19.0)
	if month != previous:
		records.close_month()
		money -= staff.payroll()
		_refresh_money_label()
		merchant.new_month()
		decor.platform_gems = 0
		if month == 3: # 첫 영업은 1년 3월
			decor.give_gems(Vector2(counter_cell),1)
		contest.start_day(self)
		_save_stock()
	merchant.tick(dt)

func _spawn_customer() -> void:
	super()
	var cu: Dictionary = customers.back()
	cu.animal = GUESTS[randi_range(0,19) if randf()<0.7 else randi_range(20,GUESTS.size()-1)]
	cu.checkout_time = 0.0
	cu.side_route = randf() < 0.56
	# Keep pace variation independent of shopping rolls.
	cu.pace = _base_pace(cu) * lerpf(0.84,1.16,fposmod(walker_number * 0.618034,1.0))
	walker_number += 1
	var route := street_route(cu, true)
	cu.pos = route.pop_front()
	# A slower animal may still be at the same off-camera spawn point.
	var outward := Vector2.UP if cu.pos.y<0 else Vector2(signf(cu.pos.x-3),0)
	while not _clear_step(cu, Vector2.ZERO):
		cu.pos += outward * GAP
	cu.path = route

var walker_number := 0
var queue_number := 0
const GAP := 0.63 # 1.94 world units between body centers
const MIDDLE := 13.75
const LANE_WIDTH := 5.9 / 3.0
# 왼쪽 인도 안쪽 칸은 가게 벽에서 조금 떨어져 걷기 (머리가 벽 안으로 들어가 보임, 대표님)
const WALL_GAP := 0.6
func _side_x(lane: float) -> float:
	return lane + (WALL_GAP if lane < MIDDLE else 0.0)

func _base_pace(cu: Dictionary) -> float:
	var species := preload("res://shop3d/guest_variants.gd").model_id(cu.animal)
	return 0.30 if species == "turtle" else (0.46 if species in ["chick","hamster","penguin","duck","hen"] else 0.57)

func street_route(cu: Dictionary, arriving: bool) -> Array:
	var rightward: bool = cu.end > DOOR.x
	var left_branch := rightward == arriving
	var z := MIDDLE + (LANE_WIDTH if rightward else -LANE_WIDTH)
	var points := [Vector2(0 if arriving else (2.4 if rightward else -1.65),z)]
	# Leave room for the sign and pots along the storefront.
	var clear_z := z
	if not rightward and get_parent().delivery.busy:
		# Keep the through lane intact outside the short unloading zone.
		points[0].y = 13.45
		points.append(Vector2(-4.6 if left_branch else 5.0,13.45))
	# 오른쪽 우편함은 장식 설치 여부와 관계없이 항상 있다.
	var obstruction := not left_branch or decor.built.has("Flowerpot") or decor.built.has("SandwichBoard")
	if not rightward and obstruction:
		clear_z = 13.45
		if left_branch:
			if decor.built.has("SandwichBoard") and points.size()==1:
				points.append_array([Vector2(-2.6,clear_z),Vector2(-4.3,clear_z)])
			if decor.built.has("Flowerpot"):
				points.append(Vector2(-8.4,clear_z))
			else:
				points.append(Vector2(-7,z))
				clear_z = z
			if not cu.side_route and clear_z!=z: points.append(Vector2(-10.8,clear_z))
		else:
			points.append_array([Vector2(6,z),Vector2(9,clear_z),Vector2(19.5 + get_parent().yard_shift,clear_z)])
	if left_branch and cu.get("side_route",false):
		var radius := _side_x(z) - 10.8
		for i in 7:
			var angle := PI * i / 12.0
			points.append(Vector2(-10.8-radius*sin(angle), clear_z-(clear_z-10.8)*(1.0-cos(angle))))
		points.append(Vector2(-_side_x(z),-38))
	else:
		if clear_z!=z: points.append(Vector2(-14 if left_branch else 22 + get_parent().yard_shift,z))
		points.append(Vector2(-38 if left_branch else 38,z))
	if arriving: points.reverse()
	return points.map(func(p): return p/get_parent().CELL+Vector2(3,3))

func _clear_step(cu: Dictionary, motion: Vector2) -> bool:
	var start: Vector2 = cu.pos
	for other in customers:
		if is_same(other,cu): continue
		var nearest := start
		if not motion.is_zero_approx():
			nearest = Geometry2D.get_closest_point_to_segment(other.pos,start,start+motion)
		if nearest.distance_squared_to(other.pos) < GAP*GAP:
			# Allow separating motion even if rounding left the pair just inside the gap.
			if motion.is_zero_approx() or motion.dot(start-other.pos)<=0: return false
	return true

func _on_walkway(cu: Dictionary, at: Vector2) -> bool:
	var p: Vector2 = (at-Vector2(3,3))*get_parent().CELL
	# 다른 행인을 피할 때에도 우편함 쪽으로 비켜서지 않는다.
	var box: Vector3 = get_parent().post.mailbox.global_position
	if p.distance_squared_to(Vector2(box.x, box.z)) < 1.8 * 1.8: return false
	if cu.state in ["pass","away","return_walk","to_seat"]:
		if cu.state in ["to_seat","return_walk"] and cu.path[0].x>6.8 and p.y<11.85:
			# The path branches out to the two parasol chairs past the platform.
			var local_x: float = p.x - get_parent().yard_shift
			return local_x > (12.0 if p.y<4.5 else 14.0) and local_x<18.4
		return (p.y >= 11.77 and p.y <= 15.73) or (p.x >= -15.73 and p.x <= -11.77 and p.y <= 15.73)
	if p.y > 9.8: return (absf(p.x)<1.4 or p.y>11.85) and p.y<=15.7
	var cell := Vector2i(at.round())
	return astar.is_in_boundsv(cell) and not astar.is_point_solid(cell)

# The same lane frame applies before and after the bend.
func _lane_axis(cu: Dictionary) -> Vector2:
	if cu.path.is_empty() or cu.state not in ["pass","away"]: return Vector2.ZERO
	var sign_x := signf(cu.end-DOOR.x)
	var lane := MIDDLE + sign_x*LANE_WIDTH
	var target: Vector2 = (cu.path[0]-Vector2(3,3))*get_parent().CELL
	if is_equal_approx(target.y,lane): return Vector2(sign_x,0)
	if is_equal_approx(target.x,-_side_x(lane)): return Vector2(0,sign_x)
	return Vector2.ZERO

# At a crossing, slide past the other walker along the contact tangent.
# Never alternate between random avoidance angles or back up in a queue.
func _crossing_step(cu: Dictionary, motion: Vector2) -> Vector2:
	if _clear_step(cu,motion): return motion
	for other in customers:
		if is_same(cu,other): continue
		var diff: Vector2 = other.pos-cu.pos
		if diff.distance_to(motion)>=GAP: continue
		var tangent := diff.orthogonal().normalized()
		var amount := motion.dot(tangent)
		if absf(amount)<motion.length()*0.2: return Vector2.ZERO
		if not other.path.is_empty():
			var direction: Vector2 = Vector2(other.path[0])-other.pos
			if direction.normalized().dot(motion.normalized())>0.8: return Vector2.ZERO
		var slide := tangent*amount
		if _on_walkway(cu,cu.pos+slide) and _clear_step(cu,slide): return slide
	return Vector2.ZERO

func _street_step(cu: Dictionary, to: Vector2, step: float) -> Vector2:
	var axis := _lane_axis(cu)
	var ahead := to.dot(axis)
	var lateral := axis.orthogonal()
	var width: float = LANE_WIDTH/get_parent().CELL
	var offset := -to.dot(lateral)
	if not cu.has("passing") and (ahead < 0.1 or absf(offset)>0.04):
		# Door, corner or a join from the seating area.
		return _crossing_step(cu,to.limit_length(step))
	var leader: Dictionary = {}
	var gap := INF
	var middle_free := true
	var can_merge := true
	var passed := true
	for other in customers:
		if is_same(cu,other): continue
		var diff: Vector2 = other.pos-cu.pos
		var along := diff.dot(axis)
		var across := offset+diff.dot(lateral)
		if other.has("passing") or (absf(across-width)<width*0.6 and absf(along)<ahead+1.0):
			middle_free = false
		if other.node.get_instance_id() == cu.get("passing") and along > -0.76: passed = false
		if absf(across)>0.55: continue
		if absf(along)<0.76: can_merge = false
		if along>0 and along<gap and _lane_axis(other)==axis:
			leader = other
			gap = along
	if not cu.has("passing") and middle_free and gap<1.35 and cu.pace>leader.pace:
		# Allow for both lane changes and the distance gained on the leader.
		var needed: float = (gap+1.05)*cu.pace/(cu.pace-leader.pace)+1.1
		if ahead>needed and (leader.path[0]-cu.pos).dot(axis)>needed:
			cu.passing = leader.node.get_instance_id()
			passed = false
			cu.merge = false
			cu.shift = 0.0
	if cu.has("passing"):
		# A crossing can delay a pass. Rejoin behind the leader if necessary
		# and always finish the lateral leg before consuming the waypoint.
		if (passed and can_merge) or ahead<0.85: cu.merge = true
		var phase := move_toward(cu.shift,0.0 if cu.merge else 1.0,step/1.25)
		var side := clampf(width*smoothstep(0,1,phase)-offset,-step*0.8,step*0.8)
		var forward := sqrt(maxf(0,step*step-side*side))
		var motion := axis*clampf(ahead,0,forward)+lateral*side
		if _clear_step(cu,motion):
			cu.shift = phase
			if phase==0: cu.erase("passing")
			return motion
		if cu.merge and ahead>0.85:
			var straight := axis*step
			if _clear_step(cu,straight): return straight
		return Vector2.ZERO
	if gap<1.35:
		var follow: float = leader.pace/cu.pace + (gap-0.84)*2.5
		step = minf(step*clampf(follow,0,1),maxf(0,gap-GAP-0.005))
	return _crossing_step(cu,to.limit_length(step))

var checkout: Array = []
var places: Array[Vector2i] = []

func _rebuild_nav() -> void:
	super()
	for f in furniture:
		if is_counter(f): astar.set_point_solid(f.cell-_ffront(f))
	places.clear()

# Keep the entrance and every fixture accessible even with a full line.
func _plan_line() -> void:
	var head := _stand_cell(_counter())
	var fronts := []
	for f in furniture:
		if f.has("slots") or is_counter(f): fronts.append(_stand_cell(f))
	places = [head]
	for direction in DIRS:
		var line: Array[Vector2i] = [head]
		for i in range(1,4):
			var cell: Vector2i = head + direction*i
			if not in_room(cell) or cell==DOOR-Vector2i.DOWN or cell in fronts or astar.is_point_solid(cell): break
			astar.set_point_solid(cell)
			if _path(DOOR,head).is_empty() or fronts.any(func(p): return _path(DOOR,p).is_empty()):
				astar.set_point_solid(cell,false)
				break
			line.append(cell)
		for cell in line.slice(1): astar.set_point_solid(cell,false)
		if line.size()>places.size(): places = line

func _route_around_line(cu: Dictionary, target: Vector2i) -> void:
	var reserved := []
	for i in mini(places.size(),checkout.size()):
		var cell := places[i]
		if cell!=target and cell!=cu.cell:
			astar.set_point_solid(cell)
			reserved.append(cell)
	var route := _path(cu.cell,target)
	for cell in reserved: astar.set_point_solid(cell,false)
	if route.is_empty(): route = _path(cu.cell,target)
	cu.path = route.slice(1)
	if cu.path.is_empty() and cu.pos!=Vector2(target): cu.path = [target]

func _queue_step(cu: Dictionary) -> bool:
	if cu.has("register"): return true
	if not cu.has("rank"):
		var desk: Dictionary = staff.idle_desk()
		if not desk.is_empty():
			cu.register = desk
			_route_around_line(cu,_stand_cell(desk))
			return true
	if places.is_empty(): _plan_line()
	if not cu.has("rank"):
		checkout.append(cu)
		cu.rank = -1
	var rank := checkout.find_custom(func(other): return is_same(cu,other))
	if rank>=places.size(): return false
	if cu.rank!=rank:
		cu.rank = rank
		_route_around_line(cu,places[rank])
	return rank==0 or not cu.path.is_empty()

func _walk_step(cu: Dictionary, to: Vector2, step: float) -> Vector2:
	# Measure progress toward this waypoint, including failed passes and
	# oscillation. After a sustained deadlock yield body clearance for one leg.
	var goal := Vector2(cu.path[0])
	if cu.get("leg")!=goal:
		cu.leg = goal
		cu.erase("escape")
		cu.best = INF
	if to.length()<cu.best-0.08:
		cu.best = to.length()
		cu.stalled = 0.0
	cu.stalled += step
	if cu.stalled>2.0 and not cu.has("escape"):
		cu.escape = true
		cu.erase("passing")
		cu.erase("detour")
	if cu.has("escape"): return to.limit_length(step)
	if cu.state in ["pass","away"]:
		if cu.has("detour"):
			var shift: Vector2 = cu.detour.limit_length(step)
			if shift.length()>0.001 and _clear_step(cu,shift):
				cu.detour -= shift
				return shift
			cu.erase("detour")
		var stride := _street_step(cu,to,step)
		if cu.has("passing") or not stride.is_zero_approx():
			cu.blocked = 0.0
			return stride
		cu.blocked = cu.get("blocked",0.0)+step
		if cu.blocked<0.65: return Vector2.ZERO
		cu.blocked = 0.0
		var axis := _lane_axis(cu)
		for other in customers:
			var diff: Vector2 = other.pos-cu.pos
			if diff.dot(axis)>0 and diff.length()<0.8 and _lane_axis(other)==axis: return Vector2.ZERO
		cu.detour = _make_room(cu,to.normalized())
		return Vector2.ZERO
	var motion := to.limit_length(step)
	# Reserve the last place at the fixture in arrival order.
	if cu.state=="in" and cu.path.size()==1 and (to.length()<0.95 or cu.has("ticket")):
		if not cu.has("ticket"):
			cu.ticket = queue_number
			queue_number += 1
		for other in customers:
			if other.get("ticket",queue_number) >= cu.ticket: continue
			if other.path.size()==1 and other.path[0]==cu.path[0]:
				return Vector2.ZERO
	else:
		cu.erase("ticket")
	# Begin yielding before contact so both walkers have room to pass.
	var forward := to.normalized()
	if cu.state in ["return_walk","to_seat"] and not to.is_zero_approx():
		if not cu.has("probe") or cu.probe.distance_to(cu.pos)>0.32:
			cu.probe = cu.pos
			cu.blocked = 0.0
		cu.blocked += step
		if cu.blocked>0.65:
			cu.blocked = 0.0
			cu.detour = _make_room(cu,forward)
		if cu.has("detour"):
			var shift: Vector2 = cu.detour.limit_length(step)
			if shift.length()>0.001 and _on_walkway(cu,cu.pos+shift) and _clear_step(cu,shift):
				cu.detour -= shift
				return shift
			cu.erase("detour")
	var right := Vector2(-forward.y,forward.x)
	var steer := 0.0
	for other in customers:
		var diff: Vector2 = other.pos-cu.pos
		var along := forward.dot(diff)
		var lateral := right.dot(diff)
		if along<=0 or along>minf(1.35,to.length()+0.2) or absf(lateral)>=GAP: continue
		if other.path.is_empty():
			if to.distance_to(diff)<0.1: return Vector2.ZERO
		else:
			var ahead := Vector2(other.path[0])-Vector2(other.pos)
			if ahead.normalized().dot(forward)>0.8 or (ahead.normalized().dot(forward)>-0.65 and ahead.dot(diff)>0):
				if (diff-motion).length()<GAP: return Vector2.ZERO
				continue
		var turn := atan2(GAP-absf(lateral),along)
		if turn>absf(steer): steer = -turn if lateral>0.1 else turn
	if steer==0 and _clear_step(cu,motion):
		if _on_walkway(cu,cu.pos+motion): return motion
		# Slide along the edge until the next leg of the sidewalk opens up.
		for axis in [Vector2(motion.x,0),Vector2(0,motion.y)]:
			var slide: Vector2 = axis.normalized()*step
			if not slide.is_zero_approx() and _on_walkway(cu,cu.pos+slide) and _clear_step(cu,slide): return slide
	for angle in [steer,0.0,0.55,-0.55,1.05,-1.05,1.62,-1.62,2.1,-2.1,2.65,-2.65]:
		var offset := motion.rotated(angle)
		if _on_walkway(cu,cu.pos+offset) and _clear_step(cu,offset):
			return offset
	return Vector2.ZERO

# When a group closes around a crossing, take a full step into the clearest
# gap instead of alternating between two blocked headings.
func _make_room(cu: Dictionary, forward: Vector2) -> Vector2:
	var best := Vector2.ZERO
	var score := -INF
	for i in 16:
		var offset := forward.rotated(i*TAU/16)*GAP
		if not _on_walkway(cu,cu.pos+offset) or not _clear_step(cu,offset): continue
		var space := 1.4
		for other in customers:
			if not is_same(cu,other): space = minf(space,other.pos.distance_to(cu.pos+offset))
		var value := space+offset.dot(forward)*0.25
		if value>score:
			score = value
			best = offset
	return best

func _update_customer(cu: Dictionary, dt: float) -> bool:
	# 집은 직후부터 이동, 줄 서기, 계산을 모두 실제 영업 시간으로 잰다.
	if cu.state in ["topay","pay"]:
		cu.checkout_time += dt
	if cu.state=="topay" and not _queue_step(cu): return true
	if cu.state in ["topay","pay"] and not cu.has("register") and cu.path.is_empty() and get_parent().delivery.stocker.owner_away():
		return true
	if cu.state=="return_walk" and cu.path.size()==cu.street_count:
		cu.state="away"
	# Street bends are guides, not service points. Don't turn back to touch
	# a marker when two walkers have already passed it abreast.
	if not cu.path.is_empty() and cu.state in ["enter","exit","in","topay"]:
		var target := Vector2(cu.path[0])
		var entering: bool = cu.state=="enter" and absf(cu.pos.x-DOOR.x)<0.4
		var exiting: bool = cu.state=="exit" and cu.pos.y>=DOOR.y
		if cu.state=="exit" and target==Vector2(DOOR) and cu.pos.y<=6.14 and cu.get("door_wait",0.0)<1.5:
			# Wait inside the doorway until there is a gap in the near lane.
			for other in customers:
				if is_same(cu,other) or other.pos.y<6.55: continue
				if other.pos.x>2.27 and other.pos.x<4.4:
					cu.door_wait = cu.get("door_wait",0.0)+dt
					return true
		if (cu.path.size()>1 or entering or exiting) and target.distance_to(cu.pos)<0.42:
			cu.cell = Vector2i(target)
			cu.path.pop_front()
	if not cu.path.is_empty() and not cu.has("passing") and cu.state in ["pass","away","to_seat","return_walk"]:
		var delta := Vector2(cu.path[0])-Vector2(cu.pos)
		if cu.path.size()>1:
			var onward := Vector2(cu.path[1])-Vector2(cu.path[0])
			var joining: bool = cu.state=="return_walk" and cu.path[0].x>6.8 and cu.path[1].x==3
			var reached := (delta.dot(onward)<=0 and delta.length()<0.7) or delta.length()<0.32
			if cu.state in ["pass","away"]:
				reached = delta.length()<0.09 or (delta.dot(onward)<0 and delta.length()<0.65)
			if reached and (not joining or (cu.pos.y-3)*get_parent().CELL>=11.85):
				cu.path.pop_front()
		elif cu.state=="pass" and absf(delta.x)<0.32:
			cu.path.pop_front()
	if cu.path.is_empty():
		if cu.state in ["to_seat","rest"]:
			decor.rest_step(cu,dt)
			return true
		if cu.state=="return_walk": cu.state="away"
	var previous: String = cu.state
	if cu.get("taking",0.0)>0:
		cu.taking-=dt
		return true
	if not cu.path.is_empty():
		dt *= cu.pace if cu.state in ["pass","away"] else _base_pace(cu)
	var alive := super(cu,dt)
	if previous == "enter" and cu.state == "in": ShopAudio.play("bell")
	if previous!=cu.state: cu.erase("ticket")
	if previous in ["pass","exit"] and cu.state=="away":
		cu.path = street_route(cu,false)
		if previous=="pass": cu.path.pop_front()
	if previous=="exit" and cu.state=="away" and cu.item!=null:
		decor.reserve(cu)
	if previous=="topay" and cu.state=="pay":
		cu.wait = staff.seconds(cu,hour()>=19.0)
	if previous=="pay" and cu.state=="exit":
		contest.checkout(cu.checkout_time,cu.checkout_time <= PATIENCE * 0.30)
		if not cu.has("register"): checkout.pop_front()
		cu.erase("rank")
		_route_around_line(cu,DOOR)
		records.guest_left(cu.checkout_time <= PATIENCE * 0.30, cu)
		if cu.checkout_time <= PATIENCE * 0.30:
			_satisfied_purchase(cu)
		cu.erase("register")
		_save_stock()
	elif previous!=cu.state and cu.state in ["in","exit"] and not checkout.is_empty():
		_route_around_line(cu,DOOR if cu.state=="exit" else _stand_cell(cu.shelf))
	return alive

func _charm_bonus() -> float:
	var cap := 200.0 if merchant.expanded else 100.0
	return 0.10 * clampf(staff.attraction() / cap, 0.0, 1.0)

func _satisfied_purchase(cu: Dictionary) -> void:
	var id: String = cu.animal
	purchases[id] = purchases.get(id,0) + 1
	if randf() < 0.15 + staff.bonus(cu,4):
		decor.give_gems(cu.pos,randi_range(1,2) if merchant.expanded else 1)
	if members.has(id) or favorites.get(id,cu.item.id) != cu.item.id: return
	var tier := floori(GUESTS.find(id)/10.0)
	var extra := maxi(0,tier-4)
	var rule: Array = REGULAR_RULES[mini(tier,4)]
	if purchases[id] < rule[0]+extra: return
	if randf() >= (rule[1]-extra)/100.0 + _charm_bonus() + staff.bonus(cu,0): return
	members[id] = true
	contest.add("단골")
	ShopAudio.play("jingle")
	var count := members.size()
	if MILESTONES.has(count):
		decor.give_gems(cu.pos,MILESTONES[count])
	if count == 20: decor.refresh()
	if count in Decor.THRESHOLDS.values(): research_unread = true
	if regulars.visible: regulars.refresh(self)
	set_regular_alert(regular_unread or not regulars.visible)

func set_regular_alert(unread: bool) -> void:
	regular_unread = unread
	menu_alert.visible = unread or research_unread or not staff.applicants.is_empty()
	research_alert.visible = research_unread
	guest_alert.visible = unread

func _take_product(cu: Dictionary, slot: int) -> void:
	if cu.shelf.has("doors"):
		cu.taking = 0.54
		get_parent().take_drink(cu, slot)
	super(cu, slot)
	if contest.tracking("무품절") and _stock_count(cu.item.id) == 0:
		contest._ensure_year(self)
		contest.data.empty = true
	var f: Dictionary = cu.shelf
	if f.get("storage","") == "shelf":
		var start := slot - slot % PER_PRODUCT
		if f.get("loading", -1) != start and f.slots.slice(start, start + PER_PRODUCT).count("") == mini(PER_PRODUCT,f.slots.size()-start):
			_set_section(f, start, "")

func _complete_sale(it: Dictionary, cell: Vector2) -> void:
	contest.sale(self,it)
	records.sale(it.id, sale_price(it))
	super(it,cell)

func _sale_reward(amount: int, cell: Vector2, level_up := false) -> void:
	ShopAudio.play("jingle" if level_up else "register")
	get_tree().create_timer(0.39,false,false,true).timeout.connect(ShopAudio.play.bind("coin"))
	get_parent().fly_reward(cell, money_label, amount, Color("ffd447"), Callable(), level_up)

func _float_text(t: String, at: Vector2, col: Color) -> void:
	get_parent().popup(t, pos_cell(at + Vector2(0, 36 if not t.ends_with("도착!") else 80)), col)

func _left_empty(_cu: Dictionary) -> void:
	records.guest_empty(_cu)

func _save_stock() -> void:
	if not decor.save(): _hint("재고를 저장하지 못했어요")
	records.save()

func _receive(id: String) -> void:
	super(id)
	_save_stock()

func _place_order(id: String, option: int) -> void:
	var before := money
	super(id, option)
	if money != before:
		if contest.tracking("발주"):
			contest.add("발주")
			contest._ensure_year(self)
			contest.data.orders += before-money
		ShopAudio.play("box")
		_save_stock()
		_clear_order_hint()

func _send_truck() -> void:
	get_parent().delivery.enqueue()

func needs_fixture(id: String) -> bool:
	return _capacity(id) <= _stock_count(id)

var fixture_notice: ColorRect

func show_fixture_notice(id: String) -> void:
	if is_instance_valid(fixture_notice): return
	ShopAudio.play("pop")
	var kind: String = STORAGE.get(id, "shelf")
	fixture_notice = ColorRect.new()
	fixture_notice.color = Color("21162799")
	fixture_notice.theme = order_panel.theme
	fixture_notice.size = Vector2(360, SH)
	order_panel.get_parent().add_child(fixture_notice)
	var card := Panel.new()
	card.size = Vector2(214, 158)
	card.position = (fixture_notice.size - card.size) / 2
	card.add_theme_stylebox_override("panel", _inset("fffaf0", "c38555", Vector4.ZERO))
	fixture_notice.add_child(card)
	var icon := TextureRect.new()
	icon.texture = load("res://art/" + ("out/freezer" if kind == "freezer" else kind) + ".png")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.position = Vector2(80, 12)
	icon.size = Vector2(54, 54)
	card.add_child(icon)
	_caption(card, NAMES[kind] + "가 필요해요", Rect2(0, 69, 214, 25), 16)
	var ok := Button.new()
	ok.text = "확인"
	_gold_btn(ok)
	ok.position = Vector2(57, 105)
	ok.size = Vector2(100, 38)
	card.add_child(ok)
	ok.pressed.connect(fixture_notice.queue_free)

func _order(id: String) -> void:
	if not decor.unlocked(id) or pending.has(id): return
	if needs_fixture(id):
		show_fixture_notice(id)
		return
	if _max_count(id)==0: return
	super(id)

func _clear_order_hint() -> void:
	var message := hint_label.text
	await get_tree().create_timer(2.2).timeout
	if hint_label.text == message: _hint("")

func _tick_orders(_dt: float) -> void:
	# Stocker commits each slot as the product reaches the shelf.
	pass

func _refresh_ui() -> void:
	super()
	if order_panel and order_panel.visible:
		for it in ITEMS:
			var row: Dictionary = order_rows[it.id]
			var btn: Button = row.btn
			row.card.visible = decor.unlocked(it.id)
			if not row.card.visible or pending.has(it.id): continue
			if btn.disabled:
				btn.text = "발주"
				btn.disabled = false
				row.hit.disabled = false
		for id in pending:
			order_rows[id].btn.text = "%d개\n%s" % [pending[id].amount, get_parent().delivery.status(id)]

var layout_path := "user://shop_layout_v2.cfg"
const DIRS := [Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP,Vector2i.LEFT]

func _fcells(f, _at=null, _flip=null) -> Array:
	return [f.cell]

func _ffront(f) -> Vector2i:
	return DIRS[f.get("turn",0 if is_counter(f) else 1)]

func _owner_cell() -> Vector2i:
	var desk = _counter()
	return desk.cell - _ffront(desk) if desk else counter_cell-Vector2i.DOWN

func _stand_cell(f) -> Vector2i:
	if f.kind=="freezer" and f.cell.y==ROWS: return DOOR
	return f.cell + _ffront(f)

const NAMES := {"shelf":"진열대","fridge":"냉장고","counter":"계산대","freezer":"냉동고"}
var blocked_cell := Vector2i(-99,-99)

func validate(final_check := true) -> String:
	blocked_cell = Vector2i(-99,-99)
	var used := {}
	for f in furniture:
		var c: Vector2i = f.cell
		if not in_room(c) and not (f.kind=="freezer" and c.y==ROWS and c.x>=0 and c.x<COLS):
			return "격자 안에 놓아 주세요"
		if c==DOOR or c==DOOR-Vector2i.DOWN: return "입구는 비워 주세요"
		if used.has(c): return "다른 가구가 있어요"
		used[c] = true
	for desk in furniture:
		if not is_counter(desk): continue
		var clerk: Vector2i = desk.cell-_ffront(desk)
		if not in_room(clerk) or used.has(clerk) or clerk==DOOR-Vector2i.DOWN:
			blocked_cell = clerk
			return "계산대 뒤에 일할 자리가 필요해요"
		used[clerk] = true
		var customer: Vector2i = desk.cell+_ffront(desk)
		if used.has(customer):
			blocked_cell = customer
			return "계산대 앞에 손님 자리가 필요해요"
		used[customer] = false
	for f in furniture:
		var front: Vector2i = f.cell + _ffront(f)
		if f.kind=="freezer" and f.cell.y==ROWS:
			if front.x<0 or front.x>=COLS or front.y>ROWS+1:
				blocked_cell=front
				return "냉동고 앞이 인도를 벗어나요 · 회전해 주세요"
		elif not in_room(front):
			blocked_cell=front
			return "%s 앞이 매장 밖이에요 · 회전해 주세요" % label_of(f.kind)
		if used.get(front,false) or front==DOOR:
			blocked_cell=front
			return "%s 바로 앞 한 칸은 비워 주세요" % label_of(f.kind)
	if not final_check: return ""
	_rebuild_nav()
	for f in furniture:
		if f.has("slots") or is_counter(f):
			if not _path(DOOR,_stand_cell(f)).is_empty(): continue
			blocked_cell=_stand_cell(f)
			return "입구에서 빨간 칸까지 갈 수 없어요"
	return ""

func snapshot() -> Array:
	var result := []
	for f in furniture: result.append([f.cell,f.turn])
	return result

func apply_layout(data: Array) -> void:
	for i in furniture.size():
		furniture[i].cell = data[i][0]
		furniture[i].turn = data[i][1]
	counter_cell = _counter().cell
	_rebuild_nav()

func trim_furniture(count: int) -> void:
	while furniture.size()>count:
		var f: Dictionary = furniture.pop_back()
		if f.has("model"): f.model.queue_free()

func restore_layout() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(layout_path)!=OK: return false
	var data = cfg.get_value("shop","cells",[])
	var kinds = cfg.get_value("shop","kinds",[])
	if not data is Array or not kinds is Array or data.size()!=kinds.size() or kinds.is_empty() or kinds[0]!="counter": return false
	for i in data.size():
		var v = data[i]
		if not v is Array or v.size()!=2 or not v[0] is Vector2i or not v[1] is int or v[1]<0 or v[1]>3: return false
		var kind = kinds[i]
		if (i>0 and not equipment(kind)) or not decor.unlocked(kind): return false
	var original := snapshot()
	for kind in kinds.slice(1): furniture.append(make_fixture(kind))
	for i in data.size():
		furniture[i].cell = data[i][0]
		furniture[i].turn = data[i][1]
	if validate()!="":
		trim_furniture(1)
		apply_layout(original)
		return false
	apply_layout(data)
	return true

func save_layout() -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("shop","cells",snapshot())
	cfg.set_value("shop","kinds",furniture.map(func(f): return f.kind))
	return cfg.save(layout_path)==OK

func _set_mode(m: String) -> void:
	if m=="edit":
		if get_parent().delivery.busy:
			_hint("배송이 끝나면 배치할 수 있어요")
			return
		if edit_mode: return
		edit_mode = true
		mode = "edit"
		set_process(false)
		get_parent().layout.begin()
	else:
		if not edit_mode: return
		get_parent().layout.finish()
		decor.refresh()
		mode = ""
		edit_mode = false
		staff.reset_routes()
		for waiting in checkout: waiting.rank = -1
		for cu in customers:
			if cu.state in ["pass","away","enter","to_seat","rest","return_walk"]: continue
			if cu.state=="exit":
				cu.state="away"
				cu.pos=Vector2(DOOR)
				cu.path=street_route(cu,false)
				continue
			if not in_room(cu.cell) or astar.is_point_solid(cu.cell) or _path(DOOR,cu.cell).is_empty():
				cu.cell=DOOR
			cu.pos=Vector2(cu.cell)
			cu.state="topay" if cu.item!=null else "in"
			_go(cu,_stand_cell(_counter() if cu.item!=null else cu.shelf))
		set_process(true)

func _bottom_pick(what: String) -> void:
	if edit_mode: return
	if what=="건설":
		if drop_open: _toggle_drop()
		if order_panel.visible: _toggle_order()
		_hint("")
		decor.open_build_tab(0)
		return
	super(what)

func _toggle_drop() -> void:
	if not drop_open: _hint("")
	super()

func _menu_pick(what: String) -> void:
	if edit_mode:
		if drop_open: _toggle_drop()
		return
	if what in ["평점", "기록"]:
		if drop_open: _toggle_drop()
		if order_panel.visible: _toggle_order()
		_hint("")
		if what == "평점": records.open_rating()
		else: records.open_records()
		return
	if what in ["물품 연구", "손님", "설정", "직원 고용"]:
		if drop_open: _toggle_drop()
		if order_panel.visible: _toggle_order()
		_hint("")
		if what == "직원 고용":
			staff.open()
		elif what == "설정":
			decor.open_audio()
		elif what == "손님":
			regulars.open(self)
			if regular_unread:
				set_regular_alert(false)
				_save_stock()
		else:
			decor.open_research()
		return
	super(what)
