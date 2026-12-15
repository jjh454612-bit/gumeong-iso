extends SceneTree
# 두더지 공사 확인: 확장권 들고 착공 → 몇 초 간격으로 캡처
var render := DisplayServer.get_name() != "headless"
func _initialize():
	run.call_deferred()
func run():
	var out: String = OS.get_cmdline_user_args()[0]
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var prefix := "res://.godot/works_%s_" % Time.get_ticks_usec()
	shop.sim.layout_path = prefix + "layout.cfg"
	shop.sim.decor_path = prefix + "decor.cfg"
	root.add_child(shop)
	await create_timer(0.5).timeout
	var sim = shop.sim
	sim.money = 200000
	sim.merchant.permit = true
	sim.merchant.start()
	var duration: float = sim.DAY_LEN * 2
	var works = sim.merchant.works
	var timeout := create_timer(40.0)
	for k in [4, 12, 25]:
		while duration - sim.merchant.remaining < k and timeout.time_left > 0:
			await process_frame
		print("착공 후 ", duration - sim.merchant.remaining, "초")
		var actors := [works.truck]
		if k >= 12: actors.append_array(works.crew)
		for actor in actors:
			var center: Vector3 = actor.global_position + Vector3.UP * 1.5
			if timeout.time_left > 0 and actor.is_visible_in_tree() and shop.camera.is_position_in_frustum(center):
				continue
			push_error("공사 장면 확인 실패 " + actor.name)
			quit(1)
			return
		if render:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out + "_%d.png" % k)
	quit()
