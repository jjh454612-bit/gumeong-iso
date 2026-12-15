extends SceneTree
# 편의점 가구를 추가하기 전과 후의 매장 비교
func _initialize():
	run.call_deferred()
func run():
	var out: String = OS.get_cmdline_user_args()[0]
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var tag := str(Time.get_ticks_usec())
	shop.sim.layout_path = "res://.godot/up_%s_layout.cfg" % tag
	shop.sim.decor_path = "res://.godot/up_%s_decor.cfg" % tag
	root.add_child(shop)
	await create_timer(0.5).timeout
	var sim = shop.sim
	sim.money = 100000
	sim.decor.owned["fridge"] = true
	sim.decor.owned["drink"] = true
	var layout = shop.layout
	sim._set_mode("edit")
	layout.add_fixture("fridge")
	for cell in [Vector2i(6,1),Vector2i(5,3),Vector2i(1,1),Vector2i(4,4)]:
		layout.check(cell)
		layout.commit()
		if sim.validate()=="" and layout.error=="": break
	layout.confirm()
	await create_timer(0.2).timeout
	if sim.edit_mode: layout.finish()
	for f in sim.furniture:
		if f.has("slots"):
			for i in f.slots.size(): f.slots[i] = f.want[i]
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "_before.png")
	for id in sim.STORE_FIXTURES:
		sim.decor.build(id)
		layout.confirm()
	assert(sim.STORE_FIXTURES.keys().all(sim.installed))
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "_after.png")
	quit()
