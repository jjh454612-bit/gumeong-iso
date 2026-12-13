extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var g=load("res://shop3d/shop.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	await process_frame
	var s=g.sim
	s._set_mode("edit")
	s._set_mode("")
	s.spawn_t=1000
	var d=g.delivery
	assert(not g.courier.visible)
	for id in ["pen","drink","eraser"]:
		for f in s.furniture:
			if f.kind=="shelf" and id in f.want: f.slots[f.want.find(id)]=""
	s._order("pen")
	s._order("drink")
	g.toggle_zoom()
	var past=""
	var count=0
	var extra=false
	Engine.time_scale=6
	var start=Time.get_ticks_msec()
	while d.busy and Time.get_ticks_msec()-start<45000:
		await process_frame
		if d.stage!=past:
			past=d.stage
			print(count," ",past," ",s._stock_count("pen")," ",s._stock_count("drink")," ",s._stock_count("eraser"))
			if past=="하차 중" and not extra:
				assert(s._stock_count("pen")==9)
				s._order("eraser")
				extra=true
			if count<12:
				await create_timer(0.18).timeout
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../outputs/trip%d.png"%count))
			count+=1
	print("done ",d.busy," ",s.pending," ",s.money," hidden ",not g.courier.visible)
	var expected = 3000
	for id in ["pen","drink","eraser"]:
		expected -= s._item(id).cost
		assert(s._stock_count(id)==10)
	quit(0 if not d.busy and s.money==expected and s.pending.is_empty() and not g.courier.visible else 1)
