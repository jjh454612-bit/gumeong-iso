extends SceneTree
# 새 게임을 처음부터 해 보는 창. 저장은 따로라 원래 게임 저장은 그대로다
func _initialize(): run.call_deferred()
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var tag := "res://.godot/guide_show_%d_" % int(Time.get_unix_time_from_system())
	shop.sim.layout_path = tag+"layout.cfg"
	shop.sim.decor_path = tag+"decor.cfg"
	shop.tutorial.save_file = tag+"tutorial.cfg"
	root.add_child(shop)
	for i in 4: await process_frame
	shop.tutorial.enabled = true
