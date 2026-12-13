extends SceneTree

func _initialize():
	run.call_deferred()

func capture(id: String):
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png("res://outputs/"+id+".png")
	if err != OK: quit(1)

func click(button):
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.position = button.get_global_rect().get_center()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		root.push_input(e,true)
		await create_timer(0.1).timeout
		if down and button.face.scale.x >= 1:
			push_error("Button did not shrink: "+str(button.name))
			quit(1)
	await create_timer(0.22).timeout

func run():
	change_scene_to_file("res://shop3d/opening.tscn")
	await scene_changed
	await capture("opening_C")
	await click(current_scene.start)
	if not current_scene or current_scene.name == "Opening": await scene_changed
	var sim = current_scene.sim
	sim.weather = "sun"
	await create_timer(0.6).timeout
	await capture("game_C")
	for id in ["04_menu","04_menu","05_shop","06_rating","07_order","08_build"]:
		var button = sim.find_child(id,true,false)
		await click(button)
		print(id," ",button.face.scale," ",sim.drop_open," ",sim.decor.modal.visible," ",sim.order_panel.visible)
		if sim.decor.modal.visible: sim.decor.modal.hide()
		if sim.order_panel.visible: sim._toggle_order()
	sim.decor.gems = 0
	sim.decor.refresh()
	if sim.order_alert.visible: quit(1)
	else: quit()
