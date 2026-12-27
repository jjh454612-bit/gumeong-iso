extends SceneTree
# 지도·퇴근·집 꾸미기: 저녁에만 "집으로"가 뜨고, 퇴근하면 가게가 멈추고, 출근하면 아침이 되고, 가구를 사고 놓고 팔고 보관한 것이 저장되는지
const Goods = preload("res://shop3d/home/goods.gd")
var shop
var sim
var town
func _initialize(): run.call_deferred()
func enter(prefix: String):
	if shop:
		shop.queue_free()
		await process_frame
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	town = shop.town
	sim.layout_path = prefix+"layout.cfg"
	sim.decor_path = prefix+"decor.cfg"
	root.add_child(shop)
	for i in 3: await process_frame
func moved():
	await process_frame
	while town.moving: await process_frame
func touch(p: Vector2, down: bool):
	var e := InputEventScreenTouch.new()
	e.position = p
	e.pressed = down
	return town.edit.take(e)
func drag(from: Vector2, to: Vector2):
	touch(from,true)
	for i in 4:
		var e := InputEventScreenDrag.new()
		e.position = from.lerp(to,(i+1)/4.0)
		town.edit.take(e)
	touch(to,false)
func on_screen(it) -> Vector2: return town.home.cam.unproject_position(it.node.position+Vector3.UP*Goods.GOODS[it.id].size.y/2)
func run():
	var prefix := "res://.godot/town_%d_" % Time.get_ticks_usec()
	await enter(prefix)
	sim.money = 500000
	# 낮에는 버튼이 없고, 지도로 다녀와도 시간이 그대로
	var shelf: Dictionary = sim.make_fixture("shelf")
	shelf.cell = Vector2i(2,2)
	sim.furniture.append(shelf)
	shop.build_fixture(shelf)
	sim._rebuild_nav()
	sim.day_t = 20.0
	await process_frame
	assert(not town.off_button.visible)
	sim._menu_pick("지도")
	town.view.get_node("백화점").pressed.emit()
	assert(town.view.has_node("Locked") and not town.at_home())
	town.go_home()
	await moved()
	assert(town.at_home() and not shop.visible and not shop.can_process() and town.home.cam.current)
	assert(town.home.items.is_empty())   # 처음엔 텅 빈 집
	var day: float = sim.day_t
	await create_timer(0.3).timeout
	assert(sim.day_t == day)
	town.go_shop()
	await moved()
	assert(not town.at_home() and shop.visible and shop.can_process() and shop.camera.current and sim.day_t < day+3)
	# 저녁: 버튼 → 묻기 → 계속 장사 / 퇴근
	sim.day_t = 90.0
	sim.selected_product = "candy"
	sim._place_order("candy",10)
	assert(sim.pending.has("candy"))
	sim.decor.labs.append({"id":"note","left":25.0,"total":60.0})
	await process_frame
	await process_frame
	assert(town.off_button.visible)
	town.off_button.pressed.emit()
	assert(town.ask_box and not town.at_home())
	town._ask_done()
	await process_frame
	assert(not town.at_home())
	town.ask()
	town.ask_box.find_child("퇴근하기",true,false).pressed.emit()
	await moved()
	assert(town.at_home() and town.state.off)
	# 가구 사기: 돈이 빠지고 저장된다
	var before: int = sim.money
	town.open_store()
	town.store.picked.emit("bed_single")
	assert(town.edit and town.edit.chosen and sim.money == before)
	town.edit.cancel()
	assert(town.home.items.is_empty() and sim.money == before)
	for id in ["bed_single","rug_round","wallclock"]:
		town._start_edit(id,-1)
		assert(town.edit.error == "")
		town.edit.rotate_item()
		town.edit.confirm()
		await process_frame
	assert(town.home.items.size() == 3 and sim.money == before-["bed_single","rug_round","wallclock"].reduce(func(sum,id): return sum+Goods.GOODS[id].price,0))
	# 끌어서 옮기기, 겹치면 막기
	town._start_edit("",-1)
	var bed: Dictionary = town.home.items[0]
	var old := Vector2(bed.x,bed.z)
	drag(on_screen(bed),on_screen(bed)+Vector2(40,-10))
	assert(is_same(town.edit.chosen,bed) and Vector2(bed.x,bed.z) != old)
	town.edit.confirm()
	await process_frame
	assert(town.home.problem("bed_single",bed.x,bed.z,bed.turn) == "다른 가구와 겹쳐요")
	assert(town.home.problem("desk",6.0,town.home.doorway().get_center().y,1) == "현관 앞은 비워 주세요")
	# 보관함에 넣고 다시 꺼내고 판다
	town._start_edit("",-1)
	drag(on_screen(bed),town.edit.stash.get_global_rect().get_center())
	assert(town.home.items.size() == 2 and town.state.box == ["bed_single"])
	town.edit.finish()
	await process_frame
	var kept: int = sim.money
	town._start_edit("bed_single",0)
	town.edit.confirm()
	assert(sim.money == kept and town.state.box.is_empty() and town.home.items.size() == 3)
	await process_frame
	town._start_edit("",-1)
	drag(on_screen(town.home.items[2]),town.edit.sell.get_global_rect().get_center())
	assert(sim.money == kept+Goods.sale("bed_single") and town.home.items.size() == 2)
	town.edit.finish()
	await process_frame
	# 아무 데나 스물다섯 개를 놓아도 주인공은 가구를 뚫지 않는다
	seed(5)
	for n in 25:
		var id: String = Goods.BASE.keys().pick_random()
		var s: Array = town.home.vacancy(id)
		if not s.is_empty(): town.home.add(id,s[0],s[1],s[2])
	town.home.ways()
	for i in 30*60:
		town.home.step(1.0/30)
		if town.home.hero.visible: assert(town.home.open_at(town.home.at) or gap(town.home) > town.home.BODY-0.1)
	# 출근: 다음 날 아침 9시, 밤만큼 배달과 연구가 끝나 있다
	town.save_home()
	var count: int = town.home.items.size()
	var sold: int = sim.units_sold.get("candy",0)
	var started := Time.get_ticks_msec()
	town.go_shop()
	await moved()
	print("밤 건너뛰기 %.1f초, 시각 %.2f시, 날 %.1f" % [(Time.get_ticks_msec()-started)/1000.0,sim.hour(),sim.day_t])
	assert(sim.hour() < 9.6 and sim.day_t >= 120.0 and Engine.time_scale == 1.0 and not sim.closed and not town.state.off)
	assert(sim.decor.labs.is_empty())
	# 배달은 밤사이 오던 만큼 와 있고 아침에 마저 온다
	Engine.time_scale = 12.0
	while sim.pending.has("candy") and sim.day_t < 170: await process_frame
	Engine.time_scale = 1.0
	assert(sim._stock_count("candy")+sim.units_sold.get("candy",0) >= 10)
	# 12월 31일 밤도 넘어간다
	sim.month = 12
	sim.day_t = 215.0
	town.go_home()
	town.ask_box.find_child("퇴근하기",true,false).pressed.emit()
	await moved()
	var year: int = sim.year
	town.go_shop()
	await moved()
	assert(sim.month == 1 and sim.year == year+1 and sim.hour() < 9.6)
	sim._save_stock()
	await enter(prefix)
	town.go_home()
	await moved()
	assert(town.home.items.size() == count)
	# 다른 집들도 빈 채로 열리고 돌아다닌다
	for number in range(1,7):
		town.home.queue_free()
		town.home = town.Home.new()
		town.add_child(town.home)
		var at := Time.get_ticks_msec()
		town.home.setup(shop,number,[])
		assert(Time.get_ticks_msec()-at < 3000)
		for i in 600: town.home.step(1.0/30)
	sim.merchant.expanded = true
	sim.merchant.mart = true
	sim.merchant.large_mart = true
	assert(not sim.merchant.eligible() and sim._store_rows().is_empty())
	print("TOWN OK")
	quit()

## 주인공과 가장 가까운 가구·벽 사이 (칸 반올림 없이 잰 진짜 거리)
func gap(home) -> float:
	var near := 99.0
	var blocks: Array = home.walls()
	for it in home.items: if home.kind(it.id) == "floor": blocks.append_array(home.boxes(it.id,it.x,it.z,it.turn))
	for b in blocks: near = minf(near,home.at.distance_to(home.at.clamp(b.position,b.end)))
	return near
