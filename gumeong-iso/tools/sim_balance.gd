extends SceneTree
# 돈·다이아 밸런스 자동 플레이: 새 가게에서 시작해 편의점 확장이 끝날 때까지 걸리는 시간을 잰다.
# 발주비·가구값·연구 다이아·연구권·확장권·착공비를 모두 실제로 낸다. 저장은 시험용 파일에만.
# 실행: Godot --headless --path . -s tools/sim_balance.gd
const SPEED := 30.0          # 시험만 빠르게 (결과 시간은 1배속 기준으로 환산)
const MONTH := 240.0
const LIMIT_YEARS := 4
# 0년차에 다이아로 하는 연구 (싼 것부터). 1년차부터는 편의점 확장용으로 모은다.
const WISH := ["pen","eraser","note","mechpencil","snack","top","fridge","drink"]
const CVS_GEMS := 15 + 28 + 35   # 연구권 3장 + 편의점 가구 연구 + 확장권

var shop
var sim
var decor
var labs := []   # 연구는 실제 1분 = 1배속 게임 60초
var events := []
var spent := {"order":0,"furniture":0,"build":0}
var gem_spent := {"research":0,"ticket":0,"permit":0}
var t := 0.0
var seen_pay := {}   # 계산 시간 기록 (기준별 단골 수 계산용)
var pay_log := []

func _initialize():
	run.call_deferred()

func now() -> float:
	return sim.year*12*MONTH + (sim.month-1)*MONTH + sim.day_t

func stamp() -> String:
	return "%d년 %d월 (실제 %d분 %02d초)" % [sim.year, sim.month, int(t)/60, int(t)%60]

func note(text: String) -> void:
	var line := "%s  %s  [돈 %d / 다이아 %d]" % [stamp(), text, sim.money, decor.gems]
	events.append(line)
	print(line)

func run():
	var prefix := "res://.godot/balance_%d_" % Time.get_ticks_usec()
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.layout_path = prefix+"layout.cfg"
	sim.decor_path = prefix+"decor.cfg"
	root.add_child(shop)
	decor = sim.decor
	await process_frame
	Engine.time_scale = SPEED
	note("시작")
	var next := 0.0
	var month_seen := -1
	while true:
		await process_frame
		t = now()
		log_checkouts()
		if t >= next:
			next = t + 1.0
			bot()
		if sim.month != month_seen:
			month_seen = sim.month
			print("  … %s 돈 %d 다이아 %d 손님기록 %d 진열대 %d" % [stamp(), sim.money, decor.gems, sim.members.size(), count("shelf")])
		if sim.merchant.expanded:
			note("편의점 확장 완료!")
			break
		if t > LIMIT_YEARS*12*MONTH:
			note("%d년 안에 확장 못 함" % LIMIT_YEARS)
			break
	Engine.time_scale = 1.0
	print("\n== 요약 ==")
	for line in events: print(line)
	print("쓴 돈: 발주 %d, 가구 %d, 착공 %d" % [spent.order, spent.furniture, spent.build])
	print("쓴 다이아: 연구 %d, 연구권 %d, 확장권 %d" % [gem_spent.research, gem_spent.ticket, gem_spent.permit])
	var out := FileAccess.open("user://pay_log.txt", FileAccess.WRITE)
	for row in pay_log: out.store_line("%.2f\t%s\t%.1f\t%d" % row)
	out.close()
	print("계산 기록 %d건 -> user://pay_log.txt" % pay_log.size())
	print("BALANCE DONE")
	quit()

func log_checkouts() -> void:
	for cu in sim.customers:
		var key: int = cu.node.get_instance_id()
		if cu.state in ["topay","pay"]: seen_pay[key] = cu
		elif seen_pay.has(key):
			seen_pay.erase(key)
			pay_log.append([cu.checkout_time, cu.animal, t/60.0, 1 if sim.merchant.expanded else 0])
	for key in seen_pay.keys():
		var cu: Dictionary = seen_pay[key]
		if not sim.customers.any(func(c): return is_same(c,cu)):
			seen_pay.erase(key)
			pay_log.append([cu.checkout_time, cu.animal, t/60.0, 1 if sim.merchant.expanded else 0])

func count(kind: String) -> int:
	return sim.furniture.filter(func(f): return f.kind == kind).size()

func bot() -> void:
	finish_labs()
	restock()
	grow_shelves()
	research()
	cvs_plan()

# ---- 연구 (실제 1분) ----
func finish_labs() -> void:
	for job in labs.duplicate():
		if t >= job.done:
			labs.erase(job)
			decor._finish_research(job.id)
			note("연구 완료: %s" % job.id)

func start_lab(id: String, price: int) -> bool:
	if labs.size() >= decor.LAB_SLOTS or decor.gems < price: return false
	if labs.any(func(j): return j.id == id): return false
	decor.gems -= price
	gem_spent.research += price
	labs.append({"id":id, "done":t+60.0})
	note("연구 시작: %s (다이아 %d)" % [id, price])
	return true

func research() -> void:
	if sim.year >= 1: return   # 1년차부터는 편의점용으로 모음
	for id in WISH:
		if decor.unlocked(id) or labs.any(func(j): return j.id == id): continue
		if decor.THRESHOLDS.has(id) and sim.members.size() < decor.THRESHOLDS[id]: continue
		if id == "drink" and not sim.installed("fridge"): continue
		var price: int = decor.price_of(id)
		if decor.gems < price: return   # 순서대로: 앞의 것을 살 때까지 기다림
		var product: bool = not decor.THRESHOLDS.has(id) and not sim._item(id).is_empty()
		if product and sim.needs_fixture(id):
			return   # 진열대가 생기면 다시
		start_lab(id, price)
		return

# ---- 발주 ----
func restock() -> void:
	for it in sim.ITEMS:
		var id: String = it.id
		if not decor.unlocked(id) or sim.pending.has(id): continue
		var cap: int = sim._max_count(id)
		if cap <= 0: continue
		var space: int = cap - sim._stock_count(id)
		if space < maxi(10, cap/3): continue
		var before: int = sim.money
		sim.selected_product = id
		sim._place_order(id, 0)
		sim.selected_product = ""
		spent.order += before - sim.money

# ---- 가구 ----
func place(kind: String) -> bool:
	var cost: int = sim.cost_of(kind)
	if sim.money < cost: return false
	var f: Dictionary = sim.make_fixture(kind)
	sim.furniture.append(f)
	for y in range(sim.first_row, sim.ROWS):
		for x in sim.COLS:
			f.cell = Vector2i(x,y)
			for turn in 4:
				f.turn = turn
				if sim.validate() != "": continue
				shop.build_fixture(f)
				sim.money -= cost
				spent.furniture += cost
				sim._rebuild_nav()
				sim.save_layout()
				decor.save()
				note("가구 설치: %s (%d원)" % [kind, cost])
				return true
	sim.furniture.erase(f)
	return false

func want_shelves() -> int:
	var products: int = sim.ITEMS.filter(func(it): return decor.unlocked(it.id) and not it.id in sim.STORAGE).size()
	return clampi(ceili(products / 2.0) + 1, 1, 6)

func grow_shelves() -> void:
	var reserve: int = 1500 if sim.installed("shelf") else 0
	if count("shelf") < want_shelves() and sim.money >= sim.cost_of("shelf") + reserve:
		place("shelf")
	if decor.unlocked("fridge") and not sim.installed("fridge") and sim.money >= sim.cost_of("fridge") + reserve:
		place("fridge")

# ---- 편의점 확장 ----
func cvs_plan() -> void:
	var m = sim.merchant
	if m.expanded or m.remaining > 0: return
	if m.permit:
		if sim.money >= m.BUILD_COST:
			sim.money -= m.BUILD_COST
			spent.build += m.BUILD_COST
			m.permit = false
			m.remaining = sim.DAY_LEN*2
			decor.save()
			note("착공 (75,000원), 공사 2달")
		return
	for id in sim.STORE_FIXTURES:
		if decor.research_tickets.has(id) and not decor.unlocked(id):
			start_lab(id, decor.price_of(id))
	for id in sim.STORE_FIXTURES:
		if decor.unlocked(id) and not sim.installed(id):
			place(id)
	if not m.trading: return
	for id in sim.STORE_FIXTURES:
		if decor.research_tickets.has(id) or decor.unlocked(id): continue
		var price: int = m.offers.get(id, 0)
		if price <= 0 or decor.gems < price: continue
		decor.gems -= price
		gem_spent.ticket += price
		decor.research_tickets[id] = true
		m.offers[id] = 0
		note("연구권 구입: %s (다이아 %d)" % [id, price])
	for id in sim.STORE_FIXTURES:
		if decor.research_tickets.has(id) and not decor.unlocked(id):
			start_lab(id, decor.price_of(id))
	for id in sim.STORE_FIXTURES:
		if decor.unlocked(id) and not sim.installed(id):
			place(id)
	if m.eligible() and decor.gems >= m.PERMIT_PRICE:
		decor.gems -= m.PERMIT_PRICE
		gem_spent.permit += m.PERMIT_PRICE
		m.permit = true
		decor.save()
		note("확장권 구입 (다이아 35)")
