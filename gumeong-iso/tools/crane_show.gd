extends "res://tools/test_press_all.gd"
# 대표님이 직접 보시는 용: 대형마트 층 올리는 공사가 한창인 판. 진짜 저장은 건드리지 않는다
func run():
	stage = "대형마트"
	await fresh()
	current_scene = shop
	shop.front.SAVE = "res://.godot/show_front.cfg"
	shop.sim.merchant.permit = false
	var m = sim.merchant
	for list in sim.goals.LIST: for q in list: sim.goals.told[q[0]] = q[0] != "floor3"   # 이미 지은 것의 달성 알림이 공사 중에 뜨지 않게
	sim.goals.told.erase("floor3"); sim.goals.told.erase("lab1")
	d.owned.clear()
	d.labs.append({"id":"pen","left":15.0,"total":15.0})   # 알림을 밀어 볼 수 있게
	m.adding_floor = true
	m.remaining = m.duration()-120.0
	m.scaffold()
	d.refresh()
	shop.front.wanted_up = true
	shop.orbit_distance = shop.max_dist()
	shop.frame_shop()
	sim.money = 300000; sim._refresh_money_label()
	sim.regular_talk.set_process(false)   # 전화가 와서 장면을 가리지 않게
	sim.set_process(true)
	if OS.get_cmdline_user_args().has("찍기"):
		await create_timer(20.0).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/show.png")
		print("그림 남은 시간 ",m.remaining," 저장 ",sim.decor_path," 속도 ",Performance.get_monitor(Performance.TIME_FPS))
		quit()
