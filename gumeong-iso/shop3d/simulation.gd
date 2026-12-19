extends "res://main.gd"

var GUESTS := preload("res://shop3d/regulars.gd").NAMES.keys()
var STAFF_CANDIDATES := GUESTS.filter(preload("res://shop3d/guest_variants.gd").can_hire)
var staff := preload("res://shop3d/staff.gd").new()
var merchant := preload("res://shop3d/merchant.gd").new()
var investor := preload("res://shop3d/investor.gd").new()
var contest := preload("res://shop3d/contest.gd").new()
const Decor = preload("res://shop3d/decor.gd")
var decor: Decor
var decor_path := "user://shop_decor_v1.cfg"
const PATIENCE := 16.0
const REGULAR_RULES := [[5,12],[6,10],[7,8],[8,6],[10,4]]  # 대표님 2026-12-18: 단골이 너무 빨리 생김 (예전 [[3,30],[4,25],[5,20],[6,15],[8,10]])
const MILESTONES := {5:3,10:5,30:10}
var members := {}
var favorites := {}
var research_unread := false
var purchases := {}
var regular_unread := false
var regulars := preload("res://shop3d/regulars.gd").new()
var records := preload("res://shop3d/records.gd").new()
var saved_slots := []
var saved_upgrades := []
const Corner = preload("res://shop3d/corner.gd")
const Upgrade = preload("res://shop3d/upgrade.gd")
var display_order := [] # 이전 저장 형식
const FIXTURE_COST := {"counter":1000,"shelf":500,"fridge":1000,"freezer":1500}
const PER_PRODUCT := 10 * 2

func _build_room() -> void:
	pass

func _unhandled_input(_event: InputEvent) -> void:
	pass

# 확인용 치트: -- cheat 로 켜면 따로 저장하고 돈·다이아 가득, 잠금 없음, 4배속 (대표님 2026-12-18)
var cheat := "cheat" in OS.get_cmdline_user_args()

func _ready() -> void:
	if cheat:
		decor_path = "user://cheat_decor.cfg"
		layout_path = "user://cheat_layout.cfg"
		_apply_cheat.call_deferred()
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
	if not restore_layout() and merchant.expanded:
		_rebuild_nav()
	for i in mini(saved_upgrades.size(),furniture.size()):
		Upgrade.restore(furniture[i],saved_upgrades[i])
	saved_upgrades.clear()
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
	var desk := make_fixture("counter")
	desk.cell = counter_cell
	desk.turn = 1
	desk.paid = 0
	furniture.append(desk)

func _counter():
	for f in furniture:
		if is_counter(f): return f
	return null

const EQUIPMENT := ["shelf","fridge","freezer","counter"]
const CORNER_SIZE := 4
const CORNERS := {
	"corner_meat":"정육", "corner_produce":"채소과일", "corner_fish":"수산", "corner_bakery":"베이커리",
	"corner_deli":"즉석반찬", "corner_dairy":"유제품", "corner_snacks":"과자간식", "corner_home":"생활용품"
}
const STORE_FIXTURES := {
	"cvs_counter":{"title":"신형 포스 계산대","cost":5000,"model":"store/계산대","role":"counter"},
	"cvs_shelf":{"title":"신형 양면 진열대","cost":3000,"model":"store/양면선반","role":"shelf"},
	"cvs_fridge":{"title":"고급 쇼케이스 냉장고","cost":5000,"model":"store/음료냉장고","role":"fridge"},
}
const STORAGE := {"drink":"fridge","icecream":"freezer","hotbar":"warmer","warm_coffee":"warmer","frozen":"freezer","cupcoffee":"coffee","slush_cup":"slush","magazine":"magazine","umbrella":"umbrella"}
## 물품이 들어가는 가구 종류와 우선순위 (앞이 먼저, 대표님 2026-12-17). 없으면 일반 진열대만
## candy = 사탕 진열대, shelf = 일반 진열대(나무·철제·양면 등), fridge = 냉장고, freezer = 냉동고
const PLACES := {
	"candy":["candy","shelf"], "jjondeugi":["candy","shelf"], "dalgona":["candy","shelf"],
	"apollo":["candy","shelf"], "ppopai":["candy","shelf"], "gum":["candy","shelf"],
	"snack":["shelf","candy"], "drink":["fridge","shelf"], "icecream":["freezer"],
	# 편의점 신상품 (대표님 2026-12-17)
	"riceball":["fridge","shelf"], "sandwich":["fridge","shelf"], "lunchbox":["fridge","shelf"],
	"bananamilk":["fridge","shelf"], "frozen":["freezer"], "jelly":["candy","shelf"],
	"hotbar":["warmer"], "warm_coffee":["warmer"],   # 온장고: 핫바·따뜻한 음료 두는 곳
}
const SHELF_KINDS := ["shelf","candy"]  # 비어 있으면 어떤 물품이든 새로 받을 수 있는 칸

## 가구의 진열 종류: 사탕 진열대만 따로, 나머지는 보관 종류 그대로
func place_of(f: Dictionary) -> String:
	return "candy" if f.kind == "shelf_candy" else f.get("storage","")

func places_for(id: String) -> Array:
	if PLACES.has(id): return PLACES[id]
	return [STORAGE[id]] if STORAGE.has(id) else ["shelf"]

const AUTO_STORAGE := ["magazine","umbrella","slush"]  # 발주 없이 저절로 채우는 가구 (원가는 자동으로 빠짐). 슬러시도 발주 안 함 (대표님 2026-12-18)
## 쓰면 일정 확률로 다이아를 주는 가구: 가구 → 그걸 쓰는 물품 (대표님 2026-12-17)
const USES := {
	"microwave_counter": ["snack","ramen","jjondeugi","apollo","ppopai","lunchbox","frozen","riceball","hotbar"],
	"recycling_station": ["drink","cupcoffee","slush_cup","icecream","bananamilk","warm_coffee"],
	"snack_table": ["snack","ramen","jjondeugi","apollo","ppopai","drink","cupcoffee","slush_cup","icecream","candy","gum","dalgona",
		"riceball","sandwich","lunchbox","cupramen","bananamilk","hotbar","warm_coffee","jelly"],  # 앉아서 먹고 감
}
const USE_CHANCE := 0.5      # 산 물건에 맞는 가구가 있으면 들를 확률
const USE_GEM_CHANCE := 0.15 # 쓰고 나서 다이아가 나올 확률 (평상과 같음)
var auto_t := 0.0
var use_count := 0  # 가구를 쓴 손님 수 (테스트·기록용)  # 물품 → 들어가는 가구 종류

func is_counter(f: Dictionary) -> bool:
	return f.kind in ["counter","cvs_counter"]

func installed(kind: String) -> bool:
	return furniture.any(func(f): return f.kind==kind)

func equipment(kind: String) -> bool:
	return kind in EQUIPMENT or kind in STORE_FIXTURES or kind in merchant.FURNITURE or kind in CORNERS

func cost_of(kind: String) -> int:
	if kind in CORNERS: return Corner.build_cost(kind)
	if kind in STORE_FIXTURES: return STORE_FIXTURES[kind].cost
	return merchant.FURNITURE[kind][1] if kind in merchant.FURNITURE else FIXTURE_COST[kind]

func label_of(kind: String) -> String:
	if kind in CORNERS: return ("채소·과일" if kind=="corner_produce" else CORNERS[kind]) + " 코너"
	if kind in STORE_FIXTURES: return STORE_FIXTURES[kind].title
	return merchant.FURNITURE[kind][0] if kind in merchant.FURNITURE else NAMES[kind]

func make_fixture(kind: String) -> Dictionary:
	var id := kind
	if kind in STORE_FIXTURES: kind = STORE_FIXTURES[kind].role
	var f := {"kind":id,"cell":Vector2i.ZERO,"turn":0,"flip":false,
		"paid":cost_of(id),"stars":0,"pity":0,"base_slots":0}
	if Corner.GOODS.has(kind): Corner.restore(f)
	if kind=="counter" or kind in CORNERS: return f
	f.want = []
	f.slots = []
	# 두 개씩 연속된 낱개 인덱스가 화면의 한 칸이다.
	var count := PER_PRODUCT * (2 if kind=="shelf" else 1)
	if kind in merchant.FURNITURE:
		count = merchant.FURNITURE[kind][3]
		kind = merchant.FURNITURE[kind][2]
	f.storage = kind
	f.base_slots = count
	f.sections = maxi(1,ceili(float(count)/PER_PRODUCT))
	f.width = maxi(1,count / f.sections)
	f.want.resize(count)
	f.want.fill("" if kind=="shelf" else STORAGE.find_key(kind))
	f.slots.resize(f.want.size())
	f.slots.fill("")
	return f

func _refresh_shelf(_f) -> void:
	# The 3D view updates individual products each frame.
	pass

func _set_section(f: Dictionary, start: int, id: String) -> void:
	for j in range(start,start+f.width):
		f.want[j] = id
	if not f.has("goods"): return
	var first: int = (start / f.width) * PER_PRODUCT
	for j in range(first,mini(f.base_slots,first+PER_PRODUCT)):
		if f.goods[j] != null:
			f.goods[j].queue_free()
			f.goods[j] = null
	if id != "" and f.has("model"): get_parent().fill_section(f, start)

func _restore_slots(stock: Dictionary) -> void:
	var section := 0
	for i in furniture.size():
		var f: Dictionary = furniture[i]
		if not f.has("slots"): continue
		var saved: Array = saved_slots[i] if i < saved_slots.size() else []
		for start in range(0, f.slots.size(), f.width):
			var cells := saved.slice(start, start + f.width)
			if f.get("storage","") == "shelf":
				if saved_slots.is_empty() and section < display_order.size():
					cells.resize(f.width)
					cells.fill(display_order[section])
				section += 1
			for offset in cells.size():
				var id: String = cells[offset]
				if stock.get(id, 0) <= 0 or not place_of(f) in places_for(id): continue
				if f.want[start] == "": _set_section(f, start, id)
				if f.want[start] != id: continue
				f.slots[start + offset] = id
				stock[id] -= 1
	saved_slots.clear()
	display_order.clear()

# 다른 배송이 기존 묶음을 채운 뒤 추가로 쓸 묶음만 예약한다.
func _capacity(id: String) -> int:
	var capacity := super._max_count(id)
	var mine: Array = places_for(id).filter(func(p): return p in SHELF_KINDS)
	if mine.is_empty(): return capacity
	var available := []  # [진열 종류, 칸 수]
	for f in furniture:
		if not place_of(f) in mine: continue
		for start in range(0,f.want.size(),f.width):
			if f.want[start]=="": available.append([place_of(f),f.width])
	for other in pending:
		if other == id: continue
		var theirs: Array = places_for(other).filter(func(p): return p in SHELF_KINDS)
		if theirs.is_empty(): continue
		var space := super._max_count(other) - _stock_count(other)
		var extra: int = pending[other].remaining - space
		var k := 0
		while extra>0 and k < available.size():
			if available[k][0] in theirs:
				extra -= available[k][1]
				available.remove_at(k)
			else: k += 1
	for a in available: capacity += a[1]
	return capacity

func _max_count(id: String) -> int:
	return _capacity(id) if decor and decor.unlocked(id) else 0

# 배송과 저장 복원에서 같은 순서로 빈 낱개 자리를 찾는다.
func next_section(id: String, count: int) -> Dictionary:
	for place in places_for(id):
		for wanted in [id, ""]:
			if wanted == "" and not place in SHELF_KINDS: break
			for f in furniture:
				if place_of(f) != place: continue
				for start in range(0, f.slots.size(), f.width):
					if f.want[start] != wanted: continue
					var entries := []
					for j in range(start,start+f.width):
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
		investor.refresh_prices()
		money -= staff.payroll()
		if money < 0: money = 2000  # 월급으로 마이너스가 되면 모자란 돈에 2,000원을 더 줌 (대표님 2026-12-19)
		_refresh_money_label()
		investor.new_month()
		merchant.new_month()
		decor.platform_gems = 0
		if month == 3: # 매년 3월 다이아 1개
			decor.give_gems(Vector2(counter_cell),1)
		contest.start_day(self)
		_save_stock()
	investor.tick(dt)
	staff.tick_orders(dt)
	Corner.tick(self,dt)
	merchant.tick(dt)
	decor.tick_research(dt)
	_tick_lab_box()
	auto_t += dt
	if auto_t >= 8.0:
		auto_t = 0.0
		_auto_refill()

func _spawn_customer() -> void:
	# 길 위와 가게 안을 합산하고, 이미 걷는 손님은 그대로 둔다.
	var limit := 12 if hour() >= 19.0 else 15
	if customers.size() >= roundi(limit * (1.0 + _charm_ratio())): return
	super()
	var cu: Dictionary = customers.back()
	cu.animal = GUESTS[randi_range(0,19) if randf()<0.7 else randi_range(20,GUESTS.size()-1)]
	cu.checkout_time = 0.0
	cu.side_route = randf() < 0.56
	# Keep pace variation independent of shopping rolls.
	# 양방향 보행 범위가 중앙에서 일부 겹치도록 개인별 위치를 정한다.
	cu.pace = _base_pace(cu) * lerpf(0.75,1.3,fposmod(walker_number * 0.618034,1.0))
	cu.lane_off = randf_range(0.08, MAX_LANE_OFFSET)
	walker_number += 1
	var route := street_route(cu, true)
	cu.pos = route.pop_front()
	# A slower animal may still be at the same off-camera spawn point.
	var outward := Vector2.UP if cu.pos.y<0 else Vector2(signf(cu.pos.x-3),0)
	while not _clear_step(cu, Vector2.ZERO):
		cu.pos += outward * GAP
	cu.path = route
	if get_parent().front.underground:
		get_parent().front.underground.arrive(cu.node)

var walker_number := 0
var queue_number := 0
const GAP := 0.63 # 1.94 world units between body centers
const MIDDLE := 13.75
const MAX_LANE_OFFSET := 2.28
const LANE_WIDTH := 5.9 / 3.0
# 왼쪽 인도 안쪽 칸은 가게 벽에서 조금 떨어져 걷기 (머리가 벽 안으로 들어가 보임, 대표님)
const WALL_GAP := 0.6
func _side_x(lane: float) -> float:
	return maxf(lane, MIDDLE - LANE_WIDTH + WALL_GAP)

func _base_pace(cu: Dictionary) -> float:
	var species := preload("res://shop3d/guest_variants.gd").model_id(cu.animal)
	return 0.30 if species == "turtle" else (0.46 if species in ["chick","hamster","penguin","duck","hen"] else 0.57)

func street_route(cu: Dictionary, arriving: bool) -> Array:
	var rightward: bool = cu.end > DOOR.x
	var left_branch := rightward == arriving
	var lane_w: float = LANE_WIDTH - cu.get("lane_off",0.0)
	var z := MIDDLE + (lane_w if rightward else -lane_w)
	var points := [Vector2(0 if arriving else (2.4 if rightward else -1.65),z)]
	# Leave room for the sign and pots along the storefront.
	var clear_z := z
	var bypass := lerpf(13.05,14.15,cu.get("lane_off",0.0)/MAX_LANE_OFFSET)
	if not rightward and get_parent().delivery.busy:
		# Keep the through lane intact outside the short unloading zone.
		points[0].y = maxf(13.45,bypass)
		points.append(Vector2(-4.6 if left_branch else 5.0,points[0].y))
	# 오른쪽 우편함은 장식 설치 여부와 관계없이 항상 있다.
	var obstruction := not left_branch or decor.built.has("Flowerpot") or decor.built.has("SandwichBoard")
	if not rightward and obstruction:
		clear_z = bypass if not left_branch else maxf(13.45,bypass)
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
		if other.state == "use" and other.use.kind == "snack_table": continue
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
			return local_x > (12.0 if p.y < 4.5 + get_parent().yard_z else 14.0) and local_x<18.4
		return (p.y >= 11.77 and p.y <= 15.73) or (p.x >= -15.73 and p.x <= -11.77 and p.y <= 15.73)
	if p.y > 9.8: return (absf(p.x)<1.4 or p.y>11.85) and p.y<=15.7
	var cell := Vector2i(at.round())
	return astar.is_in_boundsv(cell) and not astar.is_point_solid(cell)

# 직선 구간에서는 추월로 옆으로 움직여도 진행축을 유지한다.
func _lane_axis(cu: Dictionary) -> Vector2:
	if cu.path.is_empty(): return Vector2.ZERO
	var to := Vector2(cu.path[0])-Vector2(cu.pos)
	if cu.state in ["pass","away"]:
		var direction := signf(cu.end-DOOR.x)
		if to.x*direction > absf(to.y): return Vector2(direction,0)
		if to.y*direction > absf(to.x) and cu.pos.x < 0: return Vector2(0,direction)
	return to.normalized()

# 앞쪽 부채꼴 안에서만 비킨다. 가로막힌 한 걸음에만 겹침을 허용한다.
func _crossing_step(cu: Dictionary, motion: Vector2) -> Vector2:
	var straight_ok := _on_walkway(cu,cu.pos+motion)
	if straight_ok and _clear_step(cu,motion): return motion
	for angle in [0.35,-0.35,0.7,-0.7,1.05,-1.05,1.4,-1.4,PI/2,-PI/2]:
		var slide := motion.rotated(angle)
		if _on_walkway(cu,cu.pos+slide) and _clear_step(cu,slide): return slide
	var fallback := motion if straight_ok else Vector2.ZERO
	# ㄱ자 모서리에서는 경계를 따라 다음 인도까지 이동한다.
	for edge: Vector2 in [Vector2(motion.x,0),Vector2(0,motion.y)]:
		var slide := edge.normalized()*motion.length()
		if slide.is_zero_approx() or not _on_walkway(cu,cu.pos+slide): continue
		if _clear_step(cu,slide): return slide
		if fallback.is_zero_approx(): fallback = slide
	return fallback

func _street_step(cu: Dictionary, to: Vector2, step: float) -> Vector2:
	var axis := _lane_axis(cu)
	var side := Vector2(-axis.y,axis.x)
	var ahead := to.dot(axis)
	var nearest := minf(1.55,ahead+0.15)
	var across := 0.0
	var passing := false
	var alongside := false
	var found := false
	for other in customers:
		if is_same(cu,other) or (other.state=="use" and other.use.kind=="snack_table"): continue
		var diff: Vector2 = other.pos-cu.pos
		var along := diff.dot(axis)
		var separation := absf(diff.dot(side))
		if along < -GAP or along>=nearest or separation>GAP+0.1: continue
		var same_way := _lane_axis(other).dot(axis)>0.8
		if same_way and other.get("pace",0.0)>=cu.pace: continue
		# 어깨를 나란히 한 뒤에도 몸이 완전히 빠져나올 때까지 속도를 유지한다.
		if along<=0:
			if same_way: alongside = true
			continue
		if separation>GAP+0.01 and not same_way: continue
		nearest = along
		across = diff.dot(side)
		passing = same_way
		found = true
	if passing or alongside: step *= 1.25
	if alongside and not found and ahead>step:
		var straight := axis*step
		if _on_walkway(cu,cu.pos+straight) and _clear_step(cu,straight): return straight
	if found:
		# 가까운 쪽부터 검사하고 정면으로 마주치면 서로의 오른편으로 비킨다.
		var preferred := -1.0 if across>0.02 else 1.0
		for direction: float in [preferred,-preferred]:
			var shift := across+direction*(GAP+0.01)
			if absf(across)>GAP+0.01: shift = 0.0
			if absf(shift)>GAP*1.35: continue
			var offset := side*shift
			if not _on_walkway(cu,cu.pos+offset+axis*minf(nearest,ahead)): continue
			var turn := clampf(shift/maxf(nearest-0.45,0.15),-2.0,2.0)
			var motion := (axis+side*turn).normalized()*minf(step,to.length())
			if _on_walkway(cu,cu.pos+motion) and _clear_step(cu,motion): return motion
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
		if two_sided(f): fronts.append_array(shelf_sides(f))
		elif f.has("slots") or is_counter(f): fronts.append(_stand_cell(f))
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
	if cu.has("forced_exit"): return to.limit_length(step)
	if cu.state in ["pass","away"]:
		return _street_step(cu,to,step)
	var goal := Vector2(cu.path[0])
	if cu.get("leg")!=goal:
		cu.leg = goal
		cu.erase("escape")
		cu.best = INF
	if to.length()<cu.best-0.08:
		cu.best = to.length()
		cu.stalled = 0.0
	cu.stalled += step
	# 길이 막혀 1초 넘게 못 가면 돌아가지 말고 사람을 그냥 통과해서 간다 (대표님 2026-12-17)
	if cu.stalled>1.0 and not cu.has("escape"):
		cu.escape = true
		cu.erase("detour")
	if cu.has("escape"): return to.limit_length(step)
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
			cu.escape = true   # 비켜 돌지 않고 통과
			return motion
		if cu.has("detour"):
			var shift: Vector2 = cu.detour.limit_length(step)
			if shift.length()>0.001 and _on_walkway(cu,cu.pos+shift) and _clear_step(cu,shift):
				cu.detour -= shift
				return shift
			cu.erase("detour")
	var right := Vector2(-forward.y,forward.x)
	var steer := 0.0
	for other in customers:
		if other.state == "use" and other.use.kind == "snack_table": continue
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
	# 살짝 비켜 갈 수 있을 때만 비키고, 크게 돌거나 뒤로 돌아야 하면 그냥 통과 (대표님 2026-12-17)
	for angle in [steer,0.0,0.55,-0.55,1.05,-1.05]:
		var offset := motion.rotated(angle)
		if _on_walkway(cu,cu.pos+offset) and _clear_step(cu,offset):
			return offset
	if _on_walkway(cu,cu.pos+motion): return motion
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

func _auto_refill() -> void:
	for f in furniture:
		if not f.get("storage","") in AUTO_STORAGE: continue
		var id: String = STORAGE.find_key(f.storage)
		var cost: int = _item(id).cost
		for j in f.slots.size():
			if f.slots[j] != "" or money < cost: continue
			f.slots[j] = id
			money -= cost
	_refresh_money_label()

## 우산꽂이는 비나 눈이 올 때만 손님이 찾는다
func _stocked_shelves() -> Array:
	return super().filter(func(f): return f.get("storage","") != "umbrella" or weather in ["rain","snow"])

## 계산 뒤 산 물건에 맞는 가구(전자레인지·분리수거함 등)에 들를지
const MEAL_SECONDS := 4.0

func _free_chair(table: Dictionary) -> int:
	var sides := [-1, 1]
	for guest in customers:
		if is_same(guest.get("use"),table):
			sides.erase(guest.get("chair",0))
	return 0 if sides.is_empty() else sides[0]

func _maybe_use(cu: Dictionary) -> void:
	if cu.item == null or randf() >= USE_CHANCE: return
	var spots := furniture.filter(func(f): return USES.has(f.kind) and cu.item.id in USES[f.kind])
	spots = spots.filter(func(f): return f.kind != "snack_table" or _free_chair(f) != 0)
	if spots.is_empty(): return
	var f: Dictionary = spots.pick_random()
	var p := _path(cu.cell,_stand_cell(f))
	if p.size() < 2: return
	p.remove_at(0)
	cu.use = f
	if f.kind == "snack_table": cu.chair = _free_chair(f)
	cu.state = "use_go"
	cu.path = p

# 제자리에서 비키기를 반복해도 경유지에 가까워지지 않으면 진행으로 보지 않는다.
func _check_progress(cu: Dictionary, dt: float) -> void:
	var goal = cu.path.front() if not cu.path.is_empty() else null
	var distance := Vector2(cu.pos).distance_to(Vector2(goal)) if goal != null else 0.0
	if cu.get("last_state") != cu.state or cu.last_goal != goal or distance < cu.closest - 0.08:
		cu.last_state = cu.state
		cu.last_goal = goal
		cu.closest = distance
		cu.idle_time = 0.0
	cu.idle_time += dt
	if cu.idle_time < DAY_LEN: return

	# 계산·좌석 예약을 풀고, 미결제 상품만 돌려놓은 뒤 걸어서 퇴장한다.
	var rank := checkout.find_custom(func(other): return is_same(cu,other))
	if rank >= 0: checkout.remove_at(rank)
	for key in ["rank","register","ticket","seat","use","chair","taking"]:
		cu.erase(key)
	cu.forced_exit = true
	cu.item = null  # 퇴장 후 다시 좌석을 예약하지 않는다.
	if cu.state in ["in","pick","topay","pay"]:
		for it in cu.get("bag",[]):
			money += _put_stock(it.id,1) * it.cost
		cu.bag = []
		_refresh_ui()
		_save_stock()
	if cu.state in ["pass","enter","away","return_walk","to_seat","rest"]:
		if cu.state == "pass":
			cu.path.append_array(street_route(cu,false).slice(1))
		elif cu.state == "enter":
			cu.path = street_route(cu,false)  # 입장 전 cell은 실내 길찾기 범위 밖이다.
		elif cu.state in ["to_seat","rest"]:
			cu.path = cu.backtrack
		cu.state = "away"
	else:
		cu.state = "exit"
		_route_around_line(cu,DOOR)

func _update_customer(cu: Dictionary, dt: float) -> bool:
	if not cu.has("forced_exit"): _check_progress(cu,dt)
	if cu.state == "use":
		cu.wait -= dt
		if cu.wait > 0: return true
		use_count += 1
		if randf() < USE_GEM_CHANCE: decor.give_gems(cu.pos,1)
		cu.erase("use")
		cu.erase("chair")
		cu.state = "exit"
		cu.path = _path(cu.cell,DOOR)
		if cu.path.size() > 0: cu.path.remove_at(0)
		return true
	# 계산대 줄(또는 계산대)에 도착한 순간부터 줄 서기·주인 기다리기·계산만 잰다. 걸어가는 시간은 뺀다 (대표님 2026-12-17)
	if cu.state in ["topay","pay"]:
		if cu.path.is_empty(): cu.in_line = true
		if cu.get("in_line", false): cu.checkout_time += dt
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
	if not cu.path.is_empty() and cu.state in ["pass","away","to_seat","return_walk"]:
		var delta := Vector2(cu.path[0])-Vector2(cu.pos)
		if cu.path.size()>1:
			var onward := Vector2(cu.path[1])-Vector2(cu.path[0])
			# 좌석 복귀 경로의 마지막 지점. 인도 첫 점은 방향마다 달라 좌표로 판별할 수 없다.
			var joining: bool = cu.state=="return_walk" and cu.path.size()==cu.street_count+1
			var reached := (delta.dot(onward)<=0 and delta.length()<0.7) or delta.length()<0.32
			if cu.state in ["pass","away"]:
				reached = delta.length()<0.09 or (delta.dot(onward)<=0 and delta.length()<0.95)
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
	if previous == "enter" and cu.state == "in" and randf() < 0.3: _say(cu,["안녕하세요","안녕하세요!","오~"].pick_random())
	if previous!=cu.state: cu.erase("ticket")
	if previous in ["pass","exit"] and cu.state=="away":
		cu.path = street_route(cu,false)
		if previous=="pass": cu.path.pop_front()
	if previous=="exit" and cu.state=="away" and cu.item!=null:
		decor.reserve(cu)
	if previous=="topay" and cu.state=="pay":
		cu.wait = staff.seconds(cu,hour()>=19.0)
	if previous=="pay" and cu.state=="exit":
		Corner.checkout(self,cu.pos)
		contest.checkout(cu.checkout_time,cu.checkout_time <= PATIENCE * 0.30)
		if not cu.has("register"): checkout.pop_front()
		cu.erase("rank")
		_route_around_line(cu,DOOR)
		records.guest_left(cu.checkout_time <= PATIENCE * 0.30, cu)
		if cu.checkout_time <= PATIENCE * 0.30:
			if randf() < 0.35: _say(cu,["감사합니다","안녕히계세요","좋다!"].pick_random())
		elif randf() < 0.5: _say(cu,"아…")
		if cu.checkout_time <= PATIENCE * 0.30:
			_satisfied_purchase(cu)
		cu.erase("register")
		_save_stock()
		_maybe_use(cu)
	elif previous!=cu.state and cu.state in ["in","exit"] and not checkout.is_empty():
		_route_around_line(cu,DOOR if cu.state=="exit" else (cu.cell if cu.path.is_empty() else cu.path.back()))
	if cu.state == "use_go" and cu.path.is_empty():
		cu.state = "use"
		cu.wait = MEAL_SECONDS if cu.use.kind == "snack_table" else 1.6
	return alive

func _charm_ratio() -> float:
	var cap := 200.0 if merchant.expanded else 100.0
	return clampf(staff.attraction() / cap, 0.0, 1.0)

func _charm_bonus() -> float:
	return 0.05 * _charm_ratio()  # 예전 0.10

# 매력도가 꽉 차면 손님 오는 간격이 절반 = 손님 2배 (대표님 2026-12-17)
func _spawn_scale() -> float:
	var rate := 0.60 if hour() >= 19.0 else 0.70
	return 1.0 / (rate * (1.0 + _charm_ratio()))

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
	if randf() >= maxi(2,rule[1]-extra)/100.0 + _charm_bonus() + staff.bonus(cu,0): return  # 뒤쪽 손님도 최소 2%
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
	staff_alert.visible = not staff.applicants.is_empty()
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
		var start: int = slot - slot % f.width
		if f.get("loading", -1) != start and f.slots.slice(start,start+f.width).count("") == f.width:
			_set_section(f, start, "")

func sale_price(it: Dictionary) -> int:
	if it.has("corner_price"): return it.corner_price
	return super(it)

func _complete_sale(it: Dictionary, cell: Vector2) -> void:
	contest.sale(self,it)
	records.sale(it.id, sale_price(it))
	investor.refresh_prices()
	super(it,cell)

func _sale_reward(amount: int, cell: Vector2, level_up := false) -> void:
	ShopAudio.play("jingle" if level_up else "register")
	get_tree().create_timer(0.39,false,false,true).timeout.connect(ShopAudio.play.bind("coin"))
	get_parent().fly_reward(cell, money_label, amount, Color("ffd447"), Callable(), level_up)

func _float_text(t: String, at: Vector2, col: Color) -> void:
	if t == "텅 비었네…": return  # 손님 혼잣말 "없네…"로 바꿈
	get_parent().popup(t, pos_cell(at + Vector2(0, 36 if not t.ends_with("도착!") else 80)), col)

func _left_empty(_cu: Dictionary) -> void:
	_say(_cu,"없네…")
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
	# 일반 진열대에도 들어가는 물품은 "진열대가 필요해요" (사탕 진열대만 고집하지 않음)
	var kind: String = "shelf" if "shelf" in places_for(id) else places_for(id)[0]
	fixture_notice = ColorRect.new()
	fixture_notice.color = Storefront.DIM
	fixture_notice.theme = order_panel.theme
	center_overlay(fixture_notice)
	order_panel.get_parent().add_child(fixture_notice)
	var card := _dialog(fixture_notice,Vector2(288,154))
	var icon := TextureRect.new()
	icon.texture = decor.preview_texture(kind)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.position = Vector2(84, 10)
	icon.size = Vector2(120, 52)
	card.add_child(icon)
	_catalog_caption(card, NAMES.get(kind, label_of(kind)) + "가 필요해요", Rect2(12, 65, 264, 28), 16)
	var ok := Button.new()
	ok.text = "확인"
	Storefront.button(ok,"ffd066","e9ae2e")
	ok.position = Vector2(13, 103)
	ok.size = Vector2(262, 38)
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
			if row.card.visible: _place_icons(it.id,row)
			if not row.card.visible or pending.has(it.id): continue
			if btn.disabled:
				btn.text = "발주"
				btn.disabled = false
				row.hit.disabled = false
		for id in pending:
			order_rows[id].btn.text = "%d개\n%s" % [pending[id].amount, get_parent().delivery.status(id)]

## 발주 줄: 물품 이름 옆에 이 물품이 들어갈 수 있는 (놓여 있는) 가구를 우선순위 순서로 작게
const PLACE_ICON := {"shelf":"shelf","candy":"shelf_candy","fridge":"fridge","freezer":"freezer","coffee":"coffee_counter","slush":"slush_counter","warmer":"warmer"}
func _place_icons(id: String, row: Dictionary) -> void:
	var here: Array = places_for(id).filter(func(p): return furniture.any(func(f): return place_of(f) == p))
	var key := ",".join(here)
	if row.get("place_key") == key: return
	row.place_key = key
	if row.has("places"): row.places.queue_free()
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation",2)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.position = Vector2(46 + row.title.get_minimum_size().x + 5, -1)
	row.header.add_child(strip)
	row.places = strip
	for p in here:
		var icon := TextureRect.new()
		var path := "res://art/ui/place_%s.png" % p
		icon.texture = load(path) if ResourceLoader.exists(path) else decor.preview_texture(PLACE_ICON.get(p,"shelf"))
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(17,17)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.add_child(icon)

var layout_path := "user://shop_layout_v2.cfg"
const DIRS := [Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP,Vector2i.LEFT]

func _fcells(f, _at=null, _flip=null) -> Array:
	if f.kind not in CORNERS: return [f.cell]
	# 저장 좌표는 회전과 무관하게 4×4 영역의 왼쪽 뒤 칸이다.
	var cells := []
	for y in CORNER_SIZE:
		for x in CORNER_SIZE: cells.append(f.cell + Vector2i(x,y))
	return cells

func _ffront(f) -> Vector2i:
	return DIRS[f.get("turn",0 if is_counter(f) else 1)]

func _owner_cell() -> Vector2i:
	var desk = _counter()
	return desk.cell - _ffront(desk) if desk else counter_cell-Vector2i.DOWN

## 양쪽에서 살 수 있는 진열대
func two_sided(f: Dictionary) -> bool:
	return f.kind in ["cvs_shelf","shelf_double"]

func shelf_sides(f: Dictionary) -> Array[Vector2i]:
	var sides: Array[Vector2i] = []
	var front := _ffront(f)
	for cell in [f.cell+front,f.cell-front]:
		if in_room(cell) and not _path(DOOR,cell).is_empty():
			sides.append(cell)
	return sides

func _go(cu: Dictionary, target: Vector2i) -> void:
	if cu.state=="in" and two_sided(cu.shelf):
		# 먼저 빈 쪽을 고르고, 혼잡도가 같으면 가까운 쪽으로 간다.
		var best := INF
		for cell in shelf_sides(cu.shelf):
			var route := _path(cu.cell,cell)
			if route.is_empty(): continue
			var score := float(route.size())
			for other in customers:
				if is_same(other,cu) or other.state not in ["in","pick"]: continue
				var goal: Vector2i = other.cell if other.path.is_empty() else other.path.back()
				if goal==cell: score+=astar.region.get_area()
			if score<best:
				best=score
				target=cell
	super(cu,target)

func _stand_cell(f) -> Vector2i:
	if f.kind=="freezer" and f.cell.y==ROWS: return DOOR
	if two_sided(f):
		var sides := shelf_sides(f)
		if not sides.is_empty(): return sides[0]
	return f.cell + _ffront(f)

const NAMES := {"shelf":"나무 진열대","fridge":"낡은 냉장고","counter":"나무 계산대","freezer":"작은 냉동고"}
var blocked_cell := Vector2i(-99,-99)

func validate(final_check := true) -> String:
	blocked_cell = Vector2i(-99,-99)
	var used := {}
	var corners := {}
	for f in furniture:
		if f.kind in CORNERS:
			if corners.has(f.kind): return "이미 설치한 코너예요"
			corners[f.kind] = true
		for c in _fcells(f):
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
		if f.kind in CORNERS: continue  # 코너 상품은 계산할 때 함께 구매한다.
		var front: Vector2i = f.cell + _ffront(f)
		if two_sided(f):
			var back: Vector2i = f.cell - _ffront(f)
			if (in_room(front) and not used.get(front,false)) or (in_room(back) and not used.get(back,false)): continue
			blocked_cell=front if in_room(front) else back
			return "%s 양쪽 중 한 칸은 비워 주세요" % label_of(f.kind)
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
		if two_sided(f):
			if not shelf_sides(f).is_empty(): continue
			blocked_cell=f.cell+_ffront(f)
			return "입구에서 %s까지 갈 수 없어요" % label_of(f.kind)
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
	if not data is Array or not kinds is Array or data.size()!=kinds.size(): return false
	if not ("counter" in kinds or "cvs_counter" in kinds): return false
	for i in data.size():
		var v = data[i]
		if not v is Array or v.size()!=2 or not v[0] is Vector2i or not v[1] is int or v[1]<0 or v[1]>3: return false
		var kind = kinds[i]
		if not equipment(kind) or not (decor.unlocked(kind) or kind in STORE_FIXTURES): return false
		if kind in STORE_FIXTURES: decor.owned[kind] = true  # 예전 저장: 이미 놓은 편의점 가구는 연구한 것으로
	var original := furniture.duplicate()
	furniture.clear()
	for kind in kinds: furniture.append(make_fixture(kind))
	if kinds[0]=="counter": furniture[0].paid = 0  # 구버전의 첫 계산대
	for i in data.size():
		furniture[i].cell = data[i][0]
		furniture[i].turn = data[i][1]
	if validate()!="":
		furniture.assign(original)
		_rebuild_nav()
		return false
	apply_layout(data)
	return true

func save_layout(cells := snapshot()) -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("shop","cells",cells)
	cfg.set_value("shop","kinds",furniture.slice(0,cells.size()).map(func(f): return f.kind))
	return cfg.save(layout_path)==OK

func _set_mode(m: String) -> void:
	if m=="edit":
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
		get_parent().delivery.stocker.after_edit()  # 배송 중에도 배치 가능 (대표님 2026-12-17)
		for waiting in checkout: waiting.rank = -1
		for cu in customers:
			if cu.state in ["pass","away","enter","to_seat","rest","return_walk"]: continue
			if cu.state in ["exit","use_go","use"]:
				cu.erase("use")
				cu.erase("chair")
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
	_refresh_lab_box()

## 메뉴를 열면 아래에 진행 중인 연구: 그림 · "연구 중…" · 줄어드는 바 · 남은 초
var lab_box: Panel
var lab_rows := {}
func _refresh_lab_box() -> void:
	if lab_box: lab_box.queue_free()
	lab_box = null
	lab_rows.clear()
	if not drop_open or decor.labs.is_empty(): return
	lab_box = Panel.new()
	lab_box.add_theme_stylebox_override("panel",Storefront.surface("fff7ea","ebddc6",16))
	lab_box.position = Vector2(drop.position.x, drop.position.y + DROP_H + 6)
	if _landscape(): lab_box.position = Vector2(drop.position.x - 6 - DROP_W, drop.position.y)  # 가로: 메뉴 줄 왼쪽
	lab_box.size = Vector2(DROP_W, 10 + 44*decor.labs.size())
	drop.get_parent().add_child(lab_box)
	for i in decor.labs.size():
		var job: Dictionary = decor.labs[i]
		var y := 7 + 44*i
		decor.job_icon(lab_box,job.id,Rect2(2,y,52,40))
		var name_label: Label = _catalog_caption(lab_box,decor.job_title(job.id)+" 연구 중…",Rect2(54,y+1,200,20),13)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var bar: ProgressBar = decor.lab_progress(lab_box,Rect2(54,y+25,160,6))
		bar.show()
		var secs: Label = _catalog_caption(lab_box,"",Rect2(214,y+17,44,20),12)
		secs.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		secs.add_theme_color_override("font_color",Storefront.MUTED)
		lab_rows[job.id] = [bar,secs]
	_tick_lab_box()

func _tick_lab_box() -> void:
	if not lab_box: return
	if decor.labs.size() != lab_rows.size():
		_refresh_lab_box()
		return
	for job in decor.labs:
		if not lab_rows.has(job.id):
			_refresh_lab_box()
			return
		lab_rows[job.id][0].value = job.left / job.total
		lab_rows[job.id][1].text = decor._secs(job.left)

func _menu_pick(what: String) -> void:
	if edit_mode:
		if drop_open: _toggle_drop()
		return
	if what == "강화":
		if drop_open: _toggle_drop()
		if order_panel.visible: _toggle_order()
		_hint("")
		get_parent().layout.upgrade.open_list()
		return
	if what in ["평점", "기록"]:
		if drop_open: _toggle_drop()
		if order_panel.visible: _toggle_order()
		_hint("")
		if what == "평점": records.open_rating()
		else: records.open_records()
		return
	if what in ["연구", "물품 연구", "손님", "설정", "직원 고용"]:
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

func _apply_cheat() -> void:
	money = 99999999
	decor.gems = 99999
	decor._refresh_gem_label()
	Engine.time_scale = 4.0
	_refresh_ui()
	_refresh_money_label()

## 손님 혼잣말 (대표님 2026-12-18)
func _say(cu: Dictionary, text: String) -> void:
	if cu.get("state","") in ["pass","away","enter","return_walk"]: return  # 길에서는 말 안 함, 가게 안에서만 (대표님)
	get_parent().say(cu,text)
