extends SceneTree
# 한 손님이 여러 개를 사면 머리 위 돈이 합쳐져 한 번만 뜨고, 받은 돈은 그대로다 (대표님 2026-12-26). 메뉴 빨간 점도 본다
func _initialize(): run.call_deferred()
func rows(sim) -> Array: return sim.hud_root.find_children("Amount","Label",true,false).filter(func(l): return l.get_theme_color("font_color") == Color("ffd447")).map(func(l): return l.text)
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var sim = shop.sim
	var p := "res://.godot/tally_%d_" % Time.get_ticks_usec()
	sim.layout_path = p+"l.cfg"; sim.decor_path = p+"d.cfg"
	root.add_child(shop)
	for i in 6: await process_frame
	var had: int = sim.money
	var before: int = rows(sim).size()
	var it: Dictionary = sim._item("candy")
	for i in 3: sim._complete_sale(it,Vector2(2,3))
	sim._complete_sale(it,Vector2(4,3))
	await process_frame
	var one: int = sim.sale_price(it)
	var now := rows(sim)
	print("뜬 돈 ",now," 한 개 값 ",one)
	assert(now.size() == before+2 and sim.money == had+one*4 and sim.tally.is_empty())
	assert(now.any(func(t): return t.ends_with(sim._comma(one*3))) and now.any(func(t): return t.ends_with(sim._comma(one))))
	# 메뉴 안에 볼 것이 있으면 메뉴 단추에도 빨간 점, 펼치면 사라진다
	for d in [sim.staff_alert,sim.research_alert,sim.guest_alert]: d.hide()
	sim._process(0.01)
	assert(not sim.menu_alert.visible)
	sim.set_regular_alert(true)
	sim._process(0.01)
	assert(sim.menu_alert.visible)
	sim._toggle_drop()
	sim._process(0.01)
	assert(not sim.menu_alert.visible)
	print("TALLY OK")
	quit()
