extends SceneTree

var base := "res://.godot/test_wall_%s_%s" % [OS.get_process_id(),Time.get_ticks_usec()]

func _initialize():
	run.call_deferred()

func new_shop():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	shop.sim.layout_path = base+"_layout.cfg"
	shop.sim.decor_path = base+"_decor.cfg"
	root.add_child(shop)
	return shop

func run():
	var shop = new_shop()
	var d = shop.sim.decor
	assert(d.price_of("slush_cup")==-1)  # 슬러시는 기계를 놓으면 열림 (연구 아님)
	assert(load("res://shop3d/models/slush_cup.glb") is PackedScene)
	d.gems = 38
	d.open_research(true)
	for id in d.WALL_SCALE:
		d.buttons[id].pressed.emit()
		d.tick_research(999.0)  # 연구 시간 건너뛰기
		assert(d.unlocked(id))
	assert(d.gems==0)
	var slots := {"wall_calendar":Vector2i(0,2),"wall_clock":Vector2i(0,4),"pendulum_clock":Vector2i(1,2),"wood_window":Vector2i(1,4)}
	for id in slots:
		d.open_build_tab(2)
		d.buttons[id].pressed.emit()
		var slot: Vector2i = slots[id]
		var index: int = slot.x*7+slot.y
		d.card.find_children("*","Button",false,false)[index].pressed.emit()
		assert(d.wall_slots[id]==slot)
	assert(d.wall_models.size()==4)
	d.place_wall("wall_clock",slots.wood_window)
	assert(d.wall_slots==slots)
	d.place_wall("wall_clock",Vector2i(1,5))
	assert(d.wall_slots.wall_clock==Vector2i(1,5))
	d.place_wall("wall_clock",Vector2i(-1,-1))
	assert(not d.wall_models.has("wall_clock") and d.unlocked("wall_clock"))
	for i in 6: await process_frame
	shop.free()
	shop = new_shop()
	d = shop.sim.decor
	assert(d.wall_models.size()==3 and not d.built.has("wall_clock"))
	d.place_wall("wall_clock",slots.wall_clock)
	assert(d.wall_slots==slots)
	var before: Vector3 = d.wall_models.pendulum_clock.position
	shop.sim.merchant.expanded = true
	shop.sim.first_row = -shop.sim.merchant.EXTRA_ROWS
	shop.sim.COLS = 7+shop.sim.merchant.EXTRA_COLS
	shop.sim.merchant.resize(1.0)
	assert(is_equal_approx(before.z-d.wall_models.pendulum_clock.position.z,shop.extension))
	assert(d.wall_count(0)==9 and d.wall_count(1)==8)
	d.place_wall("wall_clock",Vector2i(0,8))
	assert(d.wall_slots.wall_clock==Vector2i(0,8))
	for i in 6: await process_frame
	shop.free()
	shop = new_shop()
	d = shop.sim.decor
	assert(d.wall_models.size()==4 and d.wall_slots.wall_clock==Vector2i(0,8))
	for i in 6: await process_frame
	print("WALL_DECOR_OK")
	shop.free()
	for suffix in ["_layout.cfg","_decor.cfg"]:
		if FileAccess.file_exists(base+suffix): DirAccess.remove_absolute(base+suffix)
	quit()
