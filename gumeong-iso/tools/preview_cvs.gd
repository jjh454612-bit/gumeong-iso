extends SceneTree
# 대표님 보기용: 확장 끝난 편의점 상태로 바로 시작. 저장은 따로. 창을 닫으면 끝.
func _initialize():
	run.call_deferred()
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	shop.sim.layout_path = "user://preview_cvs_layout.cfg"
	shop.sim.decor_path = "user://preview_cvs_decor.cfg"
	root.add_child(shop)
	await create_timer(0.3).timeout
	var sim = shop.sim
	if not sim.merchant.expanded:
		sim.money = 175000
		sim.merchant.permit = true
		sim.merchant.start()
		sim.merchant.remaining = 0.5
	sim._refresh_ui()
