extends Node

var shop
var sim
var staff
var path := "user://staff_test_%s"%Time.get_ticks_usec()

func _ready() -> void:
	run.call_deferred()

func make_shop() -> void:
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.layout_path = path+"_layout.cfg"
	sim.decor_path = path+"_decor.cfg"
	get_tree().root.add_child(shop)
	sim.set_process(false)
	staff = sim.staff
	staff.view.set_process(false)
	sim.weather = "sun"
	sim.day_t = 48
	sim._tick_calendar(0)
	shop.weather_fx._process(0.1)

func shot(id: String) -> void:
	if DisplayServer.get_name()=="headless": return
	for i in 5: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var req := HTTPRequest.new()
	add_child(req)
	req.request_raw("http://127.0.0.1:18764/"+id,[],HTTPClient.METHOD_POST,get_viewport().get_texture().get_image().save_png_to_buffer())
	await req.request_completed

func fixture(kind: String, cell: Vector2i, turn := 0) -> void:
	var f = sim.make_fixture(kind)
	sim.furniture.append(f)
	f.cell = cell
	f.turn = turn
	if kind=="shelf":
		sim._set_section(f,0,"candy")
		sim._set_section(f,20,"note")
	if f.has("slots"): f.slots = f.want.duplicate()
	shop.build_fixture(f)

func run() -> void:
	make_shop()
	seed(471)
	assert(sim.STAFF_CANDIDATES.size()==88)
	for n in staff.NAMES: assert(n not in staff.GuestNames.values())
	for i in 3:
		var counts := [0,0,0,0,0,0,0]
		for j in 100: counts[staff.roll(i,j)] += 1
		assert(counts==staff.RATES[i])
	for r in 7:
		for i in 100:
			var stats: Array = staff.generate(r)
			assert(stats.min()>=0 and stats.max()<=100 and staff.grade(stats)==r)
	sim.money = 35000
	sim.decor.gems = 45
	sim.decor.owned = {"fridge":true,"freezer":true,"note":true}
	sim._menu_pick("직원 고용")
	assert(staff.visible)
	await shot("menu")
	staff.post(0)
	assert(sim.money==34500 and staff.applicants.size()==3)
	staff.post(0)
	assert(sim.money==34500)
	for p in staff.applicants: p.stay = staff.STAY
	staff.view._process(0.05)
	staff.close_results()
	sim.merchant.tickets = 1
	staff.post(2)
	assert(sim.merchant.tickets==0 and sim.decor.gems==45)
	for p in staff.applicants: p.stay = staff.STAY
	staff.view._process(0.05)
	staff.close_results()
	staff.post(1)
	assert(sim.decor.gems==30)
	for p in staff.applicants: p.stay = staff.STAY
	staff.view._process(0.05)
	staff.close_results()
	fixture("shelf",Vector2i(1,1))
	fixture("shelf",Vector2i(3,1))
	fixture("fridge",Vector2i(5,1))
	fixture("fridge",Vector2i(6,1))
	fixture("freezer",Vector2i(0,2),1)
	assert(staff.attraction()==12)
	for item in sim.decor.ITEMS:
		sim.decor.owned[item[0]]=true
		sim.decor.built[item[0]]=true
	sim.decor.refresh()
	assert(staff.attraction()==39)
	sim._set_mode("edit")
	shop.layout.add_fixture("counter")
	shop.layout.check(Vector2i(5,4))
	shop.layout.commit()
	shop.layout.confirm()
	sim.set_process(false)
	assert(not sim.edit_mode and staff.desks().size()==2 and sim.validate()=="")
	assert(staff.idle_desk().is_empty())
	staff.post(2)
	var p0 = staff.applicants[0]
	p0.look = "seaotter_rose"
	p0.stats = [89,95,79,86,83]
	staff.applicants[1].look = "dog_honey"
	staff.applicants[1].stats = [60,60,60,60,60]
	staff.applicants[2].look = "rabbit_ash"
	staff.applicants[2].stats = [100,99,97,90,89]
	assert(staff.need(p0)==70)
	sim.merchant.expanded=true
	assert(staff.need(p0)==140)
	sim.merchant.expanded=false
	shop.orbit_distance = 30
	shop.orbit_yaw = 17
	shop.orbit_pitch = 33
	shop.frame_shop()
	shop._process(2)
	seed(13)
	for i in 190: staff.view._process(0.05)
	# Stop at three separate points in the central aisle for the portrait capture.
	for i in 3:
		var a = staff.view.actors[staff.applicants[i].title]
		a.cell = [Vector2i(3,4),Vector2i(2,3),Vector2i(4,3)][i]
		a.actor.position = shop.cell_position(a.cell)
		a.actor.rotation.y = [0.35,0.85,-0.35][i]
		a.path.clear()
		a.pause = 1.0
	staff.view._process(0.05)
	print("INTERVIEW ",staff.applicants)
	await shot("interview")
	shop.focus_tap(shop.camera.unproject_position(staff.view.actors[p0.title].actor.position+Vector3.UP*1.4))
	assert(staff.visible and staff.selected==p0)
	await shot("card")
	staff.decide(p0,true)
	assert(staff.workers.is_empty() and not staff.results_ready)
	staff.hide()
	for i in 600: staff.view._process(0.05)
	assert(not staff.results_ready and staff.applicants.size()==3)
	for i in 1000:
		staff.view._process(0.05)
		if staff.finished(): break
	assert(staff.finished())
	assert(not staff.results_ready and not staff.view.leaving.is_empty())
	for i in 400:
		staff.view._process(0.05)
		if staff.results_ready: break
		assert(staff.view.leaving.any(func(a): return a.cell!=sim.DOOR))
	assert(staff.results_ready and staff.visible and staff.view.actors.is_empty())
	await shot("result")
	staff.board.find_children("*","Button",true,false)[0].pressed.emit()
	assert(staff.selected==p0)
	staff.board.find_children("*","Button",true,false)[0].pressed.emit()
	assert(staff.selected.is_empty() and staff.results_ready)
	staff.board.find_children("*","Button",true,false)[1].pressed.emit()
	assert(staff.workers.size()==1 and sim.decor.gems==2 and staff.payroll()==24000)
	assert(staff.applicants.size()==2 and staff.visible)
	staff.close_results()
	for i in 500:
		staff.view._process(0.05)
		if not p0.has("returning"): break
	assert(not p0.has("returning"))
	assert(staff.view.actors[p0.title].actor.has_node("Torso/Body/StaffApron"))
	var desk = staff.desks()[1]
	var cu := {"register":desk}
	assert(is_equal_approx(staff.seconds(cu,false),0.55))
	assert(is_equal_approx(staff.seconds(cu,true),0.76))
	assert(is_equal_approx(staff.fill_factor(),0.57))
	assert(is_equal_approx(staff.bonus(cu,0),0.0445) and is_equal_approx(staff.bonus(cu,4),0.0415))
	staff.turn = 0
	for counter in staff.desks():
		sim._spawn_customer()
		var c = sim.customers.back()
		c.animal = "bear_trip" if is_same(counter,desk) else "dog"
		c.pos = Vector2(sim._stand_cell(counter))
		c.cell = Vector2i(c.pos)
		c.path = []
		sim.furniture[1].slots[sim.customers.size()-1] = ""
		c.item = sim._item("candy")
		c.state = "topay"
		sim._update_customer(c,0.05)
		assert(c.state=="pay")
	var buyer = sim.customers.back()
	assert(is_same(buyer.register,desk))
	shop.close = true
	shop.orbit_distance = 18
	shop.orbit_yaw = 38
	shop.orbit_pitch = 28
	shop.pan = shop.world_point(Vector2(4.6,4.3))-Vector3.UP*1.4
	shop.frame_shop()
	shop._process(2)
	staff.view._process(0.05)
	await shot("work")
	print('PROBE DONE')
