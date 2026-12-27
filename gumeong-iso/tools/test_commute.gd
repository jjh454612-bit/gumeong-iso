extends "res://tools/test_town.gd"

func check_buttons(upper: Button, lower: Button):
	var a := upper.get_global_rect()
	var b := lower.get_global_rect()
	assert(a.size == Vector2(88,82) and a.end.x == b.end.x and a.end.y+4 == b.position.y)

func check_beds():
	var scene = town.Commute.new(town)
	var home = town.home
	var count := 0
	for id in Goods.GOODS:
		if not (id.begins_with("bed_") or id in ["sunbed","bedding"]): continue
		var local: Transform3D
		for turn in 4:
			var bed: Dictionary = home.add(id,1.5,-1.5,turn)
			assert(scene.bed_at(home).id == id)
			scene.lie_down(home,bed)
			var pose: Transform3D = Transform3D(bed.node.basis.orthonormalized(),bed.node.position).affine_inverse()*home.hero.transform
			if turn == 0: local = pose
			assert(pose.is_equal_approx(local))
			assert(pose.basis.y.dot(Vector3.LEFT if id == "bedding" else Vector3.FORWARD) > 0.85)
			assert(pose.origin.y > 0 and pose.origin.y < Goods.GOODS[id].size.y)
			home.remove(bed)
			count += 1
	assert(count == 32)
	var beds := []
	for id in ["bed_single","bed_round","bed_king","bedding"]: beds.append(home.add(id,0,0,0))
	assert(scene.bed_at(home).id == "bed_round")
	for bed in beds: home.remove(bed)
	print("POSES ",count)

func night(stage: int, mode: String, id: String):
	var m = sim.merchant
	m.expanded = stage >= 1
	m.mart = stage >= 2
	m.large_mart = stage >= 3
	m.apply_size(sim)
	m.resize(float(stage))
	sim._rebuild_nav()
	sim.day_t = 90.0
	sim.decor.labs = [{"id":"note","left":45.0,"total":60.0}]
	town.state.rooms["0"] = [[id,0.0,0.0,stage]] if id else []
	town.state.box = ["bedding"] if not id else []
	var saved: Dictionary = town.state.duplicate(true)
	await process_frame
	assert(town.off_button.visible)
	check_buttons(town.off_button,sim.build_button)
	if shop.floor_switch.panel.visible:
		assert(not shop.floor_switch.panel.get_global_rect().intersects(town.off_button.get_global_rect()))
	town.off_button.pressed.emit()
	town.ask_box.find_child("퇴근하기",true,false).pressed.emit()
	await moved()
	assert(town.state.off)
	var work: Button = town.guide._named(town.home_hud,"출근하기")
	check_buttons(work,town.guide._named(town.home_hud,"가구"))
	var before: float = sim.day_t
	var money: int = sim.money
	var left: float = sim.decor.labs[0].left
	work.pressed.emit()
	var scene = town.commute
	assert(scene and not scene.skip and not town.home_hud.visible)
	assert(town.home.pack() == saved.rooms["0"] and town.state.box == saved.box)
	assert(town.home.hero.basis.y.y < 0.6)
	town.go_shop()
	var sleep_frames := 0
	while town.at_home():
		sleep_frames += 1
		assert(sim.day_t == before)
		await process_frame
	assert(town.night_clock.visible and scene.skip.visible)
	var walked := 0
	var black := 0
	var saw_seven := false
	var start := 0
	var frozen := []
	while town.moving:
		if town.night_clock.visible:
			black += 1
			if town.night_clock.text == "07:00": saw_seven = true
		if scene.walking:
			walked += 1
			assert(not shop.can_process() and not sim.hud_root.is_visible_in_tree())
			assert(sim.hour() == 9.0 and scene.skip.visible)
			var guests: Array = sim.customers.map(func(c): return c.pos)
			if walked == 1:
				frozen = guests
				var path: PackedVector3Array = scene.route()
				assert(path[3] == shop.cell_position(sim.DOOR))
				assert(path[-1] == shop.cell_position(sim._owner_cell()))
			assert(guests == frozen)
		if not start and ((mode == "night" and black == 4) or (mode == "walk" and walked == 17)):
			start = Time.get_ticks_msec()
			for i in 4:
				for down in [true,false]:
					var event := InputEventMouseButton.new()
					event.button_index = MOUSE_BUTTON_LEFT
					event.pressed = down
					event.position = scene.skip.get_global_rect().get_center()
					event.global_position = event.position
					root.push_input(event,true)
			assert(scene.skipped)
		await process_frame
	if start: print("SKIP ms ",Time.get_ticks_msec()-start)
	if mode == "night": assert(start and walked == 0)
	else: assert(saw_seven and walked > 0)
	if mode == "walk": assert(start and walked < 22)
	assert(not sim.closed and not town.commute and not town.state.off and not town.at_home())
	print("DAY ",sim.day_t," money ",money," ",sim.money," lab ",sim.decor.labs[0].left)
	assert(sim.day_t == 120.0 and sim.money == money and Engine.time_scale == 1.0)
	assert(town.state.box == saved.box and town.state.rooms == saved.rooms)
	assert(shop.can_process() and shop.camera.current and sim.hud_root.is_visible_in_tree())
	assert(absf(sim.decor.labs[0].left-(left-120.0+before)) < 0.001)
	await process_frame
	assert(not town.has_node("Skip") and not town.night_clock.visible)
	print("STAGE ",stage," ",mode," FRAMES ",sleep_frames," ",black," ",walked)

func compare_night(skip_it: bool) -> Array:
	seed(171)
	await enter("res://.godot/commute_order_%d_" % Time.get_ticks_usec())
	var shelf = sim.make_fixture("shelf")
	shelf.cell = Vector2i(2,2)
	sim.furniture.append(shelf)
	shop.build_fixture(shelf)
	sim._rebuild_nav()
	sim.day_t = 73.0
	sim.money = 100000
	sim.selected_product = "candy"
	sim._place_order("candy",10)
	assert(sim.pending.has("candy"))
	sim.merchant.remaining = 100.0
	sim.merchant.scaffold()
	sim.decor.labs = [{"id":"note","left":65.0,"total":80.0}]
	town.state.box = ["bedding"]
	town.go_home()
	town.ask_box.find_child("퇴근하기",true,false).pressed.emit()
	await moved()
	town.go_shop()
	while town.at_home(): await process_frame
	if skip_it: town.commute.skip.pressed.emit()
	await moved()
	var result := [sim.year,sim.month,sim.day_t,sim.money,sim._stock_count("candy"),sim.pending.get("candy",{}).get("remaining",0),sim.merchant.remaining,sim.decor.labs[0].left]
	print("ORDER ",result)
	assert(result[4]+result[5] == 10 and result[4] > 0)
	return result

func check_build():
	await enter("res://.godot/commute_build_%d_" % Time.get_ticks_usec())
	sim.day_t = 220.0
	sim.month = 12
	var year: int = sim.year
	sim.merchant.remaining = 12.0
	sim.merchant.scaffold()
	town._travel(town._enter_home)
	await moved()
	town.go_shop()
	while not town.night_clock.visible: await process_frame
	town.commute.skip.pressed.emit()
	await moved()
	assert(sim.year == year+1 and sim.month == 1 and sim.day_t == 0.0)
	assert(sim.merchant.remaining == 0.0 and shop.front.installed_stage == 1)

func check_interrupt():
	await enter("res://.godot/commute_interrupt_%d_" % Time.get_ticks_usec())
	sim.day_t = 88.0
	town._travel(town._enter_home)
	await moved()
	town.go_shop()
	while not town.night_clock.visible: await process_frame
	for i in 5: await process_frame
	shop.tutorial.enabled = true
	assert(town.thank("fennec") == "bedding")
	assert(town.waiting_home())
	while town.moving:
		assert(not town.commute.walking)
		await process_frame
	assert(town.waiting_home() and not sim.closed and shop.can_process())
	assert(not town.night_clock.visible and not town.has_node("Skip"))

func check_dept():
	await enter("res://.godot/commute_dept_%d_" % Time.get_ticks_usec())
	town.books.data.floors = 1
	town.state.box = ["bedding"]
	sim.day_t = 100.0
	town._travel(town._enter_home)
	await moved()
	town.go_dept()
	assert(town.home_hud.visible)
	var dawn := false
	while town.moving:
		assert(not town.commute.walking and not town.commute.skip)
		if town.night_clock.visible and town.night_clock.text == "07:00": dawn = true
		await process_frame
	assert(dawn and town.dept and not town.at_home() and sim.hour() == 9.0)

func run():
	await enter("res://.godot/commute_%d_" % Time.get_ticks_usec())
	var shelf = sim.make_fixture("shelf")
	shelf.cell = Vector2i(2,2)
	sim.furniture.append(shelf)
	shop.build_fixture(shelf)
	sim._rebuild_nav()
	sim.day_t = 20.0
	town.go_home()
	await moved()
	check_beds()
	town.go_shop()
	assert(not town.commute)
	await moved()
	assert(sim.day_t < 23.0 and not town.at_home())
	await night(0,"night","bed_single")
	await night(0,"full","bed_single")
	await night(1,"walk","bedding")
	await night(2,"full","")
	await night(3,"full","bed_king")
	var normal := await compare_night(false)
	var fast := await compare_night(true)
	assert(normal == fast)
	await check_build()
	await check_interrupt()
	await check_dept()
	print("COMMUTE OK")
	quit()
