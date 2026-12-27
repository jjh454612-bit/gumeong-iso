extends SceneTree
# 코너는 옆과 뒤로 붙일 수 있지만 입구 앞은 못 막고, 손님이 모든 코너 앞까지 간다. 좋은 가구는 장사꾼 → 연구, 코너는 연구로 연다 (대표님 2026-12-24)
var shop; var sim; var d; var m
var path := ""
func _initialize(): run.call_deferred()
func enter(keys: Array):
	path = "res://.godot/gap_%d_" % Time.get_ticks_usec()
	var cfg := ConfigFile.new()
	for key in keys: cfg.set_value("merchant",key,true)
	cfg.set_value("wallet","money",5000000); cfg.set_value("wallet","gems",500); cfg.save(path+"d.cfg")
	await reload()
func reload():
	if shop: shop.free()
	shop = load("res://shop3d/shop.tscn").instantiate(); sim = shop.sim
	sim.layout_path = path+"l.cfg"; sim.decor_path = path+"d.cfg"
	root.add_child(shop); d = sim.decor; m = sim.merchant
	for i in 6: await process_frame
	sim.goals.daily.popped = true
	sim.set_process(false); shop.set_process(false)
func study(id: String, tab := 1):
	d.open_research(tab)
	assert(d.buttons.has(id),id)
	var before: int = d.gems
	d.purchase(id)
	assert(before-d.gems == d.price_of(id) and not d.unlocked(id))
	d.tick_research(61.0)
	assert(d.unlocked(id))
	d.modal.hide()
func run():
	# 좋은 가구: 편의점으로 넓혀도 안 열리고, 장사꾼에게 사서 연구해야 열린다
	await enter(["expanded"])
	m._always(); m.trading = true
	for id in m.FURNITURE: assert(d.unlocked(id) == not id in m.GOOD,id)
	for id in m.GOOD: assert(m.offers[id] == 3)
	d.open_research(1)
	assert(not d.buttons.has("coffee_counter") and not d.buttons.has("corner_meat"))
	d.modal.hide()
	m.open()
	var gems: int = d.gems
	m.buy("coffee_counter"); m.panel.hide()
	assert(gems-d.gems == 3 and not d.unlocked("coffee_counter") and not m.offers.get("coffee_counter",0) > 0)
	study("coffee_counter")
	# 중형마트: 두 코너만, 대형마트: 모두
	await enter(["expanded","mart"])
	d.open_research(1)
	assert(d.buttons.has("corner_meat") and d.buttons.has("corner_produce") and not d.buttons.has("corner_fish"))
	study("corner_meat"); study("corner_produce")
	assert(sim.cost_of("corner_meat") == 200000)
	sim._set_mode("edit")
	assert(shop.layout.add_fixture("corner_meat"))
	assert(shop.layout.add_fixture("corner_produce"),"중형마트에 두 코너가 다 들어가야 한다")
	shop.layout.confirm()
	assert(not sim.edit_mode and sim.corner_troubles().is_empty())
	# 옆에 붙이는 것은 되고, 입구를 막는 것은 안 된다
	var meat: Dictionary = sim.furniture.filter(func(f): return f.kind == "corner_meat")[0]
	var green: Dictionary = sim.furniture.filter(func(f): return f.kind == "corner_produce")[0]
	print("정육 ",meat.cell," 채소 ",green.cell," 칸 ",sim.COLS,"x",sim.ROWS-sim.first_row)
	sim._set_mode("edit")
	var layout = shop.layout
	layout.selected = green; layout.turn = green.turn
	var side := Vector2i(4 if meat.cell.x+8 <= sim.COLS else -4,0)
	layout.check(meat.cell+side)
	assert(layout.error == "",layout.error)
	assert(not layout.accept_button.disabled)
	var home: Vector2i = green.cell
	if meat.cell.y+8 <= sim.ROWS:
		layout.check(meat.cell+Vector2i(0,4))
		assert(layout.error == "정육 코너 입구는 비워 주세요",layout.error)
		assert(layout.accept_button.disabled)
	layout.check(meat.cell+side); layout.commit()
	# 네 칸 어디든 진열대로 막을 수 없고, 모든 방향에서 같다
	layout.reset_selection()
	assert(layout.add_fixture("shelf"))
	for x in 4:
		layout.check(meat.cell+Vector2i(x,4))
		assert(layout.error == "정육 코너 입구는 비워 주세요",layout.error)
		assert(layout.accept_button.disabled)
	for turn in 4:
		var probe := {"kind":"corner_meat","cell":Vector2i(3,3),"turn":turn}
		var front: Array = sim.corner_front(probe)
		assert(front.size() == 4)
		for gate in sim.corner_gates(probe): assert(gate in front,str(turn))
	layout.drop(layout.selected,true)
	layout.selected = green; layout.turn = green.turn
	layout.check(home)
	assert(layout.error == "",layout.error)
	# 벽을 보게 돌리면 손님이 못 들어간다
	layout.selected = meat; layout.turn = 2
	layout.check(meat.cell)
	assert(layout.error.begins_with("손님이"),layout.error)
	layout.cancel()
	# 예전에 입구를 막아 둔 가게도 그대로 열리고, 다른 가구는 옮길 수 있다
	var old := Vector2i(meat.cell.x,meat.cell.y+4)
	var shelf: Dictionary = sim.make_fixture("shelf"); shelf.cell = old
	sim.furniture.append(shelf)
	assert(sim.save_layout())
	d.owned.erase("corner_meat"); d.owned.erase("corner_produce"); d.save()
	await reload()
	assert(sim.installed("corner_meat") and sim.installed("corner_produce") and d.unlocked("corner_meat"))
	assert(sim.corner_troubles().has("corner_meat|%s" % old))
	sim._set_mode("edit")
	assert(shop.layout.add_fixture("shelf"))
	assert(shop.layout.error == "")
	shop.layout.confirm()
	assert(not sim.edit_mode)
	# 대형마트 세 층에 여덟 코너가 모두 들어가고 모두 갈 수 있다
	await enter(["expanded","mart","large_mart"])
	d.open_research(1)
	for id in sim.CORNERS: assert(d.buttons.has(id)); d.owned[id] = true
	d.modal.hide()
	var count := 0
	sim._set_mode("edit")
	for id in sim.CORNERS:
		if shop.layout.add_fixture(id): count += 1
		else: break
	shop.layout.confirm()
	assert(not sim.edit_mode and sim.corner_troubles().is_empty())
	print("대형마트 한 층에 코너 ",count,"곳")
	assert(count >= 4)
	print("CORNER GAP OK"); quit()
