extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var g=load("res://shop3d/shop.tscn").instantiate()
	root.add_child(g)
	await process_frame
	print("before ",g.camera.size)
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_WHEEL_UP
	e.pressed=true
	Input.parse_input_event(e)
	await process_frame
	await process_frame
	print("after ",g.camera.size," distance ",g.orbit_distance)
	assert(g.camera.size<37.0)
	quit()
