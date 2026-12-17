extends SceneTree
# 물품별 진열 가구 우선순위: 사탕 → 사탕 진열대 먼저, 과자 → 일반 진열대 먼저, 음료 → 냉장고 먼저, 아이스크림 → 냉동고만
func _initialize():
	run.call_deferred()
func where(sim, id) -> Array:
	var out := []
	for f in sim.furniture:
		if f.has("slots") and f.slots.has(id): out.append(sim.place_of(f))
	return out
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var tag := str(Time.get_ticks_usec())
	shop.sim.layout_path = "res://.godot/pl_%s_layout.cfg" % tag
	shop.sim.decor_path = "res://.godot/pl_%s_decor.cfg" % tag
	root.add_child(shop)
	await create_timer(0.6).timeout
	var sim = shop.sim
	sim.money = 100000
	for kind in ["shelf_candy","shelf","fridge"]:
		sim.decor.owned[kind] = true
		sim._set_mode("edit")
		shop.layout.add_fixture(kind)
		shop.layout.confirm()
		await create_timer(0.2).timeout
		if sim.edit_mode: shop.layout.finish()
	print("가구 ", sim.furniture.map(func(f): return sim.place_of(f)))
	for id in ["candy","snack","drink","icecream"]: sim.decor.owned[id] = true
	sim._put_stock("candy", 5)
	assert(where(sim,"candy") == ["candy"])
	sim._put_stock("snack", 5)
	assert(where(sim,"snack")[0] == "shelf")
	assert(sim._max_count("icecream") == 0 or where(sim,"icecream").is_empty())
	var cap: int = sim._max_count("drink")
	var left: int = sim._put_stock("drink", cap)
	print("음료 자리 ", cap, " 남음 ", left, " 위치 ", where(sim,"drink"))
	assert(left == 0 and "fridge" in where(sim,"drink") and "shelf" in where(sim,"drink"))
	sim.order_panel.show()
	sim._refresh_ui()
	print("아이콘 사탕 ", sim.order_rows.candy.get("place_key"), " 과자 ", sim.order_rows.snack.get("place_key"), " 음료 ", sim.order_rows.drink.get("place_key"))
	assert(sim.order_rows.candy.place_key == "candy,shelf")
	await create_timer(0.3).timeout
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://outputs/place_icons.png"))
	print("PLACES OK")
	quit()
