extends SceneTree

var prefix := "res://.godot/test_mart_%s_" % Time.get_ticks_usec()
var shop
var sim
var m
var d
var cells := [[Vector2i(1,6),1], [Vector2i(0,0),0], [Vector2i(0,2),0]]

func _initialize():
	run.call_deferred()

func enter():
	if shop: shop.free()
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.layout_path = prefix+"layout.cfg"
	sim.decor_path = prefix+"decor.cfg"
	root.add_child(shop)
	sim.set_process(false)
	m = sim.merchant
	d = sim.decor
	for i in 6: await process_frame

func check_mart():
	assert(m.expanded and m.mart and not m.permit and m.remaining == 0)
	assert(sim.COLS == 9 and sim.first_row == -4 and sim.ROWS == 7)
	assert(sim.in_room(Vector2i(8,-4)) and not sim.in_room(Vector2i(9,-4)))
	assert(not sim._path(sim.DOOR,Vector2i(8,-4)).is_empty())
	assert(shop.front.building.scene_file_path == "res://shop3d/models/store/중형마트.glb")
	assert(shop.front.rise.has_node("정면") and not shop.front.rise.has_node("ConvenienceExterior"))
	assert(sim.snapshot() == cells)
	assert(shop.get_node("Yard/Platform").position.x > 20.0 and shop.post.mailbox.global_position.x > 20.0)
	var paving = shop.front.building.get_node("보도와주차장")
	var walk = shop.front.sidewalk.paving
	assert(is_equal_approx(paving.global_position.y - 0.0905, walk.get_aabb().end.y))
	assert(is_zero_approx(walk.get_aabb().size.y))
	for id in ["실내바닥","외벽"]:
		var part = shop.front.building.get_node(id)
		assert(part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		assert(part.get_active_material(0).disable_receive_shadows)
	shop.layout.reset_selection()
	assert(shop.layout.grid.filter(func(tile): return tile.visible).size() == 99)

func run():
	# 기존 편의점 저장에서 시작한다.
	var cfg := ConfigFile.new()
	cfg.set_value("merchant","expanded",true)
	cfg.set_value("calendar","month",load("res://shop3d/merchant.gd").VISIT_MONTH)
	assert(cfg.save(prefix+"decor.cfg") == OK)
	cfg.clear()
	cfg.set_value("shop","cells",cells)
	cfg.set_value("shop","kinds",["counter","shelf","cvs_shelf"])
	assert(cfg.save(prefix+"layout.cfg") == OK)
	await enter()
	sim._tick_calendar(6)
	assert(m.trading and not m.fixtures_ready() and sim.COLS == 8)
	d.gems = 149
	m.open()
	assert(m.prices.permit.disabled)
	d.gems = 150
	m.refresh()
	assert(m.prices.permit.get_meta("title") == "중형마트 확장권")
	m.prices.permit.pressed.emit()
	assert(d.gems == 0 and m.permit and not m.prices.has("permit"))
	await enter()
	assert(m.permit and not m.mart and d.gems == 0)
	sim.money = m.MART_BUILD_COST-1
	d.open_research()
	assert(d.buttons.keys()[0] == "permit" and d.buttons.permit.disabled)
	assert(d.buttons.permit.get_node("Price/Amount").text == sim._comma(m.MART_BUILD_COST))
	sim.money = m.MART_BUILD_COST
	d.refresh()
	assert(not d.buttons.permit.disabled)
	d.buttons.permit.pressed.emit()
	assert(sim.money == 0 and not m.permit and m.remaining == 4*sim.DAY_LEN)
	sim._tick_calendar(sim.DAY_LEN)
	assert(d.save())
	await enter()
	assert(m.remaining == 3*sim.DAY_LEN and m.works.visible and not m.mart)
	assert(sim.COLS == 8 and sim.first_row == -1)
	assert(sim.snapshot() == cells)
	sim._spawn_customer()
	var guest = sim.customers.back()
	guest.pos = Vector2(3,3)
	shop._process(0.1)
	var models = sim.furniture.map(func(f): return f.model)
	models.append_array([shop.clerk, shop.actors[guest.node.get_instance_id()]])
	var positions = models.map(func(node): return node.global_position)
	sim._tick_calendar(sim.DAY_LEN)
	sim._tick_calendar(sim.DAY_LEN)
	sim._tick_calendar(sim.DAY_LEN-1)
	d.open_research()
	assert(d.buttons.permit.text == "공사 중" and not m.mart)
	sim._tick_calendar(1)
	assert(not m.works.visible and not d.buttons.has("permit"))
	await create_timer(2).timeout
	assert(shop.front.wanted_up and not shop.front.rise.visible)
	d.modal.hide()
	await create_timer(0.8).timeout
	assert(shop.front.rise.visible and is_zero_approx(shop.front.rise.position.y))
	for id in ["정면", "구멍마트", "아치차양", "오른벽"]:
		assert(shop.front.rise.get_node(id).is_visible_in_tree())
	assert(shop.front.rise.get_node("아치차양").get_aabb().position.x > -5.0)
	assert(not shop.front.building.has_node("쇼핑카트") and not shop.front.building.has_node("청과진열대"))
	shop.front._place(false)
	assert(shop.front.sliding_left.is_visible_in_tree() and shop.front.sliding_right.is_visible_in_tree())
	assert(not shop.front.rise.get_node("오른벽").is_visible_in_tree())
	shop.front._place(true)
	for i in models.size():
		assert(models[i].is_visible_in_tree() and models[i].global_position.is_equal_approx(positions[i]))
	check_mart()
	await enter()
	check_mart()
	sim.month = m.VISIT_MONTH
	assert(m.eligible() and m.permit_price()==200 and m.duration()==6*sim.DAY_LEN)
	sim.month = 2
	assert(m.eligible())   # 부르면 언제든 확장권을 판다 (대표님 2026-12-22)
	sim.month = m.VISIT_MONTH
	sim.day_t = 10
	m.pose(0)
	d.gems = 199
	m.open()
	assert(m.prices.permit.disabled)
	d.gems = 200
	m.refresh()
	assert(m.prices.permit.get_meta("title") == "대형마트 확장권")
	m.prices.permit.pressed.emit()
	assert(m.permit and d.gems == 0 and not m.prices.has("permit"))
	await enter()
	assert(m.permit and m.mart and not m.large_mart)
	sim.money = 1499999
	d.open_research()
	assert(d.buttons.permit.disabled)
	assert(d.buttons.permit.get_node("Price/Amount").text == "1,500,000")
	sim.money += 1
	d.refresh()
	d.buttons.permit.pressed.emit()
	assert(sim.money == 0 and not m.permit and m.remaining == 6*sim.DAY_LEN)
	sim._tick_calendar(sim.DAY_LEN)
	assert(d.save())
	await enter()
	assert(m.remaining == 5*sim.DAY_LEN and m.works.visible)
	assert(m.stage()==2 and sim.snapshot()==cells)
	for i in 4: sim._tick_calendar(sim.DAY_LEN)
	sim._tick_calendar(sim.DAY_LEN-1)
	d.open_research()
	assert(d.buttons.permit.text == "공사 중" and not m.large_mart)
	sim._tick_calendar(1)
	assert(not m.works.visible and not d.buttons.has("permit"))
	await create_timer(2).timeout
	check_large_mart()
	sim.furniture[2].cell = Vector2i(9,-6)
	assert(sim.validate()=="" and sim.save_layout())
	await enter()
	check_large_mart()
	assert(sim.furniture[2].cell==Vector2i(9,-6))
	var lot = shop.front.underground
	lot.set_process(false)
	shop.front.bus_line.set_process(false)
	shop.front.bus_line.coming = false
	sim._spawn_customer()
	assert(lot.car.visible and lot.arriving)
	for i in 240: lot._process(0.02)
	assert(lot.car.position.y < -1 and lot.car.position.x > lot.CENTER)
	for i in 240: lot._process(0.02)
	assert(not lot.car.visible)
	sim.customers.pop_back().node.queue_free()
	await process_frame
	# 지하에서 차를 빼 올라오기까지 기다린다
	for i in 3000:
		lot._process(0.02)
		if lot.car.visible: break
	assert(lot.car.visible and not lot.arriving and lot.car.position.x < lot.CENTER)
	for i in 500: lot._process(0.02)
	assert(not lot.car.visible and lot.drivers.is_empty())
	m.department_open = true   # 백화점은 게임에서는 잠겨 있다
	sim.month = m.VISIT_MONTH
	var owl = sim.investor
	owl.visit = owl.month_id()-1
	owl.depart_at = owl.READY_AT+sim.DAY_LEN
	for i in 400:
		sim.day_t = i*0.1
		owl.tick(0.1)
		m.pose(0.1)
		assert(not (m.car.visible and owl.car.visible))
	assert(m.trading and m.eligible() and m.next_store()=="백화점" and m.permit_price()==600)
	assert(is_equal_approx(m.car.rotation.y,PI/2) and is_equal_approx(m.car.position.z,preload("res://shop3d/mart_parking.gd").STOP))  # 지상 주차 칸에 앞뒤로 댐 (2026-12-22)
	print("MART TEST PASS 9x11 -> 10x13")
	quit()

func check_large_mart():
	assert(m.mart and m.expanded and m.large_mart and m.stage()==3)
	assert(sim.COLS==10 and sim.first_row==-6 and sim.ROWS==7)
	assert(sim.in_room(Vector2i(9,-6)) and not sim.in_room(Vector2i(10,-6)))
	assert(not sim.in_room(Vector2i(9,-7)))
	assert(shop.front.installed_stage == 3)
	assert(shop.front.rise.get_node("정면과오른벽").position.is_equal_approx(Vector3(0,shop.front.LIFT,10.8)))   # 문턱이 인도와 깜빡이지 않게 살짝 띄움
	assert(not shop.front.rise.has_node("구멍마트"))
	var store = shop.front.building
	for upper in ["2층","3층"]: assert(not store.get_node(upper).visible)
	assert(store.get_node("지붕 장식").visible==shop.front.shown_up)
	var floor_node = store.get_node("1층/실내바닥")
	var box: AABB = floor_node.global_transform * floor_node.get_aabb()
	assert(is_equal_approx(box.size.x,10*shop.CELL) and is_equal_approx(box.size.z,13*shop.CELL))
	assert(is_equal_approx(box.position.x,-10.8) and is_equal_approx(box.end.z,10.8))
	assert(floor_node.is_visible_in_tree() and floor_node.get_active_material(0).disable_receive_shadows)
	assert(not store.get_node("1층/보도와주차장").visible)
	var ramp = store.get_node("1층/지하주차장")
	var walk = shop.front.sidewalk.paving
	assert(is_equal_approx(ramp.global_position.y - 0.115, walk.get_aabb().end.y))
	var surface_lot = walk.get_child(0).get_child(0)
	assert(is_equal_approx(walk.get_aabb().end.z, (surface_lot.global_transform*surface_lot.get_aabb()).end.z))
	assert(shop.front.sliding_left.is_visible_in_tree())
	shop.layout.reset_selection()
	var grid := {}
	for tile in shop.layout.grid:
		if tile.visible: grid[tile.get_meta("cell")] = true
	assert(grid.size()==130 and grid.has(Vector2i(9,-6)))
	print("GRID ",grid.size()," FLOOR ",box)
