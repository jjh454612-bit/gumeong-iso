extends SceneTree
# 시작 화면 → 가게, 장식 연구와 설치, 의자 손님과 다이아, 저장 뒤 그대로인지
var prefix := "res://.godot/decor_%d_" % Time.get_ticks_usec()
var shop
var sim
var decor

func _initialize():
	run.call_deferred()

func enter():
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.layout_path = prefix+"layout.cfg"
	sim.decor_path = prefix+"decor.cfg"
	root.add_child(shop)
	decor = sim.decor
	sim.set_process(false)
	sim.weather = "sun"

func tap(opening):
	var e := InputEventScreenTouch.new()
	e.position = Vector2(320,180)
	e.pressed = true
	opening._input(e)

func run():
	# 화면을 누르면 로고가 뜨고, 한 번 더 누르면 시작한다
	var opening = load("res://shop3d/opening.tscn").instantiate()
	root.add_child(opening)
	current_scene = opening
	await process_frame
	tap(opening)
	assert(not opening.entering)
	for i in 300:
		await create_timer(0.02).timeout
		if opening.end_time >= 0.4: break
	tap(opening)
	assert(opening.entering)
	# 진짜 저장을 열지 않게, 가게 장면으로 바뀌기 전에 시작 화면을 치운다
	current_scene = null
	opening.free()
	print("PASS opening")

	enter()
	await create_timer(0.5).timeout
	assert(shop.get_node("Yard/Platform").visible and not shop.get_node("Yard/ParasolSet").visible)
	assert(sim.furniture.size()==1 and sim.furniture[0].kind=="counter" and decor.gems==decor.START_GEMS)
	# 다이아가 모자라면 연구가 안 되고, 충분하면 연구가 끝난 뒤에만 설치할 수 있다
	decor.open_research(2)
	decor.gems = decor.price_of("ParasolSet")-1
	decor.purchase("ParasolSet")
	assert(decor.labs.is_empty())
	decor.gems = decor.price_of("ParasolSet")
	decor.purchase("ParasolSet")
	decor.purchase("ParasolSet")
	assert(decor.gems==0 and decor.labs.size()==1 and not decor.unlocked("ParasolSet"))
	decor.tick_research(decor.research_time("ParasolSet")+1.0)
	assert(decor.unlocked("ParasolSet") and not shop.get_node("Yard/ParasolSet").visible)
	decor.open_build_tab(1)
	var charm: int = sim.staff.attraction()
	decor.buttons.ParasolSet.pressed.emit()
	assert(shop.get_node("Yard/ParasolSet").visible)
	assert(sim.staff.attraction()==charm+sim.staff.charm_of("ParasolSet"))
	decor.modal.hide()
	print("PASS research and build")

	# 의자는 파라솔 둘, 평상 둘. 다섯 번째 손님은 그냥 간다
	var seats := []
	for i in 5:
		sim._spawn_customer()
		var c = sim.customers.back()
		c.item = sim._item("candy")
		c.state = "exit"
		c.cell = sim.DOOR
		c.pos = Vector2(sim.DOOR)
		c.path = []
		sim._update_customer(c,0.01)
		if i==4:
			assert(c.state=="away" and not c.has("seat"))
			break
		assert(c.state=="to_seat")
		seats.append(c)
		for step in 4000:
			sim._update_customer(c,0.02)
			if c.state=="rest": break
		assert(c.state=="rest")
		# 파라솔과 평상 모두 15% 추첨에 성공할 때만 한 번 지급한다.
		for sample in range(16):
			seed(sample)
			var expected := int(randf() < 0.15)
			seed(sample)
			var before: int = decor.gems
			c.rest_time = 0.5
			decor.rest_step(c,0.1)
			decor.rest_step(c,0.1)
			assert(decor.gems-before == expected)
	assert(seats.map(func(c): return c.seat).all(func(s): return s in [0,1,2,3]))
	for c in seats:
		var alive := true
		for step in 20000:
			alive = sim._update_customer(c,0.02)
			if not alive: break
		assert(not alive and not c.has("seat"))
	print("PASS seats and gems")

	decor.save()
	var gems: int = decor.gems
	shop.free()
	enter()
	assert(decor.built.has("ParasolSet") and decor.unlocked("ParasolSet") and decor.gems==gems)
	assert(shop.get_node("Yard/ParasolSet").visible)
	print("DECOR OK")
	quit()
