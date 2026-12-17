extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var tag := str(Time.get_ticks_usec())
	shop.sim.layout_path = "res://.godot/cp_%s_layout.cfg" % tag
	shop.sim.decor_path = "res://.godot/cp_%s_decor.cfg" % tag
	root.add_child(shop)
	await create_timer(0.5).timeout
	var sim = shop.sim
	sim.weather = "sun"
	sim.money = 100000
	for id in sim.STORE_FIXTURES: sim.decor.owned[id] = true
	sim._set_mode("edit")
	shop.layout.add_fixture("cvs_counter")
	shop.layout.commit()
	shop.layout.confirm()
	shop.layout.add_fixture("cvs_shelf")
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://outputs/cvs_place.png"))
	quit()
