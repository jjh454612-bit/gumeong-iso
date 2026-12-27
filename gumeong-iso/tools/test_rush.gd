extends "res://tools/test_guide_lock.gd"
# 휘몰아치는 초반: 강화 → 알바까지 가리킨 것만 눌러서 끝까지 가는지 (대표님 2026-12-26)
var seen := []
var shots := 0
func shoot(tag: String):
	if DisplayServer.get_name() == "headless": return
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/rush_%02d_%s.png" % [shots,tag])
	shots += 1
func run():
	seed(3)
	var tag := "res://.godot/rush_%d_" % Time.get_ticks_usec()
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	t = shop.tutorial
	sim.layout_path = tag+"l.cfg"
	sim.decor_path = tag+"d.cfg"
	t.save_file = tag+"t.cfg"
	root.add_child(shop)
	for i in 4: await process_frame
	sim.goals.daily.popped = true
	var f: Dictionary = sim.make_fixture("shelf")
	f.cell = Vector2i(1,2)
	sim.furniture.append(f)
	assert(sim.validate() == "")
	shop.build_fixture(f)
	sim._rebuild_nav()
	sim.save_layout()
	t.seen.charm = true
	t.guide_done = true
	t.enabled = true
	sim.decor.guide.done.lab = true
	sim.decor.owned.pen = true
	sim.money = 30000
	var short: bool = "알바" in OS.get_cmdline_user_args()   # 알바 뽑는 데만 빨리 찍어 볼 때
	sim.decor.gems = 6
	# 직원 고용은 잠겨 있다가 안내가 시작되면 풀린다
	assert(not sim.staff.opened())
	sim._toggle_drop()
	await create_timer(0.5,true,false,true).timeout
	assert(sim.drop.find_child("Lock",true,false) != null)
	await shoot("잠김")
	sim._menu_pick("직원 고용")
	assert(not sim.staff.visible and sim.drop_open)
	await shoot("잠긴칸누름")
	sim._toggle_drop()
	if short:
		for id in t.TASKS:
			if id != "staff": sim.decor.guide.done[id] = true
	var hello := ""
	var idle := 0
	var last := ""
	for i in 6000:
		await process_frame
		assert(t.showing != "staff")
		if sim.receipt.visible: sim.receipt.hide()
		if t.rush_step != "" and not t.rush_step in seen: seen.append(t.rush_step)
		if hello == "" and sim.regular_talk.visible and not sim.staff.workers.is_empty() and "주문할게요" in sim.regular_talk.chat.line:
			hello = sim.regular_talk.chat.line
			await create_timer(2.5,true,false,true).timeout
			await shoot("인사")
		if t.rush_step != "" and not t.only.is_empty() and t.arrow.visible:
			if shop.layout.upgrade.visible and t.only[0].is_visible_in_tree() and shop.layout.upgrade.is_ancestor_of(t.only[0]):
				assert(not t.bubble.visible)
			var now: String = t.rush_step+t.bubble_text.text+str(t.only[0].name)
			if now != last: await shoot(t.rush_step)
			last = now
			if t.only.is_empty() or not is_instance_valid(t.only[0]): continue   # 찍는 동안 바뀌었다
			var area := Rect2(0,0,sim.SW,sim.SH)
			assert(area.encloses(t.bubble.get_rect()),"말풍선이 화면 밖 "+t.bubble_text.text)
			for b in t.only.slice(0,1):
				if is_instance_valid(b): assert(not t.bubble.visible or not t.bubble.get_global_rect().intersects(b.get_global_rect()),"말풍선이 단추를 가림 "+t.bubble_text.text)
			# 다른 곳은 안 눌린다
			var before := state()
			if not t.only[0].get_global_rect().has_point(Vector2(4,sim.SH/2)):
				await tap(Vector2(4,sim.SH/2))
				assert(state() == before)
			if not t.only.is_empty() and is_instance_valid(t.only[0]): await tap(center(t.only[0]))
			idle = 0
		else:
			idle += 1
			# 시킨 일이 끝나고 창이 남으면 사람이 닫는다
			if idle%40 == 39:
				if sim.regular_talk.visible:   # 장사꾼 전화나 단골의 말
					sim.regular_talk.tap()
					sim.regular_talk.tap()
				if sim.order_panel.visible: sim._toggle_order()
				if sim.decor.modal.visible: sim.decor.modal.hide()
				if shop.layout.upgrade.visible and not shop.layout.upgrade.busy: shop.layout.upgrade.hide()
		if hello != "" and t.TASKS.all(func(id): return t._task_done(id)) and t.rush_step == "": break
	assert(sim.staff.workers.size() == 1 and sim.staff.opened() and hello != "")
	assert(sim.drop.find_child("Lock",true,false) == null)
	if short:
		print("RUSH 알바 OK")
		quit()
		return
	print("시킨 순서 ",seen," 남은 ",t.TASKS.filter(func(id): return not t._task_done(id))," 받은 보상 ",sim.goals.done.keys())
	assert(seen == ["star","staff"])
	assert(not sim.decor.guide.done.has("star") or sim.furniture.any(func(x): return x.stars > 0 or x.pity > 0))
	# 편의점이 되면 더 시키지 않는다
	sim.merchant.expanded = true
	sim.decor.modal.hide()   # 연구 창이 열려 있으면 닫으라고 가리키는 중이다
	for i in 30: await process_frame
	assert(t.rush_step == "" and t.only.is_empty())
	print("RUSH OK")
	quit()
