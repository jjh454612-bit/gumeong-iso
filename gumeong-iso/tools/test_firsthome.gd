extends "res://tools/test_guide_lock.gd"
# 첫 퇴근: 저녁에 집으로 → 선물 받은 이불 놓기 → 출근. 그 뒤 집 도전과제 보상을 받는다 (대표님 2026-12-26)
func calm():
	for i in 400:
		await process_frame
		if not shop.town.moving: return
func shot(tag: String):
	if DisplayServer.get_name() == "headless": return
	await create_timer(0.8,true,false,true).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/fh_%s.png" % tag)
func reload_shop(tag: String):
	shop.queue_free()
	await process_frame
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.layout_path = tag+"l.cfg"
	sim.decor_path = tag+"d.cfg"
	shop.tutorial.save_file = tag+"t.cfg"
	root.add_child(shop)
	shop.tutorial.set_deferred("enabled",true)
	for i in 4: await process_frame
	shop.tutorial.guide_done = true
	sim.goals.daily.popped = true
	t = shop.town.guide
	assert(not shop.town.at_home() and shop.town.waiting_home())

func run():
	seed(4)
	var tag := "res://.godot/fh_%d_" % Time.get_ticks_usec()
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.layout_path = tag+"l.cfg"
	sim.decor_path = tag+"d.cfg"
	shop.tutorial.save_file = tag+"t.cfg"
	root.add_child(shop)
	for i in 4: await process_frame
	sim.goals.daily.last = 1 << 40
	sim.goals.daily.popped = true
	var f: Dictionary = sim.make_fixture("shelf")
	f.cell = Vector2i(1,2)
	sim.furniture.append(f)
	shop.build_fixture(f)
	sim._rebuild_nav()
	sim.save_layout()
	var main = shop.tutorial
	for id in main.TIPS: main.seen[id] = true
	main.guide_done = true
	main.enabled = true
	sim.decor.guide.done.lab = true
	main.rest = 10.0
	sim.money = 12000
	t = shop.town.guide
	for i in 60: await process_frame
	assert(not t.running and not t.bubble.visible)   # 낮에는 안 부른다
	main.rush_step = "star"
	assert(shop.town.thank("fennec") == "bedding")
	sim.members.fennec = true
	sim.day_t = 71.24
	sim._tick_calendar(0.1)
	assert(sim.hour() == shop.town.CLOSING)
	var stop: float = sim.day_t
	main._guide()
	assert(main.rush_step == "star")
	f.stars = 1
	main._guide()
	assert(main.rush_step == "" and sim.decor.guide.done.has("star"))
	f.slots[0] = "candy"
	for i in 200:
		await process_frame
		assert(sim.day_t == stop and sim._inside_count() == 0)
	assert(not sim.closed and sim.money == 12000 and main.rush_step == "" and not sim.staff.opened())
	await reload_shop(tag)
	for i in 20: await process_frame
	assert(sim.day_t == stop)
	shop.town.open()
	for i in 10: await process_frame
	assert(t.only.is_empty())
	shop.town.close()
	await follow("집에 가요",[Vector2(60,320)])
	await follow("퇴근하고")
	await calm()
	assert(shop.town.at_home() and t.running)
	shop.town.go_shop()
	assert(not shop.town.moving)
	# 자리가 없으면 기존 가구를 보관할 수 있고 다시 이불을 꺼낼 수 있다.
	var home = shop.town.home
	var seat: Array = home.vacancy("bedding")
	while not seat.is_empty():
		home.add("bedding",seat[0],seat[1],seat[2])
		seat = home.vacancy("bedding")
	await follow("가구를 눌러요",[Vector2(60,320)])
	await follow("선물 받은 이불")
	for i in 10: await process_frame
	var edit = shop.town.edit
	assert(edit.chosen == null and edit.stash.visible and not t.locked and t.only.is_empty())
	edit.chosen = home.items.back()
	edit.before = [edit.chosen.x,edit.chosen.z,edit.chosen.turn]
	edit.drop(false)
	edit.finish()
	var existing: int = home.items.size()
	await follow("가구를 눌러요")
	await follow("선물 받은 이불")
	for i in 20: await process_frame
	assert(shop.town.edit and shop.town.edit.chosen != null and t.only.has(shop.town.edit.accept) and t.bubble.visible and not shop.town.edit.stash.visible)
	var no: Control = shop.town.edit.panel.get_children().filter(func(b): return b.accessibility_name == "취소")[0]
	await tap(center(no))
	assert(shop.town.edit and shop.town.edit.chosen != null)
	assert(shop.town.edit.chosen.id == "bedding" and shop.town.edit.from_box >= 0)
	assert(not t.bubble.get_global_rect().intersects(shop.town.edit.panel.get_global_rect()))
	await shot("놓기")
	await tap(center(shop.town.edit.accept))
	for i in 20: await process_frame
	assert(home.items.size() == existing+1 and sim.money == 12000 and shop.town.state.box == ["bedding"])
	await reload_shop(tag)
	assert(shop.town.state.first_home == "placed")
	await follow("집에 가요")
	await follow("퇴근하고")
	await calm()
	await follow("출근해요")
	await calm()
	for i in 300:
		await process_frame
		if not shop.town.at_home() and not shop.town.moving: break
	assert(not shop.town.at_home() and t.finished() and not t.running and not t.bubble.visible)
	assert(sim.day_t > stop and not sim.closed)
	var morning: float = sim.day_t
	for i in 10: await process_frame
	assert(sim.day_t > morning)
	# 집 도전과제: 놓은 가구를 센다
	var g = sim.goals
	for q in g.LIST[0]: if not q[0].begins_with("nest"): g.done[q[0]] = true
	assert(g.active()[0][0] == "nest1" and g.ready_to_claim(g.active()[0]) and g.active()[1][0] == "nest5" and g.progress(g.active()[1]) == existing+1)
	sim.receipt.hide()
	g.open()
	await shot("과제")
	var had: int = sim.money
	g.claim("nest1")
	assert(sim.money == had+1000)
	g.hide()
	for i in 60: await process_frame
	await shot("알림")
	shop.town.go_home()
	await calm()
	shop.town._start_edit("",-1)
	edit = shop.town.edit
	edit.chosen = shop.town.home.items.back()
	edit.before = [edit.chosen.x,edit.chosen.z,edit.chosen.turn]
	had = sim.money
	edit.drop(true)
	assert(sim.money == had and shop.town.state.gifts.bedding == 0)
	print("FIRST HOME OK")
	quit()
