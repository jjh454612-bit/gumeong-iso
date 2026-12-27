extends SceneTree
# 지하 1층: 층 버튼으로 내려가기, 차가 주차하고 나가기, 카센터 연구와 수입, 자리가 안 겹치는지. 창으로 띄우면 찍는다
func _initialize(): run.call_deferred()
func shoot(name: String):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/bus/under_%s.png" % name)
func run():
	var shot: bool = DisplayServer.get_name() != "headless"
	DirAccess.make_dir_recursive_absolute("res://.godot/bus")
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var tag := str(Time.get_ticks_usec())
	var sim = shop.sim
	sim.layout_path = "res://.godot/under_%s_layout.cfg" % tag
	sim.decor_path = "res://.godot/under_%s_decor.cfg" % tag
	var cfg := ConfigFile.new()
	for key in ["expanded","mart","large_mart"]: cfg.set_value("merchant",key,true)
	cfg.save(sim.decor_path)
	root.add_child(shop)
	sim.goals.daily.popped = true   # 일일보상 창이 먼저 뜨지 않게
	current_scene = shop
	for i in 5: await process_frame
	var lot = shop.front.underground
	var b = lot.basement
	var sw = shop.floor_switch
	assert(sw.panel.visible and sw.lowest() == 0 and not sw.down.disabled)
	sw.change(-1)
	assert(sim.current_floor == 0 and b.visible and sw.title.text == "지하")
	sw.change(-1)
	assert(sim.current_floor == 0 and b.fence and b.center == null)
	for i in 20: await process_frame
	if shot: await shoot("before")
	# 연구
	sim.decor.gems = 40
	sim.decor.open_research(1)
	assert(sim.decor.buttons.has("car_center"))
	if shot:
		for i in 6: await process_frame
		await shoot("research")
	sim.decor.purchase("car_center")
	assert(sim.decor.gems == 10 and sim.decor.labs.size() == 1)
	sim.decor.tick_research(61.0*Engine.time_scale)
	assert(b.opened() and sim.decor.price_of("car_center") == 30)
	sim.decor.modal.hide()
	for i in 3: await process_frame
	assert(b.center and b.mole)
	# 저장이 남는지
	var saved := ConfigFile.new()
	saved.load(sim.decor_path)
	assert(saved.get_value("owned","car_center",false))
	shop.set_process(false)
	sim.set_process(false)
	lot.set_process(false)
	b.set_process(false)
	shop.front.bus_line.set_process(false)
	shop.front.bus_line.coming = false
	sim.merchant.car.hide(); sim.investor.car.hide()   # 멈춰 둔 차가 길을 막지 않게
	seed(3)
	var money: int = sim.money
	var guests := []
	var paid := 0
	for k in 9:
		var g := Node3D.new()
		guests.append(g)
		lot.arrive(g)
		assert(lot.drivers.size() <= 7)
		for i in 700:
			lot._process(1.0/30)
			b._process(1.0/30)
			# 서 있는 차끼리, 움직이는 차와도 겹치지 않는지
			var boxes := []
			for c in b.cars:
				if c.has("node") and c.node.position.x < 27: boxes.append([c.node.position,c.node.rotation.y,c.spot])
			for p in boxes.size():
				for q in p: assert(not touch(boxes[p],boxes[q]),"%s %s" % [boxes[p],boxes[q]])
			if shot and i%6 == 0: shop._process(1.0/30)
			if shot and ((k == 2 and i in [150,260]) or (k == 0 and i == 560)): 
				for z in 12: shop._process(0.1); await process_frame
				await shoot("%d_%d" % [k,i])
	paid = (sim.money-money)/b.FEE
	print("고친 차 ",paid," 주차 ",b.cars.size())
	assert(paid >= 1 and sim.records.cur.sales >= b.FEE)
	assert(b.cars.size() == 7)
	var spots: Array = b.cars.map(func(c): return c.spot)
	for s in spots: assert(spots.count(s) == 1)
	if shot:
		for z in 12: shop._process(0.1); await process_frame
		await shoot("full")
	for g in guests: g.free()
	for d in lot.drivers:   # 처음 몇 장면 사이에 진짜 손님이 차로 왔으면 그 손님도 보낸다 (가게를 멈춰 둬서 혼자 못 떠난다)
		var real = d[0].get_ref()
		if real: print("진짜 손님"); real.free()
	for i in 9000:
		lot._process(1.0/30)
		b._process(1.0/30)
	print("남은 차 ",b.cars.map(func(c): return [c.get("state"),c.keys()])," 운전자 ",lot.drivers," 차 ",lot.car.visible," ",lot.get("state")," ",sim.contest.window.visible)
	assert(b.cars.is_empty() and lot.drivers.is_empty() and not lot.car.visible)
	shop.set_process(true)
	sw.change(1)
	assert(sim.current_floor == 1 and not b.visible and sim.furniture.all(func(f): return f.model.visible))
	for i in 10: await process_frame
	if shot: await shoot("back")
	sw.change(-1)
	sim._set_mode("edit")
	assert(sim.current_floor == 1 and not b.visible)
	print("BASEMENT OK")
	quit()
func touch(a: Array, c: Array) -> bool:
	# 차 = 앞뒤 원 세 개 (반지름 1.35)
	for i in [-1.75,0.0,1.75]:
		for j in [-1.75,0.0,1.75]:
			var p: Vector3 = a[0]+Vector3(i,0,0).rotated(Vector3.UP,a[1])
			var q: Vector3 = c[0]+Vector3(j,0,0).rotated(Vector3.UP,c[1])
			if Vector2(p.x-q.x,p.z-q.z).length() < 2.55: return true
	return false
