extends SceneTree
# 장사꾼의 전화: 공사비 절반이 모이면 가게마다 한 번, 다음 달에 찾아온다 (대표님 2026-12-26)
func _initialize(): run.call_deferred()
func run():
	var p := "res://.godot/ring_%d_" % Time.get_ticks_usec()
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var sim = shop.sim
	sim.layout_path = p+"l.cfg"; sim.decor_path = p+"d.cfg"
	root.add_child(shop)
	for i in 4: await process_frame
	sim.goals.daily.last = 1 << 40
	sim.goals.daily.popped = true
	sim.decor.guide.done.lab = true
	var m = sim.merchant
	var t = sim.regular_talk
	sim.month = 2
	sim.decor.gems = 0
	sim.money = m.build_cost()/2-1
	for i in 40: await process_frame
	assert(not t.visible and m.rang == -1)
	sim.money = m.build_cost()/2
	for i in 40: await process_frame
	assert(t.visible and t.calling and t.chat.line == m.RING and m.due == sim.investor.month_id()+1)
	if OS.has_environment("SHOT"):
		await create_timer(4.0,true,false,true).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/ring.png")
	t.tap(); t.tap()
	assert(not t.visible and not t.calling)
	for i in 40: await process_frame
	assert(not t.visible)   # 한 번만
	sim.day_t = sim.DAY_LEN-0.05
	for i in 32*60:
		await process_frame
		sim.receipt.hide()
		sim.investor.panel.hide()
		if m.trading: break
	assert(sim.month == 3 and m.trading and m.due == -1)
	m.open()
	assert(m.panel.visible and m.prices.keys()[0] == "permit" and m.prices.permit.disabled)
	if OS.has_environment("SHOT"):
		await create_timer(1.0,true,false,true).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/ring2.png")
	sim.decor.gems = 99
	m.refresh()
	assert(not m.prices.permit.disabled)
	m.buy("permit")
	assert(m.permit and not m.wants_call())
	# 다음 가게, 그다음 가게도 매번 전화가 온다
	m.panel.hide()
	for n in [1,2,3]:
		m.permit = false; m.expanded = true; m.mart = n >= 2; m.large_mart = n == 3
		m.leave_at = 0.0; m.came = -1.0; m.trading = false; m.called = false
		var need: int = shop.town.books.cost()[0] if n == 3 else m.build_cost()
		sim.money = need/2-1
		assert(not m.wants_call())
		sim.money = need/2
		assert(m.wants_call(),str(n))
		m.ring()
		assert(not m.wants_call() and m.rang == n)
	m.trading = true
	m.open()
	assert(m.prices.keys()[0] == "dept" and not m.prices.has("permit"))
	if OS.has_environment("SHOT"):
		paused = true
		for i in 30: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/ring3.png")
		paused = false
	m.prices.dept.pressed.emit()
	assert(shop.town.ask_box != null and not m.panel.visible)
	if OS.has_environment("SHOT"):
		for i in 30: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/ring4.png")
	print("RING OK")
	quit()
