extends SceneTree
# 손님 제한 없음과 계산대별 줄 (대표님 2026-12-22): 붐벼도 들어오고, 줄이 따로 서고, 모두 계산하고 나가는지
const CROWD := 12
var sim
var shop

func _initialize():
	run.call_deferred()

func place(kind: String, cell: Vector2i, turn: int) -> void:
	var f: Dictionary = sim.make_fixture(kind)
	f.cell = cell
	f.turn = turn
	sim.furniture.append(f)
	if f.has("slots"): f.slots = f.slots.map(func(_s): return "candy")
	shop.build_fixture(f)

func run():
	var prefix := "res://.godot/crowd_%d_" % Time.get_ticks_usec()
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.layout_path = prefix+"layout.cfg"
	sim.decor_path = prefix+"decor.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("merchant","expanded",true)
	cfg.set_value("staff","workers",[{"look":sim.STAFF_CANDIDATES[0],"title":sim.staff.NAMES[0],"stats":[60,60,60,60,60],"progress":1.0}])
	assert(cfg.save(sim.decor_path)==OK)
	root.add_child(shop)
	sim.set_process(false)
	place("shelf",Vector2i(5,1),1)
	place("counter",Vector2i(1,2),1)
	sim._rebuild_nav()
	assert(sim.validate()=="" and sim.staff.desks().size()==2)
	seed(5)
	# 줄 자리는 계산대마다 네 칸 이상이고 서로 겹치지 않는다
	var used := {}
	for desk in sim.staff.desks():
		var line: Array = sim._line_of(desk)
		assert(line.size()>=sim.LINE_MIN and line[0]==sim._stand_cell(desk))
		for i in line.size():
			assert(not used.has(line[i]))
			used[line[i]] = true
			if i and i<sim.LINE_MIN: assert(line[i].distance_squared_to(line[i-1])==1)
	# 문 앞에 온 손님은 안에 몇 명이 있든 절반 넘게 들어온다
	for i in CROWD:
		sim._spawn_customer()
		var cu = sim.customers.back()
		for attempt in 50:
			cu.state = "pass"
			cu.pos = Vector2(sim.DOOR.x,sim.WALK_R)
			cu.path = []
			sim._update_customer(cu,0.01)
			if cu.state=="enter": break
		assert(cu.state=="enter")
		cu.cell = sim.DOOR
		cu.pos = Vector2(sim.DOOR)-Vector2(0,1+0.4*i)
	assert(sim._inside_count()==CROWD)
	# 두 계산대를 다 쓰고, 한 달 안에 모두 나간다
	var money: int = sim.money
	var tills := {}
	var crowd: Array = sim.customers.duplicate()
	for step in 4000:
		sim.customers = sim.customers.filter(func(c): return c in crowd)   # 새 손님은 빼고 본다
		sim.spawn_t = 99.0
		sim._process(0.05)
		for cu in crowd:
			if cu.state=="pay": tills[cu.get("register",sim._counter()).cell] = true
		if crowd.all(func(c): return c.state in ["away","to_seat","rest","return_walk"]): break
	assert(crowd.all(func(c): return c.state in ["away","to_seat","rest","return_walk"]))
	assert(tills.size()==2 and sim.money>=money+CROWD*100 and sim.checkout.is_empty())
	print("CROWD OK")
	quit()
