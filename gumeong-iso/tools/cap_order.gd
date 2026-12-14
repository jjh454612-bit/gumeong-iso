extends SceneTree

func _initialize():
	run.call_deferred()

func delivered(shop):
	Engine.time_scale = 16.0
	while shop.delivery.busy: await process_frame
	Engine.time_scale = 1.0

func run():
	var scene = load("res://shop3d/shop.tscn")
	var shop = scene.instantiate()
	var sim = shop.sim
	var path = "res://.godot/order_%d" % int(Time.get_unix_time_from_system()*1000)
	sim.layout_path = path + "_layout.cfg"
	sim.decor_path = path + "_decor.cfg"
	root.add_child(shop)
	sim.set_process(false)
	sim._order("pen")
	assert(sim.pending.pen.free and sim.money == 3000 and sim.decor.gems == 5)
	await delivered(shop)
	assert(sim.warehouse.pen == 10 and sim._stock_count("pen") == 0)
	sim._set_mode("edit")
	shop.layout.add_fixture("shelf")
	shop.layout.confirm()
	sim.set_process(false)
	assert(sim.warehouse.pen == 8 and sim._stock_count("pen") == 2)
	sim._toggle_order()
	sim.order_rows.eraser.btn.pressed.emit()
	sim.order_rows.pen.hit.pressed.emit()
	assert(sim.selected_product == "pen" and not sim.pending.has("pen"))
	assert(sim.order_rows.pen.buttons[0].get_node("Quantity").text == "최대 21개")
	assert(sim.order_rows.pen.buttons[0].get_node("Price/Amount").text == "2,940")
	if DisplayServer.get_name() != "headless":
		await create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png("res://outputs/order.png") == OK)
	sim.order_rows.pen.buttons[20].pressed.emit()
	assert(sim.money == 200 and sim.pending.pen.amount == 20)
	sim._order("pen")
	assert(sim.selected_product == "")
	sim._order("candy")
	assert(sim.order_rows.candy.buttons[10].disabled)
	sim._place_order("candy",10)
	assert(sim.money == 200)
	sim._place_order("candy",0)
	assert(sim.money == 0 and sim.pending.candy.amount == 4)
	await delivered(shop)
	assert(sim.warehouse.pen == 28 and sim._stock_count("candy") == 4)
	assert(sim.warehouse.eraser == 8)
	var shelf = sim.furniture[1]
	sim._take_product({"shelf":shelf}, shelf.slots.find("pen"))
	assert(sim.warehouse.pen == 27 and sim._stock_count("pen") == 2)
	sim.money = 1400
	sim._order("pen")
	sim._place_order("pen",10)
	assert(sim.money == 0 and sim.pending.pen.amount == 10)
	shop.free()
	var restored = scene.instantiate()
	restored.sim.layout_path = path + "_layout.cfg"
	restored.sim.decor_path = path + "_decor.cfg"
	root.add_child(restored)
	restored.sim.set_process(false)
	assert(restored.sim.money == 0)
	assert(restored.sim.pending.pen.remaining == 10 and not restored.sim.pending.pen.free)
	await process_frame
	await delivered(restored)
	assert(restored.sim.warehouse.pen == 37 and restored.sim._stock_count("pen") == 2)
	print("ORDERS OK")
	quit()
