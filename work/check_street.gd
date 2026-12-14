extends SceneTree
func _initialize():
	run.call_deferred()
func snap(id):
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/"+id+".png")
func run():
	var s=load("res://shop3d/shop.tscn").instantiate()
	var g=s.sim
	if "diamond" in OS.get_cmdline_user_args():
		root.add_child(s)
		g.decor.open(true)
		return
	if "placement" in OS.get_cmdline_user_args():
		root.add_child(s)
		g._bottom_pick("건설")
		if not g.decor.buttons.shelf.disabled:
			g.decor.buttons.shelf.pressed.emit()
		else:
			g.decor.build("move")
		return
	if "catalog" in OS.get_cmdline_user_args():
		root.add_child(s)
		g._bottom_pick("건설")
		return
	var preview := "preview" in OS.get_cmdline_user_args()
	if preview:
		root.add_child(s)
		s.orbit_yaw=-35
		s.orbit_pitch=49
		s.orbit_distance=62
		s.frame_shop()
		g.weather="sun"
		for i in 4:
			g._spawn_customer()
			var walker=g.customers.back()
			walker.end=15 if i%2==0 else -9
			walker.side_route=true
			walker.path=g.street_route(walker,i%2==0)
			if i%2:
				walker.state="away"
				walker.path.pop_front()
				walker.pos=Vector2(3,3)+Vector2(-2-6*(i-1)/2.0,13.65)/s.CELL
			else:
				walker.path.pop_front()
				walker.pos=Vector2(3,3)+Vector2(-14.65,7-5*i)/s.CELL
		return
	g.layout_path="res://.godot/street_test_%s.cfg"%OS.get_process_id()
	g.decor_path="res://.godot/street_wallet_%s.cfg"%OS.get_process_id()
	root.add_child(s)
	g.weather="sun"
	for i in 4:
		g._spawn_customer()
		var cu=g.customers.back()
		cu.side_route=true
		cu.end=15 if i%2==0 else -9
		cu.pos=Vector2(3,3)+[Vector2(-14.65,5),Vector2(-12.85,5),Vector2(-6,15.45),Vector2(-6,13.65)][i]/s.CELL
		cu.path=g.street_route(cu,i%2==0)
		if i>=2 and i%2==0: cu.path=[cu.path.back()]
		if i%2: 
			cu.state="away"
			cu.path.pop_front()
			if i==1: cu.path=[cu.path.back()]
	await create_timer(0.75).timeout
	await snap("street")
	s.orbit_yaw=-35
	await create_timer(0.7).timeout
	await snap("corner")
	g.decor.open(false)
	await snap("cards")
	g.decor.buttons.shelf.pressed.emit()
	var l=s.layout
	assert(is_equal_approx(s.camera.rotation_degrees.x,-32.0))
	l.check(Vector2i(0,0))
	await snap("edge")
	assert(l.panel.position.y>=g.SAFE and l.panel.position.x>=0)
	l.check(g._counter().cell)
	await snap("bad")
	assert(l.accept_button.disabled and not l.error.is_empty())
	l.confirm()
	assert(g.money==3000 and g.edit_mode)
	l.check(Vector2i(3,2))
	l.rotate_item()
	await snap("good")
	assert(not l.accept_button.disabled)
	l.cancel()
	assert(not l.panel.visible and is_equal_approx(s.camera.size,s.orbit_distance))
	assert(g.furniture.size()==1)
	g.decor.open(false)
	g.decor.open_build_tab(1)
	assert(g.decor.buttons.is_empty())
	await snap("facilities")
	g.decor.open(true,1)
	await snap("out")
	g.decor.buttons.Mailbox.pressed.emit()
	assert(g.decor.gems==3 and g.decor.buttons.Mailbox.disabled)
	g.decor.open(false,1)
	assert(g.decor.buttons.keys()==["Mailbox"])
	await snap("owned")
	g.decor.open(true)
	await snap("store")
	g.decor.open(false)
	g.decor.buttons.shelf.pressed.emit()
	l.check(Vector2i(3,2))
	l.rotate_item()
	l.confirm()
	assert(not g.edit_mode and g.money==2500 and g.furniture.back().turn==1)
	assert(g.hud_root.visible)
	var next=load("res://shop3d/shop.tscn").instantiate()
	next.sim.layout_path=g.layout_path
	next.sim.decor_path=g.decor_path
	s.free()
	root.add_child(next)
	next.sim.decor.open(false,1)
	assert(next.sim.decor.buttons.keys()==["Mailbox"] and next.sim.decor.gems==3)
	print("PASS")
	quit()
