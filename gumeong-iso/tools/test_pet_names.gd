extends SceneTree
# 예전 저장의 사람 이름이 동물 이름으로 바뀌고, 다시 켜도 같은 이름인지
var base := "res://.godot/test_pet_%s" % Time.get_ticks_usec()
func _initialize(): run.call_deferred()
func open():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	shop.sim.layout_path = base+"_layout.cfg"
	shop.sim.decor_path = base+"_decor.cfg"
	root.add_child(shop)
	return shop
func names(s) -> Array: return s.sim.staff.all_workers().map(func(p): return p.title)
func run():
	var shop = open()
	var sim = shop.sim
	await process_frame
	var guests: Array = preload("res://shop3d/regulars.gd").NAMES.values()
	var seen := {}
	for n in sim.staff.NAMES:
		assert(n not in guests and not seen.has(n))
		seen[n] = true
	assert(seen.size()==100)
	sim.merchant.expanded = true; sim.merchant.mart = true
	sim.merchant.apply_size(sim); sim.merchant.resize(2.0); sim._rebuild_nav()
	sim.decor.owned["corner_meat"] = true
	sim.money = 9000000
	sim._set_mode("edit")
	assert(shop.layout.add_fixture("corner_meat"))
	shop.layout.confirm()
	var looks: Array = sim.STAFF_CANDIDATES
	for i in 2: sim.staff.workers.append({"look":looks[i],"title":["지우","다정"][i],"stats":[50,50,50,50,50],"progress":1.0})
	for f in sim.furniture:
		if f.kind=="corner_meat": f.employee = {"look":looks[2],"title":"수현","stats":[50,50,50,50,50],"progress":1.0}
	assert(names(shop).size()==3 and sim.decor.save() and sim.save_layout())
	for i in 4: await process_frame
	shop.free()
	shop = open()
	var first := names(shop)
	assert(first.size()==3,str(first))
	for n in first: assert(n in shop.sim.staff.NAMES and first.count(n)==1,str(first))
	for i in 20: await process_frame
	for p in shop.sim.staff.workers: assert(shop.sim.staff.view.actors.has(p.title))
	shop.free()
	shop = open()
	assert(names(shop)==first)
	for i in 4: await process_frame
	shop.free()
	for s in ["_layout.cfg","_decor.cfg"]: DirAccess.remove_absolute(base+s)
	print("PET_NAMES_OK ",first)
	quit()
