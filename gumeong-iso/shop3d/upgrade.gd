extends RefCounted

const Corner = preload("res://shop3d/corner.gd")
const MAX_STARS := 5
const CHANCE := [80, 60, 50, 35, 15]
const PITY_STEP := 2
const COINS := [1000, 3000, 6000, 12000, 25000]
const GEMS := [1, 2, 3, 5, 10]
const REWARD := 2
const STARTER_SALE := 200
const CHECKOUT_REDUCTION := 4
const BASIC := 1.0
const MID := 1.5
const HIGH := 2.5
const REGISTER := 2.0
const TIERS := {
	"fridge_double": MID, "shelf_wall": MID, "freezer_upright": MID,
	"fridge_triple": HIGH, "shelf_double": HIGH, "freezer_icecream": HIGH,
	"cvs_shelf": HIGH, "cvs_fridge": HIGH, "cvs_counter": HIGH,
}

static func eligible(f: Dictionary) -> bool:
	return Corner.GOODS.has(f.kind) or f.kind in ["counter","cvs_counter"] or f.get("base_slots",0) > 0

static func max_level(f: Dictionary) -> int:
	return Corner.MAX_LEVEL if Corner.GOODS.has(f.kind) else MAX_STARS

static func gem_price(f: Dictionary) -> int:
	if f.stars >= max_level(f): return 0
	return Corner.GEMS[f.stars] if Corner.GOODS.has(f.kind) else GEMS[f.stars]

static func price(f: Dictionary) -> int:
	if f.stars >= max_level(f): return 0
	if Corner.GOODS.has(f.kind): return Corner.COINS[f.stars]
	var multiplier: float = TIERS.get(f.kind,BASIC)
	if f.kind in ["counter","cvs_counter"]: multiplier *= REGISTER
	return roundi(COINS[f.stars] * multiplier)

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
	var table := Corner.CHANCE if Corner.GOODS.has(f.kind) else CHANCE
	return mini(100,table[f.stars]+f.pity)

static func capacity(base: int, stars: int) -> int:
	if base % 10 != 0: return base + stars
	# 5성 1.4배 기준. 1성은 매력, 2~5성은 기본 칸의 10%씩 추가한다.
	return base + (base / 10) * maxi(0,stars-1)

static func visible_count(stock: int, base: int, total: int) -> int:
	return clampi(roundi(float(stock)*base/total),0,base) if total > 0 else 0

# 한 종류를 받는 묶음의 개수는 그대로 두고 각 묶음을 같은 비율로 넓힌다.
# 모델의 goods 인덱스는 그대로 유지하고, 재고 인덱스만 옮긴다.
static func resize_storage(f: Dictionary) -> void:
	if f.base_slots == 0: return
	var total := capacity(f.base_slots,f.stars)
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
		data.employee = f.employee.duplicate(true)
	return data

static func restore(f: Dictionary, data: Dictionary) -> void:
	if data.get("kind") != f.kind: return
	f.paid = maxi(0,int(data.get("paid",f.paid)))
	if not eligible(f): return
	f.stars = clampi(int(data.get("stars",0)),0,max_level(f))
	f.pity = clampi(int(data.get("pity",0)),0,100)
	if Corner.GOODS.has(f.kind): Corner.restore(f,data)
	else: resize_storage(f)

# 별과 지갑을 같은 저장 파일에 반영한다. 5성에서 더 시도할 수 없어 보상도 한 번뿐이다.
static func attempt(sim, f: Dictionary, guaranteed: bool, roll: int) -> String:
	if not eligible(f) or f.stars >= max_level(f): return ""
	var layout = sim.get_parent().layout
	if layout.installed_index(f) < 0: return ""  # 강화 탭(평소 화면)에서도 강화 (대표님 2026-12-18)
	var cost := 0 if guaranteed else price(f)  # 확정 강화는 다이아만 낸다 (대표님 2026-12-19)
	var gems := gem_price(f) if guaranteed else 0
	if sim.money < cost+(layout.total_cost() if sim.edit_mode else 0) or sim.decor.gems < gems: return ""
	var before := f.duplicate()
	sim.money -= cost
	sim.decor.gems -= gems
	var success := guaranteed or roll < chance(f)
	if success:
		f.stars += 1
		f.pity = 0
		resize_storage(f)
	else:
		f.pity += PITY_STEP
	var reward: int = REWARD if not Corner.GOODS.has(f.kind) and f.stars == MAX_STARS else 0
	if not sim.decor.save(reward):
		f.merge(before,true)
		sim.money += cost
		sim.decor.gems += gems
		return "저장하지 못했어요"
	if reward: sim.decor.give_gems(Vector2(f.cell),reward)
	sim.decor.refresh()
	sim._refresh_ui()
	return "강화 성공!" if success else "아깝다!"
