extends SceneTree
# 배송·진열 중에 배치를 바꿔도 상자가 끝까지 진열된다
func _initialize():
	run.call_deferred()
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var tag := str(Time.get_ticks_usec())
	shop.sim.layout_path = "res://.godot/ed2_%s_layout.cfg" % tag
	shop.sim.decor_path = "res://.godot/ed2_%s_decor.cfg" % tag
	root.add_child(shop)
	assert(shop.delivery.prep_time == 12.0)
	shop.delivery.prep_time = 0.0  # 시험은 배송 준비 시간 없이
	await create_timer(0.6).timeout
	var sim = shop.sim
	sim.money = 50000
	var n := 10  # 진열장이 아직 없어 _order_amount 는 0 을 준다. 0개 주문이면 끝나는 때가 운에 달린다
	sim.pending["candy"] = {"amount":n, "remaining":n, "time":0.5, "free":true}
	sim._send_truck()
	Engine.time_scale = 4.0
	var t := 0.0
	while not shop.delivery.stocker.active() and t < 60.0:
		await create_timer(0.5).timeout
		t += 0.5
	assert(shop.delivery.busy)
	print("진열 시작 단계 ", shop.delivery.stocker.phase)
	await create_timer(1.0).timeout
	sim._set_mode("edit")
	assert(sim.edit_mode)
	sim.decor.owned["shelf"] = true
	shop.layout.add_fixture("shelf")
	shop.layout.confirm()
	await create_timer(0.3).timeout
	if sim.edit_mode: shop.layout.finish()
	if sim.edit_mode: sim._set_mode("")
	t = 0.0
	while shop.delivery.busy and t < 120.0:
		await create_timer(0.5).timeout
		t += 0.5
	Engine.time_scale = 1.0
	print("남은 배송 ", sim.pending.keys(), " 사탕 재고 ", sim._stock_count("candy"), " busy ", shop.delivery.busy)
	assert(not shop.delivery.busy and not sim.pending.has("candy") and sim._stock_count("candy") > 0)
	print("EDIT DELIVERY OK")
	quit()
