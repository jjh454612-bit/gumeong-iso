extends SceneTree
func _initialize():
	run.call_deferred()
func tap(p):
	for down in [true,false]:
		var ev = InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = p
		Input.parse_input_event(ev)
		await process_frame
		await process_frame
func run():
	change_scene_to_file("res://shop3d/shop.tscn")
	await create_timer(0.5).timeout
	var g = current_scene
	await tap(Vector2(117,510))
	print("zoom ",g.close)
	await tap(g.camera.unproject_position(g.cell_position(Vector2i(4,4))))
	await create_timer(1.6).timeout
	print("cell ",g.courier_cell)
	await tap(Vector2(62,591))
	print("order ",g.sim.order_panel.visible)
	g.sim._toggle_order()
	await tap(Vector2(235,510))
	await create_timer(0.3).timeout
	print("legacy ",current_scene.name)
	quit()
