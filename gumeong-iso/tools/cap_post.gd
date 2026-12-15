extends SceneTree
# 우편 배달 확인: 8월로 맞추고 갈매기 배달 → 느낌표 → 우편함 누르면 신청서
var render := DisplayServer.get_name() != "headless"
func _initialize():
	run.call_deferred()
func run():
	var out: String = OS.get_cmdline_user_args()[0]
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var prefix := "res://.godot/post_%s_" % Time.get_ticks_usec()
	shop.sim.layout_path = prefix + "layout.cfg"
	shop.sim.decor_path = prefix + "decor.cfg"
	root.add_child(shop)
	await create_timer(0.5).timeout
	var sim = shop.sim
	var box := Vector2(shop.post.MAILBOX_AT.x, shop.post.MAILBOX_AT.z)
	var route: Array = sim.street_route({"end": -10, "side_route": false}, true)
	for i in range(1, route.size()):
		var a: Vector2 = (route[i-1] - Vector2(3,3)) * shop.CELL
		var b: Vector2 = (route[i] - Vector2(3,3)) * shop.CELL
		if box.distance_to(Geometry2D.get_closest_point_to_segment(box, a, b)) < 1.8:
			push_error("행인 경로가 우편함과 겹칩니다.")
			quit(1)
			return
	sim.month = 8
	sim.contest.draw(sim)
	shop.post.deliver()
	var t := 0.0
	var walked := false
	while not shop.post.mark.visible and t < 40.0:
		await process_frame
		t += shop.post.get_process_delta_time()
		if not walked and shop.post.gull.position.x < shop.post.MAILBOX_AT.x + 8.0:
			walked = true
			if render:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(out+"_walk.png")
	if not walked or not shop.post.mark.visible or shop.post.stage != "step_out":
		push_error("배달 시간 초과 " + shop.post.stage)
		quit(1)
		return
	await create_timer(0.5).timeout
	await process_frame
	if render:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out+"_mark.png")
	print("배달 완료 ", t, "초")
	var p: Vector2 = shop.camera.unproject_position(shop.post.MAILBOX_AT + Vector3.UP*1.6)
	var opened: bool = shop.post.hit(p) and sim.contest.window.visible
	print("신청서 열림 ", opened)
	await process_frame
	if render:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out+"_form.png")
	quit(0 if opened else 1)
