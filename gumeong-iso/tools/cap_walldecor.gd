extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var tag := str(Time.get_ticks_usec())
	shop.sim.layout_path = "res://.godot/wd_%s_layout.cfg" % tag
	shop.sim.decor_path = "res://.godot/wd_%s_decor.cfg" % tag
	root.add_child(shop)
	await create_timer(0.8).timeout
	var d = shop.sim.decor
	for id in d.WALL_SCALE: d.owned[id] = true
	var slots := {"wall_calendar":Vector2i(0,2),"wall_clock":Vector2i(0,4),"pendulum_clock":Vector2i(1,2),"wood_window":Vector2i(1,4)}
	for id in slots: d.place_wall(id, slots[id])
	if d.get("modal"): d.modal.hide()
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://outputs/walldecor_game.png"))
	quit()
