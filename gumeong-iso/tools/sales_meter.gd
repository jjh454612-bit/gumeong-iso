extends "res://shop3d/simulation.gd"
const PLAN = ["pen","eraser","note","fridge","drink","freezer","icecream"]
var elapsed := 0.0
var next_action := 1
var run_seed := 42
var opened := "미달"
var target := "미달"
var rows := []
var free_units := {}
var sales := 0
var profit := 0
var entered := 0
var passed := 0
var empty := 0
var paid := 0
var platform := 0
var parasol := 0
var spent := 0
var research_cost := 0
var opening_gems := 0
var annual := 0
var annual_sales := 0
var annual_profit := 0
var annual_people := Vector4i.ZERO
var outlay := 0
var opening_cash := 1500
var longest_state := 0.0
var longest_queue := 0
var full_run := false
var core := false
var summary := []
var levels := false
var milestones := {}
var extra_sales := 0
var total_sales := 0

func _complete_sale(it: Dictionary, cell: Vector2) -> void:
	var before := money
	var level := product_level(it.id)
	super(it, cell)
	var amount := money - before
	sales += amount
	profit += amount
	total_sales += amount
	extra_sales += amount - it.price
	if level != product_level(it.id):
		milestones[it.id + str(level+1)] = stamp()

func report_levels():
	var file := FileAccess.open("res://outputs/measure_levels.md",FileAccess.WRITE)
	file.store_line("# 구멍가게 상품 레벨 · 24개월 영업 결과\n")
	file.store_line("시드 %d, 초당 32프레임. 1년 3월부터 2년 2월까지가 첫 12개월이다. 시작 잔액은 1,500원이며 직원 없이 진열대 2대와 냉장고·냉동고를 설치했다. 품절 시 20개씩, 자금이 부족하면 10개씩 발주했다. 단골 전용 상품은 연구하지 않았다.\n" % run_seed)
	file.store_line("누적 매출은 %s원, 최종 잔액은 %s원이다. 같은 상품을 같은 수량만큼 기본가에 팔았을 때보다 매출이 %s원 늘었다. 잔액에는 발주와 설비 지출도 반영했다.\n" % [_comma(total_sales),_comma(money),_comma(extra_sales)])
	file.store_line("## 상품별 승급 시점\n")
	file.store_line("괄호는 시작 후 경과 시간이다. 기준 수량을 초과한 결제 직후 승급하며 다음 결제부터 기본가의 10%씩 가산한다. — 표시는 기간 내 미도달이다.\n")
	file.store_line("|상품|판매량|최종 레벨|판매가(원)|Lv.2 · 51개|Lv.3 · 151개|Lv.4 · 401개|Lv.5 · 1,001개|Lv.6 · 2,501개|")
	file.store_line("|---|---:|---:|---:|---|---|---|---|---|")
	for it in ITEMS:
		if not decor.unlocked(it.id): continue
		var row := "|%s|%d|%d|%s|" % [it.name,units_sold.get(it.id,0),product_level(it.id),_comma(sale_price(it))]
		for level in range(2,7): row += milestones.get(it.id+str(level),"—")+"|"
		file.store_line(row)
	file.store_line("\n## 월별 현금 흐름\n")
	file.store_line("|월|월 매출(원)|월 지출(원)|월말 잔액(원)|누적 가격 인상분(원)|단골 수|")
	file.store_line("|---|---:|---:|---:|---:|---:|")
	file.store_line("\n".join(summary))
	file.close()

func stamp() -> String:
	var seconds := roundi(elapsed)
	return "%d년 %d월 (%d분 %02d초)" % [year,month,seconds/60,seconds%60]

func _take_product(cu: Dictionary, slot: int) -> void:
	var id = cu.item.id
	cu.unit_cost = cu.item.cost
	if free_units.get(id,0)>0:
		free_units[id] -= 1
		cu.unit_cost = 0
	super(cu,slot)

func _update_customer(cu: Dictionary, dt: float) -> bool:
	var state = cu.state
	var gems = decor.gems
	var alive = super(cu,dt)
	cu.state_time = cu.get("state_time",0.0)+dt if state==cu.state else 0.0
	longest_state = maxf(longest_state,cu.state_time)
	longest_queue = maxi(longest_queue,checkout.size())
	if state=="pass" and cu.state=="enter": entered += 1
	if state=="pass" and cu.state=="away": passed += 1
	if state!="exit" and cu.state=="exit":
		if state=="pay":
			paid += 1
			profit -= cu.unit_cost

			if money>=60000 and target=="미달": target = stamp()
		else: empty += 1
	if decor.gems>gems and cu.has("seat"):
		if cu.seat<2: parasol += decor.gems-gems
		else: platform += decor.gems-gems
	return alive

func install(kind,cell):
	var layout = get_parent().layout
	_set_mode("edit")
	layout.add_fixture(kind)
	layout.check(cell)
	layout.commit()
	layout.confirm()
	assert(not edit_mode and validate()=="")

func play():
	var before = money
	if not get_parent().delivery.busy and _inside_count()==0:
		if not installed("shelf"):
			install("shelf",Vector2i(2,2))
		elif furniture.size()==2 and money>=FIXTURE_COST.shelf:
			install("shelf",Vector2i(4,2))
		for kind in ["fridge","freezer"]:
			if decor.unlocked(kind) and not installed(kind) and money>=FIXTURE_COST[kind]:
				install(kind,Vector2i(5,4) if kind=="fridge" else Vector2i(5,1))
	for id in PLAN:
		if decor.unlocked(id): continue
		if decor.gems<decor.price_of(id): break
		if not id in EQUIPMENT and needs_fixture(id): break
		decor.open_research()
		var balance = decor.gems
		decor.purchase(id)
		decor.modal.hide()
		assert(decor.unlocked(id))
		spent += balance-decor.gems
		research_cost += balance-decor.gems
		if pending.has(id): free_units[id] = pending[id].amount
		print(id," ",stamp())
		if id=="icecream": opened = stamp()
		break
	for it in ITEMS:
		var id = it.id
		var proactive := measuring_contest and "--early" in OS.get_cmdline_user_args() and (year>1 or month>=8)
		if not decor.unlocked(id) or pending.has(id) or _stock_count(id)>(5 if proactive else 0): continue
		if needs_fixture(id) or _affordable(id)<10: continue
		_order(id)
		_place_order(id,20 if not proactive and _affordable(id)>=20 else 10)
	outlay += before-money

var measuring_contest := false
var last_month := 0
var samples := []

func measure_contest():
	var d = contest.data
	if d.get("phase") == "apply":
		print("AUG ",year," ",money," ",decor.gems," ",d.events)
		samples.append([year,money,decor.gems,d.events,d.major])
		assert(contest.enter(self,[d.events[0]]))
		contest.window.hide()
		get_tree().paused = false
	elif d.get("phase") == "result":
		var ranks := {}
		for id in d.events: ranks[id] = contest.rank_of(id)
		print("DEC ",year," ",d.stats," ",d.orders," ",ranks)
		samples.append([d.stats.duplicate(),d.orders,ranks])
		d.phase = "closed"
		contest.window.hide()
		get_tree().paused = false
	if month != last_month:
		last_month = month
		print("MONTH ",year," ",month," ",money)
		if year == 3 and month == 3:
			var file = FileAccess.open("res://.godot/contest_%d%s.json"%[run_seed,"_early" if "--early" in OS.get_cmdline_user_args() else ""],FileAccess.WRITE)
			file.store_string(JSON.stringify(samples))
			file.close()
			get_tree().quit()
	if elapsed>=next_action:
		next_action += 1
		play()

func _process(dt: float) -> void:
	if not measuring_contest and contest.data.get("phase") == "apply":
		contest.enter(self,[])
		contest.window.hide()
		get_tree().paused = false
	if measuring_contest:
		elapsed += dt
		super(dt)
		measure_contest()
		return
	var m = month
	var y = year
	elapsed += dt
	super(dt)
	if month!=m:
		assert(platform<=4)
		var total = decor.gems+spent-opening_gems
		assert(money==opening_cash+sales-outlay and total>=platform+parasol)
		if rows.size()<12:
			annual += total
			annual_sales += sales
			annual_profit += profit
			annual_people += Vector4i(entered,paid,empty,passed)
		var row = "|%d년 %d월|%s|%s|%s|%d|%d|%d|%d|%d|%d|%d|%d|" % [
			y,m,_comma(sales),_comma(profit),_comma(money),total,platform,parasol,
			total-platform-parasol,entered,paid,empty,passed]
		rows.append(row)
		print(row)
		if paid==0:
			for cu in customers: print(cu.state," ",cu.pos)
		if levels:
			summary.append("|%d년 %d월|%s|%s|%s|%s|%d|" % [y,m,_comma(sales),_comma(outlay),_comma(money),_comma(extra_sales),members.size()])
			if rows.size()==24:
				report_levels()
				get_tree().quit()
				return
		if core and rows.size()%12==0:
			summary.append("|%d개월|%d명|%d개|%d개|%s원|" % [rows.size(),members.size(),decor.gems+research_cost,decor.gems,_comma(money)])
			if rows.size()==24:
				var file := FileAccess.open("res://outputs/measure_core.md",FileAccess.WRITE)
				file.store_line("# 구멍가게 2년 측정\n\n|경과|단골|누적 다이아|남은 다이아|보유금|\n|---|---:|---:|---:|---:|")
				file.store_line("\n".join(summary))
				file.store_line("\n시드 %d, 32 FPS, 1년 3월에 1,500원과 다이아 0개로 시작. 기본 물품 5종과 냉장고·냉동고 연구에 %d개 사용. 기존 자동 발주 방식으로 단골 물품은 연구하지 않음." % [run_seed,research_cost])
				file.close()
				get_tree().quit()
				return
		if rows.size()==60 or (not levels and not core and not full_run and rows.size()>=12 and opened!="미달" and target!="미달"):
			print("max state seconds=",longest_state," max checkout=",longest_queue)
			report()
			get_tree().quit()
			return
		opening_cash = money
		opening_gems = decor.gems
		sales=0
		profit=0
		outlay=0
		spent=0
		platform=0
		parasol=0
		entered=0
		paid=0
		empty=0
		passed=0
	if elapsed>=next_action:
		next_action += 1
		play()

func report():
	var path = "res://outputs/measure.md" if run_seed==42 else "res://.godot/measure_%d.md" % run_seed
	var file = FileAccess.open(path,FileAccess.WRITE)
	file.store_line("# 구멍가게 영업 측정\n")
	file.store_line("- 기본 5종 연구 완료  **%s**" % opened)
	file.store_line("- 보유금 60,000원 첫 도달  **%s**" % target)
	file.store_line("- 첫 12개월 다이아  **%d개** (연구비 차감 전)" % annual)
	file.store_line("- 하루 평균 매출 **%s원**, 매출총이익 **%s원** (첫 12개월)" % [_comma(roundi(annual_sales/12.0)),_comma(roundi(annual_profit/12.0))])
	file.store_line("- 첫 12개월 입장 %d명, 결제 %d명, 빈손 퇴장 %d명, 그냥 지나침 %d명\n" % [annual_people.x,annual_people.y,annual_people.z,annual_people.w])
	file.store_line("|월|매출(원)|매출총이익(원)|월말 잔액(원)|획득|평상|파라솔|기타|입장|결제|빈손 퇴장|그냥 지나침|")
	file.store_line("|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|")
	file.store_line("\n".join(rows))
	file.store_line("\n1년 3월부터 1,500원·다이아 0개로 시작했다(시드 %d). 하루는 한 달(240초)이며 시간은 메뉴 조작 대기를 제외한 누적 플레이 시간이다. %d개월간 연구에 %d개를 써서 %d개가 남았다." % [run_seed,rows.size(),research_cost,decor.gems])
	file.store_line("\n1초마다 품절을 확인해 20개씩, 돈이 부족하면 10개씩 발주했다. 배송 중이 아니고 매장이 비었을 때 설비를 샀다. 진열대 2대와 냉장고·냉동고를 목표로 볼펜→지우개→노트→음료수→아이스크림 순으로 연구하며 파라솔은 제외했다.")
	file.store_line("\n매출총이익은 매출에서 판매한 물품의 매입원가를 뺀 값이다. 연구 무료분은 원가 0원이며 잔액에는 발주·설비 지출이 즉시 반영된다. 인원은 각 사건 발생 월에 집계해 월을 넘긴 손님은 입장과 결제 월이 다를 수 있다.")
	file.close()
