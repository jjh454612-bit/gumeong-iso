extends SceneTree
func _initialize():
	run.call_deferred()
func shot(n):
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://outputs/lab_%s.png" % n))
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var tag := str(Time.get_ticks_usec())
	shop.sim.layout_path = "res://.godot/lab_%s_layout.cfg" % tag
	shop.sim.decor_path = "res://.godot/lab_%s_decor.cfg" % tag
	root.add_child(shop)
	await create_timer(0.6).timeout
	var d = shop.sim.decor
	d.gems = 100
	d.open_research(2)
	for id in ["ParasolSet","Streetlamp"]: d.buttons[id].pressed.emit()
	d.tick_research(12.0)
	await shot("window")
	d.modal.hide()
	shop.sim._toggle_drop()
	await create_timer(0.5).timeout
	await shot("menu")
	quit()
