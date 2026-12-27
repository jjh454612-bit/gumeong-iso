extends SceneTree
# 위에서 내려오는 알림, 돈 밑 지출, 저녁 알바 퇴근·아침 출근, 물품 연구 비용
var shop
var sim
func _initialize(): run.call_deferred()
func seconds(n: float):
	for i in int(n*32): await process_frame
func run():
	var prefix := "res://.godot/notice_%d_" % Time.get_ticks_usec()
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.layout_path = prefix+"layout.cfg"
	sim.decor_path = prefix+"decor.cfg"
	root.add_child(shop)
	for i in 4: await process_frame
	sim.goals.daily.last = 1 << 40
	# 물품 연구는 개당 매입가 140마다 다이아 1개, 반올림하고 최소 1개
	var goods := 0
	for it in sim.ITEMS:
		var gems: int = sim.decor.price_of(it.id)
		if gems > 0:
			assert(gems == maxi(1,roundi(it.cost / 140.0)),it.name)
			goods += 1
	assert(goods >= 28)
	# 알림은 하나씩 차례로
	var n = sim.notice
	n.researched("pen","볼펜")
	n.built("편의점")
	n.achieved("진열대 놓기")
	assert(n.showing.mouse_filter==Control.MOUSE_FILTER_IGNORE and "진열대" in n.waiting[1][0])   # 끝났다는 알림들 다음에 달성
	assert(n.waiting.size() == 2 and n.showing.position.y < 0)
	await seconds(1.0)
	assert(n.showing.position.y == n._top())
	await seconds(1.7)
	assert(n.waiting.size() == 1 and not n.showing.has_meta("goal"))
	await seconds(2.2)
	assert(n.waiting.is_empty() and n.showing.has_meta("goal"))
	await seconds(5.3)
	assert(n.showing == null and n.waiting.is_empty())
	# 처음 세 줄 밖에 있는 과제를 끝내고, 알림을 실제로 눌러 받는다.
	sim.members[sim.GUESTS[0]] = true
	Engine.time_scale = 0.5
	sim.goal_tick = 0.2
	await seconds(0.28)
	Engine.time_scale = 1.0
	assert(sim.goals.told.has("member1") and n.showing)
	await seconds(0.6)
	var tap := InputEventScreenTouch.new()
	tap.position = n.showing.get_global_rect().get_center()
	shop.tutorial.only = [sim.side.trophy]
	tap.pressed = true
	root.push_input(tap,true)
	tap.pressed = false
	root.push_input(tap,true)
	await seconds(0.1)
	assert(not sim.goals.visible)
	shop.tutorial.only.clear()
	for locked in [true,false]:
		shop.tutorial.locked = locked
		for down in [true,false]:
			tap.pressed = down
			root.push_input(tap,true)
		await seconds(0.1)
		assert(sim.goals.visible == not locked)
	var reward: Button = sim.goals.body.find_child("member1",true,false)
	assert(reward and not reward.disabled)
	reward.pressed.emit()
	assert(sim.goals.done.has("member1"))
	sim.goals.hide()
	# 돈이 아주 많아도, 글이 길어도 늘 화면 가운데 맨 윗줄 (대표님 2026-12-27)
	for cash in [900,1284500,98765432]:
		sim.money = cash
		sim._refresh_ui()
		n.achieved("아이스크림 냉동고 놓기")
		await seconds(1.0)
		var card: Rect2 = n.showing.get_global_rect()
		assert(absf(card.get_center().x-n.size.x/2) <= 0.5 and absf(card.get_center().y-n._pill().get_center().y) <= 0.5)
		await seconds(3.0)
	# 지출: 같은 까닭은 한 줄에 더하고 다른 까닭은 아랫줄에
	n.spend(11000,"알바 월급")
	n.spend(500,"발주")
	n.spend(500,"발주")
	assert(n.spends.size() == 2 and n.spends["발주"].minus.text == "-1,000" and n.spends["알바 월급"].minus.text == "-11,000")
	assert(n.spends["발주"].row.position.y >= n.spends["알바 월급"].row.position.y+n.LINE)
	await seconds(3.2)
	assert(n.spends.is_empty())
	# 저녁 7시에 퇴근하고 아침에 걸어서 돌아온다
	var p := {"look":sim.STAFF_CANDIDATES[0],"title":"시험","stats":[50,50,50,50,50],"progress":1.0}
	sim.staff.workers.append(p)
	sim.day_t = 20.0
	await seconds(0.5)
	assert(sim.staff.view.actors.has("시험") and not sim.staff.away(p))
	sim.day_t = 72.0
	await seconds(0.3)
	assert(sim.staff.night() and sim.staff.away(p) and p.get("off",false) and not sim.staff.view.actors.has("시험"))
	assert(sim.staff.view.leaving.size() == 1)
	await seconds(20)
	assert(sim.staff.view.leaving.is_empty())
	sim.decor.save()
	sim.day_t = 119.9
	await seconds(0.5)
	assert(not sim.staff.night() and p.get("returning",false) and sim.staff.view.actors.has("시험"))
	await seconds(12)
	assert(not sim.staff.away(p))
	# 장사꾼 차가 서 있으면 갈매기는 기다렸다가, 떠난 뒤에 온다. 그동안 부른 장사꾼도 갈매기를 기다린다
	sim.staff.workers.clear()
	sim.month = 5
	sim.day_t = 10.0
	var m = sim.merchant
	m.call_over()
	for i in 40:   # 지나가는 차가 있으면 기다렸다가 온다
		if m.car.visible: break
		await seconds(0.5)
	assert(m.car.visible)
	shop.post.deliver()
	assert(shop.post.stage == "queued" and not shop.post.truck.visible and not shop.post.has_mail())
	var met := false
	for i in 32*150:
		await process_frame
		assert(not (m.car.visible and shop.post.truck.visible))
		if shop.post.truck.visible and not met:
			met = true
			m.call_over()
	assert(met and shop.post.stage == "" and m.car.visible)
	print("NOTICE OK")
	quit()
