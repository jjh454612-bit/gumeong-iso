extends SceneTree
# 만지던 중에 단골 대화가 떠도 시점이 안 돈다 (대표님 2026-12-26)
func _initialize(): run.call_deferred()
func touch(i: int, p: Vector2, down: bool): var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = down; return e
func drag(i: int, p: Vector2, d: Vector2): var e := InputEventScreenDrag.new(); e.index = i; e.position = p; e.relative = d; return e
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate(); var sim = shop.sim
	var p := "res://.godot/touch_%d_" % Time.get_ticks_usec()
	sim.layout_path = p+"l.cfg"; sim.decor_path = p+"d.cfg"
	root.add_child(shop)
	for i in 6: await process_frame
	sim.goals.daily.popped = true
	for near in [true,false]:
		shop.close = near; shop.orbit_distance = 22.0 if near else 34.0; shop.frame_shop()
		var view := func(): return [shop.orbit_yaw,shop.orbit_pitch,shop.orbit_distance,shop.pan,shop.free_pan,shop.close]
		shop._unhandled_input(touch(0,Vector2(200,200),true))
		shop._unhandled_input(drag(0,Vector2(230,200),Vector2(30,0)))
		var before: Array = view.call()
		sim.regular_talk.add("dog","cushion_bone")
		sim.regular_talk.open()
		shop._unhandled_input(drag(0,Vector2(260,220),Vector2(30,20)))   # 대화가 뜬 채 끌던 손
		sim.regular_talk.close()
		shop._unhandled_input(touch(0,Vector2(260,220),false))             # 대화를 닫고 나서 뗀 손
		assert(view.call() == before and shop.touch_points.is_empty())
		# 다음 한 손가락은 한 손가락으로
		shop._unhandled_input(touch(0,Vector2(100,100),true))
		assert(shop.touch_points.size() == 1 and not shop.moved)
		var far: float = shop.orbit_distance
		var yaw: float = shop.orbit_yaw
		shop._unhandled_input(drag(0,Vector2(140,100),Vector2(40,0)))
		assert(shop.orbit_distance == far and shop.orbit_yaw == yaw)
		shop._unhandled_input(touch(0,Vector2(140,100),false))
		# 두 손가락은 그대로 된다
		shop._unhandled_input(touch(0,Vector2(100,100),true)); shop._unhandled_input(touch(1,Vector2(200,100),true))
		shop._unhandled_input(drag(1,Vector2(200,160),Vector2(0,60)))
		assert(shop.orbit_yaw != yaw)
		shop._unhandled_input(touch(0,Vector2(100,100),false)); shop._unhandled_input(touch(1,Vector2(200,160),false))
		assert(shop.touch_points.is_empty())
	print("TOUCH OK")
	quit()
