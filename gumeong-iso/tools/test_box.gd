extends SceneTree

var shop
var sim
var stocker
var path := "res://.godot/box_%s"%Time.get_ticks_usec()

func _initialize():
	run.call_deferred()

func create_shop():
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.layout_path = path+"_layout.cfg"
	sim.decor_path = path+"_decor.cfg"
	root.add_child(shop)
	shop.delivery.prep_time = 0.0  # 시험은 배송 준비 시간 없이
	sim.set_process(false)
	sim.weather = "sun"
	sim.day_t = 48
	sim._tick_calendar(0)
	shop.weather_fx._process(0.1)
	stocker = shop.delivery.stocker

func run():
	create_shop()
	for cell in [Vector2i(5,4),Vector2i(4,2)]:
		var shelf = sim.make_fixture("shelf")
		shelf.cell = cell
		sim.furniture.append(shelf)
		shop.build_fixture(shelf)
	assert(sim.validate()=="")
	assert(sim.save_layout())
	for key in ["candy","pen","snack"]:
		sim.decor.owned[key] = true
		sim.pending[key] = {"amount":10,"remaining":10,"free":false,"time":0}
	sim._send_truck()
	Engine.time_scale = 12
	while stocker.boxes.is_empty(): await process_frame
	assert(stocker.boxes.size()==3 and sim._stock_count("snack")==0)
	assert(shop.courier.position.z>12)
	stocker.set_process(false)
	Engine.time_scale = 1
	for step in 600:
		stocker._process(0.025)
		if stocker.phase=="carry" and shop.clerk.position.x>1.4: break
	assert(stocker.phase=="carry")
	if DisplayServer.get_name()!="headless":
		shop.close = true
		shop.pan = Vector3(2.3,-1.5,9.3)
		shop.orbit_yaw = 132
		shop.orbit_pitch = 29
		shop.orbit_distance = 12
		shop.frame_shop()
		for i in 60: shop._process(0.03)
		for i in 6: await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png("res://outputs/box.png")==OK)
	for step in 600:
		stocker._process(0.025)
		if stocker.phase=="fill" and sim.pending[stocker.id].remaining==8: break
	var key = stocker.id
	assert(sim._stock_count(key)==2)
	sim._spawn_customer()
	var cu = sim.customers.back()
	cu.item = sim._item(key)
	cu.state = "topay"
	cu.cell = sim._stand_cell(sim._counter())
	cu.pos = Vector2(cu.cell)
	cu.path = []
	for step in 600:
		sim._update_customer(cu,0.025)
		if stocker.owner_away(): assert(cu.state=="topay")
		stocker._process(0.025)
		if cu.state=="exit": break
	assert(cu.state=="exit" and shop.clerk.position==shop.cell_position(sim._owner_cell()))
	assert(sim.pending[key].remaining==8 and sim.pending[key].box_cell!=sim.DOOR)
	for step in 600:
		stocker._process(0.025)
		if sim._stock_count(key)==3: break
	assert(sim._stock_count(key)==3)
	shop.queue_free()
	await process_frame
	await process_frame
	create_shop()
	await process_frame
	assert(not shop.delivery.running and stocker.boxes.size()==3)
	assert(sim._stock_count(key)==3 and sim.pending[key].remaining==7)
	var counter = sim.make_fixture("counter")
	sim.furniture.append(counter)
	for y in range(sim.first_row,sim.ROWS): for x in sim.COLS:
		if sim.validate() != "" or counter.cell == Vector2i.ZERO: counter.cell = Vector2i(x,y)
	print("둘째 계산대 ",counter.cell," ",sim.validate())
	shop.build_fixture(counter)
	assert(sim.validate()=="")
	sim.staff.workers.append({"title":"test","look":"bear","stats":[0,0,0,100,0]})
	sim.staff.view._process(0.01)
	assert(sim.staff.fill_factor(sim.staff.workers[0])==0.5)
	var assigned := false
	for step in 3000:
		stocker._process(0.025)
		if stocker.assigned(sim.staff.workers[0]):
			assigned = true
			assert(shop.clerk.position==shop.cell_position(sim._owner_cell()))
			sim.staff.turn = 1
			assert(sim.staff.idle_desk().is_empty())
		if not shop.delivery.busy: break
	assert(assigned and sim.pending.is_empty())
	sim.staff.turn = 1
	assert(is_same(sim.staff.idle_desk(),counter))
	for item in ["candy","snack","pen"]: assert(sim._stock_count(item)==10)
	print("BOX PASS")
	quit()
