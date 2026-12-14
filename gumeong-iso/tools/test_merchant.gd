extends SceneTree

var shop
var sim
var d
var m
var prefix := "res://.godot/merchant_%s_" % Time.get_ticks_usec()
var render := DisplayServer.get_name()!="headless"

func _initialize():
	run.call_deferred()

func enter():
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.layout_path = prefix+"layout.cfg"
	sim.decor_path = prefix+"decor.cfg"
	root.add_child(shop)
	sim.set_process(false)
	d = sim.decor
	m = sim.merchant
	sim.weather = "sun"

func capture(path: String):
	if not render: return
	for i in 6: await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png("res://"+path+".png")
	return image

func run():
	seed(314)
	enter()
	sim.money = 10000
	for rate in [4,16,1]:
		m.speed.pressed.emit()
		assert(Engine.time_scale==rate)
	for kind in ["shelf","shelf","fridge","freezer"]:
		d.owned[kind] = true
		sim._set_mode("edit")
		shop.layout.add_fixture(kind)
		shop.layout.confirm()
	assert(sim.furniture.size()==5)
	sim.members.cat = true
	for id in ["candy","note","pen","snack","drink","icecream"]:
		d.owned[id] = true
		var unplaced: int = sim._put_stock(id,16)
		assert(unplaced==0)
	sim.money = 99999
	d.gems = 100
	sim._refresh_ui()
	d.refresh()
	sim._tick_calendar(6)
	assert(m.trading and m.car.visible)
	if render:
		shop.close = true
		shop.pan = Vector3(6.62,-1.5,17.5)
		shop.orbit_distance = 18.3
		shop.orbit_pitch = 28
		shop.orbit_yaw = 33
		shop.frame_shop()
		shop._process(2)
		await capture("outputs/merchant")
	shop.focus_tap(shop.camera.unproject_position(m.eagle.position+Vector3.UP*1.65))
	assert(m.panel.visible and m.prices.size()==3)
	sim.money = 100000
	sim._refresh_ui()
	m.refresh()
	assert(m.prices.size()==4)
	await capture(".godot/merchant_menu")
	var goods: String = m.offers.keys()[0]
	var kind: String = m.offers.keys()[1]
	for id in [goods,kind,"ticket","permit"]:
		m.prices[id].pressed.emit()
	assert(m.permit and m.tickets==1 and not m.expanded and m.remaining==0)
	assert(sim.money==100000 and d.unlocked(goods) and d.unlocked(kind))
	var balance: int = d.gems
	shop.free()
	enter()
	assert(m.permit and m.tickets==1 and d.unlocked(goods) and d.unlocked(kind))
	sim._toggle_order()
	assert(sim.order_rows[goods].card.visible)
	sim._toggle_order()
	d.open_build_tab(0)
	assert(d.buttons.has(kind))
	await capture(".godot/permit")
	d.modal.hide()
	shop.orbit_yaw=30
	shop._process(2)
	var before = await capture(".godot/expand_before")
	d.open_build_tab(0)
	d.buttons.permit.pressed.emit()
	assert(sim.money==0 and d.gems==balance-10 and not m.permit and m.remaining==480)
	sim._tick_calendar(234)
	assert(m.car.visible and not m.trading)
	sim._tick_calendar(6)
	assert(not m.car.visible and m.works.visible)
	await capture(".godot/works")
	d.save()
	shop.free()
	enter()
	assert(m.remaining==240 and m.works.visible)
	sim._tick_calendar(239.99)
	assert(not m.expanded)
	sim._tick_calendar(.02)
	sim.weather = "sun"
	assert(m.expanded and not m.works.visible and sim.in_room(Vector2i(3,-4)))
	assert(sim._stock_count("candy")==16 and sim.furniture.size()==5 and sim.members.has("cat"))
	if render:
		shop.orbit_yaw=30
		await create_timer(2).timeout
		shop._process(2)
		var after = await capture(".godot/expand_after")
		var size: Vector2i = after.get_size()
		var pair := Image.create_empty(size.x*2,size.y,false,after.get_format())
		for i in 2: pair.blit_rect([before,after][i],Rect2i(Vector2i.ZERO,size),Vector2i(i*size.x,0))
		pair.save_png("res://outputs/expand.png")
	d.open_build_tab(0)
	for id in m.FURNITURE:
		assert(d.buttons.has(id))
		var f: Dictionary = sim.make_fixture(id)
		shop.build_fixture(f)
		assert(f.markers.size()>=f.slots.size())
		if f.storage=="shelf": sim._set_section(f,0,goods)
		f.model.queue_free()
	await capture(".godot/expanded_build")
	d.modal.hide()
	sim.money=4000
	d.build("shelf_metal")
	shop.layout.check(Vector2i(3,-4))
	shop.layout.commit()
	shop.layout.confirm()
	shop.free()
	enter()
	assert(m.expanded and sim.furniture.back().cell==Vector2i(3,-4))
	assert(not sim._path(sim.DOOR,Vector2i(3,-3)).is_empty())
	for i in 10: sim._tick_calendar(240)
	assert(m.visit==2 and sim.month==3 and m.offers.ticket>=3)
	print("MERCHANT TEST PASS")
	quit()
