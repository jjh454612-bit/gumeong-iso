extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	seed(1)
	var prefix := "res://.godot/orderer_%d_" % Time.get_ticks_usec()
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var sim = shop.sim
	sim.layout_path = prefix+"layout.cfg"
	sim.decor_path = prefix+"decor.cfg"
	shop.tutorial.save_file = prefix+"tips.cfg"
	root.add_child(shop)
	for i in 6: await process_frame
	sim.goals.daily.popped = true
	var f: Dictionary = sim.make_fixture("shelf")
	f.cell = Vector2i(1,3)
	sim.furniture.append(f)
	shop.build_fixture(f)
	sim._rebuild_nav()
	assert(sim.validate() == "")
	sim.money = 100000
	var person := {"look":sim.STAFF_CANDIDATES[0],"title":"시험","stats":[50,50,50,50,50],"progress":1.0}
	sim.staff.workers.append(person)
	assert(sim.staff.is_orderer(person))
	# 밤에 마지막 하나가 팔려 묶음이 풀린다. 나머지 한 묶음은 이미 사용 중.
	sim.day_t = 90.0
	sim.decor.owned.pen = true
	sim.decor.owned.note = true
	sim._set_section(f,0,"pen")
	sim._set_section(f,f.width,"note")
	f.slots.fill("note")
	for j in f.width: f.slots[j] = ""
	f.slots[0] = "pen"
	sim.units_sold.candy = 1
	sim.units_sold.pen = 4
	sim._take_product({"shelf":f},0)
	sim._complete_sale(sim._item("pen"),Vector2(f.cell))
	assert(f.want[0] == "" and sim._max_count("pen") == f.width)
	sim.staff.tick_orders(2)
	assert(sim.pending.is_empty() and shop.town.is_night())
	sim.save_layout()
	await shop.town._travel(shop.town._enter_home)
	assert(shop.town.at_home())
	shop.town.go_shop()
	for i in 32*30:
		await process_frame
		if not shop.town.moving and sim.pending.has("pen"): break
	assert(not shop.town.at_home() and not sim.staff.away(person))
	assert(sim.pending.has("pen") and sim.pending.pen.amount == mini(10,f.width))
	sim.staff.tick_orders(2)
	assert(sim._max_count("candy") == 0 and not sim.pending.has("candy"))
	print("ORDERER OK")
	quit()
