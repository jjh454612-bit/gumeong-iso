extends SceneTree
# 앞쪽 벽·유리문 확인용. 인자: 저장 경로, up|down, day|night, 기다릴 초
func _initialize():
	run.call_deferred()
func run():
	var a := OS.get_cmdline_user_args()
	var shop = load("res://shop3d/shop.tscn").instantiate()
	root.add_child(shop)
	await create_timer(0.5).timeout
	var sim = shop.sim
	shop.front.wanted_up = a[1] == "up"
	var wait := float(a[3])
	var t := 0.0
	var saved := false
	while t < wait:
		await process_frame
		t += 1.0/60.0
		if a[2] == "night": sim.day_t = sim.DAY_LEN*0.4
		if shop.front.leaf.rotation.y < -1.2 and a.size() > 4 and not saved:
			saved = true
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(a[4])
			print("OPEN at ", t)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0])
	print("DOOR ", shop.front.leaf.rotation.y, " UP ", shop.front.shown_up)
	quit()
