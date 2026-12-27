extends SceneTree
# 꾸미기 중 화면 이동 시험: 빈 바닥 끌기 → 카메라 이동, 휠 → 확대, 끌기만 하고 놓아도 가구가 안 옮겨지는지
func _initialize():
	run.call_deferred()
func ev_touch(p: Vector2, pressed: bool):
	var e := InputEventScreenTouch.new(); e.index = 0; e.position = p; e.pressed = pressed
	root.push_input(e,true)
func ev_drag(p: Vector2, rel: Vector2):
	var e := InputEventScreenDrag.new(); e.index = 0; e.position = p; e.relative = rel
	root.push_input(e,true)
func run():
	var g = load("res://shop3d/shop.tscn").instantiate()
	var prefix := "res://.godot/editcam_%d_" % Time.get_ticks_usec()
	g.sim.layout_path = prefix+"layout.cfg"
	g.sim.decor_path = prefix+"decor.cfg"
	root.add_child(g)
	await create_timer(1.0).timeout
	g.sim._set_mode("edit")
	await create_timer(0.3).timeout
	var cam: Camera3D = g.camera
	var before := cam.position
	var cells_before = g.sim.furniture.map(func(f): return f.cell)
	var p := Vector2(60, 250)   # 화면(640x360) 왼쪽 아래 빈 곳
	ev_touch(p, true); await process_frame; print("잡힘 pointer=", g.layout.pointer, " floor_tap=", g.layout.floor_tap, " sel=", g.layout.selected)
	for i in 10:
		p += Vector2(8, -4); ev_drag(p, Vector2(8, -4)); await process_frame
	ev_touch(p, false)
	await process_frame
	assert(not before.is_equal_approx(cam.position))
	print("카메라 이동: ", before, " → ", cam.position, " 움직임=", not before.is_equal_approx(cam.position))
	var s0 := cam.size
	var w := InputEventMouseButton.new(); w.button_index = MOUSE_BUTTON_WHEEL_UP; w.pressed = true; w.position = Vector2(180, 320)
	root.push_input(w,true); await process_frame
	assert(cam.size < s0)
	print("확대: ", s0, " → ", cam.size)
	var cells_after = g.sim.furniture.map(func(f): return f.cell)
	assert(cells_before == cells_after)
	print("EDITCAM OK")
	quit()
