extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://shop3d/shop.tscn")
	var prefix := "res://.godot/test_levels_%d_" % Time.get_ticks_usec()
	var shop = scene.instantiate()
	var sim = shop.sim
	sim.layout_path = prefix+"layout.cfg"
	sim.decor_path = prefix+"decor.cfg"
	root.add_child(shop)
	shop.delivery.prep_time = 0.0  # 시험은 배송 준비 시간 없이
	sim.set_process(false)
	var original = sim.furniture.duplicate()
	assert(is_equal_approx(sim._charm_bonus(),0.05*sim._charm_ratio()))
	for i in 101:
		sim.furniture.append({"kind":"fridge"})  # 셈만 보고 바로 되돌림
		var score = sim.staff.attraction()
		for expanded in [false,true]:
			sim.merchant.expanded = expanded
			assert(is_equal_approx(sim._charm_bonus(),0.05*clampf(score / (200.0 if expanded else 100.0),0.0,1.0)))
	sim.merchant.expanded = false
	sim.furniture = original
	var pen = sim._item("pen")
	for i in 5:
		sim.units_sold.pen = [50,150,400,1000,2500][i]
		assert(sim.product_level("pen")==i+1)
		var before = sim.money
		sim._complete_sale(pen,Vector2.ZERO)
		assert(sim.money-before==350+35*i)
		assert(sim.product_level("pen")==i+2 and sim.sale_price(pen)==385+35*i)
		assert(pen.cost==140 and sim.product_level("candy")==1)
	sim._complete_sale(pen,Vector2.ZERO)
	assert(sim.sale_price(pen)==525 and sim.decor.save())
	shop.free()
	shop = scene.instantiate()
	sim = shop.sim
	sim.layout_path = prefix+"layout.cfg"
	sim.decor_path = prefix+"decor.cfg"
	root.add_child(shop)
	assert(sim.units_sold.pen==2502 and sim.sale_price(pen)==525)
	shop.free()
	print("LEVELS OK")
	if DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().size():
		for suffix in ["decor.cfg","layout.cfg"]:
			assert(DirAccess.copy_absolute(OS.get_cmdline_user_args()[0]+suffix,prefix+suffix)==OK)
		shop = scene.instantiate()
		sim = shop.sim
		sim.layout_path = prefix+"layout.cfg"
		sim.decor_path = prefix+"decor.cfg"
		root.add_child(shop)
		sim.set_process(false)
		sim._toggle_order()
		for it in sim.ITEMS:
			var row = sim.order_rows[it.id]
			assert(row.sale.get_node("Amount").text == sim._comma(sim.sale_price(it)))
		await create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png("res://outputs/levels.png")==OK)
		print("CAPTURE OK")
	quit()
