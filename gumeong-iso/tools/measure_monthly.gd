extends SceneTree
# sim_balance.gd의 확장판. Godot --headless --fixed-fps 32 --path . -s tools/measure_monthly.gd
# 기본은 세 시드 × 연속·16분 단위. 1배속 고정, 월말 급여 정산 직후 기록.
# 단일 실행 예시 -- 42 12 [sessions] [full] [trace] (결과는 .godot)
# sessions는 4개월마다 재접속, full은 매장 3D 처리 유지, trace는 두 월말에 걸친 손님 추적.
# 방문은 입장 결정 시점, 객단가는 매출/결제 손님, 판매 순위는 수량순(동률 ID순).
# 순이익은 매출에서 현금 지출을 뺀 값. 투자·상금·재접속 환불은 잔액 증감에만 포함.
const SEEDS := [42, 1218, 2026]
const START := ["pen","eraser","note","mechpencil","snack","fridge","drink","top","freezer","icecream"]
const STORE := ["riceball","cupramen","sandwich","ramen","lunchbox","jelly","bananamilk","battery","tissue","shampoo"]
const EQUIP := ["shelf_double","coffee_counter","magazine_rack","microwave_counter","recycling_station","slush_counter","umbrella_stand","snack_table"]
const HEADER := "시드,경과월,게임월,월내초,누적1배속초,단계,보유돈,매출,발주비,가구확장비,기타지출,순이익,다이아,단골,방문,결제,평균객단가,판매1위,판매2위,판매3위,다음목표,목표액,잔여금,가구비,착공비,월급,채용비,참가비,투자금,상금,잔액증감,연구다이아,상인다이아,획득다이아,직원,매력도,만족결제,앞20종만족,앞20종단골,레벨가산매출,확장목표,확장필요돈,확장대비차액,확장필요다이아,부족다이아,확장상태,이벤트"
var shop
var sim
var d
var m
var output: FileAccess
var limit := 60
var opening := 1500
var gems := 0
var fixtures := 0
var construction := 0
var recruitment := 0
var entry := 0
var investment := 0
var lab_cost := 0
var trade_cost := 0
var events := []
var next_hire := 0.0
var next_install := 0.0
var next_action := 0.0
var elapsed := 0.0
var months := 0
var last_stage := 0
var sessions := false
var previous_guests := {}
var refund := 0

func _initialize():
	run.call_deferred()

func run():
	var args := OS.get_cmdline_user_args()
	sessions = "sessions" in args
	var seeds := SEEDS.duplicate()
	var path := "res://ai-office/q/measure_monthly.csv"
	if args.size():
		seeds = [int(args[0])]
		path = "res://.godot/monthly_%d%s.csv" % [seeds[0],"_sessions" if sessions else ("_full" if "full" in args else "")]
		if "trace" in args: path = "res://.godot/monthly_%d_trace.csv" % seeds[0]
		if args.size() > 1: limit = clampi(int(args[1]),1,60)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	output = FileAccess.open(path, FileAccess.WRITE)
	if not output:
		push_error("CSV 열기 실패 " + path)
		quit(1)
		return
	output.store_string("\uFEFF")
	output.store_line(HEADER+",플레이,재접속환불")
	for mode in ([sessions] if args.size() else [false,true]):
		sessions = mode
		for n in seeds:
			await play(n)
			if months != limit and last_stage != 2:
				push_error("도중 종료 "+str(n))
				quit(1)
				return
	output.close()
	print("DONE ", path)
	quit()

func enter_shop(n: int, prefix: String):
	shop = load("res://shop3d/shop.tscn").instantiate()
	# 테스트 전용 저장 경로. 원래 시뮬레이션이 미리 만든 미부착 노드도 정리한다.
	var old = shop.sim
	for obj in [old.regulars.grid,old.regulars,old.records,old.staff.view.overlay,old.staff.view,old.staff,
		old.investor.mark,old.investor.panel,old.investor,old.merchant.mark,old.merchant.works.guides,old.merchant.works.rear_guides,old.merchant.works.side_guides,old.merchant.works,old.merchant,old]:
		if is_instance_valid(obj): obj.free()
	sim = load("res://tools/balance_meter.gd").new()
	shop.sim = sim
	sim.run_seed = n
	sim.layout_path = prefix+"layout.cfg"
	sim.decor_path = prefix+"decor.cfg"
	root.add_child(shop)
	if not "full" in OS.get_cmdline_user_args(): shop.set_process(false)
	shop.weather_fx.set_process(false)
	d = sim.decor
	m = sim.merchant
	previous_guests.clear()

func play(n: int):
	var prefix := "res://.godot/meter_%s_%s_" % [OS.get_process_id(),Time.get_ticks_usec()]
	enter_shop(n,prefix)
	months = 0
	opening = sim.money
	gems = d.gems
	next_action = 0
	next_hire = 0
	next_install = 0
	elapsed = 0
	last_stage = 0
	assert(opening == 1500 and gems == 0 and sim.year == 0 and sim.month == 1)
	print("BEGIN ",n," guests=",sim.GUESTS.size()," favorite=",sim.favorites)
	while true:
		var mo: int = sim.month
		var y: int = sim.year
		if elapsed >= next_action:
			bot()
			next_action = elapsed + 4
		await process_frame
		assert(Engine.time_scale == 1.0)
		if sim.contest.data.get("phase") == "result": sim.contest.window.close()
		elapsed = (sim.year*12+sim.month-1)*sim.DAY_LEN + sim.day_t
		if last_stage != m.stage():
			events.append("%s 완공@%.2f" % [stage(),elapsed])
			last_stage = m.stage()
		if mo != sim.month or m.mart:
			months += 1
			report(y,mo,sim.DAY_LEN if mo != sim.month else sim.day_t)
			if m.mart or months == limit: break
			if sessions and months % 4 == 0:
				# 16분씩 나눠서 플레이. 보행자는 직접 건드리지 않고 게임 저장을 그대로 로드.
				var saved: bool = d.save() and sim.save_layout()
				assert(saved)
				sim.records.save()
				shop.queue_free()
				await process_frame
				enter_shop(n+months*10000,prefix)
				sim.run_seed = n
				refund = sim.money-opening
				assert(refund >= 0 and d.gems == gems)
				events.append("재접속")
	shop.queue_free()
	await process_frame
	for suffix in ["layout","decor","decor_records"]:
		var file := ProjectSettings.globalize_path(prefix+suffix+".cfg")
		if FileAccess.file_exists(file): DirAccess.remove_absolute(file)

func stage() -> String:
	return ["구멍가게","편의점","중형마트"][m.stage()]

func bot():
	if sim.investor.waiting:
		var before: int = sim.money
		sim.investor.open()
		sim.investor.accept(1) # 광고 없이 기본 투자
		investment += sim.money-before
	if sim.contest.data.get("phase") == "apply" and sim.day_t > 40:
		var selected := []
		if sim.money >= 18000 + sim.staff.payroll():
			for id in sim.contest.data.events:
				if id != sim.contest.data.major and id != "무품절":
					selected.append(id)
					break
		var before: int = sim.money
		sim.contest.enter(sim,selected)
		entry += before-sim.money
	restock()
	trade()
	research()
	var kind := furniture_plan()
	# 배치 확정 때 직원 경로를 초기화하므로 상자를 나르는 동안은 기다린다.
	if kind != "" and elapsed >= next_install and sim.money >= sim.cost_of(kind)+reserve() and not shop.delivery.stocker.active() and not sim.staff.applicants:
		install(kind)
		next_install = elapsed + 20
	hire()
	if m.permit and (m.expanded or m.fixtures_ready()) and sim.money >= m.build_cost()+reserve():
		var before: int = sim.money
		m.start()
		construction += before-sim.money
		events.append("착공@%.2f" % elapsed)

func reserve() -> int:
	if not sim.installed("shelf"): return 0
	return sim.staff.payroll() + (10000 if m.expanded else 1500)

func restock():
	for it in sim.ITEMS:
		var id: String = it.id
		if not d.unlocked(id) or id in sim.pending or sim._stock_count(id) > 0: continue
		var capacity: int = sim._max_count(id)
		if capacity == 0: continue
		var amount := 20 if sim._affordable(id) >= 20 else 10
		if sim.money < mini(capacity,amount)*it.cost: continue
		sim.selected_product = id
		sim._place_order(id,amount)

func furniture_plan() -> String:
	if not sim.installed("shelf"): return "shelf"
	for id in sim.STORE_FIXTURES:
		if d.unlocked(id) and not sim.installed(id): return id
	for id in ["fridge","freezer"]:
		if d.unlocked(id) and not sim.installed(id): return id
	var slots := 0
	for f in sim.furniture:
		if f.get("storage","") == "shelf": slots += ceili(f.slots.size()/float(sim.PER_PRODUCT))
	var products := 0
	for it in sim.ITEMS:
		if "shelf" in sim.places_for(it.id) and (d.unlocked(it.id) or d._running(it.id)): products += 1
	if products > slots: return "shelf_double" if m.expanded else "shelf"
	if sim.staff.desks().size() <= sim.staff.workers.size(): return "counter"
	for kind in EQUIP:
		if d.unlocked(kind) and not sim.installed(kind): return kind
	return ""

func install(kind: String):
	var before: int = sim.money
	var layout = shop.layout
	sim._set_mode("edit")
	layout.add_fixture(kind)
	assert(layout.selected != null, "가구 공간 부족 "+kind)
	# 계산대는 출구 양편에, 선반은 중앙부터. 나머지는 게임 기본 추천 자리.
	var desk: int = sim.staff.desks().size()
	if sim.is_counter(layout.selected) and desk <= 3:
		var cell := Vector2i(5,6) if desk == 2 else Vector2i(5,4)
		layout.turn = 3
		layout.check(cell)
		if layout.error != "":
			layout.turn = layout.selected.turn
			layout.check(layout.selected.cell)
	layout.commit()
	layout.confirm()
	assert(not sim.edit_mode and before-sim.money == sim.cost_of(kind))
	fixtures += before-sim.money
	events.append("설치 "+kind)

func hire():
	var s = sim.staff
	if s.results_ready:
		var choice := {}
		for p in s.applicants:
			if p.progress < 1 or s.SALARY[s.grade(p.stats)] > (6000 if m.expanded else 4200): continue
			if not choice or p.stats[1]+p.stats[3] > choice.stats[1]+choice.stats[3]: choice = p
		if choice:
			s.decide(choice,true)
			events.append("채용 "+s.GRADES[s.grade(choice.stats)])
		s.close_results()
		next_hire = elapsed+sim.DAY_LEN
	elif not s.applicants and elapsed >= next_hire and s.workers.size() < (2 if m.expanded else 1):
		if sim.money >= (65000 if m.expanded else 22000):
			var before: int = sim.money
			s.post(0)
			recruitment += before-sim.money

func trade():
	if not m.trading: return
	var ids := ["permit"]
	if not m.expanded: ids.append_array(sim.STORE_FIXTURES.keys())
	for id in ids:
		var price: int = m.permit_price() if id == "permit" else m.offers.get(id,0)
		if price <= 0 or d.gems < price or (id == "permit" and not m.eligible()): continue
		m.open()
		var before: int = d.gems
		m.buy(id)
		m.panel.hide()
		assert(before-d.gems == price)
		trade_cost += price
		events.append("구입 "+id)

func research():
	if d.labs.size() >= d.LAB_SLOTS: return
	var choices := []
	for id in sim.STORE_FIXTURES:
		if id in d.research_tickets: choices.append(id)
	choices.append_array(START)
	if m.expanded:
		choices.append_array(STORE)
		choices.append_array(["ParasolSet","Streetlamp","SandwichBoard"])
	choices.append_array(d.THRESHOLDS.keys())
	for id in choices:
		if d.unlocked(id) or d._running(id) or sim.members.size() < d.THRESHOLDS.get(id,0): continue
		if id == "drink" and not sim.installed("fridge"): continue
		if id == "icecream" and not sim.installed("freezer"): continue
		# 첫해에는 기본 상품을 갖추고, 이후 확장권이 없으면 일정량을 모은다.
		if not id in sim.STORE_FIXTURES and not m.permit and m.remaining <= 0:
			if not m.expanded and (sim.year >= 1 or not id in START): break
			if m.expanded and not id in STORE.slice(0,5) and d.gems < m.permit_price()+d.price_of(id): break
		if d.gems < d.price_of(id): break
		var tab := 1 if sim.equipment(id) else (2 if sim._item(id).is_empty() else 0)
		d.open_research(tab)
		var before: int = d.gems
		d.purchase(id)
		d.modal.hide()
		assert(before-d.gems == d.price_of(id))
		lab_cost += before-d.gems
		events.append("연구 "+id)
		break
	for id in ["ParasolSet","Streetlamp","SandwichBoard","counter_deluxe"]:
		if d.unlocked(id) and not d.built.has(id):
			d.researching = false
			d.build(id)

# 다음 실제 구매와 아직 잠긴 확장을 구별. 발주·급여는 반복비라 별도.
func goals() -> Array:
	var kind := furniture_plan()
	var title: String = sim.label_of(kind) if kind else "없음"
	var price: int = sim.cost_of(kind) if kind else 0
	var target := "중형마트" if m.expanded else "편의점"
	var need: int = m.build_cost()
	var diamonds: int = 0 if m.permit else m.permit_price()
	var state := ""
	if m.mart or m.remaining > 0:
		state = "완공" if m.mart else "공사중"
		need = 0
		diamonds = 0
	else:
		if not m.expanded:
			for id in sim.STORE_FIXTURES:
				if not sim.installed(id): need += sim.cost_of(id)
				if not d.unlocked(id) and not d._running(id):
					diamonds += d.price_of(id)
					if not id in d.research_tickets: diamonds += m.CVS_TICKET
		if not m.permit or (not m.expanded and d.research_tickets.size()<3):
			state = "상인대기" if not m.trading else "거래가능"
			if sim.year == 0 and not m.expanded: state += "+연구권미출시"
		elif not m.expanded and not m.fixtures_ready(): state = "가구준비"
		else:
			state = "착공가능" if sim.money >= need else "착공비부족"
			if not kind:
				title = target+" 착공"
				price = need
		if d.gems < diamonds: state += "+다이아부족"
	return [title,price,maxi(0,sim.money-price),target,need,sim.money-need if need else "",
		diamonds,maxi(0,diamonds-d.gems),state]

func report(y: int, mo: int, seconds: float):
	var ids: Array = sim.sold.keys()
	ids.sort_custom(func(a,b): return sim.sold[a]>sim.sold[b] or (sim.sold[a]==sim.sold[b] and a<b))
	var top := ["","",""]
	for i in mini(ids.size(),3): top[i] = "%s(%d)" % [sim._item(ids[i]).name,sim.sold[ids[i]]]
	var other: int = recruitment+entry+sim.wages
	var net: int = sim.receipts-sim.orders-fixtures-construction-other
	var change: int = sim.money-opening
	assert(change == net+investment+sim.prize+refund)
	var book = sim.records.months.back() if mo != sim.month else sim.records.cur
	assert(book.sales == sim.receipts)
	var goal := goals()
	var average = snappedf(float(sim.receipts)/sim.payments,0.01) if sim.payments else ""
	var row := [sim.run_seed,months,"%d년 %d월"%[y,mo],seconds,(months-1)*sim.DAY_LEN+seconds,stage(),sim.money,
		sim.receipts,sim.orders,fixtures+construction,other,net,d.gems,sim.members.size(),sim.visits,sim.payments,
		average]+top+goal.slice(0,3)+[fixtures,construction,sim.wages,recruitment,entry,investment,sim.prize,
		change,lab_cost,trade_cost,d.gems-gems+lab_cost+trade_cost,sim.staff.workers.size(),sim.staff.attraction(),
		sim.satisfied,sim.first20,sim.members.keys().filter(func(id): return sim.GUESTS.find(id)<20).size(),
		sim.premium]+goal.slice(3)+[" | ".join(events)]
	if "trace" in OS.get_cmdline_user_args():
		var current := {}
		var states := {}
		for cu in sim.customers:
			var key: int = cu.node.get_instance_id()
			if previous_guests.has(key):
				states[cu.state] = states.get(cu.state,0)+1
			current[key] = true
		previous_guests = current
		print("이월 ",months," ",states," / 동시 ",sim.customers.size()," / 낮 상한 ",roundi(15*(1+sim._charm_ratio())))
	row.append_array(["16분씩" if sessions else "연속",refund])
	assert(row.size()==HEADER.split(",").size()+2)
	output.store_csv_line(PackedStringArray(row))
	output.flush()
	print(Time.get_ticks_msec()," ",row.slice(0,16)," ",events)
	sim.reset_month()
	opening = sim.money
	gems = d.gems
	fixtures = 0
	construction = 0
	recruitment = 0
	entry = 0
	investment = 0
	lab_cost = 0
	trade_cost = 0
	events.clear()
	refund = 0
