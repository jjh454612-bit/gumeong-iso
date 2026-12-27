extends SceneTree
# 백화점(2호점): 잠김 → 공사 → 입점 → 손님 결제 → 60% 쌓임 → 층 올리기 → 영화관 → 저장. -- 찍기 를 붙이면 화면을 남긴다
const B = preload("res://shop3d/dept/brands.gd")
var shop; var sim; var town; var books
var shots := "찍기" in OS.get_cmdline_user_args()
func _initialize(): run.call_deferred()
func enter(p: String):
	if shop:
		shop.queue_free()
		await process_frame
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim; town = shop.town; books = town.books
	sim.layout_path = p+"l.cfg"; sim.decor_path = p+"d.cfg"
	root.add_child(shop)
	for i in 4: await process_frame
	sim.goals.daily.popped = true
	sim.daily_window.hide()
	sim.daily_window.set_process(false)
	sim.goals.set_process(false)
func moved():
	await process_frame
	while town.moving: await process_frame
func snap(name: String):
	if not shots: return
	for i in 20: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/dp_%s.png" % name)
	print("그림 ",name," 그리기 ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," 삼각형 ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
func run():
	var p := "res://.godot/dp_%d_" % Time.get_ticks_usec()
	var cfg := ConfigFile.new()
	cfg.set_value("merchant","expanded",true); cfg.set_value("merchant","mart",true)
	cfg.set_value("wallet","money",100000); cfg.save(p+"d.cfg")
	await enter(p)
	assert(not books.can_start() and not books.built())   # 중형마트에서는 잠김
	town.open()
	assert(town.view.get_node("백화점").has_node("Lock"))
	town.view.get_node("백화점").pressed.emit()
	assert(town.view.has_node("Locked") and town.dept == null)
	sim.merchant.large_mart = true
	sim.records.months = [{"y":1,"m":1,"sales":500000,"net":150000,"wage":50000,"guests":9}]
	town.open()
	assert(not town.view.get_node("백화점").has_node("Lock"))
	town.view.get_node("백화점").pressed.emit()
	assert(town.ask_box != null and not books.start())   # 돈이 모자라면 못 짓는다
	town._ask_done()
	sim.money = 90000000; sim.decor.gems = 9000
	town.offer_build()
	await snap("build")
	assert(books.start() and sim.money == 86000000 and sim.decor.gems == 8700)
	town._ask_done()
	await snap("map")
	assert(not books.can_start() and books.months_left() == 6)
	books.tick(sim.DAY_LEN*6+1)
	assert(books.built() and books.data.floors == 1)
	# 들어가기: 가게는 안 보이고 새 손님도 안 오지만 시계는 돈다
	town.go_dept()
	await moved()
	assert(town.dept and not shop.visible and town.dept.cam.current and not sim.hud_root.visible and not shop.floor_switch.panel.visible)
	var t: float = sim.day_t
	var guests: int = sim.customers.size()
	for i in 4: sim._new_guest("")
	await create_timer(0.3).timeout
	assert(sim.day_t > t and sim.customers.size() <= guests)
	await snap("empty")
	# 입점: 자리를 먼저 누르기, 매장을 먼저 고르기, 잠긴 최고급
	var d = town.dept
	d._mark(0)
	assert(d.store.visible and town.busy())
	await snap("store")
	assert(not books.can_buy("espre"))
	d.store.hide(); d.pick("roibeu")
	assert(books.slots(1)[0] == "roibeu" and sim.money == 85600000)
	d.open_store(-1); d.store.hide(); d.pick("chanal")
	assert(d.placing == "chanal")
	await snap("placing")
	d._mark(5)
	assert(books.slots(1)[5] == "chanal" and d.placing == "" and sim.decor.gems == 8640)
	books.put("mini",1,1)
	assert(books.data.offers.size() == 1 and books.talks.size() <= 1)   # 셋째 매장에 관계자
	var guest: String = books.data.offers[0]
	assert(B.grade(guest) == 2 and books.can_buy(guest))
	for i in 5: await process_frame
	sim.decor.guide.done["lab"] = true
	if town.manager.visible:
		await snap("manager")
		town.manager.tap(); town.manager.tap(); town.manager.tap(); town.manager.tap()
		assert(not town.manager.visible)
	# 옮기기와 바꾸기: 밀려난 매장은 가진 채로 남고, 다시 놓을 때는 공짜
	var coins: int = sim.money
	books.put("mini",1,0)
	assert(books.slots(1)[0] == "mini" and books.slots(1)[1] == "" and books.where("roibeu") == 0 and "roibeu" in books.data.owned)
	books.put("roibeu",1,1)
	assert(sim.money == coins and books.slots(1)[1] == "roibeu")
	# 채운 층: 손님이 실제로 계산하고 돈이 들어온다. 한 달치가 정해진 수입과 맞는다
	var n := 0
	for id in ["swaro",guest,"echwi","uniq","canvas","saomi","burger"]:
		while books.slots(1)[n] != "": n += 1
		books.put(id,1,n)
	d.show_level(1)
	assert(books.on_floor(1).size() == 10)
	for i in 5: await process_frame
	while town.manager.visible: town.manager.tap()
	books.talks.clear()
	town.manager.hide()
	await snap("full")
	var before: int = sim.money
	var w = d.walkers
	var t0 := Time.get_ticks_msec()
	for i in 60*120:
		books.tick(1/60.0)
		w.step(1/60.0)
	print("벽과 %.2f 관통 %d " % [w.stats.wall,w.stats.gave])
	print("걷기 한 걸음 %.2f밀리초, 막힘 %d, 제일 오래 %.1f" % [(Time.get_ticks_msec()-t0)/7200.0,w.stats.stuck,w.stats.longest])
	assert(w.stats.pay.size() >= 6,str(w.stats.pay))
	books.settle()
	var got: int = sim.money-before
	var want: float = books.income()*120.0/sim.DAY_LEN
	assert(absf(got-want) < want*0.05,"%d %d" % [got,want])
	assert(absf(books.data.shop_pot-200000*0.6*120/sim.DAY_LEN) < 3000,str(books.data.shop_pot))
	town.dept._show_info("roibeu")
	await snap("info")
	town.dept._close_info()
	town.open()
	await snap("map_dept")
	assert(town.view.has_node("shop_pot"))
	before = sim.money
	town.view.get_node("shop_pot").pressed.emit()
	assert(sim.money > before+50000 and floori(books.data.shop_pot) == 0)
	# 돌아오면 가게가 다시 보이고, 백화점은 60%씩 쌓인다
	town.go_shop()
	await moved()
	assert(town.dept == null and shop.visible and shop.camera.current and sim.hud_root.visible)
	books.data.pot = 0.0
	books.tick(sim.DAY_LEN)
	assert(absf(books.data.pot-books.income()*0.6) < 2)
	# 층 올리기, 큰 매장, 영화관
	for level in range(2,7):
		assert(books.start())
		books.tick(books.data.left+1)
	assert(books.data.floors == 6 and not books.can_start())
	books.put("bookstore",2,0); books.put("tom",2,3); books.put("kidscafe",3,0); books.put("toystore",3,1)
	assert(books.on_floor(2) == ["bookstore","tom"] and books.slots(3)[3] == "kidscafe")
	books.put("elgo",2,1)
	assert(books.on_floor(2) == ["elgo","tom"])   # 큰 매장 자리에 놓으면 큰 매장은 통째로 빠진다
	books.put("bookstore",2,0)
	town.go_dept()
	await moved()
	for level in [2,3,6]:
		t0 = Time.get_ticks_msec()
		town.dept.show_level(level)
		print(level,"층 여는 데 ",Time.get_ticks_msec()-t0,"밀리초")
		for i in 2700:   # 30초쯤이면 되지만 손님이 늦게 고르는 날도 있다
			town.dept.walkers.step(1/30.0)
			if i >= 900 and town.dept.walkers.stats.pay.size() > 0: break
		assert(town.dept.walkers.stats.pay.size() > 0,"%d층 결제 없음" % level)
		for i in 5: await process_frame
		while town.manager.visible: town.manager.tap()
		await snap("floor%d" % level)
	# 백화점에서 바로 집으로, 다시 켜도 그대로
	town.go_home()
	await moved()
	if town.ask_box: town._ask_done(); town._travel(town._enter_home); await moved()
	assert(town.at_home() and town.dept == null)
	town.go_dept()
	await moved()
	assert(town.dept and not town.at_home())
	sim._save_stock()
	var keep: Dictionary = books.data.duplicate(true)
	await enter(p)
	assert(books.data.floors == 6 and books.data.owned == keep.owned and books.slots(2)[0] == "bookstore" and town.dept == null and shop.visible)
	print("DEPT OK"); quit()
