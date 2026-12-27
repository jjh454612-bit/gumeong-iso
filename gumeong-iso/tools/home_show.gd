extends "res://tools/dept_show.gd"
# 확인용: 주인공이 사는 집 일곱 채(원룸~펜트하우스). tools/run_home.ps1 로 띄운다 (저장은 건드리지 않는다)
# 배치는 shop3d/home/homes.json, 모델은 shop3d/models/homes (틀 build_home_shells.py, 가구 build_home_basic/living/wet.py)
var homes: Array
func run():
	var args := OS.get_cmdline_user_args()
	homes = JSON.parse_string(FileAccess.get_file_as_string("res://shop3d/home/homes.json"))
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5,0.5)
	glow.fill_to = Vector2(1.0,0.5)
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0,0.45,1])
	glow.gradient.colors = PackedColorArray([Color(1,1,1,0.75),Color(1,1,1,0.28),Color(1,1,1,0)])
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var tag := str(int(Time.get_unix_time_from_system()))
	shop.sim.layout_path = "res://.godot/home_%s_layout.cfg" % tag
	shop.sim.decor_path = "res://.godot/home_%s_decor.cfg" % tag
	root.add_child(shop)
	shop.sim.weather = "sun"
	await create_timer(1.0).timeout
	var view = Node3D.new()
	view.set_script(load("res://tools/home_view.gd"))
	for name in ["Sun","Environment"]:   # 백화점과 같은 실내 빛
		var copy = shop.get_node(name).duplicate()
		if name == "Environment":
			copy.environment = shop.get_node(name).environment.duplicate()
			copy.environment.background_color = Color("4a3d38")
			copy.environment.ambient_light_color = Color(1,0.94,0.86)
		else:
			copy.directional_shadow_max_distance = 260.0
			copy.rotation_degrees = Vector3(-77,20,0)
			copy.light_color = Color(1,0.93,0.82)
			copy.light_energy *= 0.5
			copy.shadow_opacity = 0.5
			copy.shadow_blur = 2.5
		view.add_child(copy)
	root.add_child(view)
	root.msaa_3d = Viewport.MSAA_4X
	for number in homes.size():
		world = Node3D.new()
		view.add_child(world)
		view.floors.append(world)
		view.names.append(homes[number].name)
		view.fits.append((homes[number].w+homes[number].d)*0.5+6.0)
		furnish(shop,number,view)
	world = view
	view.show_floor(int(args[args.find("floor")+1])-1 if "floor" in args else 0)
	for i in args.size():
		if args[i] == "yaw": view.yaw = float(args[i+1])
		if args[i] == "zoom": view.zoom = float(args[i+1])
		if args[i] == "at": view.pan = Vector3(float(args[i+1]),0,float(args[i+2]))
	if not ("shot" in args or "film" in args) or "buttons" in args: view.buttons()
	shop.queue_free()
	view.cam.make_current()
	view.place()
	if "film" in args:   # 영상: 원룸부터 차례로 (--write-movie 와 함께)
		for n in homes.size():
			view.show_floor(n)
			for w in view.floors[n].find_children("*","Node3D",true,false):
				if w.has_method("ahead"): w.ahead(10.0)
			await create_timer(4.0).timeout
			if n > 2:
				view.zoom = 30.0
				view.pan = Vector3(-homes[n].w*0.22,0,0) if n % 2 else Vector3(0,0,-homes[n].d*0.2)
				view.place()
				await create_timer(3.5).timeout
		quit()
		return
	if "shot" in args:
		await create_timer(1.5).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/home_%s.png" % args[args.find("shot")+1])
		quit()
func furnish(shop, number: int, view):
	var home: Dictionary = homes[number]
	var shell: Node3D = load("res://shop3d/models/homes/house_%s.glb" % home.id).instantiate()
	world.add_child(shell)
	view.back.append(shell.get_node("Back"))
	view.left.append(shell.get_node("Left"))
	for it in home["items"]:
		var path := "res://shop3d/models/homes/%s.glb" % it[0]
		if not ResourceLoader.exists(path): continue
		var a: Node3D = load(path).instantiate()
		world.add_child(a)
		a.position = Vector3(it[1]-home.w/2.0,it[4] if it.size() > 4 else 0.0,home.d/2.0-it[2])
		a.rotation.y = deg_to_rad(it[3])
		if it[0] in ["kitchen_upper","wallclock"]:   # 벽에 걸린 것은 벽과 함께 숨긴다
			(view.left if absf(it[3]-90) < 1 else view.back).append(a)
	var walkers = load("res://tools/home_walkers.gd").new()
	world.add_child(walkers)
	walkers.begin(shop,self,number)
