extends SceneTree
# 영수증: 달이 끝나면 저절로 뜨고, 발주 비용·월급·순이익·단골·인기 물품이 맞는지
func _initialize() -> void: run.call_deferred()
func run() -> void:
	seed(5)
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var sim = shop.sim
	var p := "user://test_receipt_%d_" % Time.get_ticks_usec()
	sim.layout_path = p+"l.cfg"
	sim.decor_path = p+"d.cfg"
	root.add_child(shop)
	for i in 5: await process_frame
	sim.set_process(false)
	sim.goals.daily.popped = true
	sim.decor.guide.done["lab"] = true
	var r = sim.receipt
	assert(r.button.get_parent() == sim.hud_root and not r.visible)
	assert(not sim.MENU_ENTRIES.any(func(e): return e[1] == "기록"))
	var f: Dictionary = sim.make_fixture("shelf")
	f.cell = Vector2i(1,1)
	sim.furniture.append(f)
	shop.build_fixture(f)
	for j in f.want.size(): f.want[j] = "candy"
	for j in f.slots.size(): f.slots[j] = ""
	sim.money = 9000
	sim._order("candy")
	sim._place_order("candy",10)
	var paid: int = 9000-sim.money
	assert(paid > 0 and sim.records.cur.order == paid)
	sim.records.sale("candy",3000,1500)
	sim.records.sale("candy",3000,1500)
	sim.records.sale("pen",500,200)
	sim.records.regular()
	r.open()
	assert(r.visible and r.page == 0 and r.shown == ["candy","pen"])
	assert(r.prices.profit.get_node("Amount").text == sim._comma(6500-paid-sim.staff.payroll()))
	sim.records.sale("pen",700,200)
	r._refresh()
	assert(r.prices.sales.get_node("Amount").text == "7,200" and r.cells.top1.text == "2개")
	r.hide()
	var month: int = sim.month
	sim.records.close_month()
	r.waiting = true
	var last: Dictionary = sim.records.months.back()
	assert(last.order == paid and last.wage == sim.staff.payroll() and last.regulars == 1 and last.top[0] == ["candy",2])
	sim.order_panel.show()   # 다른 창이 열려 있으면 기다린다
	r.tick = 0
	r._process(1)
	assert(not r.visible)
	sim.order_panel.hide()
	sim.notice.clear()
	r.tick = 0
	r._process(1)
	assert(r.visible and r.page == 1 and r.book().m == month and not r.waiting)
	sim.records.months.append({"y":0,"m":1,"sales":5})   # 옛 장부는 넘겨 볼 때 뺀다
	assert(r.past().size() == 1)
	print("receipt test: PASS")
	quit()
