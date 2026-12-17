extends SceneTree

func _initialize():
	run.call_deferred()

func shot(id: String):
	await create_timer(0.45).timeout
	if DisplayServer.get_name()=="headless":
		print("CHECK ",id)
		for node in root.find_children("*","Label",true,false):
			if not node.is_visible_in_tree(): continue
			if node.name=="Amount":
				assert(node.get_parent().accessibility_name!="")
			if node.get_parent() is Button and node.position.x+node.size.x>node.get_parent().size.x+2:
				print("Overflow ",node.text," ",node.position," ",node.size)
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://outputs/storefront_"+id+".png")

func run():
	var opening = load("res://shop3d/opening.tscn").instantiate()
	root.add_child(opening)
	await shot("opening")
	opening.free()
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var sim = shop.sim
	var path := "res://.godot/storefront_%s" % Time.get_ticks_usec()
	sim.layout_path = path + "_layout.cfg"
	sim.decor_path = path + "_decor.cfg"
	root.add_child(shop)
	sim.money = 12500
	sim.decor.gems = 28
	sim.weather = "sun"
	sim.decor.refresh()
	sim._refresh_ui()
	await shot("hud")
	assert(sim.money_label.text=="12,500")
	assert(sim.gem_label.text=="28")
	shop.fly_reward(Vector2(3,3),sim.money_label,150,Color.WHITE)
	sim._toggle_drop()
	await shot("menu")
	sim._toggle_drop()
	for it in sim.ITEMS: sim.decor.owned[it.id] = true
	sim._toggle_order()
	await shot("order")
	sim._toggle_order()
	sim.decor.open_build_tab(0)
	await shot("build")
	sim.decor.open_research(1)
	await shot("research")
	sim.decor.modal.hide()
	sim.staff.open()
	await shot("staff")
	sim.staff.hide()
	sim._menu_pick("손님")
	await shot("guest")
	sim.regulars.hide()
	sim._menu_pick("기록")
	await shot("records")
	sim.records.hide()
	sim.merchant.open()
	await shot("merchant")
	sim.merchant.panel.hide()
	sim.decor.open_audio()
	await shot("audio")
	sim.decor.modal.hide()
	sim.money = 1234567890
	sim._refresh_money_label()
	await process_frame
	await process_frame
	assert(sim.money_label.text=="1,234,567,890")
	assert(sim.money_label.get_parent().size.x<=126)
	print("STOREFRONT OK")
	quit()
