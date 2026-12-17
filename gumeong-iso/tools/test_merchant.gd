extends SceneTree

var shop
var sim
var d
var m
var prefix := "res://.godot/merchant_%s_" % Time.get_ticks_usec()
var render := DisplayServer.get_name()!="headless"

func _initialize():
	run.call_deferred()

func enter():
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.layout_path = prefix+"layout.cfg"
	sim.decor_path = prefix+"decor.cfg"
	if not FileAccess.file_exists(sim.decor_path): sim.month = 3  # 0년 1월 시작 → 장사꾼 오는 3월로
	root.add_child(shop)
	shop.delivery.prep_time = 0.0  # 시험은 배송 준비 시간 없이
	sim.set_process(false)
	d = sim.decor
	for id in sim.STORE_FIXTURES: d.owned[id] = true  # 연구 끝난 것으로
	m = sim.merchant
	sim.weather = "sun"

func capture(path: String):
	if not render: return
	for i in 6: await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png("res://"+path+".png")
	return image

func run():
	seed(314)
	enter()
	sim.money = 10000
	# 배속은 설정 창으로 옮김
	for kind in ["shelf","shelf","fridge","freezer"]:
		d.owned[kind] = true
		sim._set_mode("edit")
		shop.layout.add_fixture(kind)
		shop.layout.confirm()
	assert(sim.furniture.size()==5)
	sim.members.cat = true
	for id in ["candy","note","pen","snack","drink","icecream"]:
		d.owned[id] = true
		var unplaced: int = sim._put_stock(id,16)
		assert(unplaced==0)
	sim.money = 99999
	d.gems = 29
	sim._refresh_ui()
	d.refresh()
	sim._tick_calendar(6)
	assert(m.trading and m.car.visible)
	if render:
		shop.close = true
		shop.pan = Vector3(6.62,-1.5,17.5)
		shop.orbit_distance = 18.3
		shop.orbit_pitch = 28
		shop.orbit_yaw = 33
		shop.frame_shop()
		shop._process(2)
		await capture("outputs/merchant")
	shop.focus_tap(shop.camera.unproject_position(m.eagle.position+Vector3.UP*1.65))
	assert(m.panel.visible and m.prices.size()==3)
	d.gems = 100
	var original: Array = sim.furniture.map(func(f): return f.model)
	# 확장권은 가구 없이도 산다. 가구 3개는 착공 때 체크리스트 (대표님 2026-12-18)
	assert(m.eligible() and not m.fixtures_ready())
	for id in ["cvs_counter","cvs_shelf","cvs_fridge"]:
		assert(not m.fixtures_ready())
		d.open_build_tab(0)
		d.buttons[id].pressed.emit()
		assert(shop.layout.selected.kind==id)
		shop.layout.cancel()
		assert(not sim.installed(id))
		d.open_build_tab(0)
		d.buttons[id].pressed.emit()
		shop.layout.confirm()
		assert(sim.installed(id))
	assert(sim.money==86999 and m.eligible() and m.fixtures_ready())
	assert(sim.staff.desks().size()==2)
	for i in original.size(): assert(sim.furniture[i].model==original[i])
	assert(sim.furniture[-2].markers.size()==40 and sim.furniture[-1].goods.size()==20)
	sim.money = 100000
	sim._refresh_ui()
	m.refresh()
	assert(m.prices.size()==4)
	await capture(".godot/merchant_menu")
	var goods: String = m.offers.keys()[0]
	var kind: String = m.offers.keys()[1]
	for id in [goods,kind,"ticket","permit"]:
		m.prices[id].pressed.emit()
	assert(m.permit and m.tickets==1 and not m.expanded and m.remaining==0)
	assert(sim.money==100000 and d.unlocked(goods) and d.unlocked(kind))
	var balance: int = d.gems
	shop.free()
	enter()
	assert(m.permit and m.tickets==1 and d.unlocked(goods) and d.unlocked(kind))
	assert(sim.STORE_FIXTURES.keys().all(sim.installed))
	sim._toggle_order()
	assert(sim.order_rows[goods].card.visible)
	sim._toggle_order()
	d.open_build_tab(0)
	assert(d.buttons.has(kind))
	await capture(".godot/permit")
	d.modal.hide()
	shop.orbit_yaw=30
	shop._process(2)
	var before = await capture(".godot/expand_before")
	d.open_research(0)   # 착공은 연구 창 맨 위 "편의점 확장 공사" (대표님 2026-12-18)
	d.buttons.permit.pressed.emit()
	assert(sim.money==100000-m.BUILD_COST and d.gems==balance and not m.permit and m.remaining==480)
	sim._tick_calendar(234)
	assert(not m.car.visible and not m.trading)
	sim._tick_calendar(6)
	assert(not m.car.visible and m.works.visible)
	await capture(".godot/works")
	d.save()
	shop.free()
	enter()
	assert(m.remaining==240 and m.works.visible)
	assert(is_equal_approx(shop.get_node("Yard/Platform").position.x,13.35+shop.CELL))
	assert(is_equal_approx(shop.post.mailbox.global_position.x,12.8+shop.CELL))
	assert(shop.front.right_short.visible and not shop.front.right_long.visible)
	sim._tick_calendar(239.99)
	assert(not m.expanded)
	assert(not shop.front.sliding_left and shop.get_node("Store/Floor").visible)
	sim._tick_calendar(.02)
	sim.weather = "sun"
	assert(m.expanded and not m.works.visible and sim.in_room(Vector2i(3,-2)))
	assert(sim.COLS == 8 and sim.first_row == -2 and sim.ROWS == 7)
	assert(sim._stock_count("candy")==16 and sim.furniture.size()==8 and sim.members.has("cat"))
	if render:
		shop.orbit_yaw=30
		await create_timer(2).timeout
		shop._process(2)
		var after = await capture(".godot/expand_after")
		var size: Vector2i = after.get_size()
		var pair := Image.create_empty(size.x*2,size.y,false,after.get_format())
		for i in 2: pair.blit_rect([before,after][i],Rect2i(Vector2i.ZERO,size),Vector2i(i*size.x,0))
		pair.save_png("res://outputs/expand.png")
	else:
		await create_timer(2).timeout
	assert(shop.front.sliding_left and not shop.get_node("Store/Floor").visible)
	d.open_build_tab(0)
	for id in m.FURNITURE:
		assert(d.buttons.has(id))
		var f: Dictionary = sim.make_fixture(id)
		shop.build_fixture(f)
		assert(f.storage in sim.AUTO_STORAGE or f.markers.size()>=f.slots.size())  # 잡지·우산은 모델에 이미 꽂혀 있음
		if f.storage=="shelf": sim._set_section(f,0,goods)
		f.model.queue_free()
	await capture(".godot/expanded_build")
	d.modal.hide()
	sim.money=4000
	d.build("shelf_metal")
	shop.layout.check(Vector2i(3,-2))
	shop.layout.commit()
	shop.layout.confirm()
	shop.free()
	enter()
	assert(not shop.front.right_long.visible and not shop.front.right_short.visible)
	assert(shop.front.rise.has_node("통유리와간판") and shop.front.rise.has_node("오른벽"))
	assert(shop.front.sliding_left.is_visible_in_tree() and not shop.front.leaf.visible)
	assert(shop.weather_fx.lighting.interior.is_visible_in_tree())
	shop.front.hold = 1.0
	shop.front._process(0.4)
	assert(shop.front.sliding_left.position.x < -1.6 and shop.front.sliding_right.position.x > 1.6)
	shop.front._process(1.0)
	assert(is_zero_approx(shop.front.sliding_left.position.x) and is_zero_approx(shop.front.sliding_right.position.x))
	assert(is_equal_approx(shop.get_node("Yard/Tree_001").position.x,14.48+shop.CELL))
	assert(m.expanded and sim.furniture.back().cell==Vector2i(3,-2))
	assert(not sim._path(sim.DOOR,Vector2i(3,-1)).is_empty())
	for i in 10: sim._tick_calendar(240)
	assert(m.visit==1 and sim.month==3 and m.offers.ticket>=3)
	print("MERCHANT TEST PASS")
	quit()
