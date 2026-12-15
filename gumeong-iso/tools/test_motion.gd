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
	m.permit = true
	shop.sim.money = m.BUILD_COST
	m.start()
	assert(m.works.visible and not m.works.crew[0].visible)
	var start_z: float = m.works.truck.position.z
	m.tick(6)
	assert(m.works.truck.position.z > start_z and m.works.crew[0].visible)
	m.tick(14)
	assert(m.works.crew[1].position.is_equal_approx(m.works.STOPS[1]))
	var arm = m.works.crew[0].get_node("Walk").arms[1]
	var angle: float = arm.rotation.x
	m.tick(0.5)
	assert(absf(arm.rotation.x - angle) > 0.1)
	angle = arm.rotation.x
	shop.sim.decor.save()
	shop.free()
	shop = enter()
	m = shop.sim.merchant
	assert(m.works.visible and m.works.crew[1].position.is_equal_approx(m.works.STOPS[1]))
	assert(is_equal_approx(m.works.crew[0].get_node("Walk").arms[1].rotation.x, angle))
	m.tick(m.remaining - 7)
	assert(m.works.crew[0].position.x < m.works.STOPS[0].x)
	m.tick(4)
	assert(not m.works.crew[1].visible and m.works.truck.position.z < m.works.PARK.z)
	m.tick(3)
	assert(m.expanded and not m.works.visible)
	var sim = shop.sim
	var door = shop.front
	m.resize(0.5)
	assert(is_equal_approx(door.facade.get_blend_shape_value(0), 0.5))
	assert(is_equal_approx(door.right_long.position.x, 10.916 + shop.CELL))
	assert(is_equal_approx(door.right_long.scale.z, 9.0 / 11.0))
	m.resize(1.0)
	var cu := {"state":"pass","pos":Vector2(3,7)}
	sim.customers.append(cu)
	door._process(0.4)
	assert(door.leaf.rotation.y == 0.0)
	cu.state = "enter"
	door._process(0.3)
	cu.state = "in"
	cu.pos.y = 6.5
	door._process(0.6)
	assert(door.leaf.rotation.y < -1.4)
	cu.pos.y = 5.0
	door._process(0.15)
	assert(door.leaf.rotation.y < -1.4)
	door._process(0.9)
	assert(door.leaf.rotation.y == 0.0)
	cu.state = "exit"
	cu.pos.y = 6.0
	door._process(0.3)
	assert(door.leaf.rotation.y < -1.4)
	sim.customers.erase(cu)
	sim.month = 8
	sim.contest.draw(sim)
	var post = shop.post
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
