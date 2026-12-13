extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var g=load("res://shop3d/shop.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	await create_timer(.35).timeout
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_WHEEL_UP;e.pressed=true;e.position=Vector2(180,300)
	Input.parse_input_event(e)
	await process_frame
	print("wheel distance ",g.orbit_distance)
	g.sim._menu_pick("꾸미기")
	await process_frame
	print("menu edit ",g.sim.edit_mode," panel ",g.layout.panel.visible)
	g.sim._set_mode("")
	quit()
