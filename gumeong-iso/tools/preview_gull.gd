extends SceneTree
# 대표님 보기용: 갈매기 집배원이 우편차로 와서 우편함에 신청서를 넣고 가는 장면 (8월 낮)
func _initialize():
	run.call_deferred()
func run():
	var tag := str(Time.get_unix_time_from_system())
	var shop = load("res://shop3d/shop.tscn").instantiate()
	shop.sim.layout_path = "user://shop_layout_preview_%s.cfg" % tag
	shop.sim.decor_path = "user://preview_gull_%s_decor.cfg" % tag
	root.add_child(shop)
	await create_timer(0.3).timeout
	var sim = shop.sim
	sim.money = 1000000
	sim.decor.gems = 999
	sim.month = 8
	sim.day_t = 2.0
	sim._refresh_ui()
	sim.decor._refresh_gem_label()
	sim._refresh_hud()
	await create_timer(1.5).timeout
	sim.contest.start_day(sim)
