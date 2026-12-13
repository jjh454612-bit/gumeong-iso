extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(864,424)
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
	g.block(g,Vector3(0,-0.10,0),Vector3(100,.2,100),"b8d8c5")
	g.camera.position = Vector3(0,7,30)
	g.camera.look_at(Vector3(0,1.48,0))
	g.camera.size = 10.1
	var cast = []
	for kind in ["gcat","turtle","bear"]:
		var a = g.model(kind)
		preload("res://shop3d/walk.gd").new().bind(a,kind)
		a.rotation.y = -0.76
		a.position.x = (cast.size()-1)*3.22
		cast.append(a)
	var path = ProjectSettings.globalize_path("res://../work/gait/")
	DirAccess.make_dir_recursive_absolute(path)
	var previous := Vector3.ZERO
	var last := 1.0
	var slip := 0.0
	var lift := 0.0
	for frame in range(-24,72):
		for i in 3:
			var a = cast[i]
			var gait = a.get_node("Walk")
			var dist = gait.stride/(36.0 if i==1 else 18.0)
			a.position += a.basis.z*dist
			gait.advance(dist,1.0/48.0)
			if i==1:
				var tip: Vector3 = gait.cane.to_global(Vector3(.809,.049,.344)) + a.basis.z*dist*frame
				if frame>=0 and gait.phase<.61 and gait.phase>last:
					slip=maxf(slip,tip.distance_to(previous))
				last=gait.phase
				previous=tip
				lift=maxf(lift,tip.y-.049)
			a.position -= a.basis.z*dist
		if frame>=0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(path+"%03d.png"%frame)
	print("lift ",lift," max contact slip ",slip)
	assert(slip<0.0001 and lift>0.13)
	quit()
