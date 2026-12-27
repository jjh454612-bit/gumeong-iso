extends SceneTree
# 나무와 편의점 가구의 독립 강화, 레일 전환, 저장 복원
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
func rows() -> Array:
	shop.layout.upgrade.open_list()
	var out: Array = shop.layout.upgrade.find_children("*","Button",true,false).filter(func(b): return b.is_visible_in_tree() and b.accessibility_name != "").map(func(b): return b.accessibility_name)
	shop.layout.upgrade.hide()
	return out
func run():
	var p := "res://.godot/chain_%d_" % Time.get_ticks_usec()
	var cfg := ConfigFile.new()
	cfg.set_value("wallet","money",9000000)
	await enter(p,cfg)
	sim.money = 90000000; sim.decor.gems = 9000
	var U = sim.Upgrade
	for f in sim.furniture.duplicate():
		if not sim.is_counter(f): f.model.queue_free(); sim.furniture.erase(f)
	var desk: Dictionary = sim._counter()
	var a := add("shelf",2,2); var b := add("shelf",4,2); var c := add("cvs_shelf",4,4)
	sim._rebuild_nav()
	assert(sim.validate() == "" and sim.save_layout())
	sim.decor.storage.append({"kind":"shelf","stars":0,"pity":0,"paid":0})
	for f in [a,b]:
		for start in range(0,f.slots.size(),f.width): sim._set_section(f,start,"candy")
		f.slots.fill("candy")
	var stock: int = sim._stock_count("candy")
	# 매력도: 나무와 신형이 같이 있어도 좋은 쪽 하나만
	assert(sim.staff.attraction() == sim.staff.fixture_charm(desk)+sim.staff.charm_of("cvs_shelf"))
	print("구멍가게 목록 ",rows())
	assert(rows().filter(func(n): return n.contains("진열대")).size() == 2)
	for i in 5:
		assert(U.attempt(sim,a,true,0) == "강화 성공!" and U.attempt(sim,desk,true,0) == "강화 성공!")
	assert(a.kind == "shelf" and b.stars == 5 and c.stars == 0 and desk.kind == "counter")
	assert(U.attempt(sim,a,true,0) == "" and U.attempt(sim,desk,true,0) == "")
	sim.merchant.expanded = true; sim.merchant.apply_size(sim); sim._rebuild_nav()
	assert(sim.decor.storage.back().kind == "shelf" and sim.decor.storage.back().stars == 5)
	assert(sim._stock_count("candy") == stock and sim.validate() == "")
	for i in 3: await process_frame
	assert(a.goods.size() == a.base_slots and a.goods.filter(func(g): return g != null and g.visible).size() == U.visible_count(40,40,a.slots.size()))
	var low := add("shelf",0,1)
	assert(U.attempt(sim,low,true,0) == "" and low.stars == 5 and c.stars == 0)
	low.model.queue_free(); sim.furniture.erase(low)
	var wood := desk
	desk = add("cvs_counter",3,0)
	desk.turn = wood.turn
	desk.cell = wood.cell
	wood.cell = Vector2i(0,3)
	wood.turn = 0
	assert(sim.validate() == "",sim.validate())
	sim._rebuild_nav()
	for i in 10:
		if i == 5: assert(U.price(c) == 168000 and U.price(desk) == 168000 and U.chance(c) == 50)
		assert(U.attempt(sim,c,true,0) == "강화 성공!" and U.attempt(sim,desk,true,0) == "강화 성공!")
	assert(a.stars == 5 and wood.stars == 5 and c.stars == 10 and c.slots.size() == 114)
	assert(sim.belt_ready(desk) and not sim.belt_allowed(desk))
	assert(sim.staff.attraction() == sim.staff.fixture_charm(desk)+sim.staff.charm_of("cvs_shelf")+10)
	assert(rows().filter(func(n): return n.contains("진열대")).size() == 2)
	sim.merchant.mart = true
	assert(rows().any(func(n): return n.contains("계산대 바꾸기")))
	assert(sim.make_belt(desk) and desk.kind == sim.BELT and desk.stars == 10 and sim.installed("cvs_counter"))
	var fresh: Dictionary = sim.make_fixture("cvs_counter")
	U.join(sim,fresh)
	assert(fresh.stars == 0)
	sim.merchant.mart = false
	sim._save_stock()
	assert(sim.save_layout() and sim.decor.save())
	await enter(p)
	assert(sim.merchant.expanded and sim._stock_count("candy") == stock)
	assert(sim.furniture.map(func(f): return [f.kind,f.stars]) == [["counter",5],["shelf",5],["shelf",5],["cvs_shelf",10],["belt_counter",10]])
	sim.decor.owned.cvs_shelf = true
	sim.decor.open_build_tab(0)
	assert(sim.decor.buttons.has("shelf") and sim.decor.buttons.has("counter"))
	sim.decor.modal.hide()
	sim._set_mode("edit")
	assert(shop.layout.add_fixture("cvs_shelf"))
	assert(shop.layout.selected.stars == 10)
	shop.layout.cancel()
	# 편의점에서 배치 중 나무 가구를 5성으로 올려도 취소 후 종류가 유지된다.
	var held: Dictionary = sim.furniture[0]
	held.stars = 4
	sim._set_mode("edit")
	assert(U.attempt(sim,held,true,0) == "강화 성공!")
	shop.layout.cancel()
	assert(held.kind == "counter" and held.stars == 5)
	print("CHAIN OK")
	quit()
