extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var tag := str(Time.get_ticks_usec())
	shop.sim.layout_path = "res://.godot/st_%s_layout.cfg" % tag
	shop.sim.decor_path = "res://.godot/st_%s_decor.cfg" % tag
	root.add_child(shop)
	await create_timer(0.6).timeout
	shop.sim._menu_pick("설정")
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://outputs/settings.png"))
	quit()
