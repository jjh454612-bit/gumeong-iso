extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var g = load("res://shop3d/shop.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	for p in g.courier.find_children("*","MeshInstance3D"):
		print(p.name, " ",p.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR] != null)
	await create_timer(0.5).timeout
	for n in ["room","close"]:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../outputs/godot_"+n+".png"))
		g.toggle_zoom()
	await process_frame
	var e = InputEventScreenTouch.new()
	e.pressed = true
	e.position = g.camera.unproject_position(g.cell_position(Vector2i(4,4)))
	root.push_input(e)
	await create_timer(1.3).timeout
	print("movement: ",g.courier.position)
	g.get_node("HUD/Controls/Legacy").pressed.emit()
	await create_timer(0.5).timeout
	print("legacy: ",current_scene.name)
	quit()
