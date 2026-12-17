extends SceneTree

func _initialize():
	run.call_deferred()

func walker(x, y, speed, direction=1) -> Dictionary:
	return {"pos":Vector2(x,y), "pace":speed, "state":"away",
		"path":[Vector2(3+direction*10,y)], "end":3+direction*10}

func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var sim = shop.sim
	var prefix := "res://.godot/street_%s_" % Time.get_ticks_usec()
	sim.layout_path = prefix+"layout.cfg"
	sim.decor_path = prefix+"decor.cfg"
	root.add_child(shop)
	await process_frame
	var failed := false
	for y in [6.86,7.1,7.45,7.75,8.08]:
		for speed in [0.3,0.58,-0.3]:
			var direction := signf(speed)
			var slow := walker(3,y,absf(speed),direction)
			var fast := walker(1.8,y,0.6)
			sim.customers = [slow,fast]
			var gap := INF
			for frame in 600:
				for cu in sim.customers:
					var motion: Vector2 = sim._walk_step(cu,cu.path[0]-cu.pos,cu.pace/30)
					cu.pos += motion
					gap = minf(gap,fast.pos.distance_to(slow.pos))
				if fast.pos.x>slow.pos.x+sim.GAP: break
			print(y," ",speed," ",fast.pos," ",slow.pos," gap ",gap)
			if fast.pos.x<=slow.pos.x+sim.GAP or gap<sim.GAP-0.001: failed = true
	sim.customers.clear()
	var test := walker(3,7.46,0.6)
	sim.customers = [test,walker(3.62,7.46,0),walker(3.32,6.91,0),walker(3.32,8.01,0)]
	if not sim._walk_step(test,Vector2.RIGHT,0.02).normalized().is_equal_approx(Vector2.RIGHT):
		print("blocked fallback failed")
		failed = true
	sim.customers.clear()
	sim.mode = "edit"
	for trial in [712,1001,365]:
		seed(trial)
		var outside := 0
		for frame in 4500:
			if frame<1200 and frame%30==0: sim._spawn_customer()
			for cu in sim.customers.duplicate():
				if not sim._update_customer(cu,1.0/30):
					sim.customers.erase(cu)
				elif not cu.path.is_empty() and not sim._on_walkway(cu,cu.pos):
					outside += 1
		print("crowd remaining ",sim.customers.size()," outside ",outside)
		for cu in sim.customers: print("left ",cu.pos," ",cu.path)
		if not sim.customers.is_empty() or outside>0: failed = true
	print("street tests: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
