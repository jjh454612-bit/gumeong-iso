extends SceneTree

var prefix := "res://.godot/floors_%s_%s_" % [OS.get_process_id(),Time.get_ticks_usec()]
var shop
var sim
var m
var d
var errors := 0

func _initialize():
	run.call_deferred()

func enter():
	if shop:
		shop.queue_free()
		await process_frame
	shop=load("res://shop3d/shop.tscn").instantiate()
	sim=shop.sim
	sim.cheat=false
	sim.merchant.department_open=true   # 백화점은 게임에서는 잠겨 있다
	sim.layout_path=prefix+"layout.cfg"
	sim.decor_path=prefix+"decor.cfg"
	root.add_child(shop)
	sim.set_process(false)
	m=sim.merchant
	d=sim.decor
	for i in 7: await process_frame
	seed(1222)

func place(kind: String,cell: Vector2i,level:=1):
	sim.current_floor=level
	sim._set_mode("edit")
	assert(shop.layout.add_fixture(kind))
	var f=shop.layout.selected
	shop.layout.check(cell)
	assert(shop.layout.error.is_empty(),shop.layout.error)
	shop.layout.commit()
	shop.layout.confirm()
	sim.set_process(false)
	assert(not sim.edit_mode)
	sim.current_floor=1
	return f

func stock(f):
	sim._set_section(f,0,"candy")
	for j in f.width: f.slots[j]="candy"

func sale(required:=1, pay_level:=1):
	for attempt in 30:
		sim._spawn_customer()
		var c=sim.customers.back()
		var balance=sim.money
		var picked=0
		var paid=0
		for i in 2800:
			var state=c.state
			if not sim._update_customer(c,0.06): break
			if c.state=="pick": picked=maxi(picked,c.get("floor",1))
			if state=="pay" and c.state!="pay": paid=c.get("floor",1)
			if required==1 and m.floors>1 and not sim.transit.connected(sim,2): assert(c.get("floor",1)==1)
		sim.customers.erase(c)
		if is_instance_valid(c.node): c.node.queue_free()
		if paid==pay_level and picked==required and sim.money>balance:
			print("SALE ",m.stage()," ",picked," -> ",paid)
			return true
	return false

func add_floor():
	var cost=[0,3000000,6000000,9000000,12000000][m.floors]
	var n=m.floors
	var balance=sim.money
	d.open_build_tab(0)
	assert(d.buttons.has("floor_work"))
	d.buttons.floor_work.pressed.emit()
	assert(sim.money==balance-cost and m.remaining==2*sim.DAY_LEN)
	sim._tick_calendar(sim.DAY_LEN)
	assert(m.floors==n and d.save())
	await enter()
	assert(m.floors==n and m.remaining==sim.DAY_LEN and m.adding_floor)
	sim._tick_calendar(sim.DAY_LEN-1)
	assert(m.floors==n)
	sim._tick_calendar(1)
	assert(m.floors==n+1 and not m.adding_floor)

func run():
	var cfg=ConfigFile.new()
	cfg.set_value("merchant","large_mart",true)
	cfg.set_value("wallet","money",50000000)
	assert(cfg.save(prefix+"decor.cfg")==OK)
	cfg.clear()
	cfg.set_value("shop","kinds",["counter","shelf"])
	cfg.set_value("shop","cells",[[Vector2i(1,6),1],[Vector2i(0,0),0]])
	assert(cfg.save(prefix+"layout.cfg")==OK)
	await enter()
	assert(m.floors==1 and sim.furniture.size()==2 and not d.unlocked("elevator"))
	stock(sim.furniture[1])
	await add_floor()
	var charm=sim.staff.attraction()
	var upper=place("shelf",Vector2i(0,0),2)
	stock(upper)
	assert(sim.staff.attraction()==charm)   # 같은 진열대는 매력도를 한 번만 센다
	assert(await sale())
	assert(sim._stocked_slots(upper).size()==upper.width)
	for kind in ["escalator","elevator"]:
		var link=place(kind,Vector2i(4,-2))
		for cell in sim._fcells(link): assert(sim.grids[1].is_point_solid(cell) and sim.grids[2].is_point_solid(cell))
		assert(sim.save_layout() and d.save())
		await enter()
		assert(sim.furniture.back().kind==kind and sim.furniture[2].floor==2)
		assert(await sale(2))
		shop.floor_switch.change(1)
		shop._process(0.05)
		assert(sim.current_floor==2 and sim.furniture[2].model.visible and not sim.furniture[1].model.visible)
		shop.floor_switch.change(-1)
		sim._set_mode("edit")
		assert(shop.layout.sell(sim.furniture.back(),true))
		shop.layout.confirm()
		sim.set_process(false)
		assert(d.storage.back().kind==kind)
	print("FLOORS PASS")
	quit()
