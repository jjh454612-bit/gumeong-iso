extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var tag := str(Time.get_ticks_usec())
	shop.sim.layout_path = "res://.godot/far_%s_layout.cfg" % tag
	shop.sim.decor_path = "res://.godot/far_%s_decor.cfg" % tag
	root.add_child(shop)
	await create_timer(0.6).timeout
	for w in ["sun","snow"]:
		shop.sim.weather = w
		shop.weather_fx.snow = 1.0 if w=="snow" else 0.0
		shop.orbit_distance = 62.0
		shop.frame_shop()
		await create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://outputs/far_%s.png" % w))
	quit()
