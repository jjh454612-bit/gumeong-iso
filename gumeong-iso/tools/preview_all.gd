extends SceneTree
# 대표님 보기용: 처음부터, 돈·다이아 넉넉히 + 물품·가구 전부 열기. 저장은 따로.
func _initialize():
	run.call_deferred()
func run():
	var tag := str(Time.get_unix_time_from_system())
	var shop = load("res://shop3d/shop.tscn").instantiate()
	shop.sim.layout_path = "user://shop_layout_preview_all_%s.cfg" % tag
	shop.sim.decor_path = "user://preview_all_%s_decor.cfg" % tag
	root.add_child(shop)
	await create_timer(0.3).timeout
	var sim = shop.sim
	var d = sim.decor
	sim.money = 1000000
	d.gems = 999
	for id in d.RESEARCH + d.THRESHOLDS.keys() + sim.merchant.SPECIAL + sim.merchant.FURNITURE.keys() + sim.STORE_FIXTURES.keys():
		d.owned[id] = true
	for id in sim.GUESTS.slice(0,20): sim.members[id] = true
	sim._refresh_ui()
	d.refresh()
	sim._save_stock()
