extends SceneTree
# Godot --headless --fixed-fps 32 --path . -s tools/measure_large_mart.gd
# 인자 -- check 는 리소스만 읽는다. 매장 생성 및 시간 진행 없음.
const RUN_SEED := 42
const CASH := 250000
const YEAR := 12
var sim
var shop
var investment := 0
var spent := 0
var next_action := 0.0
var prefix := "res://.godot/large_mart_%s_%s_" % [OS.get_process_id(), Time.get_ticks_usec()]

func _initialize():
	run.call_deferred()

func prepare() -> bool:
	var cfg := ConfigFile.new()
	for flag in ["large_mart", "mart", "expanded"]: cfg.set_value("merchant", flag, true)
	cfg.set_value("calendar", "year", YEAR)
	cfg.set_value("wallet", "money", CASH)
	var sales := {}
	for it in sim.ITEMS:
		cfg.set_value("owned", it.id, true)
		# 오래 판 기본 9종, 뒤늦게 연 특별 상품과 고단계 상품, 그 외 순.
		sales[it.id] = 180 if sales.size() < 9 else (25 if it.id in sim.merchant.SPECIAL or sim.Decor.THRESHOLDS.get(it.id, 0) >= 25 else 60)
	cfg.set_value("sales", "units", sales)
	for id in ["fridge", "freezer", "ParasolSet", "Streetlamp", "SandwichBoard"] + sim.STORE_FIXTURES.keys():
		cfg.set_value("owned", id, true)
	cfg.set_value("research", "tickets", {"cvs_counter":true, "cvs_shelf":true, "cvs_fridge":true})
	var members := {}
	var history := {}
	for i in sim.GUESTS.size():
		var id: String = sim.GUESTS[i]
		if i < 40: members[id] = true
		history[id] = 100 if i < 20 else (15 if i < 40 else 9)
	cfg.set_value("guests", "members", members)
	cfg.set_value("guests", "satisfied", history)
	var workers := []
	for value in [65, 55, 55]:
		var i := workers.size()
		workers.append({"look":sim.STAFF_CANDIDATES[i], "title":sim.staff.NAMES[i],
			"stats":[value,value,value,value,value], "progress":1.0})
	cfg.set_value("staff", "workers", workers)
	if cfg.save(sim.decor_path) != OK: return false

	var kinds := ["counter", "cvs_counter", "counter"]
	var cells := [[Vector2i(1,6),1], [Vector2i(5,6),3], [Vector2i(5,4),3]]
	for x in [2, 6]:
		for y in [-4, -2, 0, 2]:
			kinds.append("shelf_double")
			cells.append([Vector2i(x,y),1])
	kinds.append_array(["cvs_fridge","freezer_icecream","freezer_icecream","warmer","warmer"])
	for x in [1,3,5,7,9]: cells.append([Vector2i(x,-6),0])
	kinds.append_array(["shelf","cvs_shelf","coffee_counter","slush_counter","microwave_counter"])
	for y in [-4,-2,0,2,4]: cells.append([Vector2i(0,y),1])
	kinds.append_array(["magazine_rack","umbrella_stand","snack_table","recycling_station"])
	for y in [-3,-1,1,3]: cells.append([Vector2i(9,y),3])
	var layout := ConfigFile.new()
	layout.set_value("shop", "kinds", kinds)
	layout.set_value("shop", "cells", cells)
	return layout.save(sim.layout_path) == OK

func act():
	if sim.investor.waiting and not sim.investor.leaving:
		var cash: int = sim.money
		var gems: int = sim.decor.gems
		sim.investor.open()
		sim.investor.accept(1)
		investment += sim.money - cash
		sim.add_income("투자자", sim.decor.gems - gems)
	if sim.contest.data.get("phase") == "apply" and sim.day_t > 40:
		var gems: int = sim.decor.gems
		if sim.contest.enter(sim, [sim.contest.data.major]):
			spent += gems - sim.decor.gems
			print("ENTRY ", sim.contest.data.major, " fee=", spent)
	# 발주 담당이 놓친 품절 상품은 기존 월별 측정처럼 보충한다.
	for it in sim.ITEMS:
		var id: String = it.id
		if not sim.decor.unlocked(id) or id in sim.pending or sim._stock_count(id) > 0: continue
		if sim._max_count(id) <= 0: continue
		sim.selected_product = id
		sim._place_order(id, 20 if sim._affordable(id) >= 20 else 10)

func finish(status: int):
	if is_instance_valid(shop): shop.free()
	for suffix in ["layout.cfg","decor.cfg","decor_records.cfg"]:
		var path := ProjectSettings.globalize_path(prefix + suffix)
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	quit(status)

func run():
	var scene = load("res://shop3d/shop.tscn")
	var meter = load("res://tools/large_mart_meter.gd")
	if not scene or not meter or not meter.can_instantiate():
		quit(1)
		return
	if OS.get_cmdline_user_args().size():
		print("Resources checked. No simulation.")
		quit()
		return
	shop = scene.instantiate()
	var old = shop.sim
	for node in [old.regulars.grid,old.regulars,old.records,old.staff.view.overlay,old.staff.view,old.staff,
		old.investor.mark,old.investor.panel,old.investor,old.merchant.mark,old.merchant.works.guides,
		old.merchant.works.rear_guides,old.merchant.works.side_guides,old.merchant.works,old.merchant,old]:
		if is_instance_valid(node): node.free()
	sim = meter.new()
	shop.sim = sim
	sim.run_seed = RUN_SEED
	sim.decor_path = prefix + "decor.cfg"
	sim.layout_path = prefix + "layout.cfg"
	if not prepare():
		finish(1)
		return
	root.add_child(shop)
	shop.set_process(false)
	shop.weather_fx.set_process(false)
	var missing := []
	for it in sim.ITEMS:
		if sim._stock_count(it.id) <= 0 or (not sim.decor.unlocked(it.id) and sim.STORAGE.get(it.id,"") not in sim.AUTO_STORAGE):
			missing.append(it.id)
	print("SETUP ", sim.merchant.stage(), " items=", sim.ITEMS.size(), " missing=", missing,
		" members=", sim.members.size(), " workers=", sim.staff.workers.size(), " charm=", sim.staff.attraction())
	if missing or sim.validate() != "" or sim.merchant.stage() != 3 or sim.members.size() != 40 or sim.money != CASH or sim.decor.gems != 0:
		finish(1)
		return
	print("BEGIN seed=",RUN_SEED," year=",sim.year)
	while sim.year == YEAR:
		var month: int = sim.month
		var elapsed: float = (month - 1) * sim.DAY_LEN + sim.day_t
		if elapsed >= next_action and sim.day_t < sim.DAY_LEN:
			act()
			next_action = elapsed + 4.0
		await process_frame
		if Engine.time_scale != 1.0:
			finish(1)
			return
		if sim.contest.data.get("phase") == "result":
			print("CONTEST ",sim.contest.data.entered," rank=",sim.contest.rank_of(sim.contest.data.entered))
			sim.contest.window.close()
		if month != sim.month:
			var book: Dictionary = sim.records.months.back()
			print("MONTH ",month," income=",sim.income.get(month,{})," recorded=",book.gems,
				" sales=",book.sales," wallet=",sim.decor.gems," spent=",spent," cash=",sim.money)
	var total := 0
	var valid: bool = sim.records.months.size() == 12 and sim.year == YEAR+1 and sim.month == 1
	for book in sim.records.months:
		var row: Dictionary = sim.income.get(book.m,{})
		var amount := 0
		for value in row.values(): amount += value
		# 대회는 게임 기록을 거치지 않고 지갑으로 바로 들어온다.
		valid = valid and amount == book.gems + row.get("대회 상금",0)
		total += amount
	var costs := 0
	for id in sim.sold: costs += sim.sold[id] * sim._item(id).cost
	var profit: int = sim.receipts - sim.orders - sim.wages
	valid = valid and total - spent == sim.decor.gems and sim.money - CASH == profit + investment + sim.prize
	print("YEAR gross=",total," spent=",spent," balance=",sim.decor.gems," members=",sim.members.size(),
		" receipts=",sim.receipts," orders=",sim.orders," wages=",sim.wages," profit=",profit,
		" investment=",investment," cash_prize=",sim.prize," cost_of_sales=",costs,
		" payments=",sim.payments," satisfied=",sim.satisfied," valid=",valid)
	finish(0 if valid else 1)
