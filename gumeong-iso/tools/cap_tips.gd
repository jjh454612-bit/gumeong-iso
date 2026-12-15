extends SceneTree
# 튜토리얼 설명창 그림: 화면마다 열어서 가운데 부분을 잘라 art/tips/<id>.png 로 저장
func _initialize():
	run.call_deferred()
func grab(id: String, center_y: float):
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var w := img.get_width()
	var h := int(w*0.77)
	var y := clampi(int(img.get_height()*center_y - h*0.5), 0, img.get_height()-h)
	var part := img.get_region(Rect2i(0,y,w,h))
	part.resize(592, int(592*0.77), Image.INTERPOLATE_LANCZOS)
	part.save_png("res://art/tips/%s.png" % id)
	print("TIP ", id)
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var tag := str(Time.get_ticks_usec())
	shop.sim.layout_path = "res://.godot/tip_%s_layout.cfg" % tag
	shop.sim.decor_path = "res://.godot/tip_%s_decor.cfg" % tag
	root.add_child(shop)
	await create_timer(0.8).timeout
	var sim = shop.sim
	sim.weather = "sun"
	sim.money = 30000
	sim.decor.gems = 20
	for id in ["pen","eraser","note"]: sim.decor.owned[id] = true
	sim._bottom_pick("건설")
	await grab("build", 0.43)
	sim.decor.modal.hide()
	sim.decor.open_research()
	await grab("research", 0.36)
	sim.decor.modal.hide()
	sim._set_mode("edit")
	shop.layout.add_fixture("shelf")
	shop.layout.check(Vector2i(3,3))
	await grab("edit", 0.45)
	shop.layout.commit()
	shop.layout.confirm()
	await create_timer(0.3).timeout
	if sim.edit_mode: shop.layout.finish()
	sim._toggle_order()
	await grab("order", 0.5)
	sim._toggle_order()
	sim.staff.open()
	await grab("staff", 0.42)
	sim.staff.hide()
	sim._menu_pick("손님")
	await grab("regulars", 0.33)
	sim.regulars.hide()
	sim.month = 8
	sim.contest.draw(sim)
	sim.contest.window.show_form()
	await grab("contest", 0.36)
	sim.contest.window.hide()
	sim.merchant.open()
	await grab("merchant", 0.5)
	quit()
