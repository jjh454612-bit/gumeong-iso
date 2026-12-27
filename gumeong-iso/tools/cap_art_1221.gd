extends "res://tools/cap_buttons_1221.gd"
## 그림 틀 붙인 창 확인 (2026-12-21)

func run() -> void:
	OUT2 = "res://outputs/그림틀1221/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT2))
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.cheat = false
	var path := "res://.godot/cap_art_%d_"%Time.get_ticks_usec()
	sim.layout_path = path+"layout.cfg"
	sim.decor_path = path+"decor.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("merchant","mart",true)
	cfg.set_value("calendar","weather","sun")
	cfg.set_value("calendar","elapsed",32.0)
	cfg.set_value("wallet","money",150000)
	cfg.set_value("wallet","gems",500)
	cfg.save(sim.decor_path)
	root.add_child(shop)
	sim.set_process(false)
	shop.apply_quality(2)
	await wait(1.2)
	var win = shop.layout.upgrade
	var f = sim.furniture.filter(func(x): return sim.Upgrade.eligible(x) and not sim.Corner.GOODS.has(x.kind) and shop.layout.installed_index(x) >= 0)[0]
	win.info(f)
	await wait(0.6)
	await shot("01_가구정보",win.card)
	f.stars = 3
	win.hide()
	await process_frame
	win.info(f)
	await wait(0.6)
	await shot("02_가구정보_3강",win.card)
	win.hide()
	await process_frame
	f.stars = 1
	win.open(f)
	await wait(0.6)
	await shot("03_가구강화",win.card)
	win.hide()
	await process_frame
	sim._set_mode("edit")
	shop.layout.add_fixture("corner_meat")
	var cf = sim.furniture.back()
	cf.cell = Vector2i(4,-2)
	shop.layout.confirm()
	sim.set_process(false)
	await wait(0.8)
	sim.staff.recruit(cf); seed(471); sim.staff.post(0)
	var p: Dictionary = sim.staff.applicants[0]; p.progress = 1.0
	sim.staff.show_results(); sim.staff.decide(p,true); sim.staff.hide()
	cf.stars = 4
	var lim: int = sim.Corner.capacity(4); var k := 0
	for id in cf.stock: cf.stock[id] = [lim,roundi(lim*0.6),roundi(lim*0.4),roundi(lim*0.26),roundi(lim*0.15),1][k%6]; k += 1
	await wait(0.4)
	win.open(cf)
	await wait(0.6)
	await shot("04_코너강화",win.card)
	win.hide()
	await process_frame
	win.info(cf)
	await wait(0.6)
	await shot("05_코너정보",win.card)
	win.hide()
	sim.staff.card(cf.employee)
	await wait(0.6)
	await shot("06_직원카드",sim.staff.board)
	sim.staff.card(cf.employee,true)
	await wait(0.4)
	await shot("07_직원해고확인",sim.staff.board)
	# 발주 담당 직원: 자동 발주 스위치가 나오는 카드
	var keep: Dictionary = cf.employee
	cf.employee = {}
	sim.staff.workers.append(keep)
	sim.staff.workers.append(keep)
	sim.staff.card(keep)
	await wait(0.4)
	print("발주담당 ",sim.staff.is_orderer(keep))
	await shot("08_직원자동발주",sim.staff.board)
	sim.staff.hide()
	print("엄격 측정 어긋남 ",fails)
	quit()
