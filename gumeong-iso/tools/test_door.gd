extends "res://tools/test_floors.gd"
# 백화점 문이 한가운데로 옮겨질 때: 가구가 비켜 주고, 손님이 새 문으로 드나들고, 예전 저장도 그대로 열린다

func check_store(count: int):
	assert(sim.DOOR==Vector2i(5,7) and absf(sim.door_x()-6.1714)<0.01)
	assert(sim.furniture.size()==count)
	assert(sim.validate()=="",sim.validate())
	for f in sim.furniture:
		assert(f.floor!=1 or not (Vector2i(5,6) in sim._fcells(f) or Vector2i(5,7) in sim._fcells(f)))
	assert(await sale())

func run():
	await enter()
	sim.money=90000000
	d.gems=9000
	for id in sim.STORE_FIXTURES: d.owned[id]=true
	m.expanded=true; m.mart=true; m.large_mart=true; m.floors=3
	m.apply_size(sim)
	m.resize(3.0)
	sim._rebuild_nav()
	assert(sim.DOOR==Vector2i(3,7))
	place("cvs_counter",Vector2i(5,4))
	var shelf=place("shelf",Vector2i(0,0))
	stock(shelf)
	var beside=place("shelf",Vector2i(0,-4))
	stock(beside)
	shelf.cell=Vector2i(5,6); beside.cell=Vector2i(6,6)
	for t in 4:
		shelf.turn=t; beside.turn=t
		if sim.validate()=="": break
	assert(sim.validate()=="",sim.validate())
	sim._rebuild_nav()
	sim.save_layout()
	assert(d.save())
	var count: int=sim.furniture.size()
	var old_cells=sim.snapshot()
	# 1) 공사가 끝나는 순간
	for i in 12: sim._spawn_customer()
	for i in 900:
		for c in sim.customers.duplicate():
			if not sim._update_customer(c,0.06): sim.customers.erase(c); c.node.queue_free()
	stock(shelf)   # 그동안 손님이 사 갔을 수 있다
	m.permit=true
	m.remaining=0.01
	m.tick(0.02)
	assert(m.department and shelf.slots[0]=="candy" and shelf.cell!=Vector2i(5,6))
	print("옮긴 자리 ",shelf.cell," 층 ",shelf.floor)
	for i in 1500:
		for c in sim.customers.duplicate():
			if not sim._update_customer(c,0.06): sim.customers.erase(c); c.node.queue_free()
			elif c.state in ["in","topay","pay","pick"]: assert(c.pos.y<7.6)
	var late: Array=sim.customers.filter(func(c): return absf(c.pos.x-5)<9 and c.get("via","")!="bus")   # 버스를 기다리는 손님은 서 있는 게 맞다
	assert(late.is_empty(),str(late.map(func(c): return [c.state,c.pos,c.path])))
	await create_timer(1.8).timeout
	assert(shop.front.installed_stage==4)
	await check_store(count)
	# 2) 문이 왼쪽에 있던 때 저장한 백화점 열기
	assert(d.save())
	assert(sim.save_layout(old_cells))
	await enter()
	assert(m.department)
	await check_store(count)
	# 3) 다시 열어도 그대로
	assert(sim.save_layout() and d.save())
	var cells=sim.snapshot()
	await enter()
	assert(sim.snapshot()==cells)
	# 4) 광고: 다섯 층 뒤에만, 해마다 하나, 사면 걸림
	m.offer_ad()
	assert(not m.offers.keys().any(func(id): return id in m.ADS))
	m.floors=5
	shop.front.stack()
	var ready: Array=m.ADS.keys().filter(func(id): return ResourceLoader.exists("res://art/ads/%s_icon.png"%id))
	print("그림 있는 광고 ",ready.size())
	for n in ready.size():
		d.gems=1000
		m.offer_ad()
		m.offer_ad()
		var now: Array=m.offers.keys().filter(func(id): return id in m.ADS and m.offers[id]>0 and not d.owned.has(id))
		assert(now==[ready[n]],str(now))
		m.trading=true
		m.open()
		m.buy(ready[n])
		assert(d.gems==1000-m.ADS[ready[n]][1] and m.ad==ready[n] and shop.front.posters!=null)
		m.panel.hide()
		sim.year+=1
	if not ready.is_empty():
		d.open_build_tab(2)
		d.buttons[ready[0]].pressed.emit()
		assert(m.ad==ready[0])
		d.buttons[ready[0]].pressed.emit()
		assert(m.ad=="" and shop.front.posters==null)
		d.buttons[ready[-1]].pressed.emit()
		assert(d.save())
		d.modal.hide()
		await enter()
		assert(m.ad==ready[-1] and shop.front.posters!=null)
	print("DOOR OK")
	quit()
