extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1060,940)
	var g = load("res://shop3d/shop.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	g.set_process(false)
	g.sim.set_process(false)
	for c in g.get_children():
		if c is Node3D and not c is Camera3D and not c is Light3D: c.hide()
		if c is CanvasLayer: c.hide()
	for c in g.sim.get_children():
		if c is CanvasLayer: c.hide()
	g.block(g,Vector3(0,-0.11,0),Vector3(90,0.2,90),"a4cdc3")
	g.camera.position = Vector3(0,11,30)
	g.camera.look_at(Vector3(0,1.45,0))
	g.camera.size = 13.6
	var cast = []
	var i = 0
	for id in ["rabbit","cat","dog","bear","turtle","penguin","gcat","chick","wdog","hamster","wcat","raccoon"]:
		var a = g.courier if id=="raccoon" else g.model(id)
		a.show()
		cast.append(a)
		a.position = Vector3((i%4-1.5)*3,0,(floori(i/4.0)-1)*11.8)
		a.rotation.y = 0.23 if i%4<2 else -0.23
		i+=1
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../outputs/outfits.png"))

	for a in cast:
		a.rotation.y += PI
		if a.has_node("TailPivot"):
			var pivot = a.get_node("TailPivot")
			print(a.name, " tail ",pivot.get_child_count(), " ",pivot.rotation.y)
	await create_timer(0.62).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../outputs/outfits_back.png"))
	for a in cast:
		if a.has_node("TailPivot"): print(a.name," moved ",a.get_node("TailPivot").rotation.y)
	quit()
