extends SceneTree
# 테이블 쓰레기: 생기는 비율과 개수, 눌러서 사장님·알바가 치우기, 200원, 매력, 저장, 배치 바꾸기
var shop
var sim
var bin
func _initialize():
	run.call_deferred()

func open(tag: String) -> void:
	if shop: shop.free()
	shop = load("res://shop3d/shop.tscn").instantiate()
	shop.sim.layout_path = "res://.godot/tr_%s_layout.cfg" % tag
	shop.sim.decor_path = "res://.godot/tr_%s_decor.cfg" % tag
	root.add_child(shop)
	await create_timer(0.5).timeout
	sim = shop.sim
	bin = shop.delivery.stocker.cleaner

func tables() -> Array:
	return sim.furniture.filter(func(f): return f.kind=="snack_table")

func quiet() -> void:   # 손님을 치워 결과가 늘 같게
	for c in sim.customers: c.node.queue_free()
	sim.customers.clear()
	sim.checkout.clear()

func wait_clean(seconds: float) -> float:
	var used := 0.0
	while (not bin.dirty().is_empty() or bin.active()) and used<seconds:
		quiet()
		await create_timer(0.1,true,false,true).timeout
		used += 0.1
	return used

func run():
	var tag := str(Time.get_ticks_usec())
	await open(tag)
	assert(tables().is_empty() and bin.dirty().is_empty())
	sim.decor.owned["snack_table"] = true
	sim.money = 50000
	for i in 2:
		sim._set_mode("edit")
		shop.layout.add_fixture("snack_table")
		shop.layout.confirm()
		await create_timer(0.2).timeout
		if sim.edit_mode: shop.layout.finish()
	print("테이블 ",tables().size())
	assert(tables().size()>=1)
	var t: Dictionary = tables()[0]
	# 1) 비율 18%, 테이블당 하나
	var made := 0
	for i in 4000:
		bin.leave(t)
		if t.has("trash"):
			made += 1
			t.trash_node.free()
			t.erase("trash")
	print("비율 ",made/4000.0)
	assert(absf(made/4000.0-0.18)<0.03)
	# 2) 층당 6개까지, 3개부터 매력 감소
	var before: int = sim.staff.attraction()
	var extra: Array = []
	for i in 8:
		var f := {"kind":"snack_table","floor":1,"model":t.model,"stars":0,"cell":t.cell,"turn":0}
		for j in 200: bin.leave(f)
		if f.has("trash"): extra.append(f); sim.furniture.append(f)
	assert(extra.size()==6 and bin.messy())
	assert(bin.charm_loss()==5)
	for f in extra:
		sim.furniture.erase(f)
		f.trash_node.free()
	assert(sim.staff.attraction()==before and not bin.messy())
	# 3) 눌러서 사장님이 치움 + 200원
	quiet()
	bin.put(t,"trash_cup")
	await process_frame
	var at: Vector2 = shop.camera.unproject_position(t.trash_node.global_position)
	assert(not bin.hit(at+Vector2(150,150)))
	var money: int = sim.money
	shop.focus_tap(at)
	assert(bin._asked(t) and not bin.hit(at))
	await create_timer(0.3).timeout
	quiet()
	print("사장님 간 초 ",await wait_clean(30.0))
	assert(not t.has("trash") and sim.money==money+200 and not bin.active())
	assert(shop.clerk.position.distance_to(shop.cell_position(sim._owner_cell()))<0.5)
	# 4) 노는 알바가 있으면 알바가
	var p := {"title":"test","look":"bear","stats":[10,10,10,60,10]}
	sim.staff.workers.append(p)
	await create_timer(0.3).timeout
	bin.put(t,"trash_bag")
	bin.ask(t)
	var seen := false
	for i in 20:
		quiet()
		await create_timer(0.05).timeout
		if bin.active():
			seen = true
			assert(bin.mine(p) and not bin.owner_out())
			assert(shop.delivery.stocker.assigned(p) and not shop.delivery.stocker.owner_away())
			break
	assert(seen)
	print("알바 간 초 ",await wait_clean(30.0))
	assert(not t.has("trash") and sim.money==money+400)
	# 5) 치우러 가는 중에 배치 바꾸기, 해고
	bin.put(t,"trash_tissue")
	bin.ask(t)
	await create_timer(0.3).timeout
	assert(bin.active())
	sim._set_mode("edit")
	await create_timer(0.2).timeout
	sim._set_mode("")
	await create_timer(0.3).timeout
	assert(t.has("trash"))
	shop.delivery.stocker.dismiss(p)
	sim.staff.workers.erase(p)
	sim.staff.view.release(p)
	await wait_clean(30.0)
	assert(not t.has("trash") and sim.money==money+600)
	# 6) 저장하고 다시 열기
	bin.put(t,"trash_bag")
	sim._save_stock()
	assert(sim.save_layout())
	await open(tag)
	var again: Array = bin.dirty()
	assert(again.size()==1 and again[0].trash=="trash_bag" and is_instance_valid(again[0].trash_node))
	# 7) 손님이 실제로 앉았다 일어나면 생김
	bin.jobs.append(again[0])
	await wait_clean(30.0)
	seed(3)
	var used := 0
	for i in 60:
		var cu := {"use":again[0]}
		bin.leave(cu.use)
		if again[0].has("trash"): used += 1
	assert(used>0)
	# 8) 지저분하면 리뷰에 나옴
	for i in 3: sim.furniture.append({"kind":"snack_table","floor":1,"trash":"trash_cup","trash_node":t.get("trash_node",Node3D.new()),"stars":0})
	var bad := 0
	for i in 300:
		sim.records._score(3,{"animal":"dog"})
	for r in sim.records.reviews:
		if r.t in sim.records.MESSY: bad += 1
	print("지저분 리뷰 ",bad," / ",sim.records.reviews.size())
	assert(bad>0)
	print("TRASH OK")
	quit()
