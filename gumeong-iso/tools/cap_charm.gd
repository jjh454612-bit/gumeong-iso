extends SceneTree
func _initialize():
	run.call_deferred()
func shot(name: String):
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://outputs/charm_%s.png" % name))
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var tag := str(Time.get_ticks_usec())
	shop.sim.layout_path = "res://.godot/ch_%s_layout.cfg" % tag
	shop.sim.decor_path = "res://.godot/ch_%s_decor.cfg" % tag
	root.add_child(shop)
	await create_timer(0.5).timeout
	var sim = shop.sim
	var d = sim.decor
	sim.money = 1000000
	d.gems = 999
	for id in d.RESEARCH + sim.merchant.FURNITURE.keys() + sim.STORE_FIXTURES.keys(): d.owned[id] = true
	for id in sim.GUESTS.slice(0,20): sim.members[id] = true
	d.open_build_tab(0)
	await shot("build")
	d.open_research(1)
	await shot("research")
	quit()
