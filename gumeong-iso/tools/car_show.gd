extends SceneTree
# 확인용: 새 가게 앞 잔디에 차를 모두 세워 둔다. tools/run_cars.ps1 로 띄운다 (진짜 저장은 건드리지 않는다)
const CARS := ["delivery_truck","delivery_van","scarlet_gt","lux_suv_gold","lux_suv_emerald","lux_suv_ruby","owl_limo","lux_sedan_pearl","lux_sedan_graphite","car_mini","car_sedan","car_suv","car_van","car_pickup","car_coupe","car_camper"]
func _initialize(): run.call_deferred()
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var tag := str(int(Time.get_unix_time_from_system()))
	shop.sim.layout_path = "res://.godot/cars_%s_layout.cfg" % tag
	shop.sim.decor_path = "res://.godot/cars_%s_decor.cfg" % tag
	root.add_child(shop)
	current_scene = shop
	for k in CARS.size():
		var a = shop.model(CARS[k])
		a.position = Vector3((k-(CARS.size()-1)*0.5)*6.0,0.02,0)
		a.rotation.y = PI/2
		if CARS[k] == "scarlet_gt": a.rotation.y += PI
		if CARS[k].begins_with("delivery"):
			a.rotation.y += PI
			a.position.y = 0.26
			for side in [-1,1]:
				for x in ([-4.28,-2.94,2.84] if k == 0 else [-2.08,2.84]):
					shop.model("van_tire",a).position = Vector3(x,0.419,side*1.406)
		# 앞코 선을 한 줄로 맞춘다
		var front := -INF
		for m in a.find_children("*","MeshInstance3D",true,false):
			front = maxf(front,(m.global_transform*m.get_aabb()).end.z)
		a.position.z = 38.5-front
	var shot := "shot" in OS.get_cmdline_user_args()
	var t := 0.0
	while true:
		shop.sim.weather = "sun"
		if t < 3.0:   # 가게가 시작 시점을 잡은 뒤에 정면으로 맞춘다
			shop.close = false
			shop.orbit_distance = shop.max_dist()
			shop.orbit_pitch = 24.0
			shop.orbit_yaw = 0.0
			shop.free_pan = Vector3(0,0,29)
			shop.frame_shop()
		await create_timer(0.25).timeout
		t += 0.25
		if shot and t > 7.0:
			print("YAW ",shop.orbit_yaw," ",shop.orbit_pitch)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.godot/carshow.png")
			quit()
			return
