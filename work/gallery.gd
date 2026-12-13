extends SceneTree
func _initialize():
	run.call_deferred()
func run():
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
	g.camera.position = Vector3(0,14,30)
	g.camera.look_at(Vector3(0,1.45,0))
	g.camera.size = 12.5
	var i = 0
	for id in ["rabbit","cat","dog","bear","turtle","penguin","gcat","chick","wdog","hamster","wcat","raccoon"]:
		var a = g.courier if id=="raccoon" else g.model(id)
		a.show()
		a.position = Vector3((i%4-1.5)*3,0,(floori(i/4.0)-1)*8.75)
		a.rotation.y = 0.32 if i%4<2 else -0.32
		i+=1
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../outputs/shop_cast.png"))
	quit()
