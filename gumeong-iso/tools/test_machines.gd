extends SceneTree
# 커피 머신·슬러시 기계: 놓으면 물품이 열리고, 컵을 채우면 손님이 사 간다
func _initialize():
	run.call_deferred()
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var tag := str(Time.get_ticks_usec())
	shop.sim.layout_path = "res://.godot/mc_%s_layout.cfg" % tag
	shop.sim.decor_path = "res://.godot/mc_%s_decor.cfg" % tag
	root.add_child(shop)
	await create_timer(0.6).timeout
	var sim = shop.sim
	sim.weather = "sun"
	sim.money = 150000
	assert(not sim.decor.unlocked("cupcoffee"))
	for kind in ["coffee_counter","slush_counter","recycling_station","magazine_rack","umbrella_stand","microwave_counter","snack_table"]:
		sim.decor.owned[kind] = true
		sim._set_mode("edit")
		shop.layout.add_fixture(kind)
		shop.layout.confirm()
		await create_timer(0.2).timeout
		if sim.edit_mode: shop.layout.finish()
	# 슬러시는 발주하지 않고 저절로 채운다 (대표님 2026-12-18)
	assert(sim.decor.unlocked("cupcoffee") and not sim.decor.unlocked("slush_cup"))
	assert(sim._max_count("cupcoffee")==10 and sim._capacity("slush_cup")==10)
	for f in sim.furniture:
		if f.get("storage","") in ["coffee","slush"]:
			var id: String = sim.STORAGE.find_key(f.storage)
			for i in f.slots.size(): f.slots[i] = id
			for g in f.goods: if g: g.visible = true
	sim.weather = "rain"
	sim._auto_refill()
	assert(not sim.decor.unlocked("magazine") and sim._stock_count("magazine")==10 and sim._stock_count("umbrella")==6)
	sim._rebuild_nav()
	await create_timer(0.3).timeout
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://outputs/machines.png"))
	Engine.time_scale = 6.0
	await create_timer(120.0).timeout
	Engine.time_scale = 1.0
	var sold = sim.records.cur.sold
	print("팔림 ", sold, " 가구 쓴 손님 ", sim.use_count)
	assert(sim.use_count > 0 and sold.get("magazine",0) + sold.get("umbrella",0) > 0)
	assert(sold.get("cupcoffee",0) + sold.get("slush_cup",0) > 0)
	print("MACHINES OK")
	quit()
