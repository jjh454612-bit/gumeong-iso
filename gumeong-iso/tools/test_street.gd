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
			var swings := 0   # 좌우로 방향을 바꾼 횟수: 떨면 안 된다 (대표님 2026-12-25)
			var lean := 0.0
			var last := 0.0
			for frame in 600:
				for cu in sim.customers:
					var motion: Vector2 = sim._walk_step(cu,cu.path[0]-cu.pos,cu.pace/30)
					cu.pos += motion
					if motion.is_zero_approx(): failed = true   # 길에서 멈추지 않는다
					if cu==fast:
						var turn := motion.angle()-last
						if absf(turn)>0.002:
							if turn*lean<0: swings += 1
							lean = turn
						last = motion.angle()
					gap = minf(gap,fast.pos.distance_to(slow.pos))
				if fast.pos.x>slow.pos.x+sim.GAP: break
			print(y," ",speed," ",fast.pos," ",slow.pos," gap ",gap," 방향 바꿈 ",swings)
			if fast.pos.x<=slow.pos.x+sim.GAP or swings>6: failed = true
	sim.customers.clear()
	var test := walker(3,7.46,0.6)
	sim.customers = [test,walker(3.62,7.46,0),walker(3.32,6.91,0),walker(3.32,8.01,0)]
	# 사방이 막혀도 멈추지 않고 뚫고 지나간다 (대표님 2026-12-25)
	for frame in 200:
		var motion: Vector2 = sim._walk_step(test,test.path[0]-test.pos,0.02)
		if motion.is_zero_approx(): failed = true
		test.pos += motion
	if test.pos.x<5.0:
		print("blocked fallback failed ",test.pos)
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
				elif not cu.path.is_empty() and not cu.has("via") and sim._inside_street(cu.pos,cu.pos).distance_to(cu.pos)>0.05:
					outside += 1
					if outside==1: print("밖 ",cu.state," ",cu.pos," ",cu.path," ",cu.keys())
		print("crowd remaining ",sim.customers.size()," outside ",outside)
		for cu in sim.customers: print("left ",cu.pos," ",cu.path)
		if not sim.customers.is_empty() or outside>0: failed = true
	print("street tests: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
