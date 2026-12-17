extends SceneTree
# 가로 화면 창들 찍기
func _initialize():
	run.call_deferred()
func shot(n):
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://outputs/land_%s.png" % n))
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var tag := str(Time.get_ticks_usec())
	shop.sim.layout_path = "res://.godot/ld_%s_layout.cfg" % tag
	shop.sim.decor_path = "res://.godot/ld_%s_decor.cfg" % tag
	root.add_child(shop)
	await create_timer(0.8).timeout
	var sim = shop.sim
	sim.decor.gems = 100
	await shot("main")
	sim._bottom_pick("발주"); await shot("order"); sim._toggle_order()
	await create_timer(0.3).timeout
	sim._bottom_pick("건설"); await shot("build"); sim.decor.modal.hide()
	sim._toggle_drop(); await shot("menu"); sim._toggle_drop()
	sim._menu_pick("연구"); await shot("research"); sim.decor.modal.hide()
	sim._menu_pick("직원 고용"); await shot("staff"); sim.staff.hide()
	sim._menu_pick("설정"); await shot("settings"); sim.decor.modal.hide()
	quit()
