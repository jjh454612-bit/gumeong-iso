extends SceneTree
var g
func _initialize():
	run.call_deferred()
func snap(id):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../outputs/shop_"+id+".png"))
func run():
	g = load("res://shop3d/shop.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	await create_timer(0.45).timeout
	await snap("full")
	g.toggle_zoom()
	await create_timer(0.2).timeout
	await snap("play")
	g.toggle_zoom()
	var s = g.sim
	Engine.time_scale = 5
	await create_timer(10).timeout
	print("earned ",s.money-3000)
	for it in s.ITEMS:
		if s._stock_count(it.id)<10:
			s._set_mode("edit")
			s._order(it.id)
			await create_timer(3.9).timeout
			await snap("delivery")
			await create_timer(2.0).timeout
			print("restocked ",it.id," ",s._stock_count(it.id))
			break
	print("move shelf: ",s._try_place(s.furniture[0],Vector2i(1,1),true))
	s._set_mode("")
	for i in range(10):
		s._spawn_customer()
		var cu = s.customers.back()
		cu.pos = Vector2(i%5+1,3+floori(i/5.0)*2)
		cu.path = []
		cu.state = "pick"
		cu.shelf = s.furniture[0]
		cu.wait = 100
	s.set_process(false)
	await process_frame
	await process_frame
	print("models ",g.cache.keys())
	for a in g.actors.values(): a.rotation.y = 0.58
	await snap("animals")
	quit()
