extends SceneTree
# 1년 3월 장사꾼 → 편의점 가구 연구권 → 연구 가구 탭 → 건설 목록 확인
func _initialize():
	run.call_deferred()
func shot(name: String):
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://outputs/cvsticket_%s.png" % name))
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var tag := str(Time.get_ticks_usec())
	shop.sim.layout_path = "res://.godot/ct_%s_layout.cfg" % tag
	shop.sim.decor_path = "res://.godot/ct_%s_decor.cfg" % tag
	print("시작 ", shop.sim.year, "년 ", shop.sim.month, "월")
	root.add_child(shop)
	await create_timer(0.5).timeout
	var sim = shop.sim
	var d = sim.decor
	var m = sim.merchant
	sim.weather = "sun"
	sim.money = 100000
	d.gems = 100
	sim.year = 1; sim.month = 3; sim.day_t = 0.0
	m.visit = -1
	m.new_month()
	print("장사꾼 물건 ", m.offers.keys())
	sim._tick_calendar(6)
	m.open()
	await shot("merchant")
	for id in sim.STORE_FIXTURES: m.buy(id)
	print("연구권 ", d.research_tickets.keys(), " 열림 ", sim.STORE_FIXTURES.keys().map(d.unlocked))
	m.panel.hide()
	d.open_research(1)
	await shot("research")
	for id in sim.STORE_FIXTURES: d.purchase(id)
	print("연구 후 열림 ", sim.STORE_FIXTURES.keys().map(d.unlocked), " 다이아 ", d.gems)
	d.open_research(1)
	await shot("research_done")
	d.open_build_tab(0)
	await shot("build")
	quit()
