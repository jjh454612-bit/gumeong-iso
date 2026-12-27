extends "res://tools/test_press_all.gd"
# 대형마트부터 평상과 파라솔이 없는지, 앉아 있던 손님이 멈추지 않고 돌아가는지 (대표님 2026-12-27)
func yard(id): return shop.get_node("Yard/"+id)
func run():
	stage = "중형마트"
	await fresh()
	sim.regular_talk.set_process(false); sim.regular_talk.hide()
	sim.set_process(true)
	d.owned["Streetlamp"] = true; d.owned["Flowerpot"] = true; d.built["Flowerpot"] = true; d.owned["ParasolSet"] = true; d.built["ParasolSet"] = true; d.refresh()
	assert(yard("Platform").visible and yard("ParasolSet").visible)
	var charm: int = sim.staff.attraction()
	var out = d.outdoor
	# 손님 하나를 앉으러 보낸다
	var guest := {}
	for i in 6000:   # 지나가는 손님이 뜸할 때도 있다
		await process_frame
		for cu in sim.customers:
			if guest.is_empty() and cu.state in ["pass","away"]:   # 지나가던 손님을 앉힌다
				cu.state = "away"
				d.reserve(cu)
				if cu.has("seat"): guest = cu
		if not guest.is_empty() and guest.state == "rest": break
	assert(guest.state == "rest")
	# 공사를 시작하면 평상 자리까지 공사장이고, 그때부터 없다
	sim.merchant.start()
	assert(sim.merchant.big_site() and not yard("Platform").visible and not yard("ParasolSet").visible and not yard("Flowerpot_001").visible)
	assert(sim.merchant.site().has_point(out.at("Platform")) and sim.merchant.site().has_point(out.at("ParasolSet")))
	assert(out.trouble("SandwichBoard",sim.merchant.site().get_center()) == "공사 중이에요")
	assert(not guest.has("seat"))
	sim.merchant.remaining = 0.05
	for i in 60: await process_frame
	assert(sim.merchant.large_mart and not sim.merchant.big_site() and yard("Flowerpot_001").visible)
	assert(not yard("Platform").visible and not yard("ParasolSet").visible and not out.shown("Platform") and not out.shown("ParasolSet"))
	assert(not guest.has("seat") and guest.state != "rest")
	assert(sim.staff.attraction() == charm)
	for i in 3600:
		await process_frame
		if not sim.customers.any(func(c): return is_same(c,guest)): guest = {}; break
	assert(guest.is_empty())   # 멈추지 않고 화면 밖으로 나갔다
	assert(not sim.customers.any(func(c): return c.has("seat")))
	d.open_build_tab(1); await frames(3)
	assert(not d.buttons.has("ParasolSet") and d.buttons.has("Streetlamp"))
	d.modal.hide()
	assert("bench" not in sim.contest.events(sim,"손님"))
	print("NO SEATS OK")
	quit()
