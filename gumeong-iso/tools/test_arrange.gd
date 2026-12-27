extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var sim = shop.sim
	var path = "res://.godot/arrange_%d" % Time.get_ticks_usec()
	sim.layout_path = path + "_layout.cfg"
	sim.decor_path = path + "_decor.cfg"
	root.add_child(shop)
	shop.delivery.prep_time = 0.0  # 시험은 배송 준비 시간 없이
	sim._menu_pick("배치")
	assert(sim.edit_mode and shop.layout.back_button.visible and not shop.layout.panel.visible)
	shop.layout.back_button.pressed.emit()
	assert(not sim.edit_mode)
	sim.merchant.permit = true
	sim.decor.owned = {"fridge":true,"freezer":true}
	sim.money = 150000
	sim.decor.gems = 30
	# 확장권을 산 뒤 공사비는 연구 창에서 표시한다.
	sim.decor.open_research()
	assert(sim.decor.buttons.permit.get_node("Price/Amount").text == sim._comma(sim.merchant.build_cost()))
	sim.decor.modal.hide()
	for kind in ["counter","fridge","freezer","shelf"]:
		sim._bottom_pick("건설")
		var buttons = sim.decor.buttons
		assert(buttons[kind].get_node("Price/Amount").text == sim._comma(sim.cost_of(kind)))
		var before = sim.money
		buttons[kind].pressed.emit()
		assert(shop.layout.selected.kind == kind)
		shop.layout.confirm()
		assert(not sim.edit_mode and sim.money == before - sim.cost_of(kind))
	assert(sim.staff.desks().size() == 2)
	sim._toggle_order()
	sim._order("candy")
	await process_frame
	await process_frame
	var pick = sim.order_rows.candy.buttons[10]
	assert(pick.get_node("Price/Amount").text == "500")
	# 버튼이 둘이라 한 줄: 글씨와 값을 합친 덩어리가 양옆 가운데 (대표님 2026-12-25)
	var price = pick.get_node("Price")
	assert(absf(pick.get_node("Quantity").position.x-(pick.size.x-price.position.x-price.size.x)) <= 1.0)
	print("ARRANGE PASS")
	quit()
