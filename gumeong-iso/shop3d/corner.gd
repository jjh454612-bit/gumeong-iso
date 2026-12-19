extends RefCounted

# 물품이 등록된 코너만 영업한다. 일반 발주·연구용 ITEMS와 분리한다.
const GOODS := {
	"corner_meat": [
		{"id":"chicken", "name":"닭고기", "price":3000},
		{"id":"thin_pork_belly", "name":"대패삼겹살", "price":4000},
		{"id":"pork_neck", "name":"목살", "price":5000},
		{"id":"pork_belly", "name":"삼겹살", "price":6000},
		{"id":"pork_jowl", "name":"항정살", "price":7000},
		{"id":"beef_brisket", "name":"차돌박이", "price":8000},
		{"id":"beef", "name":"소고기", "price":10000},
	],
	"corner_produce": [
		{"id":"apple", "name":"사과", "price":2000},
		{"id":"carrot", "name":"당근", "price":2000},
		{"id":"green_onion", "name":"대파", "price":2500},
		{"id":"banana", "name":"바나나", "price":3000},
		{"id":"cabbage", "name":"양배추", "price":3000},
		{"id":"tomato", "name":"토마토", "price":4000},
		{"id":"strawberry", "name":"딸기", "price":6000},
		{"id":"watermelon", "name":"수박", "price":12000},
	],
	"corner_fish": [
		{"id":"mackerel", "name":"고등어", "price":4000},
		{"id":"clam", "name":"조개", "price":4000},
		{"id":"squid", "name":"오징어", "price":5000},
		{"id":"shrimp", "name":"새우", "price":7000},
		{"id":"hairtail", "name":"갈치", "price":9000},
		{"id":"salmon_sashimi", "name":"연어회", "price":10000},
	],
	"corner_bakery": [
		{"id":"red_bean_bun", "name":"단팥빵", "price":2500},
		{"id":"soboro_bun", "name":"소보로빵", "price":2500},
		{"id":"donut", "name":"도넛", "price":2500},
		{"id":"croissant", "name":"크루아상", "price":3000},
		{"id":"white_bread", "name":"식빵", "price":3500},
		{"id":"cake_slice", "name":"조각 케이크", "price":7000},
	],
	"corner_deli": [
		{"id":"gimbap", "name":"김밥", "price":3500},
		{"id":"tteokbokki", "name":"떡볶이", "price":4500},
		{"id":"japchae", "name":"잡채", "price":5000},
		{"id":"deli_lunchbox", "name":"도시락", "price":6000},
		{"id":"kimchi", "name":"김치", "price":7000},
		{"id":"yangnyeom_chicken", "name":"양념치킨", "price":9000},
	],
	"corner_dairy": [
		{"id":"yogurt", "name":"요구르트", "price":2000},
		{"id":"tofu", "name":"두부", "price":2000},
		{"id":"milk_carton", "name":"우유", "price":2500},
		{"id":"cheese", "name":"치즈", "price":5000},
		{"id":"butter", "name":"버터", "price":6000},
		{"id":"eggs", "name":"달걀", "price":7000},
	],
	"corner_snacks": [
		{"id":"potato_chips", "name":"감자칩", "price":2000},
		{"id":"gummy_bag", "name":"젤리", "price":2000},
		{"id":"chocolate_bar", "name":"초콜릿", "price":2500},
		{"id":"cone_icecream", "name":"아이스크림", "price":3000},
		{"id":"popcorn", "name":"팝콘", "price":3500},
		{"id":"cookie_box", "name":"쿠키", "price":4000},
	],
	"corner_home": [
		{"id":"sponge", "name":"수세미", "price":1500},
		{"id":"soap", "name":"비누", "price":2000},
		{"id":"rubber_gloves", "name":"고무장갑", "price":3000},
		{"id":"toothbrush_set", "name":"칫솔·치약", "price":4000},
		{"id":"paper_towel", "name":"키친타월", "price":5000},
		{"id":"detergent", "name":"세탁세제", "price":9000},
	],
}
# 싼 물건 코너일수록 자주 팔려서, 결제 한 번당 코너 매출 기대값이 1,400~1,900원으로 비슷하다.
const SALE_RATES := {
	"corner_meat":0.30, "corner_fish":0.28, "corner_deli":0.32, "corner_produce":0.38,
	"corner_dairy":0.40, "corner_home":0.35, "corner_bakery":0.45, "corner_snacks":0.50,
}
const CHANCE := [80,70,60,50,40,30,20,12,7,3]
const COINS := [10000,20000,35000,50000,75000,100000,150000,200000,300000,500000]
const GEMS := [5,8,12,16,22,30,45,70,100,150]
const MAX_LEVEL := 10
const SALE_RATE := 0.30  # SALE_RATES에 없는 코너의 기본값. 손님 한 명의 결제마다 코너별로 한 번 추첨
# 설치비: 중형마트에서 먼저 열리는 정육·채소과일은 10만, 대형마트 코너는 15만 (2026-12-20).
# 대형마트 결제가 1년 약 280건이라 코너 하나가 1년에 약 15만 원(매출 50만·원가 60%·D급 월급 뺀 값)을 번다 → 약 1년에 회수.
const BUILD_COST := {"corner_meat":100000, "corner_produce":100000}
const BUILD_COST_DEFAULT := 150000
const BASE_CHARM := 25
const CHARM_STEP := 3

static func capacity(level: int) -> int:
	return 20 + 2 * level

static func cost(item: Dictionary) -> int:
	return roundi(item.price * 0.6)

static func price(item: Dictionary, level: int) -> int:
	return roundi(item.price * (1.0 + 0.05 * level))

static func item_name(id: String) -> String:
	for items in GOODS.values():
		for item in items:
			if item.id == id: return item.name
	return ""

static func restore(f: Dictionary, data := {}) -> void:
	f.employee = data.get("employee",{})
	f.stock = {}
	f.shipments = {}
	var limit := capacity(f.stars)
	for item in GOODS[f.kind]:
		var id: String = item.id
		f.stock[id] = clampi(data.get("stock",{}).get(id,0),0,limit)
		var shipment: Dictionary = data.get("shipments",{}).get(id,{})
		var qty := clampi(shipment.get("qty",0),0,limit-f.stock[id])
		if qty > 0:
			f.shipments[id] = {"qty":qty,"time":maxf(0.0,shipment.time)}

# 이미 결제한 배송은 해고 뒤에도 도착한다. 보관 중에는 남은 시간을 그대로 둔다.
static func tick(sim, dt: float) -> void:
	if sim.edit_mode: return
	var changed := false
	for f in sim.furniture:
		if not GOODS.has(f.kind): continue
		var limit := capacity(f.stars)
		for item in GOODS[f.kind]:
			var id: String = item.id
			if f.shipments.has(id):
				var delivery: Dictionary = f.shipments[id]
				delivery.time -= dt
				if delivery.time <= 0.000001:
					f.stock[id] += delivery.qty
					f.shipments.erase(id)
					changed = true
				continue
			if f.employee.is_empty() or f.stock[id] * 10 > limit: continue
			var qty := mini(10,limit-f.stock[id])
			var total := qty * cost(item)
			if sim.money < total: continue
			sim.money -= total
			f.shipments[id] = {"qty":qty,"time":sim.DELIVERY_TIME}
			changed = true
	if changed:
		sim._refresh_ui()
		sim._save_stock()

static func checkout(sim, cell: Vector2) -> void:
	if not (sim.merchant.large_mart or sim.merchant.mart or sim.cheat): return  # 중형마트에서 여는 정육·채소과일도 판다
	for f in sim.furniture:
		if not GOODS.has(f.kind) or f.employee.is_empty() or randf() >= SALE_RATES.get(f.kind,SALE_RATE): continue
		var available: Array = GOODS[f.kind].filter(func(item): return f.stock[item.id] > 0)
		if available.is_empty(): continue
		var item: Dictionary = available.pick_random()
		f.stock[item.id] -= 1
		sim._complete_sale({"id":item.id,"cost":cost(item),"corner_price":price(item,f.stars)},cell)
		sim._refresh_money_label()

static func build_cost(kind: String) -> int:
	return BUILD_COST.get(kind,BUILD_COST_DEFAULT)

# 코너를 팔 때 진열 재고와 오는 중인 물건을 발주가로 돌려준다(보관할 때는 그대로 들고 간다).
static func stock_refund(f: Dictionary) -> int:
	var amount := 0
	for item in GOODS.get(f.kind,[]):
		amount += cost(item) * (f.get("stock",{}).get(item.id,0) + f.get("shipments",{}).get(item.id,{}).get("qty",0))
	return amount
