extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.SAVE_PATH = "user://test_gems_%d.json" % Time.get_ticks_usec()
	g.active_slot = 1
	g._start_game()
	g._toggle_sheet("order")
	await create_timer(0.55).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../research.png"))
	var cash = g.money
	g.unlock_item("pen")
	assert(g.money == cash and g.gems == 1 and g.pending.pen == 20)
	g.unlock_item("eraser")
	assert(not g.unlocked.eraser)
	g.money = 20000
	g.gems = 8
	g._hire_expert(5)
	assert(g.expert and g.money == 5000 and g.gems == 3)
	g.gems = 0
	g._load_game()
	assert(g.gems == 3 and g.expert)
	g._close_sheet()
	g.visits = {"kid":4,"office":2,"student":1}
	g._loyalty({"kind":"kid","wait":0})
	assert(g.gems >= 5 and g.gems <= 8)
	g._club()
	await create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../club.png"))
	g.popup_dim.queue_free()
	g.popup_dim = null
	var before = g.gems
	g.day = 3
	g.ds.sales = 5000
	g.ds.served = 32
	g._show_summary()
	assert(g.gems == before + 10)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.SAVE_PATH))
	g.active_slot = 0
	print("DIAMONDS PASS")
	quit()
