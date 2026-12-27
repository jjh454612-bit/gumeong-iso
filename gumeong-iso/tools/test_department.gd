extends "res://tools/test_floors.gd"

func expand():
	var stage=m.stage()
	var balance=sim.money
	var gems=d.gems
	sim.month=m.VISIT_MONTH
	sim.day_t=0
	m.new_month()
	sim._tick_calendar(36)
	assert(m.trading and m.eligible())
	m.open()
	m.buy("permit")
	assert(m.permit and d.gems==gems-[m.PERMIT_PRICE,150,200,600][stage])
	m.panel.hide()
	d.open_research()
	d.buttons.permit.pressed.emit()
	assert(sim.money==balance-[m.BUILD_COST,m.MART_BUILD_COST,1500000,25000000][stage])
	assert(m.remaining==sim.DAY_LEN*[1,4,6,8][stage])
	for i in [1,4,6,8][stage]: sim._tick_calendar(sim.DAY_LEN)
	assert(m.stage()==stage+1)
	await create_timer(1.8).timeout
	assert(shop.front.installed_stage==stage+1)
	assert(sim.COLS==8+stage and sim.first_row==[-1,-4,-6,-8][stage])

func reload_check():
	var money=sim.money
	var staff=sim.staff.workers.duplicate(true)
	var data=sim.snapshot()
	var slots=sim.furniture.map(func(f): return f.get("slots",[]).duplicate())
	var levels=sim.furniture.map(func(f): return f.floor)
	var state=sim.furniture.map(sim.Upgrade.pack)
	assert(sim.save_layout() and d.save())
	await enter()
	assert(money==sim.money and sim.staff.workers==staff and sim.snapshot()==data)
	assert(sim.furniture.map(sim.Upgrade.pack)==state)
	assert(sim.furniture.map(func(f): return f.get("slots",[]))==slots)
	assert(sim.furniture.map(func(f): return f.floor)==levels)
	assert(await sale())

func run():
	await enter()
	sim.money=90000000
	d.gems=5000
	stock(place("shelf",Vector2i(0,2)))
	assert(await sale())
	for id in sim.STORE_FIXTURES: d.owned[id]=true
	place("cvs_shelf",Vector2i(2,2))
	place("cvs_fridge",Vector2i(4,2))
	place("cvs_counter",Vector2i(5,4))
	sim.staff.post(0)
	sim.staff.results_ready=true
	var hire=sim.staff.applicants[0]
	hire.progress=1.0
	sim.staff.decide(hire,true)
	sim.staff.hide()
	assert(sim.staff.workers.size()==1)
	for i in 3:
		await expand()
		await reload_check()
	await add_floor()
	place("escalator",Vector2i(6,-4))
	var upper=place("shelf",Vector2i(0,0),2)
	stock(upper)
	d.owned.corner_meat=true   # 연구 끝난 것으로
	var corner=place("corner_meat",Vector2i(0,-5),2)
	corner.stock.chicken=7
	assert(d.save())
	assert(await sale(2))
	await expand()
	assert(m.department and m.floors==2 and shop.front.underground and not m.eligible())
	await reload_check()
	for level in range(3,6):
		await add_floor()
		place("escalator",Vector2i(6 if level%2==0 else 2,-4 if level%2==0 else 1),level-1)
		stock(place("shelf",Vector2i(0,0),level))
		assert(d.save())
	await reload_check()
	assert(m.floors==5 and shop.front.levels.size()==4 and sim.staff.assignment("corner_meat").stock.chicken==7)
	assert(await sale(5))
	for i in 4: shop.floor_switch.change(1)
	shop._process(0.1)
	assert(sim.current_floor==5 and shop.floor_switch.up.disabled)
	print("DEPARTMENT PASS")
	quit()
