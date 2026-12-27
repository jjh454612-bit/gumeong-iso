extends SceneTree
# 새 UI 확인: 주요 창 전부 찍기
func _initialize():
	run.call_deferred()
func shot(name: String):
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://outputs/ui_%s.png" % name))
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var tag := str(Time.get_ticks_usec())
	shop.sim.layout_path = "res://.godot/ui_%s_layout.cfg" % tag
	shop.sim.decor_path = "res://.godot/ui_%s_decor.cfg" % tag
	root.add_child(shop)
	await create_timer(0.6).timeout
	var sim = shop.sim
	var d = sim.decor
	sim.weather = "sun"
	sim.money = 1000000
	d.gems = 999
	for id in d.RESEARCH + d.THRESHOLDS.keys() + sim.merchant.FURNITURE.keys() + sim.STORE_FIXTURES.keys(): d.owned[id] = true
	sim._refresh_ui(); d.refresh()
	await shot("main")
	d.open_build_tab(0); await shot("build"); d.modal.hide()
	d.open_research(0); await shot("research"); d.modal.hide()
	sim._toggle_order(); await shot("order"); sim._toggle_order()
	sim.staff.open(); await shot("staff"); sim.staff.hide()
	sim.notice.warn("진열대가 부족해요","shelf"); await shot("notice")
	quit()
