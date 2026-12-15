extends SceneTree
# 아이스크림 냉동고 안 전시 확인
func _initialize():
	run.call_deferred()
func run():
	var out: String = OS.get_cmdline_user_args()[0]
	var shop = load("res://shop3d/shop.tscn").instantiate()
	shop.sim.layout_path = "res://.godot/fz_layout.cfg"
	shop.sim.decor_path = "res://.godot/fz_decor.cfg"
	root.add_child(shop)
	await create_timer(0.5).timeout
	var sim = shop.sim
	sim.money = 50000
	sim.decor.owned["freezer"] = true
	sim.decor.owned["icecream"] = true
	var layout = shop.layout
	sim._set_mode("edit")
	layout.add_fixture("freezer")
	for cell in [Vector2i(5,1),Vector2i(6,1),Vector2i(1,1),Vector2i(4,4),Vector2i(5,3),Vector2i(1,3)]:
		layout.check(cell)
		layout.commit()
		print(cell, " 문제=", sim.validate(), " 오류=", layout.error)
		if sim.validate()=="" and layout.error=="": break
	layout.confirm()
	await create_timer(0.2).timeout
	if sim.edit_mode: layout.finish()
	print("편집중 ", sim.edit_mode)
	await create_timer(0.3).timeout
	var f = null
	for x in sim.furniture:
		if x.kind == "freezer": f = x
	for i in f.slots.size(): f.slots[i] = "icecream"
	print("원하는 물품 ", f.want.slice(0,3), " 보이는 아이스크림 ", f.goods.filter(func(g): return g != null and g.visible).size())
	await create_timer(0.5).timeout
	shop.close = true
	shop.pan = f.model.global_position*Vector3(1,0,1)+Vector3(0,-0.8,0)
	shop.orbit_distance = 15.0
	shop.orbit_pitch = 62
	shop.frame_shop()
	await create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("FREEZER slots=", f.slots.size())
	quit()
