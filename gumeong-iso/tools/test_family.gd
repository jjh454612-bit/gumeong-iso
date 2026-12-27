extends SceneTree
# 같은 가구는 하나만 강화해도 모두 오르고, 매력도는 한 번만 센다. 코너는 따로 (대표님 2026-12-26)
var shop; var sim
func _initialize(): run.call_deferred()
func enter(p: String, cfg = null):
	if shop: shop.queue_free(); await process_frame
	shop = load("res://shop3d/shop.tscn").instantiate(); sim = shop.sim
	sim.layout_path = p+"l.cfg"; sim.decor_path = p+"d.cfg"
	if cfg: cfg.save(sim.decor_path)
	root.add_child(shop); current_scene = shop
	for i in 6: await process_frame
	sim.goals.daily.popped = true
func add(kind: String, x: int, y: int) -> Dictionary:
	var f: Dictionary = sim.make_fixture(kind); f.cell = Vector2i(x,y)
	sim.furniture.append(f); shop.build_fixture(f)
	return f
func run():
	var p := "res://.godot/family_%d_" % Time.get_ticks_usec()
	var cfg := ConfigFile.new()
	cfg.set_value("wallet","money",9000000)
	await enter(p,cfg)
	sim.money = 9000000; sim.decor.gems = 900
	var U = sim.Upgrade
	for f in sim.furniture.duplicate():
		if not sim.is_counter(f): f.model.queue_free(); sim.furniture.erase(f)
	var base: int = sim.staff.attraction()
	var a := add("shelf",2,2); var one: int = sim.staff.attraction()
	var b := add("shelf",4,2); var c := add("shelf",4,4)
	sim.decor.owned.fridge = true; sim.decor.owned.shelf = true
	var cold := add("fridge",0,2)
	var with_cold: int = sim.staff.attraction()
	assert(one == base+sim.staff.charm_of("shelf") and with_cold == one+sim.staff.charm_of("fridge"))
	sim.decor.storage.append({"kind":"shelf","stars":0,"pity":0,"paid":0})
	sim._rebuild_nav()
	print("배치 ",sim.validate())
	assert(sim.validate() == "" and sim.save_layout())
	# 재고가 있는 채로 하나만 강화
	for f in [a,b,c]: for i in f.slots.size(): f.slots[i] = "candy"; f.want[i] = "candy"
	var stock: int = sim._stock_count("candy")
	assert(U.attempt(sim,b,false,99) == "아깝다!" and a.pity == 2 and c.pity == 2 and cold.pity == 0)
	var money: int = sim.money
	for i in 3: assert(U.attempt(sim,b,false,0) == "강화 성공!")
	assert(money-sim.money == 300+600+1000)   # 한 번 값만 낸다
	assert([a,b,c].all(func(f): return f.stars == 3 and f.pity == 0 and f.slots.size() == U.capacity(f,3)) and cold.stars == 0)
	assert(sim.decor.storage.back().stars == 3 and sim._stock_count("candy") == stock)
	assert(sim.staff.attraction() == with_cold+3 and sim.staff.fixture_charm(c) == sim.staff.charm_of("shelf")+3)
	# 강화 목록에는 종류마다 한 줄
	shop.layout.upgrade.open_list()
	var rows: Array = shop.layout.upgrade.find_children("*","Button",true,false).filter(func(x): return x.accessibility_name.begins_with(sim.label_of("shelf")+" "))
	print("진열대 줄 ",rows.size())
	assert(rows.size() == 1)
	shop.layout.upgrade.hide()
	# 새로 사는 것도 같은 별로
	sim._set_mode("edit")
	assert(shop.layout.add_fixture("shelf"))
	var fresh: Dictionary = sim.furniture.back()
	assert(fresh.stars == 3 and fresh.slots.size() == U.capacity(fresh,3))
	shop.layout.cancel()
	sim._save_stock()
	# 따로 강화했던 예전 저장은 높은 쪽에 맞춘다
	var old := ConfigFile.new()
	assert(old.load(sim.decor_path) == OK)
	var ups: Array = old.get_value("stock","upgrades")
	var seen := 0
	for u in ups:
		if u.kind == "shelf": seen += 1; u.stars = 4 if seen == 2 else 0
	assert(seen == 3)
	old.set_value("stock","upgrades",ups); old.save(sim.decor_path)
	await enter(p)
	var again: Array = sim.furniture.filter(func(f): return f.kind == "shelf")
	print("다시 ",again.map(func(f): return [f.stars,f.slots.size(),f.base_slots]))
	assert(again.size() == 3 and again.all(func(f): return f.stars == 4 and f.slots.size() == sim.Upgrade.capacity(f,4)))
	assert(sim._stock_count("candy") == stock)
	print("FAMILY OK")
	quit()
