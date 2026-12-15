extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var out: String = OS.get_cmdline_user_args()[0]
	var shop = load("res://shop3d/shop.tscn").instantiate()
	shop.sim.layout_path = "res://.godot/low_layout.cfg"
	shop.sim.decor_path = "res://.godot/low_decor.cfg"
	root.add_child(shop)
	await create_timer(0.5).timeout
	shop.sim.weather = "sun"
	shop.orbit_pitch = 12
	for d in [59.0, 30.0]:
		shop.orbit_distance = d
		shop.frame_shop()
		await create_timer(1.5).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out + "_%d.png" % int(d))
	quit()
