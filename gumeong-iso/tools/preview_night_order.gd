extends SceneTree
# 대표님 보기용: 밤에 발주 차가 오는 장면 (헤드라이트 그림자·바깥 벽 등 확인)
func _initialize():
	run.call_deferred()
func run():
	var tag := str(Time.get_unix_time_from_system())
	var shop = load("res://shop3d/shop.tscn").instantiate()
	shop.sim.layout_path = "user://shop_layout_preview_%s.cfg" % tag
	shop.sim.decor_path = "user://preview_night_%s_decor.cfg" % tag
	root.add_child(shop)
	await create_timer(0.3).timeout
	var sim = shop.sim
	sim.money = 1000000
	sim.decor.gems = 999
	sim._refresh_ui()
	sim.decor._refresh_gem_label()
	sim.day_t = sim.DAY_LEN * 0.3   # 해 지기 직전, 곧 밤
	shop.delivery.prep_time = 3.0   # 보기용: 30초 안 기다리고 바로 출발
	var n: int = sim._order_amount("candy", 10)
	sim.pending["candy"] = {"amount":n, "remaining":n, "time":0.5, "free":true}
	sim._send_truck()
