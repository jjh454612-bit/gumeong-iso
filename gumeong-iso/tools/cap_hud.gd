extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var tag := str(Time.get_ticks_usec())
	shop.sim.layout_path = "res://.godot/hud_%s_layout.cfg" % tag
	shop.sim.decor_path = "res://.godot/hud_%s_decor.cfg" % tag
	root.add_child(shop)
	await create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.get_region(Rect2i(0,0,540,150)).save_png(ProjectSettings.globalize_path("res://outputs/hud_top.png"))
	quit()
