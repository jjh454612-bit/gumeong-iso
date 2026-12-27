extends RefCounted
# 백화점 장부: 공사, 입점한 매장, 버는 돈. 화면이 없어도 가게 달력과 같이 돈다
# 안 보고 있는 쪽은 60%만 벌고 지도 건물 위에 쌓인다 (대표님 2026-12-23)
const Brands = preload("res://shop3d/dept/brands.gd")
const AWAY := 0.6
const EVERY := 3        # 매장을 셋 들일 때마다 최고급 매장 관계자가 한 번 찾아온다
var sim
var town
var data := fresh()
var flow := 0.0
var tills := {}         # 보고 있는 층의 매장마다 아직 안 받은 돈
var talks: Array = []   # 말을 걸 차례인 매장

static func fresh() -> Dictionary:
	return {"floors":0,"raising":0,"left":0.0,"slots":{},"owned":[],"offers":[],"asked":0,"pot":0.0,"shop_pot":0.0,"shop_month":0.0}

func restore(saved: Dictionary) -> void:
	data = fresh()
	for key in data: if saved.has(key): data[key] = saved[key]

func built() -> bool: return data.floors > 0
func here() -> bool: return town.dept != null

func slots(level: int) -> Array:
	if not data.slots.has(str(level)):
		var empty := []
		empty.resize(10)
		empty.fill("")
		data.slots[str(level)] = empty
	return data.slots[str(level)]

func on_floor(level: int) -> Array:
	if level == Brands.TOP: return ["cinema"]
	var out := []
	for id in slots(level): if id != "" and id not in out: out.append(id)
	return out

func income() -> int:
	var total := 0
	for level in range(1,int(data.floors)+1):
		for id in on_floor(level): total += Brands.month(id)
	return total

# ---------- 공사 ----------
func can_start() -> bool: return data.raising == 0 and data.floors < Brands.TOP and (built() or sim.merchant.large_mart)
func cost() -> Array: return Brands.FLOORS[int(data.floors)]
func affordable() -> bool: return sim.money >= cost()[0] and sim.decor.gems >= cost()[1]
static func title(level: int) -> String: return "백화점" if level == 1 else ("영화관" if level == Brands.TOP else "백화점 %d층" % level)
func months_left() -> int: return maxi(1,ceili(data.left/sim.DAY_LEN))

func start() -> bool:
	if not can_start() or not affordable(): return false
	var price := cost()
	_pay(price[0],price[1])
	data.raising = int(data.floors)+1
	data.left = 5.0 if "cheat" in OS.get_cmdline_user_args() else price[2]*sim.DAY_LEN   # 확인용 실행에서는 기다리지 않게
	sim._save_stock()
	return true

func _pay(coin: int, gem: int) -> void:
	sim.money -= coin
	sim.decor.gems -= gem
	sim._refresh_money_label()
	sim.decor._refresh_gem_label()
	ShopAudio.play("coin")

# ---------- 매장 ----------
func open_to(id: String) -> bool: return Brands.grade(id) < 2 or id in data.offers
func can_buy(id: String) -> bool: return id in data.owned or (open_to(id) and sim.money >= Brands.coin(id) and sim.decor.gems >= Brands.gem(id))
func where(id: String) -> int:
	for level in range(1,int(data.floors)+1): if id in on_floor(level): return level
	return 0

## 매장을 놓는다. 밀려난 매장은 가진 채로 남아 다시 놓을 수 있다
func put(id: String, level: int, slot: int) -> bool:
	if level < 1 or level > mini(int(data.floors),Brands.TOP-1) or not can_buy(id): return false
	if id not in data.owned:
		_pay(Brands.coin(id),Brands.gem(id))
		data.owned.append(id)
		if data.owned.size()/EVERY > data.asked:
			data.asked += 1
			invite()
	var old := where(id)
	if old: _clear(old,id)
	var here_now := slots(level)
	for n in Brands.spots(id,slot):
		if here_now[n] != "": _clear(level,here_now[n])
	for n in Brands.spots(id,slot): here_now[n] = id
	tills.clear()
	sim._save_stock()
	return true

func _clear(level: int, id: String) -> void:
	var list := slots(level)
	for n in 10: if list[n] == id: list[n] = ""

## 최고급 매장 하나가 들어오고 싶어 한다 (대회 1등, 매장 셋마다)
func invite() -> void:
	if not built(): return
	var rest: Array = Brands.SHOPS.keys().filter(func(id): return Brands.grade(id) == 2 and id not in data.offers)
	if rest.is_empty(): return
	var id: String = rest.pick_random()
	data.offers.append(id)
	talks.append(id)

# ---------- 돈 ----------
func shop_rate() -> float:
	var months: Array = sim.records.months.filter(func(m): return m.has("net") and not m.has("trip")).slice(-3)
	if not months.is_empty():
		var sum := 0.0
		for m in months: sum += m.net+m.get("wage",0)   # 월급은 달이 바뀔 때 따로 나간다
		data.shop_month = maxf(0,sum/months.size())
	return data.shop_month

func tick(dt: float) -> void:
	if data.raising > 0:
		data.left -= dt
		if data.left <= 0.0:
			data.floors = data.raising
			data.raising = 0
			data.left = 0.0
			sim.notice.built(title(int(data.floors)))
			sim._save_stock()
			if town.dept: town.dept.refresh()
	if not built() or sim.closed: return
	var part: float = dt/sim.DAY_LEN
	if not here():
		data.pot += income()*AWAY*part
		return
	sim.records._fresh_month()
	sim.records.cur.trip = true
	data.shop_pot += shop_rate()*AWAY*part
	for level in range(1,int(data.floors)+1):
		for id in on_floor(level):
			if level == town.dept.level: tills[id] = tills.get(id,0.0)+Brands.month(id)*part
			else: flow += Brands.month(id)*part
	if flow >= 1000: _earn_flow()

func _earn_flow() -> void:
	var got := floori(flow)
	flow -= got
	sim.money += got
	sim._refresh_money_label()

## 손님이 계산을 마쳤다: 그 매장에 쌓인 돈을 받는다
func ring(id: String) -> int:
	var got := floori(tills.get(id,0.0))
	if got < 1: return 0
	tills[id] -= got
	sim.money += got
	sim._refresh_money_label()
	return got

## 층을 옮기거나 나갈 때 남은 돈을 모두 받는다
func settle() -> void:
	for id in tills: flow += tills[id]
	tills.clear()
	_earn_flow()

func collect(key: String) -> int:
	var got := floori(data[key])
	if got < 1: return 0
	data[key] -= got
	sim.money += got
	if key == "shop_pot": sim.records.service(got)
	sim._refresh_money_label()
	sim._save_stock()
	return got
