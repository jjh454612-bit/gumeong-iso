extends SceneTree
# 대표님 보기용: 밤에 장사꾼이 와 있는 장면
func _initialize():
	run.call_deferred()
func run():
	var tag := str(Time.get_unix_time_from_system())
	var shop = load("res://shop3d/shop.tscn").instantiate()
	shop.sim.layout_path = "user://shop_layout_preview_%s.cfg" % tag
	shop.sim.decor_path = "user://preview_nm_%s_decor.cfg" % tag
	root.add_child(shop)
	await create_timer(0.3).timeout
	var sim = shop.sim
	sim.money = 1000000
	sim.decor.gems = 999
	sim.month = 3
	sim.day_t = sim.DAY_LEN * 0.3   # 해 지기 직전, 곧 밤 (장사꾼은 반나절 뒤 떠남)
	sim.merchant.new_month()
	sim._refresh_ui()
	sim.decor._refresh_gem_label()
	sim._refresh_hud()
