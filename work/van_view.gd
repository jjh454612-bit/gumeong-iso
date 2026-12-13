extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(920,620)
	var g = load("res://shop3d/shop.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	g.set_process(false)
	g.sim.set_process(false)
	for c in g.sim.get_children():
		if c is CanvasLayer: c.hide()
	g.get_node("HUD").hide()
	var d=g.delivery
	d.van.position=d.PARK
	d.van.show()
	g.courier.show()
	g.courier.position=d.PARK+d.SEAT
	g.courier.rotation.y=PI/2
	g.courier.scale=Vector3.ONE*0.8
	d.parcel.hide()
	var target=d.PARK+Vector3.UP*1.59
	g.camera.position=target+Vector3(8,5.2,11)
	g.camera.look_at(target)
	g.camera.size=9.6
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../outputs/van_detail.png"))
	quit()
