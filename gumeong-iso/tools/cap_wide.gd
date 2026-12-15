extends SceneTree
# 9×11 확장 확인: 착공 중 ㄱ자 공사, 완공 뒤 가게 모습 (벽 올림·내림)
func _initialize():
	run.call_deferred()
func run():
	var out: String = OS.get_cmdline_user_args()[0]
	var shop = load("res://shop3d/shop.tscn").instantiate()
	# 이전 촬영의 완공 기록과 실제 창에 들어오는 조작을 배제한다.
	var base := "res://.godot/wide_%s_%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	shop.sim.layout_path = base + "_layout.cfg"
	shop.sim.decor_path = base + "_decor.cfg"
	root.gui_disable_input = true
	root.add_child(shop)
	shop.set_process_unhandled_input(false)
	shop.front.wanted_up = true
	await create_timer(0.5).timeout
	var sim = shop.sim
	sim.weather = "sun"
	sim.money = 100000
	sim.merchant.permit = true
	sim.merchant.start()
	if sim.merchant.expanded or sim.merchant.remaining <= 0:
		push_error("새 가게에서 착공하지 못했습니다.")
		quit(1)
		return
	await create_timer(14.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "_work.png")
	# 공사 도중 안쪽으로 확대하고 돌려도 완공 시 전경으로 돌아와야 한다.
	shop.front.wanted_up = false
	shop.toggle_zoom()
	shop.orbit_yaw = -5.0
	shop.pan_camera(Vector2(40, 20))
	sim.merchant.remaining = 0.5
	await create_timer(8.0).timeout
	await RenderingServer.frame_post_draw
	if not sim.merchant.expanded or not shop.front.shown_up or shop.close or not shop.free_pan.is_zero_approx() or not shop.camera.rotation_degrees.is_equal_approx(Vector3(-38, 45, 0)):
		push_error("완공 후 가게 전경을 복원하지 못했습니다.")
		quit(1)
		return
	root.get_texture().get_image().save_png(out + "_done.png")
	shop.front.wanted_up = false
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "_inside.png")
	shop.front.wanted_up = true
	await create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "_walls.png")
	for path in [sim.layout_path, sim.decor_path]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("완공 여부 ", sim.merchant.expanded, " 카메라 각도 ", shop.camera.rotation_degrees, " 화면 높이 ", shop.camera.size)
	quit()
