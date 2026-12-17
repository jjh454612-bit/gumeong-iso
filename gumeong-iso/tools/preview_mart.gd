extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	shop.sim.layout_path = "res://.godot/preview_mart_layout.cfg"
	shop.sim.decor_path = "res://.godot/preview_mart_decor.cfg"
	var cfg := ConfigFile.new()
	cfg.load(shop.sim.decor_path)
	cfg.set_value("merchant", "expanded", true)
	cfg.set_value("merchant", "mart", true)
	if cfg.save(shop.sim.decor_path) != OK:
		push_error("중형마트 미리보기 저장 실패")
		quit(1)
		return
	root.add_child(shop)
	shop.front.wanted_up = true
	shop.front._place(true)
