extends SceneTree
# 손님 차: 모든 종류가 들어왔다가 타고 온 그 차로 나가는지, 색이 입혀지는지. 창으로 띄우면 경사로 앞 모습도 찍는다
func _initialize(): run.call_deferred()
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var tag := str(Time.get_ticks_usec())
	shop.sim.layout_path = "res://.godot/gcars_%s_layout.cfg" % tag
	shop.sim.decor_path = "res://.godot/gcars_%s_decor.cfg" % tag
	var cfg := ConfigFile.new()
	for key in ["expanded","mart","large_mart"]: cfg.set_value("merchant",key,true)
	cfg.save(shop.sim.decor_path)
	root.add_child(shop)
	current_scene = shop
	for i in 5: await process_frame
	var lot = shop.front.underground
	assert(lot and lot.car == null)
	lot.set_process(false)
	shop.sim.set_process(false)
	var shot: bool = DisplayServer.get_name() != "headless"
	if shot: DirAccess.make_dir_recursive_absolute("res://.godot/gcars")
	var worst := 0
	var all: Array = lot.KINDS+lot.LUXURY
	for k in all.size():
		var guest := Node3D.new()
		var began := Time.get_ticks_usec()
		lot._bring(all[k],lot.PAINTS[k%lot.PAINTS.size()])
		worst = maxi(worst,Time.get_ticks_usec()-began)
		lot.drivers.append([weakref(guest),all[k],lot.PAINTS[k%lot.PAINTS.size()]])
		assert(lot.garage.size() == k+1 and lot.garage.values().filter(func(c): return c.visible and c != lot.car).is_empty())
		var body: MeshInstance3D = lot.car.get_node("Body")
		assert(lot.car.find_children("Wheel*","",true,false).size() == 4)
		if k < lot.KINDS.size():
			var painted := false
			for i in body.mesh.get_surface_count():
				var mat = body.get_surface_override_material(i)
				if mat and mat.albedo_color.is_equal_approx(Color(lot.PAINTS[k%lot.PAINTS.size()])): painted = true
			assert(painted)
		lot.arriving = true
		lot.distance = lot.ROAD
		lot.car.show()
		if shot:
			shop.sim.weather = "sun"
			for at in [["in",7.0],["out",7.0],["deep",-9.0]]:
				lot.distance = at[1]
				lot.arriving = at[0] != "out"
				lot._pose()
				for i in 30 if k == 0 else 3:
					shop.close = false
					shop.orbit_distance = 15.0
					shop.orbit_pitch = 32.0
					shop.orbit_yaw = 20.0
					shop.free_pan = Vector3(lot.CENTER-1.5,0,lot.MOUTH+at[1]+3.5)
					shop.frame_shop()
					await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://.godot/gcars/%s_%s.png" % [all[k],at[0]])
			lot.distance = lot.ROAD
			lot.arriving = true
		shop.sim.merchant.car.hide(); shop.sim.investor.car.hide()   # 멈춰 둔 차가 길을 막지 않게
		for i in 500: lot._process(0.02)
		assert(not lot.car.visible)
		guest.free()
		lot._process(0.02)
		assert(lot.car == lot.garage[all[k]] and lot.car.visible and not lot.arriving)
		for i in 500: lot._process(0.02)
		assert(not lot.car.visible and lot.drivers.is_empty())
	# 고르기: 같은 차가 연달아 오지 않고 고급차는 가끔
	var before := ""
	var rich := 0
	for i in 2000:
		var p: Array = lot._pick()
		assert(p[0] != before)
		before = p[0]
		if p[0] in lot.LUXURY: rich += 1
	assert(rich > 150 and rich < 340)
	print("가장 오래 걸린 차 꺼내기 ",worst/1000.0," 밀리초")
	print("GUEST CARS OK")
	quit()
