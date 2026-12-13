extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var g=load("res://shop3d/shop.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	await process_frame
	var s=g.sim
	print("saved ",s.snapshot()," ",s.validate())
	s._set_mode("edit")
	await create_timer(0.2).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../outputs/front_grid.png"))
	var f=s.furniture[4]
	for p in [Vector2i(2,6),Vector2i(1,5),Vector2i(3,3),Vector2i(1,3),Vector2i(2,2)]:
		f.cell=p
		f.turn=2
		print(p," ",s.validate(false))
	f.cell=Vector2i(4,3)
	f.turn=3
	print("shared: ",s.validate())
	g.layout.cancel()
	quit()
