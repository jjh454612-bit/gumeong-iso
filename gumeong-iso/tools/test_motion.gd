extends SceneTree

var prefix := "res://.godot/motion_%s_" % Time.get_ticks_usec()

func _initialize():
	run.call_deferred()

func enter():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	shop.sim.layout_path = prefix + "layout.cfg"
	shop.sim.decor_path = prefix + "decor.cfg"
	root.add_child(shop)
	shop.sim.set_process(false)
	return shop

func run():
	var shop = enter()
	var m = shop.sim.merchant
	# 넓어지는 동안 앞벽과 오른벽이 바닥을 따라간다 (구멍가게 벽은 확장하면 편의점 벽으로 바뀐다)
	var wall = shop.front
	m.resize(0.5)
	var wide: float = m.extra(0.5).x
	var deep: float = m.extra(0.5).y
	assert(is_equal_approx(wall.facade.get_blend_shape_value(0), wide/(2*shop.CELL)))
	assert(is_equal_approx(wall.right_long.position.x, 10.916 + wide))
	assert(is_equal_approx(wall.right_long.get_node("RightWall7x11").get_blend_shape_value(0), 1.0-deep/(4*shop.CELL)))
	m.resize(0.0)
	m.permit = true
	# 편의점 가구 3개가 없으면 착공하지 못한다 (대표님 2026-12-18)
	shop.sim.money = m.BUILD_COST
	m.start()
	assert(not m.works.visible and m.permit and shop.sim.money==m.BUILD_COST)
	for id in shop.sim.STORE_FIXTURES:
		shop.sim.decor.owned[id] = true
		shop.sim.money = 100000
		shop.sim._set_mode("edit")
		assert(shop.layout.add_fixture(id))
		shop.layout.confirm()
		assert(shop.sim.installed(id))
	shop.sim.money = m.BUILD_COST
	m.start()
	assert(m.works.visible and not m.works.crew[0].visible)
	var start_z: float = m.works.truck.position.z
	m.tick(6)
	assert(m.works.truck.position.z > start_z and m.works.crew[1].visible)
	m.tick(14)
	assert(m.works.crew[1].position.is_equal_approx(m.works.stops[1]))
	var arm = m.works.crew[1].get_node("Walk").arms[1]
	var angle: float = arm.rotation.x
	var swung := 0.0   # 두더지마다 일하는 때가 달라 두 초 동안 팔이 움직이는지 본다
	for i in 8:
		m.tick(0.25)
		swung = maxf(swung, absf(arm.rotation.x - angle))
	assert(swung > 0.1)
	angle = arm.rotation.x
	shop.sim.decor.save()
	shop.free()
	shop = enter()
	m = shop.sim.merchant
	assert(m.works.visible and m.works.crew[1].position.is_equal_approx(m.works.stops[1]))
	assert(is_equal_approx(m.works.crew[1].get_node("Walk").arms[1].rotation.x, angle))
	m.tick(m.remaining - 7)
	assert(m.works.crew[0].position.x < m.works.stops[0].x)
	m.tick(4)
	assert(not m.works.crew[1].visible and m.works.truck.position.z < m.works.PARK.z)
	m.tick(3)
	assert(m.expanded and not m.works.visible)
	var sim = shop.sim
	var door = shop.front
	await create_timer(2.2).timeout   # 벽이 편의점 벽으로 바뀌는 연출이 끝날 때까지
	assert(door.installed_stage == 1)
	var cu := {"state":"pass","pos":Vector2(3,7)}
	sim.customers.append(cu)
	door._process(0.4)
	assert(door.openness == 0.0)
	cu.state = "enter"
	door._process(0.3)
	cu.state = "in"
	cu.pos.y = 6.5
	door._process(0.6)
	assert(door.openness > 0.97)
	cu.pos.y = 5.0
	door._process(0.15)
	assert(door.openness > 0.97)
	door._process(0.9)
	assert(door.openness == 0.0)
	cu.state = "exit"
	cu.pos.y = 6.0
	door._process(0.3)
	assert(door.openness > 0.97)
	sim.customers.erase(cu)
	sim.month = 8
	sim.contest.draw(sim)
	var post = shop.post
	sim.merchant.car.hide(); sim.investor.car.hide()   # 우편차는 다른 차가 비켜야 온다
	post.deliver()
	for i in 200:
		post._process(0.05)
		if post.stage == "drop": break
	post._process(0.8)
	assert(post.stage == "drop" and post.letter.visible and not post.mark.visible)
	for i in 25: post._process(0.05)
	assert(post.mark.visible and not post.letter.visible)
	for i in 320: post._process(0.05)
	assert(not post.gull.visible)
	assert(post.hit(shop.camera.unproject_position(post.mark.global_position)))
	assert(sim.contest.window.visible)
	print("우편 배달, 공사 재개와 완료, 출입문 동작 확인 완료")
	quit()
