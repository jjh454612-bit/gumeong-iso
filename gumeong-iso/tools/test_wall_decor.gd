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

func on_screen(lay, spot: Vector3) -> Vector2:
	var at := Vector3(-10.8,spot.z,-spot.y) if spot.x==0 else Vector3(spot.y,spot.z,-10.8-lay.shop.extension)
	return lay.cam.unproject_position(at)

func touch(p: Vector2, down: bool) -> InputEventScreenTouch:
	var e := InputEventScreenTouch.new()
	e.position = p
	e.pressed = down
	return e

func tap(lay, p: Vector2) -> void:
	lay.start(touch(p,true))
	lay._input(touch(p,false))

func drag(lay, from: Vector2, to: Vector2) -> void:
	lay.start(touch(from,true))
	for i in 5:
		var e := InputEventScreenDrag.new()
		e.position = from.lerp(to,(i+1)/5.0)
		e.relative = (to-from)/5.0
		lay._input(e)
	lay._input(touch(to,false))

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
	var sim = shop.sim
	var lay = shop.layout
	# 창에서 누르면 번호판 없이 바로 벽에 걸리고, 끌어서 옮긴다
	for id in d.WALL_SCALE:
		d.open_build_tab(2)
		d.buttons[id].pressed.emit()
		assert(sim.edit_mode and not d.modal.visible and lay.wall==id and d.wall_slots.has(id))
		lay.confirm()
		assert(not sim.edit_mode)
	assert(d.wall_models.size()==4)
	for id in d.wall_slots: assert(d.wall_free(id,d.wall_slots[id]))
	sim._set_mode("edit")
	await process_frame
	var goal := Vector3(0,2.3,3.0)   # 왼쪽 벽, 칸에 딱 맞지 않는 자리
	drag(lay,on_screen(lay,d.wall_slots.wall_clock),on_screen(lay,goal))
	assert(lay.wall=="wall_clock" and d.wall_slots.wall_clock.distance_to(goal)<0.1,str(d.wall_slots.wall_clock))
	# 겹치는 자리에 놓으면 돌아온다
	var kept: Vector3 = d.wall_slots.wall_clock
	drag(lay,on_screen(lay,kept),on_screen(lay,d.wall_slots.wood_window))
	assert(d.wall_slots.wall_clock==kept and lay.error=="")
	# 벽 밖으로 끌어도 벽 안에 남는다
	drag(lay,on_screen(lay,kept),on_screen(lay,Vector3(0,-14,7)))
	var edge: Rect2 = d.wall_rect("wall_clock",d.wall_slots.wall_clock)
	assert(edge.position.x>=-10.51 and edge.end.y<=d.WALL_TOP+0.01)
	# 빈 벽을 톡 누르면 거기로 간다
	tap(lay,on_screen(lay,goal))
	assert(d.wall_slots.wall_clock.distance_to(goal)<0.1)
	# 취소하면 처음 자리로
	lay.cancel()
	assert(d.wall_slots.wall_clock.x==1 and not sim.edit_mode)
	# 저장하고 다시 켜도 그 자리
	sim._set_mode("edit")
	drag(lay,on_screen(lay,d.wall_slots.wall_clock),on_screen(lay,goal))
	lay.confirm()
	var slots: Dictionary = d.wall_slots.duplicate()
	assert(slots.wall_clock.x==0)
	for i in 6: await process_frame
	shop.free()
	shop = new_shop()
	d = shop.sim.decor
	assert(d.wall_slots==slots and d.wall_models.size()==4)
	# 보관 칸에 놓으면 떼어지고, 나가기를 눌러도 되살아나지 않는다
	sim = shop.sim
	lay = shop.layout
	await process_frame
	sim._set_mode("edit")
	drag(lay,on_screen(lay,slots.wall_clock),lay.stash_zone.get_global_rect().get_center())
	assert(not d.wall_slots.has("wall_clock") and not d.built.has("wall_clock") and d.unlocked("wall_clock"))
	lay.cancel()
	assert(not d.wall_slots.has("wall_clock") and d.wall_slots.size()==3)
	# 넓어지면 뒤쪽 벽 장식도 벽을 따라간다
	var before: Vector3 = d.wall_models.pendulum_clock.position
	var was: float = shop.extension
	sim.merchant.expanded = true
	sim.merchant.apply_size(sim)
	sim.merchant.resize(1.0)
	assert(absf(before.z-d.wall_models.pendulum_clock.position.z-(shop.extension-was))<0.2)
	assert(d.hang_wall("wall_clock",Vector3(0,12,3)))
	assert(d.wall_slots.wall_clock.y==12)
	# 예전 칸 번호 저장도 읽는다
	assert(d.wall_spot("wall_clock",Vector2i(1,3))==Vector3(1,0,3.62) and d.wall_spot("wall_clock",null)==null)
	# 예전 사람 이름은 동물 이름으로
	var p := {"title":"지우"}
	sim.staff.pet_name(p)
	assert(p.title in sim.staff.NAMES)
	for i in 6: await process_frame
	print("WALL_DECOR_OK")
	shop.free()
	for suffix in ["_layout.cfg","_decor.cfg"]:
		if FileAccess.file_exists(base+suffix): DirAccess.remove_absolute(base+suffix)
	quit()
