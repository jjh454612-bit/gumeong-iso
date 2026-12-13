extends SceneTree

func _initialize():
	run.call_deferred()

func capture(label: String):
	if DisplayServer.get_name()=="headless": return
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://outputs/"+label+".png")

func run():
	var opening = load("res://shop3d/opening.tscn").instantiate()
	root.add_child(opening)
	await capture("opening")
	current_scene = opening
	opening.start.pressed.emit()
	await scene_changed
	assert(current_scene.scene_file_path=="res://shop3d/shop.tscn")
	unload_current_scene()
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var sim = shop.sim
	sim.layout_path = "res://.godot/test_layout_%d.cfg" % int(Time.get_unix_time_from_system()*1000)
	sim.decor_path = "res://.godot/test_decor_%d.cfg" % int(Time.get_unix_time_from_system()*1000)
	root.add_child(shop)
	var decor = sim.decor
	sim.set_process(false)
	sim.weather="sun"
	sim._refresh_hud()
	await create_timer(0.7).timeout
	assert(shop.get_node("Yard/Platform").visible and not shop.get_node("Yard/ParasolSet").visible)
	assert(sim.furniture.size()==1 and sim.furniture[0].kind=="counter" and decor.gems==10)
	await capture("01_start")
	if "start-only" in OS.get_cmdline_user_args():
		quit()
		return
	sim._set_mode("edit")
	var layout = shop.layout
	layout.add_fixture("fridge")
	assert(sim.furniture.size()==1)
	layout.add_fixture("shelf")
	layout.add_fixture("shelf")
	assert(sim.furniture.size()==2)
	layout.cancel()
	assert(sim.furniture.size()==1)
	sim._set_mode("edit")
	layout.add_fixture("shelf")
	layout.confirm()
	sim.set_process(false)
	assert(sim._max_count("candy")==10 and sim._max_count("pen")==0)
	sim._toggle_order()
	sim.order_rows.pen.btn.pressed.emit()
	assert(decor.gems==5 and sim.pending.pen.free and sim.money==3000)
	Engine.time_scale=12.0
	while shop.delivery.busy: await process_frame
	Engine.time_scale=1.0
	assert(sim._stock_count("pen")==2 and sim.warehouse.pen==8)
	sim._toggle_order()
	sim._bottom_pick("건설")
	assert(decor.buttons.keys()==["shelf"])
	assert(decor.buttons.shelf.text=="재배치")
	decor.modal.hide()
	sim._menu_pick("상점")

	decor.purchase("ParasolSet")
	assert(decor.gems==5 and not decor.unlocked("ParasolSet"))
	decor.gems=130
	decor.refresh()
	await capture("diamond_shop")
	decor.open(false)
	await capture("construction_before")
	decor.open(true)
	for id in ["fridge","freezer","ParasolSet"]: decor.buttons[id].pressed.emit()
	assert(decor.gems==55 and not shop.get_node("Yard/ParasolSet").visible)
	decor.purchase("ParasolSet")
	assert(decor.gems==55)
	decor.open(false)
	assert(decor.buttons.keys()==["shelf","fridge","freezer","ParasolSet"])
	await capture("construction")
	decor.buttons.ParasolSet.pressed.emit()
	assert(shop.get_node("Yard/ParasolSet").visible)
	for item in decor.ITEMS: decor.purchase(item[0])
	assert(decor.gems==10)
	decor.open(false)
	for item in decor.ITEMS: decor.build(item[0])
	decor.buttons.fridge.pressed.emit()
	assert(sim.installed("fridge"))
	layout.cancel()
	assert(not sim.installed("fridge") and decor.unlocked("fridge"))
	sim._bottom_pick("건설")
	decor.buttons.fridge.pressed.emit()
	layout.add_fixture("freezer")
	assert(sim.installed("freezer"))
	layout.confirm()
	sim.set_process(false)
	assert(sim._max_count("drink")==0 and sim._max_count("icecream")==0)
	for id in ["drink","icecream"]: sim._order(id)
	assert(decor.gems==0 and sim._max_count("drink")==10 and sim._max_count("icecream")==10)
	sim._order("note")
	assert(not decor.unlocked("note") and sim.pending.size()==2)
	Engine.time_scale=12.0
	while shop.delivery.busy: await process_frame
	Engine.time_scale=1.0
	assert(sim._stock_count("drink")==10 and sim._stock_count("icecream")==10)
	decor.modal.hide()
	sim._toggle_drop()
	await create_timer(0.4).timeout
	await capture("07_menu")
	sim._toggle_drop()
	var before = sim._inside_count()
	var seats := []
	for kind in ["rabbit","bear","dog","gcat","penguin"]:
		sim._spawn_customer()
		var c = sim.customers.back()
		c.animal = kind
		c.item = {"price":1}
		c.state = "pay"
		c.cell = sim.DOOR
		c.path = []
		var balance = decor.gems
		sim._update_customer(c,0.01)
		assert(c.state=="exit" and decor.gems==balance)
		c.pos = Vector2(sim.DOOR)
		c.path = []
		sim._update_customer(c,0.01)
		if seats.size()==4:
			assert(c.state=="away")
			break
		assert(c.state=="to_seat")
		seats.append(c)
		for step in 2000:
			sim._update_customer(c,0.02)
			if c.state=="rest": break
		assert(c.state=="rest")
		c.animal=["rabbit","bear","dog","gcat"][c.seat]
		assert(decor.gems==balance)
		for step in 80: sim._update_customer(c,0.02)
		assert(decor.gems==balance+1)
	assert(sim._inside_count()==before)
	await create_timer(0.6).timeout
	await capture("03_shop")
	assert(decor.gems==4)
	sim._toggle_order()
	await capture("06_orders")
	sim._toggle_order()
	for view in [["ParasolSet","04_parasol"],["Platform","05_platform"]]:
		var point = shop.get_node("Yard/"+view[0]).position+Vector3.UP*2
		shop.focus_tap(shop.camera.unproject_position(point))
		assert(shop.close and shop.pan.x>11)
		await create_timer(1.15).timeout
		await capture(view[1])
		shop.focus_tap(Vector2.ZERO)
		assert(not shop.close)
		await create_timer(0.85).timeout
	shop.set_process(false)
	for c in seats:
		var alive := true
		for step in 3000:
			alive=sim._update_customer(c,0.02)
			if not alive: break
		assert(not alive and not c.has("seat"))
	var next = load("res://shop3d/shop.tscn").instantiate()
	next.sim.layout_path = sim.layout_path
	next.sim.decor_path = decor.save_path
	shop.free()
	root.add_child(next)
	next.sim._bottom_pick("건설")
	assert(next.sim.decor.buttons.size()==9 and next.sim.decor.built.has("ParasolSet"))
	next.sim.decor.modal.hide()
	assert(next.sim.decor.gems==4 and next.sim.furniture.size()==4)
	assert(next.sim._max_count("pen")==2 and next.sim._max_count("icecream")==10)
	next.sim.set_process(false)
	next.sim._toggle_order()
	var cash_before = next.sim.money
	next.sim.order_rows.candy.btn.pressed.emit()
	next.sim.order_rows.candy.buttons[10].pressed.emit()
	assert(next.sim.pending.has("candy") and next.sim.money==cash_before-500)
	next.sim._toggle_order()
	Engine.time_scale=8.0
	for frame in 1200:
		await process_frame
		if next.sim.pending.is_empty(): break
	Engine.time_scale=1.0
	assert(next.sim._stock_count("candy")==10 and next.sim.decor.gems==4)
	var initial = next.sim.money
	for i in 6000:
		next.sim._process(0.03)
		if next.sim.decor.gems>4 and next.sim.customers.any(func(c): return c.state=="rest"): break
	assert(next.sim.money>initial and next.sim.decor.gems>4)
	assert(next.sim.customers.any(func(c): return c.state=="rest"))
	print("DECOR OK")
	quit()
