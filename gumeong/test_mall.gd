extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.SAVE_PATH = "user://mall_check_%d.json" % Time.get_ticks_usec()
	g.autotest = false
	g.active_slot = 1
	g._start_game()
	g.money = 5000000
	g.gems = 50
	assert(g.can_promote())
	g._open_mall()
	assert(g.money == 2000000 and g.tenants.size()==1)
	g.mall.invite(5,1)
	for frame in 900: g.mall.tick(1.0/60)
	assert(g.mall.brand(5)==1 and g.tenants.has("5") and g.gems>=50)
	g._popup_pressed(g.popup_dim,g._noop)
	g.mall.level = 2
	g.mall.invite(13,11)
	for frame in 900: g.mall.tick(1.0/60)
	assert(not g.tenants.has("13") and g.gems>=50 and g.mall.declined.has("11"))
	var prior = g.gems
	g._popup_pressed(g.popup_dim,g.mall.sign_brand.bind(13,11,25))
	assert(g.gems==prior-25 and g.tenants.has("13"))
	for i in [2,3,6,7,8,12]:
		g.mall.sign_brand(i,g.mall.brand(i),0)
		g._save_game()
	var path = g.SAVE_PATH
	g.active_slot = 0
	g.free()
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.SAVE_PATH = path
	g.autotest = false
	g.active_slot = 1
	g._load_game()
	g._start_game()
	assert(g.stage==4 and g.mall.visible and not g.market_bar.visible and g.mall.level==2)
	g._show_summary()
	g._popup_pressed(g.popup_dim,g._next_day)
	assert(g.stage==4 and g.mall.visible and not g.can_promote())
	assert(g.tenants.size()==9 and g.mall.brand(13)==11)
	g.mall.people.clear()
	g.mall.spawn.clear()
	g.ds.mall=0
	seed(134)
	for frame in 180: g.mall.tick(1.0/60)
	assert(g.ds.mall==0)
	for frame in 1200: g.mall.tick(1.0/60)
	assert(g.ds.mall > 0)
	await create_timer(0.65).timeout
	assert(g.mall.visible and g.mall.size.x == 360)
	for slot in 18:
		var grid:AStarGrid2D = g.mall.maps[slot/6]
		var bounds := Rect2(g.mall.origin(slot)-Vector2(3,4),Vector2(186,182)).grow(6)
		assert(not bounds.intersects(Rect2(258,372,84,528)))
		for lane in g.mall.GALLERIES[slot/6]:
			assert(not bounds.intersects(Rect2(lane)),str(slot))
		var hub:Vector2 = g.mall.HUB[slot/6]
		var nearest := hub.clamp(bounds.position,bounds.end)
		assert(((hub-nearest)/Vector2(g.mall.RADIUS[slot/6])).length()>1,str(slot))
		for offset in [70,106]:
			var door:Vector2 = g.mall.origin(slot)+Vector2(offset,185)
			assert(not grid.get_point_path(Vector2i(30,89),Vector2i((door/10).round())).is_empty(),str(slot))
	for i in 3:
		g.mall.level = i
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../mall%d.png" % i))
	g.mall.level = 0
	var shopper = g.mall.people.filter(func(c): return c.i<6 and c.p.y<810)[0]
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.position = g.mall.center_map()+(shopper.p-Vector2(300,525))*g.mall.factor()
	for pressed in [true,false]:
		tap.pressed = pressed
		g.mall._gui_input(tap)
	assert(g.mall.focus_pet!=null and g.mall.zoom>=1.9)
	g.mall.zoom = 1
	g.mall.invite(1,12)
	for f in 390: g.mall.tick(1.0/60)
	g.mall.magnify(1.65,Vector2(80,180))
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../mall_zoom.png"))
	g.mall.zoom = 1
	g.mall.pan = Vector2.ZERO
	for x in [125,475,475]:
		tap.position = g.mall.center_map()+Vector2(x-300,450)*g.mall.factor()
		for pressed in [true,false]:
			tap.pressed = pressed
			g.mall._gui_input(tap)
		if x==125:
			assert(is_instance_valid(g.popup_dim))
			g._popup_pressed(g.popup_dim,g.mall.ride.bind(2))
			assert(g.mall.level==2)
		elif g.mall.level==1 and is_instance_valid(g.popup_dim):
			g._popup_pressed(g.popup_dim,g.mall.ride.bind(0))
	assert(g.mall.level==0)
	g.active_slot = 0
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.SAVE_PATH))
	print("MALL PASS")
	quit()
