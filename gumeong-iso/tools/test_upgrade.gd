extends SceneTree

const U = preload("res://shop3d/upgrade.gd")
var prefix := "res://.godot/upgrade_%d" % Time.get_ticks_usec()
var shop
var sim

func _initialize() -> void:
	run.call_deferred()

func load_shop() -> void:
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.layout_path = prefix+"_layout.cfg"
	sim.decor_path = prefix+"_decor.cfg"
	root.add_child(shop)

func install(kind: String) -> Dictionary:
	sim.decor.owned[kind] = true
	sim._set_mode("edit")
	shop.layout.add_fixture(kind)
	var f: Dictionary = shop.layout.selected
	assert(f.kind == kind and f.stars == 0)
	shop.layout.confirm()
	assert(not sim.edit_mode)
	return f

func check_models() -> void:
	var tested := 0
	for kind in sim.EQUIPMENT + sim.STORE_FIXTURES.keys() + sim.merchant.FURNITURE.keys():
		var f: Dictionary = sim.make_fixture(kind)
		if not U.eligible(f) or sim.is_counter(f): continue
		f.stars = 5
		U.resize_storage(f)
		assert(f.slots.size() == U.capacity(f.base_slots,5))
		if f.storage == "shelf": f.want.fill("candy")
		f.slots.assign(f.want)
		shop.build_fixture(f)
		assert(f.goods.size()==f.base_slots)
		if not f.storage in sim.AUTO_STORAGE:
			assert(f.goods.all(func(g): return g != null and g.visible))
			var count: int = f.slots.size()
			for i in count:
				assert(shop.product_index(f,i) < f.base_slots)
				f.slots[i] = ""
				shop.sync_goods(f)
				var shown: int = f.goods.filter(func(g): return g.visible).size()
				assert(shown == roundi(float(count-i-1)*f.base_slots/count))
		f.model.queue_free()
		tested += 1
	print("PASS 5-star storage models: ",tested)

func run() -> void:
	root.get_node("ShopAudio").set_process_input(false) # 터치 검사 때 배경음 재생 방지
	create_timer(12).timeout.connect(func(): quit(1))
	load_shop()
	check_models()
	sim.money = 500000
	sim.decor.gems = 100
	sim.decor.owned.snack = true
	var shelf := install("shelf")
	var fridge := install("fridge")
	var desk := install("counter")
	var layout = shop.layout
	var modal = layout.upgrade
	sim._set_mode("edit")
	assert(U.sale(sim._counter()) == 200 and U.sale(desk) == 500)
	assert(U.price(desk) == 2000 and U.price(shelf) == 1000)
	assert(U.price(sim.make_fixture("shelf_wall")) == 1500)
	assert(U.price(sim.make_fixture("fridge_triple")) == 2500)
	assert(U.price(sim.make_fixture("cvs_counter")) == 5000)
	assert(not U.eligible(sim.make_fixture("snack_table")))
	assert(U.capacity(40,0) == 40 and U.capacity(40,5) == 56)
	assert(U.capacity(15,5) == 20 and U.capacity(12,1) == 13)
	assert(U.visible_count(39,40,56) == 28)
	print("PASS capacity, prices, initial stars")
	var money: int = sim.money
	var charm: int = sim.staff.attraction()
	assert(U.attempt(sim,shelf,false,80) == "아깝다!")
	assert(U.chance(shelf) == 82 and shelf.stars == 0 and sim.money == money-1000)
	assert(U.attempt(sim,shelf,false,81) == "강화 성공!")
	assert(U.chance(shelf) == 60 and shelf.pity == 0 and sim.money == money-2000)
	assert(U.attempt(sim,fridge,false,99) == "아깝다!")
	assert(U.attempt(sim,fridge,false,99) == "아깝다!")
	assert(U.chance(fridge) == 84 and U.chance(shelf) == 60)
	var saved_gems: int = sim.decor.gems
	sim.decor.gems = 0
	assert(U.attempt(sim,fridge,true,0).is_empty() and sim.money==money-4000)
	sim.decor.gems = saved_gems
	print("PASS chance 80 -> 82 -> 60, separate pity 84")
	assert(sim._put_stock("candy",20)==0 and sim._put_stock("snack",8)==0)
	for level in range(1,5):
		assert(U.attempt(sim,shelf,true,99) == "강화 성공!")
	assert(shelf.stars==5 and sim.staff.attraction()==charm+5)
	assert(sim.money==money-50000)
	assert(sim.decor.gems == 82 and U.attempt(sim,shelf,true,0).is_empty())
	assert(sim.decor.gems == 82 and U.sale(shelf)==250)
	assert(shelf.slots.size()==56 and shelf.goods.size()==40)
	assert(sim._order_amount("candy",0)==8 and sim._order_amount("snack",0)==20)
	assert(sim._put_stock("snack",20)==0)
	assert(shelf.slots[55]=="snack" and shop.product_index(shelf,55)<40)
	await process_frame
	await process_frame
	assert(shelf.star_label.text=="★★★★★")
	assert(shelf.goods.filter(func(g): return g.visible).size()==34)
	print("PASS stock 48/56, displayed 34/40, charm +5, reward once")
	var tap := InputEventScreenTouch.new()
	tap.position = shop.camera.unproject_position(fridge.model.position + Vector3.UP*1.5)
	tap.pressed = true
	root.push_input(tap,true)
	tap.pressed = false
	root.push_input(tap,true)
	assert(modal.visible and is_same(modal.fixture,fridge))
	await process_frame
	assert(modal.get_rect().size == root.get_visible_rect().size)
	assert(modal.get_rect().encloses(modal.card.get_rect()))
	var buttons = modal.card.find_children("*","Button",true,false)
	assert(buttons[1].get_node("Price/Amount").text=="1,000")
	buttons[2].pressed.emit()
	assert(not modal.visible and fridge.stars==1 and fridge.pity==0 and sim.decor.gems==81)
	assert(U.attempt(sim,fridge,false,99)=="아깝다!")
	for i in 5: assert(U.attempt(sim,desk,true,99)=="강화 성공!")
	assert(is_equal_approx(sim.staff.seconds({"register":desk},false),1.2))
	assert(is_equal_approx(sim.staff.seconds({},false),1.5))
	print("PASS tap, guaranteed button, checkout 1.50 -> 1.20")
	layout.cancel()
	await process_frame
	tap.position = shop.camera.unproject_position(shelf.model.position + Vector3.UP*1.5)
	tap.pressed = true
	root.push_input(tap,true)
	var drag := InputEventScreenDrag.new()
	drag.position = tap.position + Vector2(20,0)
	drag.relative = Vector2(20,0)
	root.push_input(drag,true)
	tap.pressed = false
	root.push_input(tap,true)
	assert(not modal.visible)
	await process_frame
	tap.position = shop.camera.unproject_position(shelf.model.position + Vector3.UP*1.5)
	tap.pressed = true
	root.push_input(tap,true)
	tap.pressed = false
	root.push_input(tap,true)
	assert(modal.visible and not sim.edit_mode and is_same(modal.fixture,shelf))
	modal.hide()
	var guest := Node3D.new()
	shop.add_child(guest)
	guest.position = shelf.model.position - shop.camera.project_ray_normal(tap.position)*2.5
	shop.actors[guest.get_instance_id()] = guest
	assert(layout.pick(tap.position) == null)
	shop.actors.erase(guest.get_instance_id())
	guest.queue_free()
	tap.pressed = true
	root.push_input(tap,true)
	layout.tap_started -= 500
	tap.pressed = false
	root.push_input(tap,true)
	assert(not modal.visible)
	modal.info(shelf)
	var texts := func(): return modal.card.find_children("*","Label",true,false).map(func(l): return l.text)
	for value in ["가구 정보",sim.label_of("shelf"),"★★★★★","진열 48 / 56칸","매력도 %d" % (sim.staff.charm_of("shelf")+5)]:
		assert(value in texts.call())
	modal.card.find_children("*","Button",true,false)[1].pressed.emit()
	assert(sim.edit_mode and "가구 강화" in texts.call())
	layout.cancel()
	modal.info(desk)
	assert("계산 시간 20% 단축" in texts.call())
	modal.hide()
	modal.info(fridge)
	assert("★☆☆☆☆" in texts.call())
	modal.card.find_children("*","Button",true,false).back().pressed.emit()
	assert(sim.edit_mode and "가구 팔기" in texts.call())
	layout.cancel()
	print("PASS info tap, drag, stock, charm, counter, fridge, upgrade and sale dialogs")
	var gems: int = sim.decor.gems
	shop.queue_free()
	await process_frame
	load_shop()
	shelf = sim.furniture[1]
	fridge = sim.furniture[2]
	assert(sim.decor.gems==gems and shelf.stars==5 and fridge.stars==1 and fridge.pity==2)
	assert(sim._stock_count("snack")==28 and shelf.slots[55]=="snack")
	assert(shelf.goods.size()==40 and U.chance(fridge)==62)
	assert(U.attempt(sim,shelf,false,0).is_empty() and sim.decor.gems==gems)
	print("PASS save/load, stock and pity, no repeat reward")
	sim._set_mode("edit")
	layout = shop.layout
	modal = layout.upgrade
	modal.open(shelf)
	modal._request_sale()
	assert(modal.card.find_children("*","Label",true,false).any(func(l): return l.text=="강화한 가구예요. 정말 팔까요?"))
	modal.hide()
	money = sim.money
	assert(layout.sell(sim._counter()) and sim.money==money+200)
	assert(not layout.sell(sim._counter()))
	assert(U.sale(sim._counter())==500 and sim._counter().stars==5)
	layout.cancel()
	shop.queue_free()
	await process_frame
	load_shop()
	assert(sim.furniture.size()==3 and U.sale(sim._counter())==500 and sim.furniture[0].stars==5)
	print("PASS 3+ confirmation, starter 200, paid 500, preserved after sale")
	sim._set_mode("edit")
	money = sim.money
	var refund: int = 20*sim._item("candy").cost + 28*sim._item("snack").cost
	modal = shop.layout.upgrade
	modal.open(sim.furniture[0])
	modal._request_sale()
	modal.card.find_children("*","Button",true,false).back().pressed.emit()
	assert(sim.money == money+250+refund and not sim.installed("shelf"))
	shop.layout.cancel()
	print("PASS shelf 250 + separate return at cost")
	var cfg := ConfigFile.new()
	assert(cfg.load(sim.decor_path)==OK)
	cfg.erase_section_key("stock","upgrades")
	assert(cfg.save(sim.decor_path)==OK)
	shop.queue_free()
	await process_frame
	load_shop()
	assert(sim.furniture.all(func(f): return f.stars==0 and f.pity==0))
	print("PASS legacy defaults")
	shop.queue_free()
	await process_frame
	print("UPGRADE PASS")
	quit()
