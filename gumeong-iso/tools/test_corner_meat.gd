extends SceneTree

const C = preload("res://shop3d/corner.gd")
const U = preload("res://shop3d/upgrade.gd")
const KIND := "corner_meat"
var shop
var sim
var staff
var f: Dictionary
var path := "res://.godot/corner_test_%d_" % Time.get_ticks_usec()

func _initialize() -> void:
	run.call_deferred()

func load_shop() -> void:
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.cheat = false
	sim.layout_path = path+"layout.cfg"
	sim.decor_path = path+"decor.cfg"
	root.add_child(shop)
	sim.set_process(false)
	staff = sim.staff
	staff.view.set_process(false)
	f = staff.assignment(KIND)

func reload_shop() -> void:
	shop.queue_free()
	await process_frame
	load_shop()

func tap(at: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = true
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)

func run() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("merchant","large_mart",true)
	cfg.set_value("wallet","money",3000000)
	cfg.set_value("wallet","gems",1000)
	assert(cfg.save(path+"decor.cfg")==OK)
	load_shop()
	await process_frame
	seed(101)
	assert(sim.merchant.large_mart and sim.cost_of(KIND)==200000)  # 정육 설치비 10만 (2026-12-20)
	assert(U.MAX_STARS==5 and U.price(sim.make_fixture("shelf"))==300)
	for kind in sim.CORNERS:
		if kind == KIND: continue
		var inert: Dictionary = sim.make_fixture(kind)
		assert(U.eligible(inert) and inert.has("stock") and inert.stock.size()==sim.Corner.GOODS[kind].size())  # 8개 코너 모두 영업 (2026-12-20)
	var base: int = staff.attraction()
	sim._set_mode("edit")
	assert(not shop.layout.add_fixture(KIND))   # 연구해야 열린다
	sim.decor.owned[KIND] = true
	assert(shop.layout.add_fixture(KIND))
	f = sim.furniture.back()
	assert(not shop.layout.add_fixture(KIND))
	shop.layout.confirm()
	assert(not sim.edit_mode and sim.money==2800000)
	sim.set_process(false)
	shop._process(2.0)
	staff.view._process(0.05)
	assert(staff.attraction()==base+25 and f.stock.size()==7)
	assert(sim._fcells(f).size()==16)
	for cell in sim._fcells(f): assert(sim.astar.is_point_solid(cell))
	var prices := [3000,4000,5000,6000,7000,8000,10000]
	var costs := [1800,2400,3000,3600,4200,4800,6000]
	for i in 7:
		var item: Dictionary = C.GOODS[KIND][i]
		assert(item.price==prices[i] and C.cost(item)==costs[i])
		assert(sim._item(item.id).is_empty() and not sim.order_rows.has(item.id))
		for n in 11: assert(C.price(item,n)==prices[i]*(100+n*5)/100)
	f.stock.chicken = 2
	C.tick(sim,10)
	for i in 100: C.checkout(sim,Vector2.ZERO)
	assert(sim.money==2800000 and f.shipments.is_empty() and f.stock.chicken==2)
	assert(f.vacancy.visible)
	tap(f.vacancy.get_global_rect().get_center())
	assert(staff.visible and staff.recruit_kind==KIND)
	staff.hide()
	tap(shop.camera.unproject_position(f.model.position+Vector3.UP*1.0))
	var w = shop.layout.upgrade
	assert(w.visible and w.corner_info!=null and w.corner_info.rows.size()==7)
	w.card.find_child("Hire",true,false).pressed.emit()
	assert(staff.visible and staff.recruit_kind==KIND and not w.visible)
	print("PASS 미고용, 클릭, 전용 목록, 4×4, 단가")
	staff.post(0)
	assert(staff.applicants.size()==3 and sim.money==2798000)
	await reload_shop()
	assert(staff.interview_kind()==KIND)
	for p in staff.applicants: p.stats = [30,30,30,30,30]
	for i in 1600:
		staff.view._process(0.05)
		if staff.results_ready: break
	assert(staff.results_ready and staff.applicants[0].progress==1.0)
	var rejected: Dictionary = staff.applicants[1]
	rejected.progress = 0.0
	assert(staff.persuade_cost(rejected)==100)
	staff.decide(rejected,true)
	assert(f.employee.is_empty() and staff.applicants.size()==2 and sim.decor.gems==900)
	var person: Dictionary = staff.applicants[0]
	staff.decide(person,true)
	assert(staff.applicants.is_empty() and is_same(person,f.employee))
	assert(staff.workers.is_empty() and staff.payroll()==2500 and not staff.is_orderer(person))
	staff.view._process(0.05)
	assert(staff.view.actors.has(person.title))
	print("PASS 공고 복원, 면접, 설득 거절, 한 명 채용, 월급 분리")
	for id in f.stock: f.stock[id] = 3
	f.stock.chicken = 2
	sim.money = 17999
	C.tick(sim,0.1)
	assert(f.shipments.is_empty() and sim.money==17999)
	sim.money = 18000
	sim._tick_calendar(0.05)
	assert(sim.money==0 and f.shipments.size()==1 and f.shipments.chicken.qty==10)
	assert(sim.pending.is_empty())
	sim.money = 2000000
	C.tick(sim,sim.DELIVERY_TIME-0.1)
	assert(f.stock.chicken==2 and sim.money==2000000)
	C.tick(sim,0.1)
	assert(f.stock.chicken==12 and f.shipments.is_empty())
	print("PASS 10% 경계, 잔액 부족, 중복 발주 방지, 배송")
	assert(U.attempt(sim,f,false,80)=="아깝다!" and U.chance(f)==82)
	assert(U.attempt(sim,f,false,99)=="아깝다!" and U.chance(f)==84)
	assert(U.attempt(sim,f,false,83)=="강화 성공!" and f.pity==0)
	assert(sim.money==1955000 and U.chance(f)==70)
	assert(U.attempt(sim,f,true,99)=="강화 성공!" and sim.decor.gems==892 and sim.money==1955000)
	assert(U.attempt(sim,f,false,99)=="아깝다!")
	f.stock.beef = 0
	C.tick(sim,0)
	C.tick(sim,1.75)
	sim._save_stock()
	var saved := U.pack(f)
	var balance: int = sim.money
	await reload_shop()
	assert(saved==U.pack(f) and sim.money==balance and sim.decor.gems==892)
	assert(f.stars==2 and f.pity==2 and f.employee==person and staff.payroll()==2500)
	C.tick(sim,sim.DELIVERY_TIME-1.75)
	assert(f.stock.beef==10 and f.shipments.is_empty() and sim.money==balance)
	print("PASS 강화 성공, 실패 누적, 확정 비용, 재고·배송 시간·직원 저장 복원")
	for id in f.stock: f.stock[id] = 0
	f.stock.chicken = 10
	sim.weather = "rain"
	sim.month = 6   # 대회는 5월부터 기록을 센다
	sim.merchant.large_mart = false
	var was_mart: bool = sim.merchant.mart
	sim.merchant.mart = false  # 편의점 이하에서는 코너가 팔지 않는다(중형마트부터 판매, 2026-12-20)
	for i in 100: C.checkout(sim,Vector2.ZERO)
	assert(f.stock.chicken==10)
	sim.merchant.large_mart = true
	sim.merchant.mart = was_mart
	sim.units_sold.chicken = 200
	# 실제 두 물품을 담은 손님 한 명이 결제를 끝내도 코너 추첨은 한 번이다.
	var sales: int = sim.records.cur.sales
	var guests: int = sim.records.cur.guests
	var revenue := 0
	seed(5)
	for i in 20:
		sim._spawn_customer()
		var cu: Dictionary = sim.customers.back()
		cu.cell = sim._stand_cell(sim._counter())
		cu.pos = Vector2(cu.cell)
		cu.path = []
		cu.item = sim._item("candy")
		cu.bag = [cu.item,cu.item]
		cu.state = "pay"
		cu.wait = 0.0
		cu.checkout_time = 7.0
		sim.checkout.append(cu)
		revenue += sim.sale_price(cu.item)*2
		sim._update_customer(cu,0.05)
		assert(cu.state=="exit" and sim.records.cur.guests==guests+i+1)
		assert(f.stock.chicken in [9,10])
		sim.customers.erase(cu)
		cu.node.queue_free()
		if f.stock.chicken==9: break
	revenue += 3300
	assert(f.stock.chicken==9 and sim.units_sold.chicken==201)
	assert(sim.money==balance+revenue and sim.records.cur.sales==sales+revenue)
	assert(sim.contest.base("rain")==revenue)
	assert(sim.records.cur.sold.chicken==1)
	print("PASS 대형마트 결제, 판매가 +10%, 손님 수·기록·대회 매출")
	for level in range(2,10):
		var gems: int = sim.decor.gems
		balance = sim.money
		assert(U.price(f)==C.COINS[level] and U.chance(f)==C.CHANCE[level]+f.pity)
		assert(U.attempt(sim,f,true,99)=="강화 성공!")
		assert(f.pity==0 and sim.money==balance and sim.decor.gems==gems-C.GEMS[level])
		assert(C.capacity(f.stars)==20+2*f.stars and staff.attraction()==base+25+3*f.stars)
	assert(f.stars==10 and C.capacity(f.stars)==40 and staff.fixture_charm(f)==55)
	assert(U.attempt(sim,f,true,0).is_empty() and U.attempt(sim,f,false,0).is_empty())
	for level in 11:
		for i in 5:
			var expected := Color("72d8ff") if i<level-5 else (Color("ffd447") if i<level else Color("e8d9c3"))
			assert(shop.layout.upgrade._star_color(i,level)==expected)
	staff.card(f.employee,true)
	staff.decide(f.employee,false)
	assert(f.employee.is_empty() and staff.payroll()==0)
	staff.recruit(f)
	staff.post(0)
	staff.applicants[0].progress = 1.0
	staff.show_results()
	staff.decide(staff.applicants[0],true)
	C.tick(sim,0)
	saved = U.pack(f)
	saved.employee = {}
	sim._set_mode("edit")
	assert(shop.layout.sell(f,true))
	assert(staff.payroll()==0 and sim.decor.storage.size()==1)
	shop.layout.add_stored(0)
	shop.layout.confirm()
	sim.set_process(false)
	await reload_shop()
	assert(U.pack(f)==saved and f.employee.is_empty() and f.stars==10 and sim.decor.storage.is_empty())
	print("PASS 10강, 40칸, 매력도 55, 별 5칸, 해고, 보관·재배치")
	shop.queue_free()
	await process_frame
	print("CORNER MEAT PASS")
	quit()
