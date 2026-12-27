extends SceneTree
# 옛날 오락기와 인형뽑기: 산 손님이 한 판 하고 동전을 넣고 나가는지, 도중에 치우거나 저장해도 멀쩡한지 (대표님 2026-12-26)
var shop; var sim
func _initialize(): run.call_deferred()
func enter(p: String):
	if shop: shop.free()
	shop = load("res://shop3d/shop.tscn").instantiate(); sim = shop.sim
	sim.layout_path = p+"l.cfg"; sim.decor_path = p+"d.cfg"
	root.add_child(shop)
	await process_frame
func seconds(t: float):
	for i in int(t*32): await process_frame
func run():
	seed(7)
	var p := "res://.godot/play_%d_" % Time.get_ticks_usec()
	var cfg := ConfigFile.new()
	cfg.set_value("wallet","money",90000); cfg.save(p+"d.cfg")
	await enter(p)
	sim.goals.daily.popped = true; sim.daily_window.hide()
	assert(sim.decor.unlocked("arcade") and not sim.decor.unlocked("claw_machine"))
	sim.decor.owned.claw_machine = true
	for k in ["arcade","claw_machine"]:
		var before: int = sim.money
		sim._set_mode("edit"); assert(shop.layout.add_fixture(k)); shop.layout.commit(); shop.layout.confirm(); sim._set_mode("")
		assert(sim.installed(k) and before-sim.money == sim.merchant.FURNITURE[k][1])
	sim._set_mode("edit"); shop.layout.add_fixture("shelf"); shop.layout.commit(); shop.layout.confirm(); sim._set_mode("")
	for f in sim.furniture: if f.kind=="shelf": for i in f.slots.size(): f.want[i] = "candy"; f.slots[i] = "candy"
	assert(sim.validate()=="")
	var arcade: Dictionary = sim.furniture.filter(func(f): return f.kind=="arcade")[0]
	var claw: Dictionary = sim.furniture.filter(func(f): return f.kind=="claw_machine")[0]
	for f in [arcade,claw]:
		var n: int = sim.play.count
		var money: int = sim.money
		var guest := await send(f)
		assert(sim.seated(guest) == (f.kind=="arcade"))
		await seconds(2.4)
		if f.kind=="arcade":
			assert(f.model.find_child("arcade_Screen",true,false).material_override != null)
			var actor: Node3D = shop.actors[guest.get("id")] if guest.has("id") else null
			if actor: assert(actor.position.distance_to(f.model.transform*sim.play.SEAT)<1.2)
		else: assert(f.model.find_child("claw_machine_Claw",true,false).position.distance_to(f.claw_home)>0.2)
		# 하는 동안 다른 손님은 이 기계를 고르지 않는다
		for i in 60:
			var other: Dictionary = sim.play.pick()
			assert(other.is_empty() or not is_same(other,f))
		await seconds(5)
		assert(sim.play.count >= n+1 and sim.money >= money+sim.play.GAMES[f.kind][0] and not sim.play.running.any(func(c): return is_same(c,guest)))
		if sim.play.running.any(func(c): return is_same(c.game,f)): continue   # 다른 손님이 이어서 하는 중
		if f.kind=="arcade": assert(f.model.find_child("arcade_Screen",true,false).material_override == null)
		else: assert(f.model.find_child("claw_machine_Claw",true,false).position.is_equal_approx(f.claw_home))
		await seconds(12)
		assert(not sim.customers.any(func(c): return is_same(c,guest) and c.state in ["use","use_go"]))
	# 하는 도중에 기계를 치우면 손님은 그냥 나간다
	var last := await send(arcade)
	await seconds(1)
	sim._set_mode("edit"); shop.layout.selected = arcade
	sim.save_layout(); sim.decor.save(); sim._set_mode("")
	await enter(p)
	assert(sim.installed("arcade") and sim.installed("claw_machine") and sim.validate()=="")
	print("PLAY OK")
	quit()
## 들어와 있는 손님 하나를 기계로 보낸다
func send(f: Dictionary) -> Dictionary:
	var guest := {}
	for i in 3000:
		await process_frame
		for cu in sim.customers:
			if cu.state=="in" and sim.in_room(cu.cell) and guest.is_empty(): guest = cu
		if not guest.is_empty(): break
	assert(not guest.is_empty())
	var way: Array = sim._path(guest.cell,sim._stand_cell(f))
	assert(not way.is_empty())
	sim.stalls.drop(guest)
	guest.use = f; guest.state = "use_go"; guest.path = way
	for i in 1500:
		if guest.state=="use": break
		await process_frame
	assert(guest.state=="use")
	return guest
