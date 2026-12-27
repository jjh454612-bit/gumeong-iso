extends "res://main.gd"

var GUESTS := preload("res://shop3d/regulars.gd").NAMES.keys()
var STAFF_CANDIDATES := GUESTS.filter(preload("res://shop3d/guest_variants.gd").can_hire)
var staff := preload("res://shop3d/staff.gd").new()
var merchant := preload("res://shop3d/merchant.gd").new()
var investor := preload("res://shop3d/investor.gd").new()
var regular_talk := preload("res://shop3d/regular_talk.gd").new()   # 단골이 된 손님의 말과 선물
var contest := preload("res://shop3d/contest.gd").new()
const Decor = preload("res://shop3d/decor.gd")
var decor: Decor
var decor_path := "user://shop_decor_v1.cfg"
const PATIENCE := 16.0
const REGULAR_RULES := [[5,12],[6,10],[7,8],[8,6],[10,4]]  # 대표님 2026-12-18: 단골이 너무 빨리 생김 (예전 [[3,30],[4,25],[5,20],[6,15],[8,10]])
const FIRST_REGULARS := 3
const MILESTONES := {5:3,10:5,30:10}
var members := {}
var favorites := {}
var research_unread := false
var purchases := {}
var regular_unread := false
var regulars := preload("res://shop3d/regulars.gd").new()
var records := preload("res://shop3d/records.gd").new()
var receipt := preload("res://shop3d/receipt.gd").new()
var daily_window := preload("res://shop3d/daily_window.gd").new()
var side := preload("res://shop3d/hud_side.gd").new()
var notice := preload("res://shop3d/notice.gd").new()   # 위에서 내려오는 알림과 돈 밑 지출
var goals := preload("res://shop3d/quests.gd").new()   # 도전과제
var stalls := preload("res://shop3d/stalls.gd").new()   # 코너 안에서 고르는 손님
var away := preload("res://shop3d/away.gd").new()   # 오프라인 보상
var goal_tick := 0.0
var saved_slots := []
var saved_upgrades := []
const Corner = preload("res://shop3d/corner.gd")
const Upgrade = preload("res://shop3d/upgrade.gd")
var display_order := [] # 이전 저장 형식
const FIXTURE_COST := {"counter":2000,"shelf":500,"fridge":2000,"freezer":3000}
const PER_PRODUCT := 10 * 2

func _build_room() -> void:
	pass

func _unhandled_input(_event: InputEvent) -> void:
	pass

# 확인용 치트: -- cheat 로 켜면 따로 저장하고 돈·다이아 가득, 잠금 없음, 4배속 (대표님 2026-12-18)
var cheat := "cheat" in OS.get_cmdline_user_args()

func _ready() -> void:
	if cheat:
		var prefix := "user://cheat_"
		for arg in preload("res://shop3d/test_stage.gd").args():
			if arg in ["small","cvs","mart","bigmart","two","three","department","five"]: prefix += arg+"_"
		decor_path = prefix+"decor.cfg"
		layout_path = prefix+"layout.cfg"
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
	hud_root.get_parent().add_child(receipt)
	receipt.setup(self)
	hud_root.get_parent().add_child(daily_window)
	daily_window.setup(self)
	hud_root.get_parent().add_child(staff)
	staff.setup(self)
	hud_root.get_parent().add_child(goals)
	hud_root.get_parent().add_child(notice)
	notice.setup(self)
	hud_root.get_parent().add_child(away)
	away.hide()
	away.setup.call_deferred(self)
	play.setup(get_parent())
	add_child(play)
	goals.setup.call_deferred(self)   # 가게 단계와 가구를 다 되살린 뒤에
	hide()
	cam.enabled = false
	if not restore_layout() and merchant.expanded:
		_rebuild_nav()
	for i in mini(saved_upgrades.size(),furniture.size()):
		Upgrade.restore(furniture[i],saved_upgrades[i])
	for p in staff.all_workers(): staff.pet_name(p)   # 코너 직원은 가구와 함께 이제 읽혔다
	saved_upgrades.clear()
	_restore_slots(stock)
	Upgrade.join_all(self)   # 물건을 저장된 칸에 되돌린 다음에 맞춰야 자리가 안 섞인다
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
	records.order(-refund)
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
		if is_counter(f) and f.get("floor",1)==1: return f
	return null

const LIFTS := {"escalator":["에스컬레이터",600000], "elevator":["엘리베이터",300000]}
var current_floor := 1
var grids := {}
var transit := preload("res://shop3d/transit.gd").new()
var shopping_floor := 1

func occupies(f: Dictionary, level: int) -> bool:
	var base: int = f.get("floor",1)
	return base==level or (f.kind in LIFTS and base+1==level)

func footprint(kind: String, turn: int) -> Vector2i:
	var size := Vector2i(2,4 if kind=="escalator" else 2)
	return size if turn%2==0 else Vector2i(size.y,size.x)

func landing(f: Dictionary, level: int) -> Vector2i:
	var size := footprint(f.kind,f.turn)
	var dir := _ffront(f)
	if f.kind=="escalator" and level!=f.floor: dir = -dir
	return f.cell + Vector2i((Vector2(size)-Vector2.ONE)*0.5 + Vector2(dir)*(Vector2(size)+Vector2.ONE)*0.5)

const EQUIPMENT := ["shelf","fridge","freezer","counter"]
const CORNER_SIZE := 4
const CORNERS := {
	"corner_meat":"정육", "corner_produce":"채소과일", "corner_fish":"수산", "corner_bakery":"베이커리",
	"corner_deli":"즉석반찬", "corner_dairy":"유제품", "corner_snacks":"과자간식", "corner_home":"생활용품"
}
const STORE_FIXTURES := {
	"cvs_counter":{"title":"신형 포스 계산대","cost":4000,"model":"store/계산대","role":"counter"},
	"cvs_shelf":{"title":"신형 양면 진열대","cost":3000,"model":"store/양면선반","role":"shelf"},
	"cvs_fridge":{"title":"고급 쇼케이스 냉장고","cost":4000,"model":"store/음료냉장고","role":"fridge"},
}
# 레일 계산대: 옆으로 두 칸. f.cell 은 손님이 계산하는 칸, 다른 한 칸은 벨트
# 따로 팔지 않는다. 신형 포스 계산대를 10강까지 강화하면 중형마트부터 바꿀 수 있다 (대표님 2026-12-24)
const BELT := "belt_counter"

func belt_ready(f: Dictionary) -> bool:
	return f.kind=="cvs_counter" and f.stars>=Upgrade.max_level(f)

func belt_allowed(f: Dictionary) -> bool:
	return belt_ready(f) and (merchant.mart or merchant.large_mart)

## 지금 자리에서 레일로 바꾼다. 옆 칸이나 뒤가 막혀 있으면 아무것도 안 하고 false (막힌 칸은 blocked_cell)
func make_belt(f: Dictionary) -> bool:
	if edit_mode or not belt_allowed(f): return false
	var home: Vector2i = f.cell
	var dir := _ffront(f)
	f.kind = BELT
	Upgrade.join_all(self)
	var blocked := Vector2i(-99,-99)
	var fits := false
	for cell in [home,home+Vector2i(dir.y,-dir.x)]:   # 벨트를 왼쪽에, 안 되면 오른쪽에
		f.cell = cell
		if validate()=="":
			fits = true
			break
		if blocked==Vector2i(-99,-99): blocked = blocked_cell if blocked_cell!=Vector2i(-99,-99) else belt_cell(f)
	if fits and (not save_layout() or not decor.save()):
		fits = false
		blocked = Vector2i(-99,-99)
	if not fits:
		f.kind = "cvs_counter"
		f.cell = home
		save_layout()
		_rebuild_nav()
		blocked_cell = blocked
		return false
	f.model.queue_free()
	get_parent().build_fixture(f)
	counter_cell = _counter().cell
	_rebuild_nav()
	staff.reset_routes()
	get_parent().delivery.stocker.after_edit()
	for waiting in checkout: waiting.rank = -1
	settle_guests()
	decor.refresh()
	_refresh_ui()
	return true

func belt_cell(f: Dictionary) -> Vector2i:
	var dir := _ffront(f)
	return f.cell-Vector2i(dir.y,-dir.x)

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
const Play := preload("res://shop3d/play.gd")
var play := Play.new()
var use_count := 0  # 가구를 쓴 손님 수 (테스트·기록용)  # 물품 → 들어가는 가구 종류

func is_counter(f: Dictionary) -> bool:
	return f.kind in ["counter","cvs_counter",BELT]

func installed(kind: String) -> bool:
	return furniture.any(func(f): return f.kind==kind or (Upgrade.line(f.kind)==Upgrade.line(kind) and Upgrade.rank(f.kind)>Upgrade.rank(kind)))   # 강화로 바뀐 것도 놓은 것으로 친다

func equipment(kind: String) -> bool:
	return kind==BELT or kind in LIFTS or kind in EQUIPMENT or kind in STORE_FIXTURES or kind in merchant.FURNITURE or kind in CORNERS

func cost_of(kind: String) -> int:
	if kind==BELT: return STORE_FIXTURES.cvs_counter.cost
	if kind in LIFTS: return LIFTS[kind][1]
	if kind in CORNERS: return Corner.build_cost(kind)
	if kind in STORE_FIXTURES: return STORE_FIXTURES[kind].cost
	return merchant.FURNITURE[kind][1] if kind in merchant.FURNITURE else FIXTURE_COST[kind]

func label_of(kind: String) -> String:
	if kind=="car_center": return "카센터"
	if kind==BELT: return "레일 계산대"
	if kind in LIFTS: return LIFTS[kind][0]
	if kind in CORNERS: return ("채소·과일" if kind=="corner_produce" else CORNERS[kind]) + " 코너"
	if kind in STORE_FIXTURES: return STORE_FIXTURES[kind].title
	return merchant.FURNITURE[kind][0] if kind in merchant.FURNITURE else NAMES[kind]

func make_fixture(kind: String) -> Dictionary:
	var id := kind
	if kind in STORE_FIXTURES: kind = STORE_FIXTURES[kind].role
	var f := {"floor":1,"kind":id,"cell":Vector2i.ZERO,"turn":0,"flip":false,
		"paid":cost_of(id),"stars":0,"pity":0,"base_slots":0}
	if Corner.GOODS.has(kind): Corner.restore(f)
	if kind in ["counter",BELT] or kind in CORNERS or kind in LIFTS: return f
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
	Upgrade.resize_storage(f)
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
		# 예전 저장은 상품 묶음의 폭이 다를 수 있다.
		var old_width: int = saved.size() / f.sections
		for start in range(0, f.slots.size(), f.width):
			var first: int = (start / f.width) * old_width
			var cells := saved.slice(first, first + old_width)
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
		if get_tree().paused or (closed and get_parent().town.waiting_home()): break
		_find_neighbours()
		super(dt/steps)
		neighbours.clear()

func _tick_calendar(dt: float) -> void:
	var previous := month
	var town = get_parent().town
	# 첫 퇴근 대기 중에도 알림과 연구는 영업 중과 같이 처리한다.
	var elapsed := dt
	if town.first_home_pending():
		# hour()에서 하루의 절반은 16시, 다음 1/8은 16~20시다.
		var half := DAY_LEN/2.0
		var closing: float = half*(floorf(day_t/half)+0.5+(town.CLOSING-16.0)/32.0)
		elapsed = clampf(closing-day_t,0.0,dt)
	if day_t+elapsed >= DAY_LEN:
		contest.finish_day(self)
		if month == 12 and contest.data.get("phase","") in ["mail","registered"]:
			day_t = DAY_LEN
			_refresh_clock()
			contest.settle(self)
			return
	if elapsed > 0.0:
		super(elapsed)
		if town.waiting_home(): _save_stock()
	ShopAudio.set_night(hour() >= 19.0)
	if month != previous:
		records.close_month()
		receipt.waiting = true
		investor.refresh_prices()
		money -= staff.payroll()
		notice.spend(staff.payroll(),"알바 월급")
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
	get_parent().town.books.tick(dt)
	menu_alert.visible = not drop_open and [staff_alert,research_alert,guest_alert].any(func(d): return d and d.visible)
	goal_tick -= dt / maxf(Engine.time_scale,0.001)
	if goal_tick <= 0.0 and goals.sim:
		goal_tick += 0.2
		goals.refresh_alert()
	_tick_lab_box()
	auto_t += dt
	if auto_t >= 8.0:
		auto_t = 0.0
		_auto_refill()

var closed := false   # 퇴근한 밤: 길에는 다니지만 가게에는 안 들어온다
func _spawn_customer() -> void:
	var line = get_parent().front.bus_line
	if line.owed > 0:   # 버스에서 내린 만큼은 이미 온 손님이다
		line.owed -= 1
		return
	_new_guest(line.pick_arrival())

## 어떤 동물이 올지. 처음 스무 마리가 거의 단골이 되면, 아직 단골이 아닌 다음 열 마리가 자주 들러 정이 든다.
## (예전에는 21번째부터 한 해에 두세 번만 와서 단골이 스무 명쯤에서 멈췄다. 2026-12-24)
const NEXT_REGULARS := 10
func _pick_animal() -> String:
	var r := randf()
	if members.size() >= 14:
		if r < 0.2:
			var next: Array = GUESTS.filter(func(id): return not members.has(id)).slice(0,NEXT_REGULARS)
			if not next.is_empty(): return next.pick_random()
		return GUESTS[randi_range(0,19) if randf() < 0.6 else randi_range(20,GUESTS.size()-1)]
	return GUESTS[randi_range(0,19) if r < 0.7 else randi_range(20,GUESTS.size()-1)]

func _new_guest(via: String) -> void:
	if get_parent().town.dept: return   # 백화점에 가 있는 동안 가게는 60%만 벌고 재고는 그대로
	# 길 위 손님만 센다. 가게 안이 붐벼도 길에는 계속 손님이 온다 (대표님 2026-12-22: 손님 제한 없음)
	var limit := 12 if hour() >= 19.0 else 15
	if customers.size()-_inside_count()-get_parent().front.bus_line.waiting.size() >= roundi(limit * (1.0 + _charm_ratio())): return
	super._spawn_customer()
	var cu: Dictionary = customers.back()
	cu.animal = _pick_animal()
	cu.checkout_time = 0.0
	cu.side_route = randf() < 0.56
	if via != "":
		cu.via = via
		cu.side_route = false
		cu.end = STREET_C[1]
	# Keep pace variation independent of shopping rolls.
	# 양방향 보행 범위가 중앙에서 일부 겹치도록 개인별 위치를 정한다.
	cu.pace = _base_pace(cu) * lerpf(0.75,1.3,fposmod(walker_number * 0.618034,1.0))
	cu.lane_off = randf_range(0.08, MAX_LANE_OFFSET)
	walker_number += 1
	var route := street_route(cu, true)
	cu.pos = route.pop_front()
	# A slower animal may still be at the same off-camera spawn point.
	var outward := Vector2.UP if cu.pos.y<0 else Vector2(signf(cu.pos.x-3),0)
	while via == "" and not _clear_step(cu, Vector2.ZERO):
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

# 문이 처음 자리에서 옆으로 옮겨진 거리
func door_x() -> float:
	return (DOOR.x-3)*get_parent().CELL

func street_route(cu: Dictionary, arriving: bool) -> Array:
	var rightward: bool = cu.end > DOOR.x
	var left_branch := rightward == arriving
	var lane_w: float = LANE_WIDTH - cu.get("lane_off",0.0)
	var z := MIDDLE + (lane_w if rightward else -lane_w)
	var dx := door_x()
	var points := [Vector2(dx+(0.0 if arriving else (2.4 if rightward else -1.65)),z)]
	var line = get_parent().front.bus_line
	if not arriving:   # 왼쪽으로 돌아가는 손님은 버스나 지하철을 타기도 한다
		if cu.has("via"): cu.erase("via")
		var way: String = line.pick_leaving(cu) if left_branch else ""
		if way != "":
			cu.via = way
			cu.side_route = false
	# Leave room for the sign and pots along the storefront.
	var clear_z := z
	var clear_x: float = 19.5 + get_parent().yard_shift
	var bypass := lerpf(13.05,14.15,cu.get("lane_off",0.0)/MAX_LANE_OFFSET)
	if not rightward and get_parent().delivery.busy:
		# Keep the through lane intact outside the short unloading zone.
		points[0].y = maxf(13.45,bypass)
		points.append(Vector2(dx+(-4.6 if left_branch else 5.0),points[0].y))
	# 오른쪽 우편함은 장식 설치 여부와 관계없이 항상 있다.
	var obstruction := not left_branch or decor.outdoor.in_front(-11.0,dx-1.0)
	if not rightward and obstruction:
		clear_z = bypass if not left_branch else maxf(13.45,bypass)
		if left_branch:
			if dx>1.0 and decor.outdoor.in_front(-1.6,dx-1.0): points[0].y = clear_z
			if decor.outdoor.in_front(-8.3,dx-1.0) and points.size()==1:
				points.append_array([Vector2(-2.6,clear_z),Vector2(-4.3,clear_z)])
			if decor.outdoor.in_front(-11.0,-4.9):
				points.append(Vector2(-8.4,clear_z))
			else:
				points.append(Vector2(-7,z))
				clear_z = z
			if not cu.side_route and clear_z!=z: points.append(Vector2(-10.8,clear_z))
		else:
			# 앞줄에 선 물건 가운데 첫 번째 앞에서 비켜 마지막 것을 지나 돌아온다
			var row: Vector2 = decor.outdoor.right_row(dx)
			var turn := minf(dx+9,row.x-1.2)
			clear_x = maxf(clear_x,row.y+1.5)
			points.append_array([Vector2(maxf(dx+0.6,turn-3),z),Vector2(turn,clear_z),Vector2(clear_x,clear_z)])
	if left_branch and cu.get("side_route",false):
		var radius := _side_x(z) - 10.8
		for i in 7:
			var angle := PI * i / 12.0
			points.append(Vector2(-10.8-radius*sin(angle), clear_z-(clear_z-10.8)*(1.0-cos(angle))))
		points.append(Vector2(-_side_x(z),-38))
	else:
		if clear_z!=z: points.append(Vector2(-14 if left_branch else clear_x+2.5,z))
		points.append(Vector2(-38 if left_branch else 38,z))
	if left_branch and cu.has("via"):
		var gate: float = line.gate(cu.via)
		points = [points[0]]+points.slice(1).filter(func(p): return p.x > gate)
		points.append(Vector2(gate,points.back().y))
		points.append_array(line.steps(cu,arriving))
	if arriving: points.reverse()
	return points.map(func(p): return p/get_parent().CELL+Vector2(3,3))

# 비키기는 가까운 손님끼리만 본다. 한 번 움직일 때마다 한 번만 골라 두어 손님이 많아도 가볍다 (대표님 2026-12-22)
const NEAR := 2.6   # 가장 멀리 보는 거리 1.55칸에 몸 간격과 움직인 만큼을 더한 넉넉한 값
var neighbours := {}
func _near(cu: Dictionary) -> Array:
	return neighbours.get(cu.get("node"),customers)

func _find_neighbours() -> void:
	neighbours.clear()
	var spots := PackedVector2Array()
	var lists := []
	for cu in customers:
		var list := []
		spots.append(cu.pos)
		lists.append(list)
		neighbours[cu.node] = list
	for i in spots.size():
		for j in i:
			if spots[i].distance_squared_to(spots[j])<NEAR*NEAR:
				lists[i].append(customers[j])
				lists[j].append(customers[i])

func _clear_step(cu: Dictionary, motion: Vector2) -> bool:
	var start: Vector2 = cu.pos
	for other in _near(cu):
		if other.get("floor",1)!=cu.get("floor",1): continue
		if is_same(other,cu): continue
		if seated(other): continue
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
	if cu.has("via") and get_parent().front.bus_line.on_pad(p): return true
	if p.y>11.4 and p.y<13.4 and absf(p.x-door_x())>1.6 and decor.outdoor.edge(p.x)>p.y: return false   # 앞줄 물건 쪽으로도 비켜서지 않는다
	if cu.state in ["pass","away","return_walk","to_seat"]:
		if cu.state in ["to_seat","return_walk"] and cu.path[0].x>6.8 and p.y<11.85:
			if decor.outdoor.routed(): return decor.outdoor.open(p)
			# The path branches out to the two parasol chairs past the platform.
			var local_x: float = p.x - get_parent().yard_shift
			return local_x > (12.0 if p.y < 4.5 + get_parent().yard_z else 14.0) and local_x<18.4
		return (p.y >= 11.77 and p.y <= 15.73) or (p.x >= -15.73 and p.x <= -11.77 and p.y <= 15.73)
	if cu.has("gate") and p.y>9.3 and p.y<12.6 and absf(p.x-door_x()-cu.gate*2.7)<0.7: return true
	if p.y > 9.8: return (absf(p.x-door_x())<(0.8 if get_parent().front.rotor else 1.4) or p.y>11.85) and p.y<=15.7
	var cell := Vector2i(at.round())
	return astar.is_in_boundsv(cell) and not astar.is_point_solid(cell)

var checkout: Array = []
var places := {}   # 계산대 칸 → 그 계산대 앞에 줄 서는 칸들 (맨 앞이 계산하는 자리)
var line_number := 0

func _rebuild_nav() -> void:
	# 초기화 시 기본 가구가 먼저 만들어지므로 기존 1층 경로도 유지한다.
	for level in range(1,merchant.floors+1):
		var grid: AStarGrid2D = grids.get(level)
		if grid==null:
			grid = AStarGrid2D.new()
			grids[level] = grid
		grid.region = Rect2i(0,first_row,COLS,ROWS+1-first_row)
		grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		grid.update()
		grid.fill_solid_region(grid.region,false)
		for x in COLS:
			if x!=DOOR.x: grid.set_point_solid(Vector2i(x,ROWS))
		for f in furniture:
			if not occupies(f,level): continue
			for c in _fcells(f):
				if grid.is_in_boundsv(c): grid.set_point_solid(c)
			if is_counter(f):
				for c in _fcells(f):
					var behind: Vector2i = c-_ffront(f)
					if grid.is_in_boundsv(behind): grid.set_point_solid(behind)
	astar = grids[1]
	places.clear()
	for cu in customers: cu.erase("spot")

# 줄이 꽉 차도 입구와 모든 가구 앞은 지나다닐 수 있게, 필요하면 꺾어서 선다 (대표님 2026-12-22: 손님 제한 없음)
const LINE_MAX := 12
const LINE_MIN := 4
const LINE_SPOTS := 8   # 줄이 짧은 계산대는 가까운 빈칸까지 합쳐 여덟 명이 기다린다
func _line_of(desk: Dictionary) -> Array:
	if desk.get("floor",1)!=1: return [_stand_cell(desk)]
	if not places.has(desk.cell): _plan_lines()
	return places.get(desk.cell,[_stand_cell(desk)])

func _plan_lines() -> void:
	var fronts := {}
	for f in furniture:
		if f.get("floor",1)!=1: continue
		if two_sided(f):
			for side in shelf_sides(f): fronts[side] = true
		elif f.has("slots") or is_counter(f) or USES.has(f.kind) or Play.GAMES.has(f.kind): fronts[_stand_cell(f)] = true
		elif f.kind in LIFTS: fronts[landing(f,1)] = true
	var needed := _reachable({}).keys().filter(func(c): return fronts.has(c))
	var tills: Array = staff.desks().filter(func(f): return f.get("floor",1)==1)
	var longest: int = LINE_MAX if tills.size()==1 else LINE_MAX / 2
	var used := {}
	for desk in tills: used[_stand_cell(desk)] = true
	for desk in tills:
		var best := []
		var score := -INF
		for first in DIRS:
			var line: Array[Vector2i] = [_stand_cell(desk)]
			var taken := used.duplicate()
			var value := 0.0
			# 통로가 좁으면 네 명까지는 통로에도, 그래도 모자라면 진열대 앞에도 선다
			for level in 3:
				while line.size()<(longest if level==0 else LINE_MIN):
					var cell = _grow_line(line,first,taken,fronts,needed,level)
					if cell==null: break
					line.append(cell)
					taken[cell] = true
					value += [3.0,2.0,1.0][level]
			if value>score:
				score = value
				best = line
		for cell in best: used[cell] = true
		places[desk.cell] = best
	_add_waiting_spots(tills,used,fronts)

# 줄 자리가 모자란 계산대에 걸어서 가까운 빈칸을 돌아가며 나눠 준다. 진열대와 에스컬레이터 앞은 되도록 비운다.
func _add_waiting_spots(tills: Array, used: Dictionary, fronts: Dictionary) -> void:
	var near := {}
	for desk in tills:
		var steps := {_stand_cell(desk):0}
		var open := [_stand_cell(desk)]
		while not open.is_empty():
			var at: Vector2i = open.pop_front()
			for direction in DIRS:
				var cell: Vector2i = at+direction
				if steps.has(cell) or not in_room(cell) or astar.is_point_solid(cell): continue
				steps[cell] = steps[at]+1
				open.append(cell)
		var cells: Array = steps.keys().filter(func(c): return c!=DOOR-Vector2i.DOWN)
		cells.sort_custom(func(a,b): return steps[a]+(4 if fronts.has(a) else 0) < steps[b]+(4 if fronts.has(b) else 0))
		near[desk.cell] = cells
	for i in LINE_SPOTS:
		for desk in tills:
			var line: Array = places[desk.cell]
			if line.size()>i: continue
			for cell in near[desk.cell]:
				if used.has(cell): continue
				used[cell] = true
				line.append(cell)
				break

func _grow_line(line: Array[Vector2i], first: Vector2i, taken: Dictionary, fronts: Dictionary, needed: Array, level: int) -> Variant:
	var heading: Vector2i = first if line.size()==1 else line[-1]-line[-2]
	for direction: Vector2i in ([first] if line.size()==1 else [heading,Vector2i(heading.y,-heading.x),Vector2i(-heading.y,heading.x)]):
		var cell: Vector2i = line.back()+direction
		if not in_room(cell) or cell==DOOR-Vector2i.DOWN or taken.has(cell) or astar.is_point_solid(cell): continue
		if level<2 and fronts.has(cell): continue
		if level==0:
			var blocked := taken.duplicate()
			blocked[cell] = true
			for head in needed: if taken.has(head): blocked.erase(head)
			var open := _reachable(blocked)
			if not needed.all(func(c): return open.has(c)): continue
		return cell
	return null

# 입구에서 걸어서 갈 수 있는 1층 칸. blocked 칸은 막힌 것으로 본다.
func _reachable(blocked: Dictionary) -> Dictionary:
	var grid: AStarGrid2D = grids[1]
	var seen := {DOOR:true}
	var open: Array[Vector2i] = [DOOR]
	while not open.is_empty():
		var at: Vector2i = open.pop_back()
		for direction in DIRS:
			var cell: Vector2i = at+direction
			if seen.has(cell) or blocked.has(cell) or not grid.is_in_boundsv(cell) or grid.is_point_solid(cell): continue
			seen[cell] = true
			open.append(cell)
	return seen

func _waiting_at(desk: Dictionary) -> int:
	return customers.filter(func(c): return is_same(c.get("register"),desk)).size()

# 지금 손님을 받을 수 있는 1층 알바 계산대. 진열할 상자가 있으면 진열할 알바 자리는 새 손님을 받지 않고 비운다.
func _open_desks() -> Array:
	var stocker = get_parent().delivery.stocker
	var free := []
	var tills: Array = staff.desks()
	for i in mini(staff.workers.size(),tills.size()-1):
		var worker: Dictionary = staff.workers[i]
		if tills[i+1].get("floor",1)!=1 or staff.away(worker) or stocker.assigned(worker): continue
		free.append([worker,tills[i+1]])
	if not free.is_empty() and not stocker.active() and not stocker.boxes.is_empty():
		var keeper: Array = free.reduce(func(a,b): return b if b[0].stats[3]>a[0].stats[3] else a)
		free.erase(keeper)
	return free.map(func(pair): return pair[1])

# 줄이 짧고 가까운 계산대를 고른다. 빈 값이면 주인 계산대.
const SERVE_COST := 3.3   # 앞사람 한 명이 끝나고 한 칸 당겨 서는 데 걸리는 시간(초)
const WALK_COST := 1.75   # 한 칸 걷는 시간(초)
func _pick_desk(cu: Dictionary) -> Dictionary:
	var at := Vector2(cu.pos)
	var best := {}
	var score: float = _line_cost(_counter(),checkout.size()+(3 if get_parent().delivery.stocker.owner_away() else 0),at)
	for desk in _open_desks():
		var value: float = _line_cost(desk,_waiting_at(desk),at)
		if value<score:
			score = value
			best = desk
	return best

func _line_cost(desk: Dictionary, waiting: int, at: Vector2) -> float:
	var full := 30.0 if waiting>=_line_of(desk).size() else 0.0   # 설 자리가 없는 줄은 맨 나중에
	return waiting*SERVE_COST + at.distance_to(Vector2(_stand_cell(desk)))*WALK_COST + full

# 주인 줄에서 다음으로 계산할 손님. 주인 앞에 도착해 주인이 봐 줄 손님은 뺀다.
func _next_in_line() -> Dictionary:
	for i in checkout.size():
		var cu: Dictionary = checkout[i]
		if cu.state=="pay": continue
		if i==0 and cu.path.is_empty() and not get_parent().delivery.stocker.owner_away(): continue
		return cu
	return {}

func _join_desk(cu: Dictionary, desk: Dictionary) -> void:
	cu.register = desk
	cu.joined = line_number
	line_number += 1

func _route_around_line(cu: Dictionary, target: Vector2i) -> void:
	var reserved := []
	if shopping_floor==1:
		for desk in staff.desks():
			if desk.get("floor",1)!=1: continue
			var line := _line_of(desk)
			var count: int = checkout.size() if is_same(desk,_counter()) else _waiting_at(desk)
			for cell in line.slice(0,count):
				if cell!=target and cell!=cu.cell and not astar.is_point_solid(cell):
					astar.set_point_solid(cell)
					reserved.append(cell)
	var route := _path(cu.cell,target)
	for cell in reserved: astar.set_point_solid(cell,false)
	if route.is_empty(): route = _path(cu.cell,target)
	cu.path = route.slice(1)
	if cu.path.is_empty() and cu.pos!=Vector2(target): cu.path = [target]

func _queue_step(cu: Dictionary) -> bool:
	if not cu.has("register"):
		if not cu.has("rank"):
			var desk := _pick_desk(cu)
			if not desk.is_empty(): _join_desk(cu,desk)
			else:
				checkout.append(cu)
				cu.rank = -1
		elif is_same(_next_in_line(),cu):
			# 알바 계산대가 비면 주인 줄 맨 앞 손님이 옮겨 간다 (대표님 2026-12-22)
			for desk in _open_desks():
				if _waiting_at(desk)>0: continue
				checkout.remove_at(checkout.find_custom(func(other): return is_same(cu,other)))
				cu.erase("rank")
				_join_desk(cu,desk)
				break
	if cu.has("register"):
		var turn := 0
		for other in customers:
			if is_same(other.get("register"),cu.register) and other.get("joined",0)<cu.get("joined",0): turn += 1
		var line := _line_of(cu.register)
		if turn>=line.size(): return false
		cu.ahead = line[turn-1] if turn>0 else null
		if cu.get("spot")!=line[turn]:
			cu.spot = line[turn]
			_route_around_line(cu,line[turn])
		return turn==0 or not cu.path.is_empty()
	var line := _line_of(_counter())
	var rank := checkout.find_custom(func(other): return is_same(cu,other))
	if rank>=line.size(): return false
	cu.ahead = line[rank-1] if rank>0 else null
	if cu.rank!=rank:
		cu.rank = rank
		_route_around_line(cu,line[rank])
	return rank==0 or not cu.path.is_empty()

# 걷기: 마주치면 비킬 쪽을 한 번만 정하고, 다 지나갈 때까지 바꾸지 않는다. 두 번째 걸리면 그냥 관통한다.
# 방향을 매 순간 다시 고르면 좌우로 떨기 때문이다 (대표님 2026-12-25)
const SEE := 1.55        # 앞사람을 보는 거리(칸)
const VEER := 3.0        # 비키기 시작하면 다 지나가거나 이 거리(칸)를 걸을 때까지 그 쪽을 지킨다
const PASS_BY := 2.0     # 관통하는 거리(칸)
const CLEAR_WALK := 3.0  # 이만큼(칸) 안 걸리고 걸으면 걸린 횟수를 잊는다
func _walk_step(cu: Dictionary, to: Vector2, step: float) -> Vector2:
	if to.is_zero_approx(): return Vector2.ZERO
	if cu.has("forced_exit") or stalls.inside(cu): return to.limit_length(step)
	var street: bool = cu.state in ["pass","away"]
	if not street:
		if _hold_spot(cu,to):
			cu.held = cu.get("held",0.0)+step
			if cu.held<0.6: return Vector2.ZERO   # 오래 막히면 그냥 들어간다
		else: cu.held = 0.0
	# 길에서는 몸을 부드럽게 튼다. 가게 안은 칸을 따라 걸으니 곧장 간다
	var heading := to.angle()
	if street:
		var turn: float = cu.get("bearing",heading)
		if cu.path.size()>1 and to.length()<0.35: heading = turn   # 지나칠 점에 바짝 붙었을 때는 가던 쪽으로
		heading = lerp_angle(turn,heading,1.0-exp(-step*6.0))
		cu.bearing = heading
	else: cu.erase("bearing")
	cu.clear_walk = cu.get("clear_walk",0.0)+step
	if cu.clear_walk>CLEAR_WALK: cu.snags = 0
	var forward := Vector2.from_angle(heading)
	var hurry := false
	var met := _meet(cu,forward,to.length())
	hurry = met.beside
	if cu.get("ghost",0.0)>0.0:
		cu.ghost -= step
		cu.veer = 0.0
	else:
		if cu.get("veer",0.0)!=0.0:
			cu.veer_left -= step
			if cu.veer_left<=0.0 or met.other==null: cu.veer = 0.0
		elif met.other!=null:
			cu.snags = cu.get("snags",0)+1
			cu.clear_walk = 0.0
			var turn := _pick_side(cu,forward,met) if cu.snags<2 else 0.0
			if turn==0.0:
				cu.snags = 0
				cu.ghost = PASS_BY
			else:
				cu.veer = turn
				cu.veer_left = VEER
	cu.lean = lerpf(cu.get("lean",0.0),cu.get("veer",0.0),1.0-exp(-step*9.0))
	cu.haste = move_toward(cu.get("haste",1.0),(1.3 if met.apart > 0 else 0.75) if met.apart != 0 else 1.25 if hurry else 1.0,step*2.0)
	if street: step *= cu.haste
	# 마지막 자리에는 정확히 선다
	if to.length()<=step or (cu.path.size()==1 and to.length()<0.5): return to.limit_length(step)
	var motion := forward.rotated(cu.lean)*step
	if street and not cu.has("via") and _inside_street(cu.pos,cu.pos).distance_to(cu.pos)>0.1: return to.limit_length(step)   # 인도 밖에서 오는 중이면 곧장
	if street and not cu.has("via"):   # 인도 가장자리에서는 방향을 꺾지 않고 가장자리에 붙어 미끄러진다
		var slid := _inside_street(cu.pos,cu.pos+motion)-Vector2(cu.pos)
		# 앞줄에 선 물건은 앞에서부터 비스듬히 찻길 쪽으로 비켜 지나간다
		var here: Vector2 = (cu.pos+slid-Vector2(3,3))*get_parent().CELL
		if here.y>11.4 and here.y<13.4 and absf(here.x-door_x())>1.6:
			var out: float = decor.outdoor.edge(here.x)-here.y
			if out>0.0: return (slid+Vector2(0,minf(out/get_parent().CELL,step))).limit_length(step)
		return slid if slid.length()>step*0.3 else to.limit_length(step)
	if _on_walkway(cu,cu.pos+motion): return motion
	cu.veer = 0.0
	cu.lean = 0.0
	return to.limit_length(step)

## 인도 안쪽으로 당긴 자리 (바깥 선보다 조금 여유를 둔다)
func _inside_street(from: Vector2, at: Vector2) -> Vector2:
	var cell: float = get_parent().CELL
	var a: Vector2 = (from-Vector2(3,3))*cell
	var p: Vector2 = (at-Vector2(3,3))*cell
	if a.y>=11.6: p.y = clampf(p.y,11.6 if p.x>-11.6 or p.x<-16.2 else -INF,16.2)
	else:
		# 모퉁이 바깥 끝으로 밀려도 가장자리를 따라 앞길로 나간다 (2026-12-26: 왼쪽으로 못 가고 끼던 것)
		if p.x<-16.2 and a.y>10.0: p.y += maxf(0.0,minf(a.x,-16.2)-p.x)
		p.x = clampf(p.x,-16.2,-11.6)
	var box: Vector3 = get_parent().post.mailbox.global_position   # 우편함은 둥글게 비켜 간다
	var gap := p-Vector2(box.x,box.z)
	if gap.length()<1.8:
		gap = (gap+Vector2(0,0.06 if a.y>=11.6 else 0.0)).normalized()*1.8   # 조금씩 찻길 쪽으로 밀어 둥글게 돌아간다
		if a.y>=11.6 and box.z+gap.y<12.0:   # 우편함 뒤(가게 쪽)로는 돌지 않고 찻길 쪽으로
			gap.y = 12.0-box.z
			gap.x = signf(gap.x)*sqrt(maxf(0.0,1.8*1.8-gap.y*gap.y))
		p = Vector2(box.x,box.z)+gap
	return p/cell+Vector2(3,3)

## 가구 앞 한 자리는 먼저 온 손님부터. 앞 손님이 비킬 때까지 가만히 선다
func _hold_spot(cu: Dictionary, to: Vector2) -> bool:
	if cu.path.size()!=1: return false
	if cu.state=="in" and (to.length()<0.95 or cu.has("ticket")):
		if not cu.has("ticket"):
			cu.ticket = queue_number
			queue_number += 1
		for other in _near(cu):
			if is_same(other,cu) or other.get("floor",1)!=cu.get("floor",1): continue
			if other.get("ticket",queue_number)<cu.ticket and other.path.size()==1 and Vector2(other.path[0])==Vector2(cu.path[0]): return true
	else: cu.erase("ticket")
	if to.length()>=GAP*1.5: return false
	for other in _near(cu):   # 그 자리에 아직 서 있는 손님
		if is_same(other,cu) or other.get("floor",1)!=cu.get("floor",1) or not other.path.is_empty(): continue
		if seated(other): continue
		if other.pos.distance_to(cu.pos+to)<0.1: return true
	return false

## 앞에서 부딪칠 가장 가까운 손님과, 나란히 앞지르는 중인지
func _meet(cu: Dictionary, forward: Vector2, room: float) -> Dictionary:
	var right := Vector2(-forward.y,forward.x)
	var found := {"other":null,"along":minf(SEE,room+0.15),"across":0.0,"beside":false,"apart":0}
	for other in _near(cu):
		if is_same(other,cu) or other.get("floor",1)!=cu.get("floor",1): continue
		if seated(other): continue
		var diff: Vector2 = other.pos-cu.pos
		var along := diff.dot(forward)
		var across := diff.dot(right)
		if absf(across)>GAP+0.4 or along<-GAP or along>=found.along: continue
		var same_way: bool = not other.path.is_empty() and (Vector2(other.path[0])-Vector2(other.pos)).normalized().dot(forward)>0.8
		if same_way:
			# 같은 쪽으로 포개져 걸으면 앞사람은 서두르고 뒷사람은 늦춰 떨어진다. 빠르기가 비슷하면 그대로 함께 걸었다 (2026-12-26)
			if diff.length()<0.35:
				var faster: float = cu.get("pace",0.4)/maxf(other.get("pace",0.4),0.01)
				if faster>1.25 or faster<0.8: found.apart = 1 if faster>1.0 else -1   # 훨씬 빠른 손님은 얼른 지나친다
				else: found.apart = 1 if along<0.0 or along==0.0 and cu.node.get_instance_id()>other.node.get_instance_id() else -1
			if other.get("pace",0.0)>=cu.get("pace",0.0): continue   # 앞사람이 더 빠르면 그냥 따라간다
			found.beside = true
		if along<=0.0 or absf(across)>=GAP: continue
		found.other = other
		found.along = along
		found.across = across
		found.same_way = same_way
	return found

## 비킬 쪽을 한 번 고른다. 정면이면 서로 오른쪽, 어느 쪽도 자리가 없으면 0
func _pick_side(cu: Dictionary, forward: Vector2, met: Dictionary) -> float:
	var right := Vector2(-forward.y,forward.x)
	var first := -1.0 if met.across>0.02 else 1.0
	for tight: float in [1.0,0.7,0.45]:   # 길이 좁으면 어깨를 스치며 지나간다
		for side: float in [first,-first]:
			var shift: float = met.across+side*(GAP+0.04)*tight
			if absf(shift)>GAP*1.35 or not _on_walkway(cu,cu.pos+right*shift+forward*met.along): continue
			var room: float = met.along-0.4 if met.same_way else met.along*0.5-0.15   # 마주 오면 거리가 두 배로 빨리 준다
			return clampf(atan2(shift,maxf(room,0.25)),-1.0,1.0)
	return 0.0

func _auto_refill() -> void:
	for f in furniture:
		if not f.get("storage","") in AUTO_STORAGE: continue
		var id: String = STORAGE.find_key(f.storage)
		var cost: int = _item(id).cost
		for j in f.slots.size():
			if f.slots[j] != "" or money < cost: continue
			f.slots[j] = id
			money -= cost
			records.order(cost)
	_refresh_money_label()

## 우산꽂이는 비나 눈이 올 때만 손님이 찾는다
func _stocked_shelves() -> Array:
	var stocked := super().filter(func(f): return f.get("storage","") != "umbrella" or weather in ["rain","snow"])
	var local := stocked.filter(func(f): return f.get("floor",1)==shopping_floor)
	if local.is_empty() and shopping_floor==1:
		return stocked.filter(func(f): return transit.connected(self,f.get("floor",1)))
	return local

## 계산 뒤 산 물건에 맞는 가구(전자레인지·분리수거함 등)에 들를지
const MEAL_SECONDS := 4.0

func _free_chair(table: Dictionary) -> int:
	var sides := [-1, 1]
	for guest in customers:
		if is_same(guest.get("use"),table):
			sides.erase(guest.get("chair",0))
	return 0 if sides.is_empty() else sides[0]

## 가구에 앉아 있어서 길을 막지 않는 손님
func seated(cu: Dictionary) -> bool: return cu.state=="use" and cu.use.kind in ["snack_table","arcade"]

func _maybe_use(cu: Dictionary) -> void:
	if cu.item == null: return
	var game: Dictionary = play.pick()
	if not game.is_empty():
		var way := _path(cu.cell,_stand_cell(game))
		if way.size() >= 2:
			way.remove_at(0)
			cu.use = game
			cu.state = "use_go"
			cu.path = way
			return
	if randf() >= USE_CHANCE: return
	var spots := furniture.filter(func(f): return f.get("floor",1)==1 and USES.has(f.kind) and cu.item.id in USES[f.kind])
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
	var goal = Vector2(cu.path.front()) if not cu.path.is_empty() else null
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
	for key in ["rank","register","joined","spot","ticket","seat","use","chair","taking"]:
		cu.erase(key)
	cu.forced_exit = true
	cu.item = null  # 퇴장 후 다시 좌석을 예약하지 않는다.
	if cu.state in ["in","pick","browse","topay","pay"]:
		stalls.drop(cu)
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
	shopping_floor = cu.get("floor",1)
	astar = grids[shopping_floor]
	var alive := _advance_guest(cu,dt)
	astar = grids[1]
	shopping_floor = 1
	return alive

func _advance_guest(cu: Dictionary, dt: float) -> bool:
	if cu.state=="topay" and shopping_floor>1 and not cu.has("register"):
		transit.checkout(self,cu)
		return true
	if cu.state=="ride" or (cu.state=="transfer" and cu.path.is_empty()):
		transit.step(self,cu,dt)
		return true
	if cu.state=="away" and cu.get("via","")=="bus" and get_parent().front.bus_line.hold(cu): return true
	if not cu.has("forced_exit"): _check_progress(cu,dt)
	if cu.state == "use":
		cu.wait -= dt
		if cu.wait > 0: return true
		if Play.GAMES.has(cu.use.kind): play.finish(cu)
		else:
			use_count += 1
			if randf() < USE_GEM_CHANCE: decor.give_gems(cu.pos,1)
		if cu.use.kind == "snack_table": get_parent().delivery.stocker.cleaner.leave(cu.use)
		cu.erase("use")
		cu.erase("chair")
		cu.state = "exit"
		cu.path = _path(cu.cell,DOOR)
		if cu.path.size() > 0: cu.path.remove_at(0)
		return true
	# 계산대 줄(또는 계산대)에 도착한 순간부터 줄 서기·주인 기다리기·계산만 잰다. 걸어가는 시간은 뺀다 (대표님 2026-12-17)
	# 줄 자리나 계산대를 정해 그 앞에 섰을 때만 시작한다. 위층에서 막 내려온 손님은 아직 걸어갈 길이 남아 있다 (대표님 2026-12-22)
	if cu.state in ["topay","pay"]:
		var ready: bool = cu.state=="pay" or _queue_step(cu)
		var assigned: bool = cu.state=="pay" or cu.has("spot") or cu.get("rank",-1)>=0
		if assigned and cu.path.is_empty(): cu.in_line = true
		if cu.get("in_line", false): cu.checkout_time += dt
		if not ready: return true
	if cu.state in ["topay","pay"] and not cu.has("register") and cu.path.is_empty() and get_parent().delivery.stocker.owner_away():
		return true
	if cu.state=="return_walk" and cu.path.size()==cu.street_count:
		cu.state="away"
	# Street bends are guides, not service points. Don't turn back to touch
	# a marker when two walkers have already passed it abreast.
	if not cu.path.is_empty() and cu.state in ["enter","exit","in","topay"]:
		var target := Vector2(cu.path[0])
		var beside: bool = cu.has("gate") and target==Vector2(DOOR.x+cu.gate,DOOR.y-1)   # 옆문 앞에서는 모퉁이를 자르지 않는다
		var entering: bool = cu.state=="enter" and absf(cu.pos.x-DOOR.x)<0.4
		var exiting: bool = cu.state=="exit" and cu.pos.y>=DOOR.y
		if cu.state=="exit" and target==Vector2(DOOR) and cu.pos.y<=6.14 and cu.get("door_wait",0.0)<0.5:
			# Wait inside the doorway until there is a gap in the near lane.
			for other in _near(cu):
				if other.get("floor",1)!=cu.get("floor",1): continue
				if is_same(cu,other) or other.pos.y<6.55: continue
				if other.pos.x>DOOR.x-0.73 and other.pos.x<DOOR.x+1.4:
					cu.door_wait = cu.get("door_wait",0.0)+dt
					return true
		if (cu.path.size()>1 or entering or exiting) and target.distance_to(cu.pos)<(0.08 if beside else (0.15 if get_parent().front.rotor and target==Vector2(DOOR) else 0.42)):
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
	if cu.state=="pass" and cu.path.is_empty() and (closed or get_parent().town.waiting_home()):   # 문 닫힌 가게 앞을 그냥 지나간다
		cu.state = "away"
		cu.path = [Vector2(cu.end,WALK_R)]
	if cu.state=="exit" and shopping_floor==1: _leave_beside(cu)
	if cu.state=="enter" and cu.has("gate") and cu.path.size()==1 and cu.pos==cu.path[0]: cu.path.clear()
	var alive := super._update_customer(cu,dt)
	if previous=="pass" and cu.state=="enter":
		cu.gate = _side_gate(cu)
		if cu.gate==0: cu.erase("gate")
		else: cu.path = [Vector2(DOOR.x+cu.gate*0.95,7.75),Vector2(DOOR.x+cu.gate,DOOR.y)]
	elif previous=="enter" and cu.state!="enter" and cu.has("gate"):
		cu.path.push_front(Vector2(cu.cell))   # 옆문 바로 안쪽 칸을 밟고 들어간다
	if cu.state=="browse" or cu.has("stall_exit"): stalls.step(self,cu,dt)
	if shopping_floor==1 and previous=="pick" and cu.state=="topay" and stalls.begin(self,cu): return alive
	if merchant.floors>1 and previous!=cu.state:
		if transit.plan(self,cu,previous): return alive
	if previous == "enter" and cu.state == "in": ShopAudio.play("bell")
	if previous == "enter" and cu.state == "in" and randf() < 0.3: _say(cu,["안녕하세요","안녕하세요!","오~"].pick_random())
	if previous!=cu.state: cu.erase("ticket")
	if previous in ["pass","exit"] and cu.state=="away":
		cu.path = street_route(cu,false)
		if previous=="pass": cu.path.pop_front()
		elif cu.has("gate"): cu.path[0] = Vector2(DOOR.x+cu.gate*0.95,7.75)
	if previous=="exit" and cu.state=="away" and cu.item!=null:
		decor.reserve(cu)
	if previous=="topay" and cu.state=="pay":
		cu.wait = staff.seconds(cu,hour()>=staff.TIRED)
	if previous=="pay" and cu.state=="exit":
		stalls.pay(self,cu)
		Corner.checkout(self,cu.pos,cu.get("visited",1),cu.get("rolled",[]))
		contest.checkout(self,cu,cu.checkout_time <= PATIENCE * 0.30)
		if not cu.has("register"): checkout.pop_front()
		cu.erase("rank")
		if shopping_floor==1: _route_around_line(cu,DOOR)
		records.guest_left(cu.checkout_time <= PATIENCE * 0.30, cu)
		if cu.checkout_time <= PATIENCE * 0.30:
			if randf() < 0.35: _say(cu,["감사합니다","안녕히계세요","좋다!"].pick_random())
		elif randf() < 0.5: _say(cu,"아…")
		if cu.checkout_time <= PATIENCE * 0.30:
			_satisfied_purchase(cu)
		for key in ["register","joined","spot"]: cu.erase(key)
		_save_stock()
		if shopping_floor==1: _maybe_use(cu)
		else: transit.route(self,cu,1,"exit")
	elif shopping_floor==1 and previous!=cu.state and cu.state in ["in","exit"] and not checkout.is_empty():
		_route_around_line(cu,DOOR if cu.state=="exit" else (cu.cell if cu.path.is_empty() else cu.path.back()))
		if previous=="enter" and cu.has("gate") and (cu.path.is_empty() or Vector2(cu.path[0])!=Vector2(cu.cell)): cu.path.push_front(Vector2(cu.cell))
	if cu.state == "use_go" and cu.path.is_empty():
		cu.state = "use"
		if Play.GAMES.has(cu.use.kind):
			cu.wait = play.seconds(cu)
			play.begin(cu)
		else: cu.wait = MEAL_SECONDS if cu.use.kind == "snack_table" else 1.6
	return alive

## 백화점 회전문 옆의 여닫이문 (대표님 2026-12-27). 왼쪽 -1, 오른쪽 1, 회전문이면 0
const BULKY := ["elephant","rhino","bear","giraffe","horse","lion"]
var gate_dice := RandomNumberGenerator.new()   # 다른 뽑기 순서를 흔들지 않게 따로 둔다
func _side_gate(cu: Dictionary) -> int:
	var front = get_parent().front
	if not front.rotor or front.installed_stage != 4: return 0
	if gate_dice.randf() > (0.8 if cu.animal in BULKY else 0.35): return 0
	var sides := [-1,1] if gate_dice.randf()<0.5 else [1,-1]
	var stocker = get_parent().delivery.stocker
	var piled: bool = pending.values().any(func(p): return p.get("box_cell",Vector2i(-99,0))==DOOR)
	for s in sides:
		var cell := Vector2i(DOOR.x+s,DOOR.y-1)
		if not in_room(cell) or grids[1].is_point_solid(cell): continue
		if piled and signf(stocker.pile_position(0).x-door_x())==s: continue   # 배달 상자가 쌓인 쪽
		if decor.outdoor.edge(door_x()+s*2.7)>11.4: continue   # 앞에 물건을 내놓은 쪽
		return s
	return 0

func _leave_beside(cu: Dictionary) -> void:
	var n: int = cu.path.size()
	if cu.has("leaving") or n<3: return
	var inside := DOOR-Vector2i.DOWN
	if Vector2(cu.path[n-1])!=Vector2(DOOR) or Vector2(cu.path[n-2])!=Vector2(inside): return
	cu.leaving = true
	cu.erase("gate")
	var s := _side_gate(cu)
	if s==0: return
	var cell := inside+Vector2i(s,0)
	var before := Vector2(cu.path[n-3])
	if before!=Vector2(cell) and (before!=Vector2(inside+Vector2i.UP) or astar.is_point_solid(cell+Vector2i.UP)): return
	cu.path = cu.path.slice(0,n-2)
	if before!=Vector2(cell): cu.path.append(Vector2(cell))
	cu.path.append(Vector2(cell+Vector2i.DOWN))
	cu.gate = s

func _charm_ratio() -> float:
	var cap := 200.0 if merchant.expanded else 100.0
	return clampf(staff.attraction() / cap, 0.0, 1.0)

func _charm_bonus() -> float:
	return 0.05 * _charm_ratio()  # 예전 0.10

# 매력도가 꽉 차면 손님 오는 간격이 절반 = 손님 2배 (대표님 2026-12-17)
func _spawn_scale() -> float:
	var rate := 0.60 if hour() >= 19.0 else 0.70
	return 1.0 / (rate * (1.0 + _charm_ratio()) * _rating_factor())

## 개업 손님: 처음 석 달은 지나가던 손님이 거의 다 들어온다 (초반에 휘몰아치게, 대표님 2026-12-26)
## 길에 손님을 더 풀면 서로 겹쳐서, 들어오는 비율만 올린다
func _enter_chance() -> float: return 0.9 if opening() else 0.55
func opening() -> bool: return year == 0 and month <= 3 and not merchant.expanded

# 평점이 높으면 손님이 더 오고 낮으면 덜 온다 (대표님 2026-12-21)
# 별 3.0이 기준, 0.5 오를 때마다 +8%(5.0이면 +32%), 0.5 내릴 때마다 -10%(1.0이면 -40%). 리뷰 5개 전엔 그대로.
func _rating_factor() -> float:
	var r: float = records.rating()
	if r <= 0.0: return 1.0
	if r >= 3.0: return 1.0 + (r-3.0)*0.16
	return 1.0 - (3.0-r)*0.20

func _satisfied_purchase(cu: Dictionary) -> void:
	var id: String = cu.animal
	purchases[id] = purchases.get(id,0) + 1
	if randf() < 0.15 + staff.bonus(cu,4):
		decor.give_gems(cu.pos,randi_range(1,2) if merchant.expanded else 1)
	if members.has(id) or favorites.get(id,cu.item.id) != cu.item.id: return
	var tier := floori(GUESTS.find(id)/10.0)
	var extra := maxi(0,tier-4)
	var rule: Array = REGULAR_RULES[mini(tier,4)]
	var first := members.size() < FIRST_REGULARS   # 첫 세 명은 금방 정이 든다
	if purchases[id] < (2 if first else rule[0]+extra): return
	if randf() >= (40 if first else maxi(2,rule[1]-extra))/100.0 + _charm_bonus() + staff.bonus(cu,0): return  # 뒤쪽 손님도 최소 2%
	var gift: String = get_parent().town.thank(id)
	members[id] = true
	if gift: regular_talk.add(id,gift,cu.get("outfit",-1))
	notice.befriended(id)
	contest.add(self,"regular")
	records.regular()
	var count := members.size()
	if MILESTONES.has(count):
		decor.give_gems(cu.pos,MILESTONES[count])
	if count == 20: decor.refresh()
	for good in Decor.THRESHOLDS:
		if Decor.THRESHOLDS[good] != count: continue
		research_unread = true
		if not decor.unlocked(good): notice.opened(decor.job_title(good))
	if regulars.visible: regulars.refresh(self)
	set_regular_alert(regular_unread or not regulars.visible)

func _watch_poor(button: Control, short: Callable, gem := false) -> void:
	notice.watch(button,short,gem)

func _refresh_money_label() -> void:
	super()
	if decor: decor.show_poor()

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
	var f: Dictionary = cu.shelf
	if f.get("storage","") == "shelf":
		var start: int = slot - slot % f.width
		if f.get("loading", -1) != start and f.slots.slice(start,start+f.width).count("") == f.width:
			_set_section(f, start, "")

func sale_price(it: Dictionary) -> int:
	if it.has("corner_price"): return it.corner_price
	var bonus := 0
	for f in furniture:
		if f.get("storage","") == STORAGE.get(it.id,"shelf"):
			bonus = maxi(bonus,Upgrade.sale_bonus(f.kind,f.stars))
	return super(it) if bonus == 0 else roundi(super(it)*(1.0+bonus/100.0)/10.0)*10

func _complete_sale(it: Dictionary, cell: Vector2) -> void:
	contest.sale(self,it)
	records.sale(it.id, sale_price(it), it.cost)
	goals.missions.sold(it,sale_price(it))
	investor.refresh_prices()
	super(it,cell)

## 한 손님이 산 것은 물건마다 따로 띄우지 않고 합쳐서 한 번만 (대표님 2026-12-26)
var tally := {}   # 자리 -> [합친 돈, 레벨이 올랐는지]
func _sale_reward(amount: int, cell: Vector2, level_up := false) -> void:
	if tally.has(cell):
		tally[cell][0] += amount
		tally[cell][1] = tally[cell][1] or level_up
		return
	tally[cell] = [amount,level_up]
	_show_reward.call_deferred(cell)

func _show_reward(cell: Vector2) -> void:
	var amount: int = tally[cell][0]
	var level_up: bool = tally[cell][1]
	tally.erase(cell)
	if not is_inside_tree(): return
	ShopAudio.play("register")
	get_tree().create_timer(0.39,false,false,true).timeout.connect(ShopAudio.play.bind("coin"))
	get_parent().fly_reward(cell, money_label, amount, Color("ffd447"), Callable(), level_up)

func _float_text(t: String, at: Vector2, col: Color) -> void:
	if t == "텅 비었네…": return  # 손님 혼잣말 "없네…"로 바꿈
	get_parent().popup(t, pos_cell(at + Vector2(0, 36 if not t.ends_with("도착!") else 80)), col)

func _left_empty(_cu: Dictionary) -> void:
	_say(_cu,"없네…")
	records.guest_empty(_cu)

func _left_pricey(cu: Dictionary) -> void:
	_say(cu,"비싸요…")
	records.guest_pricey(cu)

func _save_stock() -> void:
	if not decor.save(): _hint("재고를 저장하지 못했어요")
	records.save()
	if goals.missions.dirty: goals.missions.save()

func _receive(id: String) -> void:
	super(id)
	_save_stock()

func _place_order(id: String, option: int) -> void:
	var before := money
	super(id, option)
	if money != before:
		ShopAudio.play("box")
		_save_stock()
		_clear_order_hint()

func _send_truck() -> void:
	get_parent().delivery.enqueue()

func needs_fixture(id: String) -> bool:
	return _capacity(id) <= _stock_count(id)

func _order(id: String) -> void:
	if not decor.unlocked(id) or pending.has(id): return
	if needs_fixture(id):
		# 일반 진열대에도 들어가는 물품은 진열대로 알린다
		var kind: String = "shelf" if "shelf" in places_for(id) else places_for(id)[0]
		notice.warn(NAMES.get(kind,label_of(kind))+"가 부족해요",kind)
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
			if not row.card.visible: continue
			if pending.has(it.id): btn.text = "배송중"
			elif btn.disabled:
				btn.text = "발주"
				btn.disabled = false
				row.hit.disabled = false
			# 버튼 상태가 바뀔 때만 새 테두리와 색으로 글씨를 그린다.
			var caption := btn.get_node_or_null("Caption") as Label
			if caption and caption.text == btn.text:
				btn.text = ""
				continue
			if caption:
				btn.remove_child(caption)
				caption.queue_free()
			btn.accessibility_name = btn.text
			CornerText.caption(btn)

## 발주 줄: 물품 이름 옆에 이 물품이 들어갈 수 있는 (놓여 있는) 가구를 우선순위 순서로 작게
const PLACE_ICON := {"shelf":"shelf","candy":"shelf_candy","fridge":"fridge","freezer":"freezer","coffee":"coffee_counter","slush":"slush_counter","warmer":"warmer"}
func _place_icons(id: String, row: Dictionary) -> void:
	var here: Array = places_for(id).filter(func(p): return furniture.any(func(f): return place_of(f) == p))
	var key := ",".join(here)+("+" if row.choices.visible else "")
	if row.get("place_key") == key: return
	row.place_key = key
	if row.has("places"): row.places.queue_free()
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation",2)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.position = Vector2(NAME_X + row.title.get_minimum_size().x + 5, 6)
	# 펼치면 오른쪽에 상품 레벨 칸이 생기므로 거기까지 닿으면 숨긴다
	strip.visible = not row.choices.visible or strip.position.x + here.size()*19 <= 116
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
	if f.kind in LIFTS:
		var area := footprint(f.kind,f.turn)
		var result := []
		for y in area.y:
			for x in area.x: result.append(f.cell+Vector2i(x,y))
		return result
	if f.kind==BELT: return [f.cell,belt_cell(f)]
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
	if cu.has("gate") and cu.state=="in" and cu.cell.y==DOOR.y: cu.cell = Vector2i(DOOR.x+cu.gate,DOOR.y-1)
	if cu.state=="in" and cu.shelf.get("floor",1)!=shopping_floor:
		cu.path=[]
		return
	if cu.state=="in" and two_sided(cu.shelf):
		# 먼저 빈 쪽을 고르고, 혼잡도가 같으면 가까운 쪽으로 간다.
		var best := INF
		for cell in shelf_sides(cu.shelf):
			var route := _path(cu.cell,cell)
			if route.is_empty(): continue
			var score := float(route.size())
			for other in customers:
				if other.get("floor",1)!=cu.get("floor",1): continue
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
	var corners := {}
	for f in furniture:
		if f.kind in CORNERS:
			if corners.has(f.kind): return "이미 설치한 코너예요"
			corners[f.kind]=true
		if f.kind in LIFTS and f.floor>=merchant.floors: return "위층 공사를 먼저 끝내 주세요"
	for level in range(1,merchant.floors+1):
		var group := furniture.filter(func(f): return occupies(f,level))
		var error := _validate_floor(group,level,final_check)
		if grids.has(1): astar = grids[1]
		if error!="": return error
	return ""

## 손님이 코너로 들어서는 칸 (stalls.gd의 GATES와 같은 자리)
func corner_gates(f: Dictionary) -> Array:
	var ahead := Vector2(DIRS[f.turn])
	var middle := Vector2(f.cell)+Vector2.ONE*(CORNER_SIZE-1)*0.5+ahead*(CORNER_SIZE+1)*0.5
	return ([0.5,-0.5,1.5,-1.5] if f.kind in ["corner_meat","corner_fish"] else [0.5,-0.5]).map(func(n): return Vector2i((middle+Vector2(ahead.y,-ahead.x)*n).round()))

## 코너 바로 앞 한 줄. 여기는 늘 비어 있어야 한다
func corner_front(f: Dictionary) -> Array:
	var ahead: Vector2i = DIRS[f.turn]
	return _fcells(f).map(func(c): return c+ahead).filter(func(c): return not Rect2i(f.cell,Vector2i.ONE*CORNER_SIZE).has_point(c))

## 입구가 막혔거나 손님이 앞까지 못 가는 코너. 옆과 뒤는 붙여도 된다 (대표님 2026-12-26). 배치 화면에서만 막는다: 예전 저장은 그대로 열려야 한다
func corner_troubles() -> Dictionary:
	var found := {}
	for f in furniture:
		if f.kind not in CORNERS: continue
		var level: int = f.get("floor",1)
		var front := corner_front(f)
		for other in furniture:
			if is_same(other,f) or not occupies(other,level): continue
			for c in _fcells(other):
				if c in front: found["%s|%s" % [f.kind,c]] = ["%s 입구는 비워 주세요" % label_of(f.kind),c]
		var keep = astar
		astar = grids.get(level,astar)
		var gates := corner_gates(f)
		if not gates.any(func(c): return in_room(c) and not _path(DOOR,c).is_empty()):
			found[f.kind] = ["손님이 %s 앞까지 갈 수 없어요" % label_of(f.kind),gates[0]]
		astar = keep
	return found

func _validate_floor(group: Array, level: int, final_check: bool) -> String:
	var used := {}
	for f in group:
		for c in _fcells(f):
			if not in_room(c) and not (level==1 and f.kind=="freezer" and c.y==ROWS and c.x>=0 and c.x<COLS):
				return "격자 안에 놓아 주세요"
			if c==DOOR or c==DOOR-Vector2i.DOWN: return "입구는 비워 주세요"
			if used.has(c): return "다른 가구가 있어요"
			used[c] = true
	for desk in group:
		if not is_counter(desk): continue
		var clerk: Vector2i = desk.cell-_ffront(desk)
		if not in_room(clerk) or used.has(clerk) or clerk==DOOR-Vector2i.DOWN:
			blocked_cell = clerk
			return "계산대 뒤에 일할 자리가 필요해요"
		used[clerk] = true
		if desk.kind==BELT:   # 직원은 두 칸 가운데에 선다
			var beside: Vector2i = belt_cell(desk)-_ffront(desk)
			if not in_room(beside) or used.has(beside):
				blocked_cell = beside
				return "계산대 뒤에 일할 자리가 필요해요"
			used[beside] = true
		var customer: Vector2i = desk.cell+_ffront(desk)
		if used.has(customer):
			blocked_cell = customer
			return "계산대 앞에 손님 자리가 필요해요"
		used[customer] = false
	for f in group:
		if f.kind in CORNERS: continue  # 코너 상품은 계산할 때 함께 구매한다.
		var front: Vector2i = landing(f,level) if f.kind in LIFTS else f.cell + _ffront(f)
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
	astar = grids[level]
	for f in group:
		if two_sided(f):
			if not shelf_sides(f).is_empty(): continue
			blocked_cell=f.cell+_ffront(f)
			return "입구에서 %s까지 갈 수 없어요" % label_of(f.kind)
		if f.kind in LIFTS and _path(DOOR,landing(f,level)).is_empty(): return "이동 시설 앞에 길을 열어 주세요"
		if f.has("slots") or is_counter(f):
			if not _path(DOOR,_stand_cell(f)).is_empty(): continue
			blocked_cell=_stand_cell(f)
			return "입구에서 빨간 칸까지 갈 수 없어요"
	return ""

# 문이 옮겨졌을 때 새 문 앞을 막는 1층 가구를 가까운 빈칸으로 옮긴다 (대표님 2026-12-22)
func clear_door() -> bool:
	var inside := DOOR-Vector2i.DOWN
	var order := furniture.duplicate()
	var stuck := order.filter(func(f): return occupies(f,1) and (DOOR in _fcells(f) or inside in _fcells(f) or (is_counter(f) and f.cell-_ffront(f)==inside) or f.cell+_ffront(f)==DOOR))
	if stuck.is_empty(): return false
	furniture.assign(order.filter(func(f): return not stuck.any(func(s): return is_same(s,f))))
	for f in stuck:
		var from: Vector2i = f.cell
		var turn: int = f.turn
		var level: int = f.get("floor",1)
		furniture.append(f)
		if not _find_place(f,from,turn,level):
			f.cell = from
			f.turn = turn
			f.floor = level
	furniture.assign(order)
	if edit_mode: get_parent().layout.initial.assign(snapshot().slice(0,get_parent().layout.initial.size()))
	return true

## 줄인 가게 밖으로 나간 가구를 안으로 들인다. 다 못 들이면 그 가게는 예전 크기로 둔다
func fit_room() -> bool:
	if merchant.stage() >= merchant.OLD_ROOMS.size(): return false
	var before := snapshot()
	var order := furniture.duplicate()
	var outside := func(f): return _fcells(f).any(func(c): return not in_room(c) and not (f.kind=="freezer" and c.y==ROWS and c.x<COLS))
	var out: Array = order.filter(outside)
	if out.is_empty(): return false
	for all in [false,true]:   # 나간 것만 옮겨 보고, 안 되면 전부 다시 놓는다
		var move: Array = order if all else out
		furniture.assign(order.filter(func(f): return not move.any(func(s): return is_same(s,f))))
		var fine := true
		for i in order.size():
			var f: Dictionary = order[i]
			if not move.any(func(s): return is_same(s,f)): continue
			furniture.append(f)
			if not _find_place(f,before[i][0],before[i][1],1):
				fine = false
				break
		furniture.assign(order)
		if fine: return true
		for i in order.size():
			order[i].cell = before[i][0]
			order[i].turn = before[i][1]
	merchant.roomy = true
	merchant.apply_size(self)
	return false

func _find_place(f: Dictionary, from: Vector2i, turn: int, level: int) -> bool:
	var cells := []
	for y in range(first_row,ROWS):
		for x in COLS: cells.append(Vector2i(x,y))
	cells.sort_custom(func(a,b): return (a-from).length_squared()<(b-from).length_squared())
	for floor_n in [level]+range(1,merchant.floors+1).filter(func(n): return n!=level and f.kind not in LIFTS):
		f.floor = floor_n
		for quick in 4:
			f.turn = (turn+quick)%4
			for cell in cells:
				f.cell = cell
				if _validate_floor(furniture.filter(func(g): return occupies(g,floor_n)),floor_n,false)=="" and validate()=="": return true
	return false

func move_door(moved: bool) -> void:
	if _counter()!=null: counter_cell = _counter().cell
	if moved: save_layout()
	if edit_mode: return
	staff.reset_routes()
	get_parent().delivery.stocker.after_edit()
	for waiting in checkout: waiting.rank = -1
	for cu in customers:   # 들어오던 손님은 새 문으로
		if cu.state=="enter": cu.path = [Vector2(DOOR)]
		elif cu.state=="pass" and not cu.path.is_empty(): cu.path[-1].x += DOOR.x-3
	settle_guests()

func snapshot() -> Array:
	var result := []
	for f in furniture: result.append([f.cell,f.turn])
	return result

func apply_layout(data: Array) -> void:
	for i in furniture.size():
		furniture[i].cell = data[i][0]
		furniture[i].turn = data[i][1]
	if _counter()!=null: counter_cell = _counter().cell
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
	var levels = cfg.get_value("shop","floors",[])
	if not data is Array or not kinds is Array or data.size()!=kinds.size(): return false
	if not ("counter" in kinds or "cvs_counter" in kinds or BELT in kinds): return false
	for i in data.size():
		var v = data[i]
		if not v is Array or v.size()!=2 or not v[0] is Vector2i or not v[1] is int or v[1]<0 or v[1]>3: return false
		var kind = kinds[i]
		var studied: bool = kind in STORE_FIXTURES or kind in merchant.GOOD or kind in CORNERS
		if not equipment(kind) or not (decor.unlocked(kind) or studied or kind==BELT): return false
		if studied: decor.owned[kind] = true  # 예전 저장: 이미 놓은 가구와 코너는 연구한 것으로
	var original := furniture.duplicate()
	furniture.clear()
	for i in kinds.size():
		var fixture := make_fixture(kinds[i])
		if i<levels.size(): fixture.floor = clampi(levels[i],1,merchant.floors)
		furniture.append(fixture)
	if not _counter():
		furniture.assign(original)
		return false
	if kinds[0]=="counter": furniture[0].paid = 0  # 구버전의 첫 계산대
	for i in data.size():
		furniture[i].cell = data[i][0]
		furniture[i].turn = data[i][1]
	if fit_room(): data = snapshot()   # 가게를 줄이기 전에 저장한 것
	if clear_door(): data = snapshot()   # 문이 왼쪽에 있던 때 저장한 백화점
	if validate()!="":
		furniture.assign(original)
		_rebuild_nav()
		return false
	apply_layout(data)
	return true

func save_layout(cells := snapshot()) -> bool:
	if edit_mode and not get_parent().layout.pending_drops.is_empty(): return false
	if not furniture.slice(0,cells.size()).any(func(f): return is_counter(f) and f.get("floor",1)==1): return false
	var cfg := ConfigFile.new()
	cfg.set_value("shop","cells",cells)
	cfg.set_value("shop","floors",furniture.slice(0,cells.size()).map(func(f): return f.get("floor",1)))
	cfg.set_value("shop","kinds",furniture.slice(0,cells.size()).map(func(f): return f.kind))
	return cfg.save(layout_path)==OK

func _set_mode(m: String) -> void:
	if m=="edit":
		if edit_mode: return
		if current_floor==0: get_parent().floor_switch.go(1)   # 지하에는 가구를 놓지 않는다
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
		settle_guests()
		set_process(true)

# 가구나 문이 옮겨진 뒤 가게 안 손님들의 길을 다시 잡는다
func settle_guests() -> void:
	for cu in customers:
		if cu.state in ["pass","away","enter","to_seat","rest","return_walk"]:
			if cu.state=="enter" and cu.shelf!=null and not transit.connected(self,cu.shelf.floor):
				cu.state="away"
				cu.path=street_route(cu,false)
			continue
		if cu.get("floor",1)>1 or cu.has("lift"):
			cu.floor=1
			cu.cell=DOOR
			cu.pos=Vector2(DOOR)
			cu.erase("lift")
			cu.erase("ride_pos")
			if cu.state!="exit" and cu.get("bag",[]).is_empty(): cu.state="exit"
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
		for key in ["tour","stall","stall_exit"]: cu.erase(key)
		cu.state="topay" if cu.item!=null else "in"
		_go(cu,_stand_cell(_counter() if cu.item!=null else cu.shelf))

func _bottom_pick(what: String) -> void:
	if edit_mode: return
	if what=="건설":
		if drop_open: _toggle_drop()
		if order_panel.visible: _toggle_order()
		_hint("")
		decor.open_build_tab(0)
		return
	super(what)

## 아직 못 쓰는 직원 고용은 그림 자리에 자물쇠, 이름은 흐리게. 열리면 다음에 메뉴를 펼칠 때 톡 풀린다 (대표님 2026-12-27)
var lock_opening := false
func _show_lock() -> void:
	var row: Control = drop.find_child("menu_staff",true,false)
	var lock: Control = row.get_node_or_null("Lock")
	var open: bool = staff.opened()
	if open and not lock and not lock_opening: return
	var icon: Control = row.get_children().filter(func(c): return c is TextureRect and c != staff_alert and c != lock)[0]
	var title: Control = row.get_children().filter(func(c): return c is Label)[0]
	if not lock:
		var drawn := ResourceLoader.exists(_icon_path("menu_lock"))
		lock = _art(row,"menu_lock" if drawn else "menu_staff",Rect2(icon.position,icon.size))
		lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if not drawn: lock.modulate.a = 0.35   # 자물쇠 그림이 오기 전까지
		lock.name = "Lock"
		lock.pivot_offset = lock.size/2
		icon.modulate.a = 0.0
		title.modulate.a = 0.5
	if not open: return
	lock_opening = false
	lock.name = "Unlocking"
	var t := lock.create_tween().set_ignore_time_scale(true)
	t.tween_interval(0.35)
	t.tween_callback(func(): ShopAudio.play("pop"))
	t.tween_property(lock,"scale",Vector2.ONE*1.5,0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(lock,"modulate:a",0.0,0.22)
	t.parallel().tween_property(icon,"modulate:a",1.0,0.22)
	t.parallel().tween_property(title,"modulate:a",1.0,0.22)
	t.tween_callback(lock.queue_free)

func _toggle_drop() -> void:
	if not drop_open:
		_hint("")
		_show_lock()
	# 건설 창이 열린 채 메뉴를 누르면 건설을 닫고 메뉴를 연다 (대표님 2026-12-21)
	if not drop_open and decor.modal.visible and decor.showing == "build":
		decor.clear_card()
		decor.modal.hide()
	super()
	_refresh_lab_box()

func _menu_parts() -> Array:
	return super() + [lab_box]

func _menu_covered() -> bool:
	return decor.modal.visible and decor.showing == "build"

## 다음 가게까지 남은 조건. 왼쪽 벽에서 펼친다 (hud_side.gd). 공사비는 적지 않는다 (대표님 2026-12-25)
func _store_rows() -> Array:
	var m = merchant
	if m.department and m.remaining<=0: return []
	if m.dept_locked() and m.remaining<=0: return []
	if m.remaining > 0: return [["공사 중 · %d달 남음" % ceili(m.remaining / DAY_LEN), false]]
	var rows := [["확장공사권 사기", m.permit]]
	if not m.expanded:
		for id in STORE_FIXTURES:
			rows.append([STORE_FIXTURES[id].title + " 설치하기", installed(id)])
	return rows

func _store_title() -> String:
	if merchant.dept_locked() and merchant.remaining<=0: return "지금 가게 · 대형마트"
	if merchant.adding_floor: return "%d층 공사" % (merchant.floors+1)
	return "지금 가게 · 백화점" if merchant.department else "다음 가게 · " + merchant.next_store()

## 메뉴를 열면 아래에 진행 중인 연구: 그림 · "연구 중…" · 줄어드는 바 · 남은 초
var lab_box: Panel
var lab_rows := {}
func _refresh_lab_box() -> void:
	if lab_box: lab_box.queue_free()
	lab_box = null
	lab_rows.clear()
	if not drop_open or decor.labs.is_empty(): return
	lab_box = Panel.new()
	lab_box.texture_filter = UIArt.FILTER
	lab_box.add_theme_stylebox_override("panel",UIArt.card_box())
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
	if what == "직원 고용" and not staff.opened():
		notice.warn("조금 더 장사하면 열려요","menu_staff")
		return
	if what == "강화":
		if drop_open: _toggle_drop()
		if order_panel.visible: _toggle_order()
		_hint("")
		get_parent().layout.upgrade.open_list()
		return
	if what == "상점":
		if drop_open: _toggle_drop()
		if order_panel.visible: _toggle_order()
		_hint("")
		merchant.call_over()
		return
	if what == "지도":
		if drop_open: _toggle_drop()
		if order_panel.visible: _toggle_order()
		_hint("")
		get_parent().town.open()
		return
	if what == "평점":
		if drop_open: _toggle_drop()
		if order_panel.visible: _toggle_order()
		_hint("")
		records.open_rating()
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
	preload("res://shop3d/test_stage.gd").install(get_parent())
	money = 99999999
	decor.gems = 99999
	decor._refresh_gem_label()
	Engine.time_scale = 4.0
	_refresh_ui()
	_refresh_money_label()

## 손님 혼잣말 (대표님 2026-12-18)
func _say(cu: Dictionary, text: String) -> void:
	if cu.get("floor",1)!=current_floor: return
	if cu.get("state","") in ["pass","away","enter","return_walk"]: return  # 길에서는 말 안 함, 가게 안에서만 (대표님)
	get_parent().say(cu,text)
