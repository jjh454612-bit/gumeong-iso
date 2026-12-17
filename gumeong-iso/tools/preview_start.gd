extends SceneTree
# 대표님 보기용: 새 가게로 처음부터 시작, 돈·다이아 넉넉히. 저장은 따로(진짜 저장 안 건드림).
func _initialize():
	run.call_deferred()
func run():
	var tag := str(Time.get_unix_time_from_system())
	var shop = load("res://shop3d/shop.tscn").instantiate()
	shop.sim.layout_path = "user://shop_layout_preview_%s.cfg" % tag
	shop.sim.decor_path = "user://preview_start_%s_decor.cfg" % tag
	root.add_child(shop)
	await create_timer(0.3).timeout
	var sim = shop.sim
	sim.money = 1000000
	sim.decor.gems = 999
	sim._refresh_ui()
	sim.decor._refresh_gem_label()
	sim._save_stock()
