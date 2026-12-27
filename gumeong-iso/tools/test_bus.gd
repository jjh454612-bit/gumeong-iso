extends SceneTree
# 버스정류장·지하철역: 버스가 와서 서고 손님이 내리고 타는지, 지하철로 오가는지, 버스가 다른 차와 겹치지 않는지. 창으로 띄우면 찍는다
func _initialize(): run.call_deferred()
func start(keys: Array):
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var tag := str(Time.get_ticks_usec())
	shop.sim.layout_path = "res://.godot/bus_%s_layout.cfg" % tag
	shop.sim.decor_path = "res://.godot/bus_%s_decor.cfg" % tag
	var cfg := ConfigFile.new()
	for key in keys: cfg.set_value("merchant",key,true)
	cfg.save(shop.sim.decor_path)
	root.add_child(shop)
	current_scene = shop
	return shop
func look(shop, name: String, at: Vector3, far: float, yaw: float, pitch: float):
	for i in 8:
		shop.sim.weather = "sun"
		shop.close = false
		shop.orbit_distance = far
		shop.orbit_pitch = pitch
		shop.orbit_yaw = yaw
		shop.free_pan = at
		shop.frame_shop()
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/bus/%s.png" % name)
func run():
	var shot: bool = DisplayServer.get_name() != "headless"
	if shot: DirAccess.make_dir_recursive_absolute("res://.godot/bus")
	for keys in [["expanded","mart"],["expanded","mart","large_mart"]]:
		var shop = start(keys)
		for i in 5: await process_frame
		var line = shop.front.bus_line
		assert(line.bus and line.has_subway() == (keys.size() == 3))
		seed(5)
		shop.set_process(false)
		shop.sim.set_process(false)
		line.set_process(false)
		if shop.front.underground: shop.front.underground.set_process(false)
		var got_off := 0
		var boarded := 0
		var up := 0
		var down := 0
		var stops := 0
		var overlap := 0
		var known := {}
		var before := ""
		var halt := 0.0
		var longest := 0.0
		var shown := {}
		for frame in 30*240:
			var dt := 1.0/30
			shop.sim._process(dt)
			line._process(dt)
			if shop.front.underground: shop.front.underground._process(dt)
			if line.stage == "stop" and before != "stop": stops += 1
			before = line.stage
			halt = halt+dt if line.stage == "stop" else 0.0
			longest = maxf(longest,halt)
			var here := {}
			for cu in shop.sim.customers:
				var id: int = cu.node.get_instance_id()
				here[id] = [cu.state,cu.get("via",""),cu.has("boarding")]
				if not known.has(id):
					if cu.get("via","") == "bus": got_off += 1
					if cu.get("via","") == "subway": up += 1
				assert(cu.pos.is_finite())
			for id in known:
				if here.has(id) or known[id][0] != "away": continue
				if known[id][1] == "bus": boarded += 1; assert(known[id][2])
				if known[id][1] == "subway": down += 1
			known = here
			if line.bus.visible:
				for c in line._cars():
					var d: Vector3 = (c.global_position-line.bus.global_position).abs()
					if d.x < 8.6 and d.z < 3.0: overlap += 1
			if shot and keys.size() == 3:
				shop._process(dt)
				if frame%30 == 0: await process_frame
				var x: float = line.stop()
				if line.stage == "stop" and line.riders == 1 and line.open > 0.95 and not shown.has("a") and stops > 1:
					shown.a = 1
					await look(shop,"stop",Vector3(x+2,0,22),20,-28,32)
					await look(shop,"wide",Vector3(-12,0,18),44,-20,36)
				if line.waiting.size() >= 2 and line.stage == "" and not shown.has("b"):
					shown.b = 1
					await look(shop,"wait",Vector3(x,0,22),16,20,30)
				if shop.sim.customers.any(func(cu): return cu.get("via","") == "subway" and line.height(shop.world_point(cu.pos)) < -1.0) and not shown.has("c"):
					shown.c = 1
					await look(shop,"subway",Vector3(line.shop.front.sidewalk.subway_x,0,20),18,42,38)
		print(keys.size()," 정차 ",stops," 내림 ",got_off," 탐 ",boarded," 지하철 올라옴 ",up," 내려감 ",down," 차 겹침 ",overlap," 남은 손님 ",shop.sim.customers.size())
		assert(longest < 30.0)   # 손님 둘이 문 앞에서 서로 밀면 버스가 못 떠났다
		assert(stops >= 3 and got_off > 0 and boarded > 0 and overlap == 0)
		if keys.size() == 3: assert(up > 0 and down > 0)
		shop.free()
	print("BUS OK")
	quit()
