extends "res://tools/test_press_all.gd"
# 알림: 밀면 그쪽으로 사라지고, 떠 있어도 다른 것이 다 눌린다. 창 크기가 바뀌어도 창과 알림이 가운데 (대표님 2026-12-27)
func send(at: Vector2, kind: String, from := Vector2.ZERO):   # 폰처럼 손가락과 마우스 신호를 같이 보낸다
	var a: InputEvent
	var b: InputEvent
	if kind == "drag":
		a = InputEventScreenDrag.new(); a.relative = at-from
		b = InputEventMouseMotion.new(); b.relative = at-from; b.button_mask = MOUSE_BUTTON_MASK_LEFT
	else:
		a = InputEventScreenTouch.new(); a.pressed = kind == "down"
		b = InputEventMouseButton.new(); b.button_index = MOUSE_BUTTON_LEFT; b.pressed = kind == "down"
	for e in [b,a]:
		e.position = at
		if e is InputEventMouse: e.global_position = at
		root.push_input(e,true)
	await process_frame
func shoot(name_text: String):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().get_region(Rect2i(0,0,1560,150)).save_png("res://.godot/swipe_%s.png" % name_text)
func tap(at: Vector2):
	await send(at,"down"); await send(at,"up"); await frames(3)
func swipe(way: Vector2):
	var at: Vector2 = sim.notice.showing.get_global_rect().get_center()
	await send(at,"down")
	for i in 6: await send(at+way*(i+1)/6.0,"drag",at+way*i/6.0)
	await send(at+way,"up")
func raise(goal := false):
	sim.notice.clear()
	if goal: sim.notice.achieved("중형마트로 업그레이드하기","mart")
	else: sim.notice.built("아주아주 긴 이름의 대형마트 삼층짜리 건물 가운데 자리")
	await frames(30)
	if n_null(): print("OK 안 뜸 ",sim.notice.covered()," ",shop.tutorial._open_now()," ",sim.notice.waiting)
func n_null() -> bool: return sim.notice.showing == null
func run():
	stage = "편의점"
	await fresh()
	sim.regular_talk.set_process(false)
	var n = sim.notice
	var shot := OS.get_cmdline_user_args().has("찍기")
	# 1. 밀기
	if shot: await raise(true); await shoot("가만히")
	for one in [["위",Vector2(0,-40)],["왼쪽",Vector2(-70,0)],["오른쪽",Vector2(70,0)]]:
		await raise(true)
		var card = n.showing
		var home: Vector2 = card.position
		var yaw = shop.camera.global_transform
		await swipe(one[1])
		await frames(4)
		if shot: await shoot(one[0])
		assert(is_instance_valid(card) and card.modulate.a < 1.0)
		var gone: Vector2 = card.position-home
		assert(gone.dot(one[1]) > 0 and (absf(gone.x) < 1 or absf(gone.y) < 1),one[0])
		await frames(20)
		assert(n.showing == null and not sim.goals.visible and shop.camera.global_position.distance_to(yaw.origin) < 0.05,one[0])
	# 조금만 밀거나 아래로 밀면 제자리로
	for way in [Vector2(10,0),Vector2(0,30)]:
		await raise(true)
		var home: Vector2 = n.showing.position
		await swipe(way)
		await frames(12)
		assert(n.showing and n.showing.position == home and n.showing.modulate.a == 1.0 and not sim.goals.visible)
	# 다음 알림이 이어서 뜬다
	await raise(); n.built("둘째")
	await swipe(Vector2(80,0)); await frames(12)
	assert(n.showing and n.waiting.is_empty())
	# 2. 떠 있는 동안 윗줄·아랫줄 단추가 다 눌린다. 알림 밑에 깔린 것도 (도전과제 알림만 도전과제로 간다)
	sim.money = 98765432; sim._refresh_money_label()
	var tried := 0
	var prev := ""
	for warned in [false,true]:
		for b in sim.hud_root.find_children("*","Button",true,false):
			if not b.is_visible_in_tree() or b.disabled or sim.drop.is_ancestor_of(b): continue   # 접혀 있는 메뉴 안은 뺀다
			var spot: Vector2 = b.get_global_rect().get_center()
			if not root.get_visible_rect().has_point(spot): continue
			sim.notice.clear()
			if warned: n.said = ""; n.warn("돈이 부족해요 아주 길게 적은 까닭 돈 칸까지 덮는 길이로 늘린 글","coin"); await frames(12)
			else: await raise()
			var hit := [0]
			var count_it := func(): hit[0] += 1
			b.pressed.connect(count_it)
			await tap(spot)
			b.pressed.disconnect(count_it)
			tried += 1
			var over: bool = (n.poor if warned else n.showing).get_global_rect().has_point(spot) if is_instance_valid(n.poor if warned else n.showing) else false
			if hit[0] != 1: print("OK 막은 것 ",b.accessibility_name," ",spot," ",root.gui_get_hovered_control()," 앞서 누른 것 ",prev," ",shop.tutorial._open_now()," ",sim.mode," ",sim.drop_open," ",root.get_children()," ",town.get_children())
			prev = b.accessibility_name if b.accessibility_name else str(b.name)
			assert(hit[0] == 1,"%s %s %s" % [b.accessibility_name if b.accessibility_name else b.name,"까닭" if warned else "알림",hit[0]])
			if over: print("OK 알림 밑에서도 눌림: ",b.accessibility_name if b.accessibility_name else b.name)
			if sim.order_panel.visible: sim._toggle_order()
			for w in [sim.receipt,sim.goals,sim.daily_window,sim.records,sim.staff,d.modal,sim.investor.panel,sim.merchant.panel,sim.regulars]: w.hide()
			if sim.drop_open: sim._toggle_drop()
			if sim.mode != "": sim._set_mode("")
			if is_instance_valid(town.view): town.view.queue_free(); town.view = null
			if is_instance_valid(town.ask_box): town.ask_box.queue_free(); town.ask_box = null
			if is_instance_valid(n.poor): n.poor.free()
			await frames(3)
	print("OK 눌러 본 단추 ",tried)
	assert(tried >= 12)
	# 도전과제 알림을 누르면 도전과제
	await raise(true); await tap(n.showing.get_global_rect().get_center())
	assert(sim.goals.visible and n.showing == null)
	sim.goals.hide()
	# 3. 화면 크기가 바뀌어도 모두 가운데
	for wide in [1280,1800,1560]:
		root.size = Vector2i(wide,720)
		await frames(4)
		var middle: float = root.get_visible_rect().size.x/2
		for c in sim.overlays:
			var r: Rect2 = Rect2(c.position,c.size)
			assert(absf(r.get_center().x-middle) <= 0.5,"%s %s" % [c.name,wide])
		sim.receipt.open(0); await frames(30)
		sim._toggle_order(); await frames(2)
		assert(absf(sim.order_panel.get_global_rect().get_center().x-middle) <= 0.5)
		sim._toggle_order()
		assert(absf(sim.receipt.board.get_global_rect().get_center().x-middle) <= 0.5)
		sim.receipt.hide()
		await raise()
		assert(absf(n.showing.get_global_rect().get_center().x-middle) <= 0.5)
	print("알림 밀기 OK")
	quit()
