extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var sim = shop.sim
	sim.layout_path = "res://.godot/day_%d_layout.cfg" % Time.get_ticks_usec()
	sim.decor_path = "res://.godot/day_%d_decor.cfg" % Time.get_ticks_usec()
	root.add_child(shop)
	sim.set_process(false)
	sim.year = 1
	sim.month = 12
	sim._tick_calendar(sim.DAY_LEN-0.5)
	assert(sim.month==12 and sim.day_bar.value==0.5)
	sim._tick_calendar(0.5)
	assert(sim.year==2 and sim.month==1 and sim.hour()==9 and sim.day_bar.value==sim.DAY_LEN)
	sim.year=1
	sim.month=3
	sim.weather="sun"
	for item in sim.decor.ITEMS: sim.decor.built[item[0]]=true
	sim.decor.refresh()
	for kind in ["shelf","fridge","freezer"]:
		var f = sim.make_fixture(kind)
		f.cell = {"shelf":Vector2i(1,2),"fridge":Vector2i(5,0),"freezer":Vector2i(5,5)}[kind]
		f.slots = f.want.duplicate()
		sim.furniture.append(f)
		shop.build_fixture(f)
	for pos in [Vector2(3,4),Vector2(0,8),Vector2(5,2)]:
		sim._spawn_customer()
		sim.customers.back().pos = pos
	sim.hint_label.hide()
	var fx = shop.weather_fx
	fx.set_process(false)
	shop._process(2)
	shop.camera.size = 65
	for label in ["morning","evening","night"]:
		sim.day_t = {"morning":5.0,"evening":64.0,"night":110.0}[label]
		sim._tick_calendar(0)
		var hour: float = sim.hour()
		assert({"morning":hour>=9 and hour<12,"evening":hour>=16 and hour<20,"night":hour>=20}[label])
		fx._process(0.1)
		assert(fx.lighting.bulbs[0].visible == (label=="night"))
		print(label," ",sim.clock_label.text," ",sim.day_bar.value)
		if DisplayServer.get_name()=="headless":
			if "export" in OS.get_cmdline_user_args(): export_stage(shop,label)
			continue
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png("res://outputs/"+label+".png")==OK)
	print("DAY OK")
	quit()
func export_stage(shop,label):
	var stage = Node3D.new()
	for part in shop.find_children("*","MeshInstance3D",true,false):
		if not part.is_visible_in_tree() or not part.mesh or part.get_parent()==shop.weather_fx: continue
		var obj = MeshInstance3D.new()
		stage.add_child(obj)
		obj.mesh = part.mesh
		obj.transform = part.global_transform
		obj.name = part.name
		for i in part.mesh.get_surface_count():
			var mat = part.get_active_material(i)
			if mat is StandardMaterial3D: obj.set_surface_override_material(i,mat)
	var camera = Camera3D.new()
	stage.add_child(camera)
	camera.transform = shop.camera.global_transform
	var fx = shop.weather_fx
	for light in [fx.sun]+fx.lighting.bulbs:
		if not light.is_visible_in_tree(): continue
		var copy = light.duplicate()
		stage.add_child(copy)
		copy.transform = light.global_transform
	var doc = GLTFDocument.new()
	var state = GLTFState.new()
	assert(doc.append_from_scene(stage,state)==OK)
	assert(doc.write_to_filesystem(state,"res://.godot/"+label+".glb")==OK)
	var c = fx.sky.ambient_light_color.srgb_to_linear()*fx.sky.ambient_light_energy
	var sky = fx.sky.background_color.srgb_to_linear()
	FileAccess.open("res://.godot/"+label+".json",FileAccess.WRITE).store_string(JSON.stringify([[c.r,c.g,c.b],[sky.r,sky.g,sky.b,1]]))
	stage.free()

