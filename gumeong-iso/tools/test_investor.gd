extends SceneTree

var prefix := "res://.godot/owl_%s_" % Time.get_ticks_usec()
var shop
var sim
var owl

func _initialize():
	run.call_deferred()

func enter():
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.layout_path = prefix+"layout.cfg"
	sim.decor_path = prefix+"decor.cfg"
	root.add_child(shop)
	sim.set_process(false)
	owl = sim.investor

func run():
	enter()
	assert(not owl.car.visible)
	sim.year = 1
	sim.month = 12   # 장사꾼이 1월에 오니(대표님 2026-12-19) 12월에 온 부엉이와 이어지는지 본다
	sim.merchant.pose(0)   # 달을 건너뛰었으니 1월 장사꾼 차를 치운다
	sim.records._fresh_month()
	sim.records.months.append({"sales":99999})
	for i in 11: sim.records.months.append({"sales":1000})
	sim.records.cur.sales = 500
	owl.new_month()
	owl.visit = owl.checked
	owl.depart_at = sim.DAY_LEN + owl.READY_AT
	sim.day_t = 15
	owl.tick(0)
	assert(owl.mark.visible and owl.recent_sales()==11500)
	shop.focus_tap(shop.camera.unproject_position(owl.mark.position))
	assert(owl.panel.visible)
	assert(owl.choices[0].find_child("Amount",true,false).text=="500")  # 지난달 매출의 절반, 광고면 두 배 (대표님 2026-12-23)
	var before: int = sim.money
	owl.choices[1].pressed.emit()
	owl.choices[1].pressed.emit()
	assert(sim.money==before+1000 and not owl.waiting)
	shop.free()
	enter()
	assert(sim.money==before+1000 and owl.leaving and owl.car.visible)
	sim.day_t += 15
	owl.tick(0)
	assert(not owl.car.visible)
	# 같은 달의 미수령 방문으로 되돌려 1월 주차 순서를 확인한다.
	owl.depart_at = sim.DAY_LEN + owl.READY_AT
	owl.tick(0)
	owl.open()
	sim.day_t = sim.DAY_LEN-0.01
	sim._tick_calendar(0.02)
	assert(sim.year==2 and sim.month==1 and owl.waiting and not sim.merchant.car.visible)
	sim.day_t = 14
	sim._tick_calendar(0.01)
	assert(owl.leaving and not owl.panel.visible and not sim.merchant.car.visible)
	sim.day_t = 28
	sim._tick_calendar(0.01)
	assert(not owl.car.visible and sim.merchant.car.visible)
	# 1~4월, 5~8월에 딱 한 번씩 온다. 장사꾼 달인 1월은 뺀다 (대표님 2026-12-18: 1년에 3번)
	assert(owl.visit==24)
	for term in [[2,3,4],[5,6,7,8]]:
		var visits := {}
		var last: int = owl.visit
		for month in term:
			sim.month = month
			sim.merchant.pose(0)
			owl.new_month()
			if owl.visit!=last: visits[owl.visit] = true
		assert(visits.size()==1)
	sim.month = 6
	sim.records._fresh_month()
	sim.records.months.clear()
	owl.visit = owl.month_id()
	owl.depart_at = sim.DAY_LEN + owl.READY_AT
	owl.tick(0)
	owl.open()
	sim.records.sale("test",12345)
	owl.refresh_prices()
	assert(owl.choices[0].find_child("Amount",true,false).text=="6,172")
	before = sim.money
	owl.choices[0].pressed.emit()
	assert(sim.money==before+6172 and owl.leaving)
	# 돈이 마르면 한 번 더: 넉 달에 한 번까지, 첫해에도, 투자금은 매출의 4분의 1, 그달 안에 떠난다 (대표님 2026-12-26)
	sim.year = 0
	owl.visit = -1; owl.regular = -1; owl.rescue = -1; owl.checked = -1
	sim.records.months.clear()
	for i in 2: sim.records.months.append({"sales":30000})
	sim.month = 5; sim.day_t = 0
	sim.merchant.pose(0)
	sim.money = 10000
	owl.new_month()
	assert(owl.visit == -1)
	sim.month = 6; sim.money = 9999
	owl.new_month()
	assert(owl.visit == owl.month_id() and owl.rescue == owl.visit and owl.regular == -1 and owl.offer() == 7500)
	assert(owl.gone_at() <= (owl.month_id()+1)*sim.DAY_LEN)
	sim.month = 7; owl.new_month()
	sim.month = 8; owl.new_month()
	assert(owl.visit == owl.rescue and owl.rescue == 6)
	sim.month = 9; owl.new_month()
	assert(owl.rescue == 9)
	# 추가 방문이 평소 세 번을 줄이지 않는다
	sim.year = 1
	for term in [[2,3,4],[5,6,7,8],[9,10,11,12]]:
		var was: int = owl.regular
		for month in term:
			sim.month = month; sim.merchant.pose(0); owl.new_month()
		assert(owl.regular > was)   # 한 번 더 오는 방문은 평소 방문 달과 겹치면 못 올 수 있다
	print("INVESTOR PASS")
	quit()
