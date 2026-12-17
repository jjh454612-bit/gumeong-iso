extends SceneTree
# Godot --headless --fixed-fps 60 --path . -s tools/mart_probe.gd -- 1
# 번호 0~5. 짝수는 혼자, 홀수는 C급 1명. balance_115789 시험 저장 세트 필요.
# DATA = 경과월, 누적매출, 투자 제외 잔액, 누적 획득 다이아, 누적 일반투자, 누적 발주,
# 누적 연구비, 단골, 해당 달 현재 손님 수, 미처리 발주 수
const SPEED := 30.0          # 시험만 빠르게 (결과 시간은 1배속 기준으로 환산)
const MONTH := 240.0
var shop
var sim
var decor
var labs := []   # 연구는 실제 1분 = 1배속 게임 60초
var events := []
var spent := {"order":0,"furniture":0,"build":0}
var gem_spent := {"research":0,"ticket":0,"permit":0}
var t := 0.0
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
	var k := int(OS.get_cmdline_user_args()[0])
	var prefix := "res://.godot/mart%d_"%k
	for file in ["layout.cfg","decor.cfg","decor_records.cfg"]:
		if DirAccess.copy_absolute("res://.godot/balance_115789_"+file,prefix+file)!=OK:
			push_error("시험 저장 복사 실패")
			quit(1)
			return
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.layout_path = prefix+"layout.cfg"
	sim.decor_path = prefix+"decor.cfg"
	root.add_child(shop)
	decor = sim.decor
	await process_frame
	seed(731+k/2)
	Engine.time_scale = SPEED
	var start := now()
	t=start
	note("START %s %s %s"%[sim.members.size(),sim.units_sold,sim.staff.desks().size()])
	if k%2:
		sim.money-=500
		sim.staff.workers.append({"look":sim.STAFF_CANDIDATES[0],"title":"지우","stats":[65,65,65,65,65],"progress":1.0})
	var gift:=0
	var sales:=0
	var prev:int=sim.records.cur.sales
	var step:=1
	var next:=0.0
	var m:int=sim.month
	while step<=40:
		await process_frame
		t=now()
		if m!=sim.month:
			sales+=sim.records.months.back().sales-prev
			prev=0
			m=sim.month
		if sim.investor.waiting and not sim.investor.leaving:
			var before:int=sim.money
			sim.investor.open()
			sim.investor.accept(1)
			gift+=sim.money-before
		if t>=start+step*MONTH:
			print("DATA ",[step,sales+sim.records.cur.sales-prev,sim.money-gift,decor.gems+gem_spent.research-12,gift,spent.order,gem_spent.research,sim.members.size(),sim.records.cur.guests,sim.pending.size()])
			print("SOLD ",sim.units_sold)
			step+=1
		if t<next: continue
		next=t+1
		finish_labs()
		for id in decor.CVS_GOODS:
			if id in ["hotbar","warm_coffee","frozen"] or decor.unlocked(id): continue
			if count("shelf")<9 and sim.needs_fixture(id): place("shelf")
			if not sim.needs_fixture(id): start_lab(id,decor.price_of(id))
		for it in sim.ITEMS:
			var id:String=it.id
			if not decor.unlocked(id) or sim.pending.has(id): continue
			if sim._stock_count(id)>5 or sim._max_count(id)-sim._stock_count(id)<10: continue
			var before:int=sim.money
			sim.selected_product=id
			sim._place_order(id,10)
			spent.order+=before-sim.money
	quit()

func count(kind: String) -> int:
	return sim.furniture.filter(func(f): return f.kind == kind).size()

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


