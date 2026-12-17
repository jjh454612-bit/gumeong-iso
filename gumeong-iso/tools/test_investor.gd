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
	sim.month = 2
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
	assert(owl.choices[0].get_node("Price/Amount").text=="2,300")
	var before: int = sim.money
	owl.choices[1].pressed.emit()
	owl.choices[1].pressed.emit()
	assert(sim.money==before+4600 and not owl.waiting)
	shop.free()
	enter()
	assert(sim.money==before+4600 and owl.leaving and owl.car.visible)
	sim.day_t += 15
	owl.tick(0)
	assert(not owl.car.visible)
	# 같은 달의 미수령 방문으로 되돌려 3월 주차 순서를 확인한다.
	owl.depart_at = sim.DAY_LEN + owl.READY_AT
	owl.tick(0)
	owl.open()
	sim.day_t = sim.DAY_LEN-0.01
	sim._tick_calendar(0.02)
	assert(sim.month==3 and owl.waiting and not sim.merchant.car.visible)
	sim.day_t = 14
	sim._tick_calendar(0.01)
	assert(owl.leaving and not owl.panel.visible and not sim.merchant.car.visible)
	sim.day_t = 28
	sim._tick_calendar(0.01)
	assert(not owl.car.visible and sim.merchant.car.visible)
	for month in [4,5]:
		sim.month = month
		owl.new_month()
		assert(owl.visit==14)
	sim.month = 6
	sim.records._fresh_month()
	sim.records.months.clear()
	owl.visit = owl.month_id()
	owl.tick(0)
	owl.open()
	sim.records.sale("test",12345)
	owl.refresh_prices()
	assert(owl.choices[0].get_node("Price/Amount").text=="2,469")
	before = sim.money
	owl.choices[0].pressed.emit()
	assert(sim.money==before+2469 and owl.leaving)
	print("INVESTOR PASS")
	quit()
