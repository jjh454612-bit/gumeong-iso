extends SceneTree

var prefix := "res://.godot/tr_long_%s_%s_" % [OS.get_process_id(),Time.get_ticks_usec()]
var shop
var sim
var stock
var bin
var mission

func _initialize():
	create_timer(3600).timeout.connect(func(): quit(1))
	run.call_deferred()

func open():
	if shop:
		shop.free()
		await process_frame
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.layout_path = prefix+"layout.cfg"
	sim.decor_path = prefix+"decor.cfg"
	root.add_child(shop)
	sim.set_process(false)
	stock = shop.delivery.stocker
	bin = stock.cleaner
	shop.front.wanted_up = false
	for i in 6: await process_frame
	seed(1227)

func place(kind):
	sim.decor.owned[kind] = true
	sim._set_mode("edit")
	assert(shop.layout.add_fixture(kind),kind)
	var f = shop.layout.selected
	shop.layout.confirm()
	assert(not sim.edit_mode,kind)
	sim.set_process(false)
	return f

func check_corner(f):
	await process_frame
	assert(f.vacancy.is_visible_in_tree())
	shop.show_completed_shop()
	await process_frame
	assert(shop.front.shown_up and not f.vacancy.visible)
	shop.floor_switch.go(2)
	await process_frame
	assert(not shop.front.shown_up and not f.vacancy.visible)
	shop.floor_switch.go(1)
	shop.town.open()
	await process_frame
	assert(not f.vacancy.visible)
	shop.town.close()
	shop.town.books.data.floors = 1
	shop.town._enter_dept()
	await process_frame
	assert(not f.vacancy.is_visible_in_tree())
	shop.town._leave_dept()
	await process_frame
	assert(f.vacancy.is_visible_in_tree())
	return true

func tap(f):
	var point = shop.camera.unproject_position(f.trash_node.global_position+Vector3.UP*0.15)
	shop.focus_tap(point)
	if not bin._asked(f): print("안 눌림 ",bin.dirty().map(func(g): return [g.cell,bin._asked(g),shop.camera.unproject_position(g.trash_node.global_position+Vector3.UP*0.15).distance_to(point)])," 알바 ",sim.staff.hit(point)," 투자자 ",sim.investor.visible," 장사꾼 ",sim.merchant.trading," 층 ",sim.current_floor)
	assert(bin._asked(f))
	# 같은 쓰레기를 두 번 맡기지 않는다 (바로 옆 테이블 것은 눌릴 수 있다)
	var many: int = bin.jobs.filter(func(j): return is_same(j,f)).size()
	bin.ask(f)
	assert(bin.jobs.filter(func(j): return is_same(j,f)).size() == many)

func drain():
	for i in 1600:
		await process_frame
		if not bin.active() and bin.jobs.is_empty(): return true
	assert(false,"청소 지연 "+bin.phase)

func check_overlap(charm):
	# 재접속 때 네 개 이상이면 먼저 치워 정확히 세 개에서 회복을 확인한다.
	for extra in bin.dirty().slice(3): tap(extra)
	assert(await drain())
	assert(bin.dirty().size()==3 and sim.staff.attraction()==charm-5)
	var missions = sim.goals.missions
	mission = missions.choices().filter(func(m): return m.kind=="trash")[0]
	missions.list = [mission]
	missions.told = 0
	var p := {"title":"test","look":"bear","stats":[10,10,10,60,10]}
	sim.staff.workers.append(p)
	sim.day_t = 32
	await process_frame
	var dirty = bin.dirty()
	var f = dirty[0]
	var balance = sim.money
	tap(f)
	await process_frame
	assert(bin.mine(p) and not bin.person.path.is_empty())
	shop.floor_switch.go(2)
	await process_frame
	shop.floor_switch.go(1)
	shop.town.state.home = 0
	shop.town._enter_home()
	await process_frame
	assert(f.has("trash") and bin.mine(p))
	for corner in sim.furniture:
		if corner.has("vacancy"): assert(not corner.vacancy.is_visible_in_tree())
	shop.town._enter_shop()
	# 19시를 넘겨도 이미 시작한 일은 끝내고 퇴근한다.
	sim.day_t = 75
	assert(await drain())
	await process_frame
	assert(p.get("off",false) and not f.has("trash"))
	assert(sim.money==balance+200 and mission.have==1)
	assert(sim.staff.attraction()==charm)
	tap(dirty[1])
	await process_frame
	assert(bin.owner_out() and not bin.person.path.is_empty())
	assert(await drain())
	assert(sim.money==balance+400 and mission.have==2 and sim.staff.attraction()==charm)
	# 다음 아침에 실제 발주한 상자를 알바가 들면 사장님에게 청소를 맡긴다.
	sim.day_t = 15
	var shelf = sim.furniture.filter(func(x): return x.kind=="shelf")[0]
	shelf.slots.fill("")
	sim.selected_product = "candy"
	sim._place_order("candy",10)
	assert(sim.pending.has("candy"))
	balance = sim.money
	for i in 1600:
		await process_frame
		if stock.phase=="carry": break
	assert(stock.mine(p) and stock.phase=="carry")
	tap(dirty[2])
	await process_frame
	assert(bin.owner_out() and stock.mine(p))
	place("recycling_station")
	for i in 1600:
		await process_frame
		if sim.pending.is_empty() and not stock.active() and not bin.active() and bin.jobs.is_empty(): break
	assert(sim.pending.is_empty() and sim._stock_count("candy")>0 and not stock.active())
	assert(not dirty[2].has("trash") and mission.have==3)
	assert(sim.money==balance+200-sim.cost_of("recycling_station"))
	# 남은 미션 두 건은 고정된 시험용 쓰레기로 완료와 중복 지급을 점검한다.
	balance = sim.money
	for j in 2:
		bin.put(f,"trash_tissue")
		tap(f)
		if j==0:
			for i in 400:
				await process_frame
				if bin.phase=="clean" and bin.timer>0.4: break
			assert(bin.phase=="clean" and not f.trash_node.position.is_equal_approx(bin.SPOT))
			sim._set_mode("edit")
			sim._set_mode("")
			sim.set_process(false)
			assert(bin._asked(f) and f.trash_node.position.is_equal_approx(bin.SPOT))
		assert(await drain())
	assert(mission.have==5 and missions.complete(mission) and sim.money==balance+400)
	var saved = bin.snapshot()
	await open()
	assert(bin.snapshot()==saved and sim.goals.missions.list[0].have==5)
	print("STAFF NIGHT HOME FLOOR EDIT DELIVERY MISSION OK")
	return true

func run():
	var cfg := ConfigFile.new()
	cfg.set_value("merchant","large_mart",true)
	cfg.set_value("merchant","floors",2)
	cfg.set_value("wallet","money",5000000)
	assert(cfg.save(prefix+"decor.cfg")==OK)
	await open()
	for i in 6: place("snack_table")
	assert(await check_corner(place("corner_meat")))
	var shelf = place("shelf")
	for j in range(0,shelf.slots.size(),shelf.width):
		sim._set_section(shelf,j,"candy")
	# 보통 영업과 같은 손님 생성, 구매, 식사, 퇴장, 발주와 납품을 돌린다.
	var charm = sim.staff.attraction()
	var meals := 0
	var made := 0
	var cleaned := 0
	var messy_review := false
	var high := 0
	var last_use = sim.use_count
	var start = sim.month
	Engine.time_scale = 4
	sim.set_process(true)
	for frame in 21000:
		if frame%16==0 and not "candy" in sim.pending and sim._stock_count("candy")<5:
			sim.selected_product = "candy"
			sim._place_order("candy",10)
		var before = bin.dirty().size()
		await process_frame
		var count = bin.dirty().size()
		meals += sim.use_count-last_use
		if count>before:
			assert(sim.use_count>last_use)
			made += count-before
			assert(sim.records.trash==bin.snapshot())
		if count<before: cleaned += before-count
		last_use = sim.use_count
		high = maxi(high,count)
		assert(sim.staff.attraction()==charm-(5 if count>=3 else 0))
		if count>=3 and not messy_review:
			messy_review = sim.records.reviews.any(func(r): return r.t in sim.records.MESSY)
		if messy_review and count>3 and sim.month<start+3 and not bin.active():
			tap(bin.dirty()[0])
		if frame%1920==0: print("month ",sim.month," meals ",meals," trash ",made," cleaned ",cleaned," dirty ",count)
		if sim.month>=start+4 and messy_review and count>=3 and bin.jobs.is_empty() and not bin.active(): break
	print("months ",sim.month-start," meals ",meals," created ",made," cleaned ",cleaned," max ",high," review ",messy_review)
	assert(sim.month>=start+4 and made>=3 and messy_review and bin.messy())
	# 배송원이 아직 도착하지 않은 주문은 상자를 받은 후 저장한다.
	for i in 1200:
		if sim.pending.is_empty(): break
		await process_frame
	assert(sim.pending.is_empty())
	sim._save_stock()
	var saved = bin.snapshot()
	await open()
	assert(saved==bin.snapshot())
	print("RESTORE OK")
	assert(await check_overlap(charm))
	print("TRASH LONG OK")
	quit()
