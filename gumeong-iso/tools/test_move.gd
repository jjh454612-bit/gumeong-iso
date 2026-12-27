extends SceneTree
# 이사: 값이 빠지고, 놓았던 가구가 보관함으로 옮겨지고, 저장되고, 일곱 집 모두 걸어 다닐 수 있는지. "-- 찍기"면 화면 저장
const Home = preload("res://shop3d/home/home.gd")
var shop; var sim; var town
var shots := false
func _initialize(): run.call_deferred()
func enter(p: String):
	if shop:
		shop.queue_free()
		await process_frame
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	town = shop.town
	sim.layout_path = p+"layout.cfg"
	sim.decor_path = p+"decor.cfg"
	root.add_child(shop)
	for i in 4: await process_frame
	sim.goals.daily.popped = true
func moved():
	await process_frame
	while town.moving: await process_frame
func snap(name: String):
	if not shots: return
	for i in 12: await process_frame
	root.get_texture().get_image().save_png("res://.godot/mv_%s.png" % name)
func run():
	shots = "찍기" in OS.get_cmdline_user_args()
	var p := "res://.godot/move_%d_" % Time.get_ticks_usec()
	await enter(p)
	sim.day_t = 20.0
	sim.money = 200000
	town.go_home()
	await moved()
	town.open_store(4)
	var strip = town.store
	assert(strip.find_child("officetel",true,false).disabled)
	sim.money = 100000000
	town.home.add("bed_single",0,0,0)
	town.home.add("cushion",4,4,0)
	town.save_home()
	town.open_store(4)
	await snap("tab")
	town.store.find_child("officetel",true,false).pressed.emit()
	assert(town.ask_box)
	await snap("ask")
	town._ask_done()
	await process_frame
	assert(int(town.state.home) == 0 and sim.money == 100000000)
	for n in range(1,7):
		var money: int = sim.money
		town.open_store(99)
		town.offer_move(n)
		town.ask_box.find_child("이사하기",true,false).pressed.emit()
		await moved()
		assert(int(town.state.home) == n and sim.money == money-Home.PRICES[n] and town.home.info.id == Home.all()[n].id)
		if n == 1: assert(town.state.box == ["bed_single","cushion"] and town.home.items.is_empty())
		var t := Time.get_ticks_usec()
		town.home.ways()
		var cost := (Time.get_ticks_usec()-t)/1000.0
		var walked := 0.0
		var stuck := 0
		for i in 60*40:
			var before: Vector2 = town.home.at
			town.home.step(1/30.0)
			walked += before.distance_to(town.home.at)
			if town.home.walls().any(func(r): return town.home.at.distance_to(town.home.at.clamp(r.position,r.end)) < 0.6): stuck += 1
		print(town.home.info.name," 길 짜기 %.0f밀리초, 걸은 거리 %.0f, 막힌 자리 %d, 다닐 칸 %d" % [cost,walked,stuck,town.home.free.size()])
		assert(walked > 30 and stuck == 0)
		await snap(town.home.info.id)
	town.offer_move(3)
	assert(town.ask_box == null)
	assert(sim.goals.progress(["","","home",6]) == 6)
	town.go_shop()
	await moved()
	sim._save_stock()
	await enter(p)
	assert(int(town.state.home) == 6 and town.state.box.size() == 2)
	print("MOVE OK")
	quit()
