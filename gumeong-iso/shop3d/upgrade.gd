extends RefCounted

const Corner = preload("res://shop3d/corner.gd")
const MAX_STARS := 5
const CHANCE := [90,80,70,60,50]
const PITY_STEP := 2
const COINS := [300,600,1000,1500,2500]
const GEMS := [1,1,2,3,4]
const REWARD := 2
const STARTER_SALE := 200
const STARTERS := ["shelf","counter","fridge","freezer"]
const BASE_CAPACITY := {
	"shelf":40,"shelf_candy":40,"shelf_endcap":44,"shelf_metal":48,"cvs_shelf":60,
	"bakery_case":64,"produce_stand":68,"shelf_wall":72,"shelf_double":88,
	"fridge":20,"fridge_double":24,"cvs_fridge":30,"fridge_triple":44,
	"freezer":20,"freezer_upright":24,"freezer_icecream":40,
}

# 설치 목표와 매력도 판정용. 강화는 kind별로 따로 계산한다.
const LINES := {"counter":["counter","cvs_counter","belt_counter"],"shelf":["shelf","cvs_shelf"]}
const LINE_MAX := 10
const LINE_CHANCE := [80, 60, 50, 35, 15, 50, 40, 30, 20, 12]
const LINE_COINS := [2000, 6000, 15000, 40000, 120000, 140000, 170000, 200000, 250000, 300000]
const LINE_GEMS := [2, 4, 8, 15, 30, 36, 44, 54, 66, 80]

## 같은 줄의 이름 (나무 진열대와 신형 진열대는 둘 다 "shelf")
static func line(kind: String) -> String:
	for id in LINES:
		if kind in LINES[id]: return id
	return kind

static func rank(kind: String) -> int:
	var id := line(kind)
	return LINES[id].find(kind) if LINES.has(id) else 0

static func limit(_sim, f: Dictionary) -> int:
	return max_level(f)

static func checkout_cut(kind: String, stars: int) -> int:
	var base := 40 if kind == "belt_counter" else 30 if kind == "cvs_counter" else 0
	return base + stars * 4

static func sale_bonus(kind: String, stars: int) -> int:
	return stars if kind in STARTERS else 8 + stars * 3

static func eligible(f: Dictionary) -> bool:
	return Corner.GOODS.has(f.kind) or f.kind in ["counter","cvs_counter","belt_counter"] or f.get("base_slots",0) > 0

static func max_level(f: Dictionary) -> int:
	if f.kind in ["cvs_counter","cvs_shelf","belt_counter"]: return LINE_MAX
	return Corner.MAX_LEVEL if Corner.GOODS.has(f.kind) else MAX_STARS

static func gem_price(f: Dictionary) -> int:
	if f.stars >= max_level(f): return 0
	return Corner.GEMS[f.stars] if Corner.GOODS.has(f.kind) else (GEMS if f.kind in STARTERS else LINE_GEMS)[f.stars]

static func price(f: Dictionary) -> int:
	if f.stars >= max_level(f): return 0
	if Corner.GOODS.has(f.kind): return Corner.COINS[f.stars]
	if f.kind in STARTERS: return COINS[f.stars]
	return roundi(LINE_COINS[f.stars] * 1.2 / 100.0) * 100

static func sale(f: Dictionary) -> int:
	if Corner.GOODS.has(f.kind): return floori(f.paid * 0.5)  # 공짜일 때 지은 옛 코너는 paid 0이라 0
	return STARTER_SALE if f.paid == 0 else floori(f.paid * 0.5)

static func stock_refund(sim, f: Dictionary) -> int:
	var amount := 0
	if Corner.GOODS.has(f.kind): return Corner.stock_refund(f)
	for id in f.get("slots",[]):
		if id != "": amount += sim._item(id).cost
	return amount

static func chance(f: Dictionary) -> int:
	if f.stars >= max_level(f): return 0
	var table := Corner.CHANCE if Corner.GOODS.has(f.kind) else CHANCE if f.kind in STARTERS else LINE_CHANCE
	return mini(100,table[f.stars]+f.pity)

static func capacity(f: Dictionary, stars: int) -> int:
	var base: int = BASE_CAPACITY.get(f.kind,f.base_slots)
	if not BASE_CAPACITY.has(f.kind) and base % 10 != 0: return base + stars
	var extra := roundi(base * maxi(0,stars-1) / (10.0 * f.sections))
	return base + extra * f.sections

static func visible_count(stock: int, base: int, total: int) -> int:
	return clampi(roundi(float(stock)*base/total),0,base) if total > 0 else 0

# 한 종류를 받는 묶음의 개수는 그대로 두고 각 묶음을 같은 비율로 넓힌다.
# 모델의 goods 인덱스는 그대로 유지하고, 재고 인덱스만 옮긴다.
static func resize_storage(f: Dictionary) -> void:
	if f.base_slots == 0: return
	var total := capacity(f,f.stars)
	if f.slots.size() == total: return
	var width: int = total / f.sections
	var slots := []
	var want := []
	for i in f.sections:
		var start: int = i*f.width
		for j in width:
			slots.append(f.slots[start+j] if j < f.width else "")
			want.append(f.want[start])
	if f.has("loading"): f.loading = (f.loading / f.width) * width
	f.width = width
	f.slots = slots
	f.want = want

static func pack(f: Dictionary) -> Dictionary:
	var data := {"kind":f.kind,"stars":f.stars,"pity":f.pity,"paid":f.paid}
	if Corner.GOODS.has(f.kind):
		data.stock = f.stock.duplicate()
		data.shipments = f.shipments.duplicate(true)
		data.begun = {}
		for id in f.stock:
			if f.begun.has(id) or f.stock[id] > 0 or f.shipments.has(id): data.begun[id] = true
		data.employee = f.employee.duplicate(true)
		data.price_pct = f.get("price_pct",0)
	return data

static func restore(f: Dictionary, data: Dictionary) -> void:
	if data.get("kind","") != f.kind: return
	f.paid = maxi(0,int(data.get("paid",f.paid)))
	if not eligible(f): return
	f.stars = clampi(int(data.get("stars",0)),0,max_level(f))
	f.pity = clampi(int(data.get("pity",0)),0,100)
	if Corner.GOODS.has(f.kind): Corner.restore(f,data)
	else: resize_storage(f)

# ---------- 같은 가구는 강화가 하나 (대표님 2026-12-26) ----------
# 진열대가 셋이면 하나만 강화해도 셋 다 오른다. 보관함에 있는 것과 새로 사는 것도 같다. 코너는 종류마다 하나뿐이라 빼 둔다.
static func shared(f: Dictionary) -> bool: return eligible(f) and not Corner.GOODS.has(f.kind)

static func family(sim, f: Dictionary) -> Array:
	return sim.furniture.filter(func(o): return o.kind == f.kind) if shared(f) else [f]

static func stored(sim, f: Dictionary) -> Array:
	return sim.decor.storage.filter(func(o): return o.kind == f.kind) if shared(f) else []

## 같은 가구 가운데 가장 높은 별에 맞춘다
static func join(sim, f: Dictionary) -> void:
	if not shared(f): return
	for o in family(sim,f)+stored(sim,f):
		var stars := clampi(int(o.get("stars",0)),0,max_level(f))
		var pity := int(o.get("pity",0))
		if stars > f.stars or (stars == f.stars and pity > f.pity):
			f.stars = stars
			f.pity = pity
	resize_storage(f)

## 저장을 읽은 뒤, 따로따로 강화했던 예전 가구를 맞춘다
static func join_all(sim) -> void:
	for f in sim.furniture: join(sim,f)

# 별과 지갑을 같은 저장 파일에 반영한다. 5성에서 더 시도할 수 없어 보상도 한 번뿐이다.
static func attempt(sim, f: Dictionary, guaranteed: bool, roll: int) -> String:
	if not eligible(f) or f.stars >= limit(sim,f): return ""
	var layout = sim.get_parent().layout
	if layout.installed_index(f) < 0: return ""  # 강화 탭(평소 화면)에서도 강화 (대표님 2026-12-18)
	join(sim,f)   # 같은 가구보다 낮은 채로 강화하면 나머지가 거꾸로 내려간다
	if f.stars >= limit(sim,f): return ""
	var cost := 0 if guaranteed else price(f)  # 확정 강화는 다이아만 낸다 (대표님 2026-12-19)
	var gems := gem_price(f) if guaranteed else 0
	if sim.money < cost+(layout.total_cost() if sim.edit_mode else 0) or sim.decor.gems < gems: return ""
	var all := family(sim,f)
	if not all.any(func(o): return is_same(o,f)): all.append(f)
	var boxed := stored(sim,f)
	var before := all.map(func(o): return o.duplicate())
	var boxed_before := boxed.map(func(o): return o.duplicate())
	var widths := all.map(func(o): return o.get("width",0))
	sim.money -= cost
	sim.decor.gems -= gems
	var success := guaranteed or roll < chance(f)
	if success:
		f.stars += 1
		f.pity = 0
	else:
		f.pity += PITY_STEP
	for o in all+boxed:
		o.stars = mini(f.stars,max_level(o))
		o.pity = f.pity
	if success: for o in all: resize_storage(o)
	var reward: int = REWARD if not Corner.GOODS.has(f.kind) and f.stars == MAX_STARS else 0
	if not sim.decor.save(reward):
		for i in all.size(): all[i].merge(before[i],true)
		for i in boxed.size(): boxed[i].merge(boxed_before[i],true)
		sim.money += cost
		sim.decor.gems += gems
		return "저장하지 못했어요"
	for i in all.size(): layout.shop.delivery.stocker.widened(all[i],widths[i])
	if reward: sim.decor.give_gems(Vector2(f.cell),reward)
	sim.decor.refresh()
	sim._refresh_ui()
	return "강화 성공!" if success else "아깝다!"
