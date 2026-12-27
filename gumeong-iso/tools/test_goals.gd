extends SceneTree
# 도전과제: 세 개씩 보이고, 받으면 보상이 들어오고 다음 것이 뜨고, 가게를 넓히면 새 묶음이 뜨고, 저장되는지
var shop
var sim
var g
func _initialize(): run.call_deferred()
func enter(prefix: String):
	if shop:
		shop.queue_free()
		await process_frame
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.layout_path = prefix+"layout.cfg"
	sim.decor_path = prefix+"decor.cfg"
	root.add_child(shop)
	for i in 4: await process_frame
	g = sim.goals
	g.daily.last = 1 << 40   # 일일보상 점은 빼고 본다
	shop.process_mode = Node.PROCESS_MODE_DISABLED
func put(kind: String):
	sim.furniture.append(sim.make_fixture(kind))
func ids() -> Array: return g.active().map(func(q): return q[0])
func run():
	var prefix := "res://.godot/goals_%d_" % Time.get_ticks_usec()
	await enter(prefix)
	assert(ids() == ["shelf","candy5","lab1"] and not g.claimable())
	g.claim("shelf")
	assert(sim.decor.gems == 0 and g.done.is_empty())   # 못 끝낸 것은 못 받는다
	put("shelf")
	g.refresh_alert()
	assert(g.alert.visible)
	g.open()
	assert(g.visible and g.opened)
	var money: int = sim.money
	g.claim("shelf")
	assert(sim.decor.gems == 1 and sim.money == money and ids() == ["candy5","lab1","shelf2"] and not g.alert.visible)
	g.claim("shelf")
	assert(sim.decor.gems == 1)
	sim.decor.owned.pen = true
	g.claim("lab1")
	assert(sim.money == money+1000)
	# 모든 줄이 끝까지 갈 수 있고 진행 숫자가 나온다
	sim.units_sold.candy = 20
	for id in ["note","drink","icecream","fridge","freezer"]: sim.decor.owned[id] = true
	for id in ["shelf","fridge","freezer","arcade"]: put(id)
	for id in ["candy","pen","note"]: sim.units_sold[id] = 20
	sim.furniture.back().stars = 1
	sim.records.cur.sales = 20000
	for i in 5: sim.members[sim.GUESTS[i]] = true
	sim.staff.workers.append({"look":sim.STAFF_CANDIDATES[0],"title":"시험","stats":[50,50,50,50,50],"progress":1.0})
	shop.town.state.rooms["0"] = range(5).map(func(i): return ["cushion",i,0,0])
	while g.claimable(): g.claim(g.active().filter(g.ready_to_claim)[0][0])
	assert(ids() == ["cvs"])
	print("OK 구멍가게 보상 동전 ",sim.money-money," 다이아 ",sim.decor.gems)
	# 편의점이 되면 새 묶음
	sim.merchant.permit = false
	sim.merchant.expanded = true
	assert(ids() == ["cvs","coffee","riceball"])
	g.claim("cvs")
	assert(ids() == ["coffee","riceball","staff2"])
	g.save()
	sim.decor.save()
	await enter(prefix)
	assert(g.done.has("cvs") and ids()[0] == "coffee")
	# 못 끝낸 앞 가게 것은 사라지고, 대상 이름이 모두 진짜로 있다
	sim.merchant.mart = true
	assert(ids() == ["mart","meat","produce"])
	sim.merchant.large_mart = true
	assert("big" in ids() and not "staff3" in ids())
	var seen := {}
	for list in g.LIST: for q in list:
		assert(not seen.has(q[0]))
		seen[q[0]] = true
		assert(g.progress(q) >= 0 and q[4] > 0 and q[5] in ["coin","diamond"])
		if q[2] == "put": assert(sim.cost_of(q[6]) > 0)
		if q[2] in ["unlock","sell"]: assert(sim._item(q[6]).id == q[6])
	for list in g.LIST: for q in list: g.done[q[0]] = true
	g.open()
	assert(ids().is_empty())
	# 전부터 하던 가게는 지나온 묶음을 끝낸 것으로 본다
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.path))
	sim.merchant.floors = 1
	sim.decor.save()
	await enter(prefix)
	assert(g.done.has("mart") and not g.done.has("fish"))
	print("GOALS OK")
	quit()
