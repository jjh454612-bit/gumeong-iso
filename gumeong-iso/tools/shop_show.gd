extends SceneTree
# 확인용: 백화점 가방 매장 일곱 곳을 한자리에 세워 둔다. tools/run_shops.ps1 로 띄운다 (진짜 저장은 건드리지 않는다)
const SHOPS := [["roibeu","로이브땅","fff3dc","dog"],["kkochi","꼬치","d8635c","pig"],["chanal","채날","2b2a2e","sheep"],["gossi","고씨","1f5a42","gcat"],
	["pureot","푸렀다","5f93c4","rabbit"],["espre","에스프레메스","5c3426","otter"],["goyangid","고양이드","f3d98c","wcat"]]
const STEP := 3.0*21.6/7.0+2.4
func _initialize(): run.call_deferred()
func box_of(node: Node3D) -> AABB:
	var out := AABB()
	for m in node.find_children("*","MeshInstance3D",true,false):
		var b: AABB = m.global_transform*m.get_aabb()
		out = b if out.size == Vector3.ZERO else out.merge(b)
	return out
func run():
	var args := OS.get_cmdline_user_args()
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var tag := str(int(Time.get_unix_time_from_system()))
	shop.sim.layout_path = "res://.godot/shops_%s_layout.cfg" % tag
	shop.sim.decor_path = "res://.godot/shops_%s_decor.cfg" % tag
	root.add_child(shop)
	current_scene = shop
	var floor_mesh := MeshInstance3D.new()
	var slab := BoxMesh.new()
	slab.size = Vector3(STEP*4+2,0.3,STEP*2+2)
	floor_mesh.mesh = slab
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("e9e4dc")
	floor_mesh.material_override = paint
	floor_mesh.position = Vector3(0,0.15,40)
	shop.add_child(floor_mesh)
	for k in SHOPS.size():
		var row := k/4
		var a = shop.model("shops/"+SHOPS[k][0])
		a.position = Vector3((k%4-(1.5 if row == 0 else 1.0))*STEP,0.3,40+(row-0.5)*STEP)
		# 간판 이름: 글자 모양의 한가운데를 간판 한가운데에 맞춘다
		var text := TextMesh.new()
		text.text = SHOPS[k][1]
		text.font = load("res://fonts/Jua-Regular.ttf")
		text.font_size = 48
		text.depth = 0.02
		text.pixel_size = 0.01
		var size: Vector3 = text.get_aabb().size
		text.pixel_size *= minf(1.38/size.x,0.42/size.y)
		var ink := StandardMaterial3D.new()
		ink.albedo_color = Color(SHOPS[k][2])
		if k == 0: ink.albedo_color = Color("6b3f26")
		text.material = ink
		var label := MeshInstance3D.new()
		label.mesh = text
		a.find_child("Sign",true,false).add_child(label)
		label.position = -text.get_aabb().get_center()+Vector3(0,0,0.012)
		var who = shop.model(SHOPS[k][3])
		who.scale = Vector3.ONE*0.83
		who.position = a.position+Vector3(-3.75,0,-0.15)
		who.rotation.y = PI/2
		who.position.y += a.position.y-box_of(who).position.y
	var yaw := 45.0
	var pan := Vector3(0,0,30)
	var dist := 0.0
	for i in args.size():
		if args[i] == "yaw": yaw = float(args[i+1])
		if args[i] == "at": pan = Vector3(float(args[i+1]),0,float(args[i+2]))
		if args[i] == "dist": dist = float(args[i+1])
	var t := 0.0
	while true:
		shop.sim.weather = "sun"
		if t < 3.0:
			shop.close = false
			shop.orbit_distance = dist if dist > 0 else shop.max_dist()
			shop.orbit_pitch = 34.0
			shop.orbit_yaw = yaw
			shop.free_pan = pan
			shop.frame_shop()
		await create_timer(0.25).timeout
		t += 0.25
		if "shot" in args and t > 5.0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.godot/shopshow_%s.png" % args[args.find("shot")+1])
			quit()
			return
