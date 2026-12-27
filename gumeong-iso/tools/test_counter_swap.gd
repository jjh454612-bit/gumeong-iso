extends SceneTree

var prefix := "res://.godot/counter_swap_%d_" % Time.get_ticks_usec()
var shop
var sim
var edit

func _initialize() -> void:
	run.call_deferred()

func load_shop() -> void:
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	edit = shop.layout
	sim.layout_path = prefix+"layout.cfg"
	sim.decor_path = prefix+"decor.cfg"
	shop.tutorial.save_file = prefix+"tips.cfg"
	root.add_child(shop)
	sim.goals.daily.popped = true

func run() -> void:
	load_shop()
	for i in 6: await process_frame
	sim.money = 100000
	sim.decor.owned.cvs_counter = true
	var old: Dictionary = sim._counter()
	old.stars = 4
	old.pity = 2
	sim._set_mode("edit")
	assert(edit.add_fixture("shelf"))
	var shelf: Dictionary = edit.selected
	edit.confirm()
	var before: Array = sim.snapshot()
	var cash: int = sim.money
	var disk := FileAccess.get_file_as_bytes(sim.layout_path)
	sim._set_mode("edit")
	edit.drop(old,false)
	await process_frame
	assert(sim._counter()==null and edit.accept_button.is_visible_in_tree())
	edit.confirm()
	assert(sim.edit_mode and (edit.reason!="") and edit.reason=="계산대가 필요해요")
	edit.selected=shelf
	edit.turn=shelf.turn
	edit.check(shelf.cell)
	edit.rotate_item()
	edit.reset_selection()
	assert(not sim.save_layout() and disk==FileAccess.get_file_as_bytes(sim.layout_path))
	assert(sim.decor.save())
	var cfg := ConfigFile.new()
	assert(cfg.load(sim.decor_path)==OK and cfg.get_value("stock","upgrades")[0].stars==4)
	sim.merchant.floors=2
	shop.floor_switch.go(2)
	await process_frame
	assert(edit.add_fixture("counter"))
	edit.confirm()
	assert(sim.edit_mode and edit.reason=="계산대가 필요해요")
	edit.reset_selection()
	shop.floor_switch.go(1)
	await process_frame
	sim.merchant.floors=1
	edit.cancel()
	assert(sim.snapshot()==before and is_same(sim._counter(),old) and old.model.visible)
	assert(sim.money==cash and old.stars==4 and old.pity==2 and sim.decor.storage.is_empty())
	sim.decor.build("cvs_counter")
	edit.drop(old,true)
	assert(edit.upgrade.visible)
	edit.upgrade._sell()
	assert(sim.money==cash and disk==FileAccess.get_file_as_bytes(sim.layout_path))
	edit.back_button.pressed.emit()
	assert(sim.snapshot()==before and sim.money==cash and is_same(sim._counter(),old))
	assert(old.stars==4 and old.pity==2 and sim.decor.storage.is_empty())

	# 빈칸이 없으면 옛 계산대 자리를 이어받고 완료할 때만 보관한다.
	sim._set_mode("edit")
	while edit.add_fixture("shelf"): assert(sim.furniture.size()<=30)
	assert(edit.add_fixture("cvs_counter"))
	assert(edit.selected.cell==old.cell and edit.selected.turn==old.turn and sim.decor.storage.is_empty())
	edit.cancel()
	assert(sim.snapshot()==before and sim.money==cash and sim.decor.storage.is_empty())
	sim._set_mode("edit")
	while edit.add_fixture("shelf"): assert(sim.furniture.size()<=30)
	assert(edit.add_fixture("cvs_counter"))
	edit.confirm()
	assert(not sim.edit_mode and sim._counter().kind=="cvs_counter" and sim.decor.storage[0].stars==4)
	shop.queue_free()
	await process_frame
	load_shop()
	assert(sim._counter().kind=="cvs_counter" and sim._counter().cell==old.cell and sim.decor.storage[0].pity==2)

	# 진열대를 빼고 건설에서 새 계산대를 먼저 고른 뒤 기존 것을 판다.
	sim._set_mode("edit")
	for f in sim.furniture.duplicate():
		if f.kind=="shelf" and not is_same(f,sim.furniture[0]): assert(edit.sell(f,true))
	edit.confirm()
	old=sim._counter()
	old.stars=4
	cash=sim.money
	var price: int = sim.Upgrade.sale(old)
	sim._new_guest("")
	var cu: Dictionary = sim.customers.back()
	cu.state="pay"
	cu.item=sim._item("candy")
	cu.cell=sim._stand_cell(old)
	cu.pos=Vector2(cu.cell)
	cu.path=[]
	cu.rank=0
	sim.checkout.append(cu)
	sim.decor.build("counter")
	var replacement: Dictionary = edit.selected
	edit.drop(old,true)
	assert(edit.upgrade.visible)
	edit.upgrade._sell()
	assert(sim.money==cash and is_same(sim._counter(),replacement))
	edit.confirm()
	assert(not sim.edit_mode and sim.money==cash+price-sim.cost_of("counter"))
	assert(cu.state=="topay" and cu.rank==-1 and sim.checkout.size()==1)
	assert(sim.counter_cell==replacement.cell and sim.validate()=="")
	var stored: Array = sim.decor.storage.duplicate(true)
	sim.decor.storage.insert(0,sim.Upgrade.pack(sim.make_fixture(sim.BELT)))
	sim._set_mode("edit")
	edit.add_stored(0)
	assert(edit.selected.kind==sim.BELT)
	edit.drop(replacement,false)
	assert(sim._counter().kind==sim.BELT and sim.validate()=="")
	edit.cancel()
	assert(sim.decor.storage[0].kind==sim.BELT and sim.decor.storage.slice(1)==stored)
	assert(is_same(sim._counter(),replacement))
	var person := {"look":sim.STAFF_CANDIDATES[0],"title":"시험","stats":[50,50,50,50,50],"progress":1.0}
	sim.staff.workers.append(person)
	assert(sim.staff.is_orderer(person))
	sim._set_mode("edit")
	assert(edit.add_fixture("cvs_counter"))
	var staff_desk: Dictionary = edit.selected
	edit.confirm()
	assert(not sim.staff.is_orderer(person) and is_same(sim.staff.desks()[1],staff_desk))
	sim._set_mode("edit")
	while edit.add_fixture("shelf"): assert(sim.furniture.size()<=30)
	assert(edit.add_fixture("cvs_counter"))
	assert(is_same(edit.pending_drops[0].fixture,replacement))
	edit.cancel()
	sim._set_mode("edit")
	assert(edit.sell(staff_desk,true))
	edit.confirm()
	assert(sim.staff.is_orderer(person))
	sim.units_sold.candy=10
	sim.staff.tick_orders(2)
	assert(sim.pending.has("candy"))
	print("COUNTER SWAP OK")
	quit()
