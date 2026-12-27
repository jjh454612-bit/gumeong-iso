extends SceneTree
# 지나가는 차가 다른 차와 안 겹치는지, 대형마트에서 코너 알바가 저녁에 나가고 아침에 돌아오는지 (대표님 2026-12-26)
# "mart"를 주면 대형마트, 아니면 구멍가게
var shop; var sim
func _initialize(): run.call_deferred()
func box(c: Node3D) -> Rect2:
	var b: AABB = c.get_meta("test_box") if c.has_meta("test_box") else shop.weather_fx.lighting._aabb_of(c)
	c.set_meta("test_box",b)
	var w: AABB = c.global_transform*b
	return Rect2(w.position.x,w.position.z,w.size.x,w.size.z).grow(-0.25)
func run():
	var mart := "mart" in OS.get_cmdline_user_args() or "mart" in OS.get_cmdline_args()
	seed(5)
	shop = load("res://shop3d/shop.tscn").instantiate(); sim = shop.sim
	var p := "res://.godot/traffic_%d_" % Time.get_ticks_usec()
	sim.layout_path = p+"l.cfg"; sim.decor_path = p+"d.cfg"
	var cfg := ConfigFile.new()
	if mart: for key in ["expanded","mart","large_mart"]: cfg.set_value("merchant",key,true)
	cfg.set_value("wallet","money",5000000); cfg.save(sim.decor_path)
	root.add_child(shop)
	for i in 6: await process_frame
	sim.goals.daily.popped = true
	var placed := []
	if mart:
		for kind in sim.CORNERS.keys().slice(0,4):
			var f: Dictionary = sim.make_fixture(kind); sim.furniture.append(f)
			var ok := false
			for y in range(sim.first_row,sim.ROWS):
				for x in sim.COLS:
					f.cell = Vector2i(x,y)
					if (y-sim.first_row)%5!=0: continue
					if sim.validate(false)=="": ok = true; break
				if ok: break
			if not ok: sim.furniture.erase(f); continue
			shop.build_fixture(f)
			f.employee = {"title":"코너%d"%placed.size(),"look":sim.STAFF_CANDIDATES[placed.size()],"stats":[50,50,50,50,50],"progress":1.0}
			placed.append(f)
		sim._rebuild_nav()
		sim.day_t = 40
		for i in 64: await process_frame
		assert(placed.size() >= 2 and placed.all(func(f): return sim.staff.manned(f) and sim.staff.view.actors.has(f.employee.title)))
		sim.day_t = 72
		for i in 32: await process_frame
		assert(placed.all(func(f): return f.employee.off and not sim.staff.view.actors.has(f.employee.title)) and sim.staff.view.leaving.size() == placed.size())
		for i in 32*30: await process_frame
		assert(sim.staff.view.leaving.is_empty())
		sim.day_t = 119.8
		for i in 32*25: await process_frame
		for f in placed:
			assert(sim.staff.manned(f))
			var spot: Vector3 = f.model.transform*sim.staff.view.CORNER_SPOT[f.kind]
			assert(sim.staff.view.actors[f.employee.title].actor.position.distance_to(spot) < 0.05)
		print("코너 알바 출퇴근 ",placed.size())
	var passes := 0
	var seen := false
	var hits := 0
	for i in 32*(330 if mart else 400):
		await process_frame
		if i%(32*25) == 0 and not sim.pending.has("candy"):
			sim.money = 5000000
			sim.selected_product = "candy"
			sim.pending["candy"] = {"amount":10,"remaining":10,"time":5.0,"free":false}
			sim._send_truck()
		if i%(32*130) == 32*9: sim.merchant.call_over()
		if i == 32*200: shop.post.deliver()
		var t = shop.traffic
		if t.car == null: continue
		if t.car.visible and not seen: passes += 1
		seen = t.car.visible
		if not seen: continue
		for c in t.others():
			if absf(c.global_position.x-t.car.position.x) < 13 and box(c).intersects(box(t.car)):
				c.remove_meta("test_box")   # 문이 열렸을 때 잰 크기일 수 있어 지금 크기로 다시 잰다
				if not box(c).intersects(box(t.car)): continue
				hits += 1
				if hits < 6: print("겹침 ","장사꾼" if c==sim.merchant.car else "부엉이" if c==sim.investor.car else "우편" if c==shop.post.truck else "배달" if c==shop.delivery.van else "지하"," ",c.name," ",c.global_position," ",t.car.position," 속도 ",t.speed)
	print("지나간 차 ",passes," 겹친 순간 ",hits)
	assert(passes >= 4 and hits == 0)
	print("TRAFFIC OK")
	quit()
