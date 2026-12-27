extends SceneTree
# 선물상자·왼쪽 펼침·부엉이와 독수리 얼굴 버튼 (대표님 2026-12-25)
func _initialize() -> void: run.call_deferred()
func wait(n: int) -> void:
	for i in n: await process_frame
func run() -> void:
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var sim = shop.sim
	var p := "res://.godot/hs_%d_" % Time.get_ticks_usec()
	sim.layout_path = p+"l.cfg"; sim.decor_path = p+"d.cfg"
	root.add_child(shop)
	await wait(20)
	sim.goals.daily.popped = true
	shop.tutorial.enabled = false
	var side = sim.side
	# 메뉴·선물상자·영수증은 크기와 높이가 같다
	for b in [side.gift,side.trophy,sim.receipt.button.get_child(0)]:
		assert(b.get_node("Pic").size.is_equal_approx(sim.menu_button.size))
		assert(is_equal_approx(b.get_node("Pic").get_global_rect().get_center().y,sim.menu_button.get_global_rect().get_center().y))
	side.gift.pressed.emit()
	assert(sim.daily_window.visible and not sim.goals.visible)
	sim.daily_window.hide()
	side.trophy.pressed.emit()
	assert(sim.goals.visible and sim.drop.find_child("menu_goal",true,false) == null)
	sim.goals.hide()
	# 트로피·선물상자·메뉴 사이가 같다
	var mid := func(b): return b.get_global_rect().get_center().x
	assert(is_equal_approx(mid.call(side.gift)-mid.call(side.trophy),mid.call(sim.menu_button)-mid.call(side.gift)))
	# 펼침: 처음엔 들어가 있고, 누르면 나오고, 다시 누르면 들어간다
	assert(side.goal.visible and side.list.get_global_rect().end.x <= 1.0)
	side.handle.pressed.emit(); await create_timer(0.6).timeout
	assert(is_equal_approx(side.list.get_global_rect().position.x,0.0))
	assert(not str(sim._store_rows()).contains("공사비"))
	sim.merchant.permit = true; await create_timer(0.5).timeout
	assert(side.unfolded and is_equal_approx(side.goal.position.x,0.0))
	side.handle.pressed.emit(); await create_timer(0.6).timeout
	assert(side.list.get_global_rect().end.x <= 1.0)
	# 얼굴: 와 있을 때만
	sim.set_process(false); sim.merchant.set_process(false); sim.investor.set_process(false)
	sim.merchant.trading = false; sim.investor.waiting = false; await create_timer(0.5).timeout
	assert(not side.faces.owl.visible and not side.faces.eagle.visible)
	sim.merchant.trading = true; await create_timer(0.5).timeout
	assert(side.faces.eagle.visible and not side.faces.owl.visible)
	var bang: Label = side.faces.eagle.get_node("Bang")
	var at := bang.global_position
	for i in 40:
		await process_frame
		assert(bang.visible and bang.global_position == at)
	side.faces.eagle.pressed.emit(); assert(sim.merchant.panel.visible)
	await create_timer(0.5).timeout; assert(not side.faces.eagle.visible)
	sim.merchant.panel.hide(); sim.merchant.trading = false; sim.investor.waiting = true; await create_timer(0.5).timeout
	assert(side.faces.owl.visible and not side.faces.eagle.visible)
	side.faces.owl.pressed.emit(); assert(sim.investor.panel.visible)
	print("통과"); quit()
