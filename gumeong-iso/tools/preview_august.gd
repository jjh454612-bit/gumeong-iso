extends SceneTree
# 대표님 보기용: 7월 끝에서 시작 → 8월이 되면 갈매기 집배원이 우편함에 신청서를 넣음.
# 저장은 따로 (진짜 저장 파일은 안 건드림). 창을 닫으면 끝.
func _initialize():
	run.call_deferred()
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	shop.sim.layout_path = "user://preview_august_layout.cfg"
	shop.sim.decor_path = "user://preview_august_decor.cfg"
	root.add_child(shop)
	await create_timer(0.3).timeout
	var sim = shop.sim
	sim.money = 30000
	sim.decor.gems = 10
	sim.month = 7
	sim.day_t = sim.DAY_LEN - 4.0
	sim._refresh_ui()
	sim._refresh_clock()
