extends SceneTree
# 테이블·전자레인지·분리수거함 보관과 판매, 화질 자동, 강화한 진열대의 판매가
func _initialize(): run.call_deferred()
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var sim = shop.sim
	var p := "res://.godot/stash_%d_" % Time.get_ticks_usec()
	sim.layout_path = p+"l.cfg"
	sim.decor_path = p+"d.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("merchant","expanded",true)
	cfg.set_value("wallet","money",5000000)
	cfg.save(sim.decor_path)
	root.add_child(shop)
	for i in 4: await process_frame
	sim._set_mode("edit")
	for kind in ["shelf","snack_table","microwave_counter","recycling_station"]:
		sim.decor.owned[kind] = true
		assert(shop.layout.add_fixture(kind),kind)
		shop.layout.commit()
	sim._set_mode("")
	await process_frame
	var table: Dictionary = sim.furniture.filter(func(f): return f.kind == "snack_table")[0]
	shop.delivery.stocker.cleaner.put(table,"trash_cup")
	sim._new_guest("")
	var guest: Dictionary = sim.customers[0]
	guest.cell = sim.DOOR
	guest.pos = Vector2(sim.DOOR)
	guest.use = table
	guest.chair = 1
	guest.state = "use"
	guest.wait = 4.0
	sim._set_mode("edit")
	var boxed: int = sim.decor.storage.size()
	assert(shop.layout.can_sell(table) and shop.layout.sell(table,true))
	assert(sim.decor.storage.size() == boxed+1 and not guest.has("use") and guest.state == "exit")
	var oven: Dictionary = sim.furniture.filter(func(f): return f.kind == "microwave_counter")[0]
	assert(shop.layout.sell(oven,true))
	var station: Dictionary = sim.furniture.filter(func(f): return f.kind == "recycling_station")[0]
	var money: int = sim.money
	assert(shop.layout.sell(station) and sim.money > money)
	shop.layout.add_stored(boxed)
	assert(sim.furniture.back().kind == "snack_table" and shop.layout.total_cost() == 0)
	shop.layout.commit()
	sim._set_mode("")
	for i in 32*8: await process_frame
	assert(not guest in sim.customers or guest.state != "use")
	# 강화한 만큼 비싸게
	var shelf: Dictionary = sim.furniture.filter(func(f): return f.get("storage","") == "shelf")[0]
	var ramen: Dictionary = sim._item("ramen")
	var plain: int = sim.sale_price(ramen)
	shelf.stars = 5
	assert(sim.sale_price(ramen) == roundi(plain*1.05/10.0)*10)
	assert(sim.sale_price(sim._item("drink")) == sim._item("drink").price)
	# 화질: 세 번 잇달아 느릴 때만 한 단계
	var auto = shop.get_node("AutoQuality")
	var audio = root.get_node("ShopAudio")
	var was := [audio.quality,audio.auto_quality]
	audio.quality = 2
	for rate in [10,10,30,10,10]: auto.judge(rate)
	assert(audio.quality == 2)
	auto.judge(10)
	assert(audio.quality == 1)
	audio.quality = was[0]
	audio.auto_quality = was[1]
	audio.save_settings()
	print("PASS")
	quit()
