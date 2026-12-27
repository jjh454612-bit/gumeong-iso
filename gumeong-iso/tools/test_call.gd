extends SceneTree
# 상점을 누르면 장사꾼이 오고, 그해 목록이 그대로 있고, 투자자 차와 겹치지 않는지 (대표님 2026-12-22)
var sim
var shop
var m
var owl
var overlap := false

func _initialize():
	run.call_deferred()

func go(seconds: float, stop := Callable()) -> void:
	for i in ceili(seconds/0.1):
		sim._tick_calendar(0.1)
		if m.car.visible and owl.car.visible: overlap = true
		if stop.is_valid() and stop.call(): return

func run():
	var prefix := "res://.godot/call_%d_" % Time.get_ticks_usec()
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.layout_path = prefix+"layout.cfg"
	sim.decor_path = prefix+"decor.cfg"
	sim.year = 2
	sim.month = 3
	sim.day_t = 20
	root.add_child(shop)
	sim.set_process(false)
	seed(9)
	m = sim.merchant
	owl = sim.investor
	owl.visit = -1
	owl.checked = owl.month_id()
	sim.decor.gems = 1000
	assert(sim.MENU_ENTRIES.any(func(e): return e[1]=="상점"))
	assert(not m.car.visible and not m.trading)
	# 부르면 와서 판다
	sim._menu_pick("상점")
	go(8)
	assert(m.trading and not m.panel.visible and is_equal_approx(m.leave_at,owl.month_id()*sim.DAY_LEN+120))   # 아침에 떠난다
	sim._menu_pick("상점")
	assert(m.panel.visible and m.prices.has("permit") and m.prices.has("ticket"))
	var list: Dictionary = m.offers.duplicate()
	m.buy("ticket")
	assert(m.tickets==1)
	# 창을 보는 동안에는 떠나지 않고, 닫으면 떠난다
	go(150)
	assert(m.trading and m.panel.visible)
	m.panel.hide()
	go(8)
	assert(not m.trading and not m.car.visible and not m.busy())
	# 같은 해에 다시 부르면 산 것만 빠지고 목록이 그대로다
	sim._menu_pick("상점")
	go(8)
	assert(m.trading and m.visit==sim.year and m.offers.ticket==0)
	for id in list: if id!="ticket": assert(m.offers[id]==list[id])
	# 투자자가 와 있으면 떠난 뒤에 온다
	go(140)
	sim.month = 6
	sim.day_t = 0
	owl.visit = owl.month_id()
	owl.checked = owl.visit
	owl.began = 0.0
	owl.depart_at = 40.0
	sim._menu_pick("상점")
	go(20)
	assert(owl.car.visible and not m.car.visible and m.called)
	go(60)
	assert(m.trading and not owl.car.visible)
	# 장사꾼이 와 있을 때 투자자 차례가 되면 장사꾼이 떠난 뒤 처음부터 온다
	go(140)
	owl.visit = -1
	sim.month = 11
	sim.day_t = sim.DAY_LEN-20
	sim._menu_pick("상점")
	go(21)
	assert(sim.month==12 and m.trading and owl.postponed)
	go(200,func(): return owl.visit>=0)
	assert(owl.visit==owl.month_id() and owl.began>50 and not m.busy() and owl.age()<1)
	go(16)
	assert(owl.waiting)
	owl.depart_at = owl.age()
	# 12월에 불러 1월까지 있으면 그달에 두 번 오지 않고, 목록은 새해 것으로 바뀐다
	go(300,func(): return sim.day_t>sim.DAY_LEN-20 and sim.month==12)
	sim._menu_pick("상점")
	go(30)
	assert(sim.month==1 and m.trading and m.visit==sim.year and m.offers.ticket>0)
	go(120)
	assert(not m.car.visible)
	go(30)
	assert(not m.car.visible and not overlap)
	print("CALL OK")
	quit()
