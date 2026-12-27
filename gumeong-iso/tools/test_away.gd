extends SceneTree
# 오프라인 보상: 5분부터, 네 시간까지, 한 번만 받기, 시계를 되돌려도 안 줌. 창으로 띄우면 찍는다
var shop
var sim
var a
var prefix := "res://.godot/away_%d_" % Time.get_ticks_usec()
func _initialize(): run.call_deferred()
func enter():
	if shop:
		shop.queue_free()
		await process_frame
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.layout_path = prefix+"layout.cfg"
	sim.decor_path = prefix+"decor.cfg"
	root.add_child(shop)
	for i in 4: await process_frame
	a = sim.away
	a.set_process(false)
func leave(seconds: int):
	a.clock = 1000000
	a.since = a.clock-seconds
	a.count()
func run():
	await enter()
	assert(a.secs==0 and not a.waiting())   # 처음 켠 가게
	leave(7200)
	assert(a.secs==7200 and a.reward()==0 and not a.waiting())   # 한 달도 안 지난 가게는 번 돈을 몰라서 없음
	sim.records.months = [{"net":900000},{"net":10000},{"net":20000},{"net":30000}]
	assert(a.reward()==30000)   # 최근 석 달 평균 2만의 한 달 반
	a.secs = 0
	leave(299)
	assert(a.secs==0)
	leave(3600)
	assert(a.secs==3600 and a.reward()==15000 and a.span()=="1시간")
	leave(4800)
	assert(a.secs==8400)
	leave(2400)
	assert(a.secs==10800 and a.reward()==40000)   # 세 시간: 한 달 반 + 나머지의 절반
	leave(50000)
	assert(a.secs==14400 and a.reward()==50000 and a.span()=="4시간")
	leave(-50000)
	assert(a.secs==14400)
	a.secs = 7200
	# 안 받고 꺼도 남아 있고, 받으면 한 번뿐
	sim.records.save()
	a.since = int(Time.get_unix_time_from_system())
	a.clock = 0
	a.write()
	await enter()
	assert(a.secs==7200)
	sim.records.months = [{"net":20000}]
	sim.decor.guide.done["lab"] = true
	sim.goals.done["shelf"] = true
	assert(sim.goals.daily.ready())
	sim.goals.refresh_alert()
	assert(not sim.goals.visible)   # 일일보상은 이 창을 닫은 다음에
	a.set_process(true)
	for i in 80: a._process(0.05)
	assert(a.visible)
	if DisplayServer.get_name() != "headless":
		a.secs = 12600
		a.open()
		for i in 14: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/more/away.png")
		a.secs = 7200
	var money: int = sim.money
	a.close()
	assert(sim.money==money+30000 and a.secs==0 and not a.visible and not a.waiting())
	await enter()
	assert(a.secs==0)
	# 손해만 보던 가게에서 돈을 빼앗지 않음
	sim.records.months = [{"net":-5000}]
	leave(7200)
	assert(a.reward()==0 and not a.waiting())
	print("AWAY OK")
	quit()
