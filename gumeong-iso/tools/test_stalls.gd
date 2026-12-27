extends SceneTree
# 코너 손님: 진열대 앞까지 걸어가 고르고, 계산대에서 계산하고, 산 만큼만 재고가 준다. 창으로 띄우면 찍는다
var shop; var sim
func _initialize(): run.call_deferred()
func run():
	var big := not "mart" in OS.get_cmdline_user_args()
	var windowed := DisplayServer.get_name() != "headless"
	shop = load("res://shop3d/shop.tscn").instantiate(); sim = shop.sim
	var p := "res://.godot/stalls_%d_" % Time.get_ticks_usec()
	sim.layout_path = p+"l.cfg"; sim.decor_path = p+"d.cfg"
	var cfg := ConfigFile.new()
	for key in ["expanded","mart"]+(["large_mart"] if big else []): cfg.set_value("merchant",key,true)
	cfg.set_value("wallet","money",5000000); cfg.save(sim.decor_path)
	root.add_child(shop)
	for i in 6: await process_frame
	sim.goals.daily.popped = true
	sim.weather = "sunny"
	var kinds: Array = (sim.CORNERS.keys().slice(4) if "b" in OS.get_cmdline_user_args() else sim.CORNERS.keys().slice(0,4)) if big else ["corner_meat","corner_produce"]
	var placed := []
	for kind in ["shelf","shelf"]+kinds:
		var f: Dictionary = sim.make_fixture(kind); sim.furniture.append(f)
		var ok := false
		for y in range(sim.first_row,sim.ROWS):
			for x in sim.COLS:
				f.cell = Vector2i(x,y)
				if (kind=="shelf" and y<sim.ROWS-3) or (kind!="shelf" and (y-sim.first_row)%5!=0): continue
				if sim.validate(false)=="": ok = true; break
			if ok: break
		if not ok: sim.furniture.erase(f); continue
		shop.build_fixture(f)
		if kind=="shelf":
			for j in f.slots.size(): f.slots[j] = "candy"
		else:
			placed.append(f)
			f.employee = {"title":"알바%d"%placed.size(),"look":"rabbit","stats":[50,50,50,50],"grade":"D","pay":0} if sim.staff.workers.is_empty() else sim.staff.workers[0].duplicate()
			for id in f.stock: f.stock[id] = 500; f.begun[id] = true
	sim._rebuild_nav()
	print("놓은 코너 ",placed.map(func(f): return f.kind))
	assert(placed.size()>=2)
	var before := {}
	for f in placed: before[f.kind] = f.stock.values().reduce(func(a,b): return a+b)
	var stood := {}
	var shots := {}
	var sold := {}
	var pays := 0
	var last := {}
	sim.set_process(false); shop.set_process(windowed)
	for i in 32*150:
		for f in sim.furniture:
			if f.has("slots") and f.kind=="shelf": f.slots.fill("candy")
		sim._process(1.0/32)
		if sim.day_t>150: sim.day_t = 20
		for cu in sim.customers:
			if cu.state=="browse" and cu.path.is_empty():
				stood[cu.stall.kind] = stood.get(cu.stall.kind,0)+1
				var spot: Array = sim.stalls.SPOTS[cu.stall.kind][cu.stall_spot]
				assert(Vector2(cu.pos).distance_to(sim.stalls._cell(sim,cu.stall,spot[0],spot[1]))<0.01)
				if windowed and not shots.has(cu.stall.kind) and cu.wait<0.9:
					shots[cu.stall.kind] = true
					for k in 12: await process_frame
					var at: Vector3 = cu.stall.model.position
					sim.goals.hide()
					for layer in shop.find_children("*","CanvasLayer",true,false): layer.hide()
					shop.set_process(false)
					shop.camera.size = 17; shop.camera.global_position = at+Vector3(24,30,34); shop.camera.look_at(at+Vector3.UP)
					await process_frame
					await RenderingServer.frame_post_draw
					var im := root.get_texture().get_image(); im.resize(960,540); im.save_png("res://.godot/more/stall_%s.png"%cu.stall.kind)
					shop.set_process(true)
			if last.get(cu.node)=="pay" and cu.state!="pay":
				pays += 1
				assert(not cu.has("stall_bag"))
			last[cu.node] = cu.state
		if windowed and i%4==0: await process_frame
	var visits := 0
	for f in placed:
		sold[f.kind] = before[f.kind]-f.stock.values().reduce(func(a,b): return a+b)
		for id in f.get("held",{}): assert(f.held[id]>=0)
		visits += int(stood.has(f.kind))
	print("계산 ",pays," 팔린 코너 물건 ",sold," 들른 코너 ",stood.keys())
	assert(pays>5 and visits==placed.size())
	print("STALLS OK")
	quit()
