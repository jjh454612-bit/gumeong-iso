extends SceneTree
func _initialize():
	run.call_deferred()
func snap(n):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../outputs/"+n+".png"))
func run():
	var g=load("res://shop3d/shop.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	var s=g.sim
	s.spawn_t=120
	g.toggle_zoom()
	g.pan=g.cell_position(Vector2i(2,3))
	g.camera.size=10
	await create_timer(0.94).timeout
	await snap("shelf_join")
	g.pan=g.cell_position(s.fridge.cell)+Vector3(1.6,0,0)
	await create_timer(1.1).timeout
	await snap("cold_closed")
	while g.openness<0.99: await process_frame
	await snap("cold_open")
	while g.openness>0: await process_frame
	print("after purchase ",s._stock_count("drink")," capacity ",s._max_count("drink"))
	s._order("drink")
	Engine.time_scale=6
	while g.delivery.busy: await process_frame
	print("after delivery ",s._stock_count("drink")," closed ",g.openness," balance ",s.money)
	quit()
