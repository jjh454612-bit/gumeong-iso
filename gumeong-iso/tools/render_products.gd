extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var view := SubViewport.new()
	view.own_world_3d = true
	view.size = Vector2i(144,144)
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(camera)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.6
	camera.environment = env
	var lamp := DirectionalLight3D.new()
	view.add_child(lamp)
	lamp.rotation_degrees = Vector3(-45,-28,0)
	lamp.light_energy = 0.54
	for id in ["candy","pen","eraser","note","snack","drink","ramen","icecream","delivery_van"]:
		var obj = load("res://shop3d/models/"+id+".glb").instantiate()
		view.add_child(obj)
		var bounds := AABB()
		for mesh in obj.find_children("*","MeshInstance3D",true,false):
			var box: AABB = mesh.global_transform*mesh.get_aabb()
			bounds = bounds.merge(box) if bounds.has_volume() else box
		var center := bounds.get_center()
		camera.size = bounds.size.length()*1.04
		camera.position = center+Vector3(4,5,10)
		camera.look_at(center)
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("res://art/soft/"+id+".png")
		obj.free()
	quit()
