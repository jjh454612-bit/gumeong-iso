extends SceneTree

func _initialize():
	run.call_deferred()

func capture(label: String):
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://outputs/weather_"+label+".png")

func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var prefix := "res://.godot/weather_%d_" % Time.get_ticks_usec()
	shop.sim.layout_path = prefix+"layout.cfg"
	shop.sim.decor_path = prefix+"decor.cfg"
	root.add_child(shop)
	await process_frame
	var fx = shop.weather_fx
	for shader in [fx.FALL,fx.COVER,fx.WATER,fx.PAW]:
		print(shader.resource_path," uniforms: ",shader.get_shader_uniform_list().size())
	shop.sim.month = 12
	shop.sim.weather = "snow"
	fx._process(11.0)
	fx.footfall(Vector3.ZERO,0,1)
	assert(fx.prints.is_empty())
	shop.sim._new_guest("")
	var guest = shop.sim.customers.back()
	guest.pos = Vector2(0,shop.sim.WALK_R)
	guest.animal = "rabbit"
	# 무작위 손님의 속도와 경로가 남으면 1.35초 안에 세 걸음을 못 걸을 수 있다.
	guest.pace = shop.sim._base_pace(guest)
	guest.end = 15
	guest.path = [Vector2(guest.end,shop.sim.WALK_R)]
	await create_timer(1.35).timeout
	assert(fx.prints.size() >= 3)
	await capture("snow")
	shop.close = true
	shop.pan = Vector3(-5,0,14)
	shop.orbit_distance = 14
	shop.frame_shop()
	await create_timer(0.85).timeout
	await capture("tracks")
	fx._process(8.1)
	assert(fx.prints.is_empty() and fx.snow == 1.0)
	shop.sim.month = 7
	shop.sim.weather = "rain"
	fx._process(10.0)
	assert(fx.prints.is_empty() and fx.snow == 0)
	var pool = fx.pools[1]
	assert(pool.surface.visible)
	assert(pool.rings[0].z > 0 and pool.rings[0].z < 1)
	var before = pool.cursor
	fx.footfall(pool.surface.position + Vector3.RIGHT*pool.axes.x,0,1)
	assert(pool.cursor == before)
	var actor = shop.actors[guest.node.get_instance_id()]
	actor.position = pool.surface.position
	actor.get_node("Walk").advance(0.74,0.2)
	assert(pool.rings[before].z < 0)
	await create_timer(0.23).timeout
	await capture("pool")
	shop.close = false
	shop.orbit_distance = 37
	shop.frame_shop()
	await create_timer(1.0).timeout
	await capture("rain")
	shop.sim.weather = "sun"
	fx._process(5.0)
	assert(pool.surface.visible and fx.wet < 1)
	fx._process(10.0)
	assert(not pool.surface.visible and fx.wet == 0)
	print("WEATHER OK")
	quit()
