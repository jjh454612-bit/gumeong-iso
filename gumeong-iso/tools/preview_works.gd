extends SceneTree
# 대표님 보기용: 확장권 들고 착공 → 두더지 공사 → 가게가 뒤로 커짐.
# 원래 공사는 2달(8분)인데 보기 편하게 50초로 줄임. 저장은 따로.
func _initialize():
	run.call_deferred()
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	shop.sim.layout_path = "user://preview_works_layout.cfg"
	shop.sim.decor_path = "user://preview_works_decor.cfg"
	root.add_child(shop)
	await create_timer(0.3).timeout
	var sim = shop.sim
	sim.money = 100000
	sim.merchant.permit = true
	sim.merchant.start()
	sim.merchant.remaining = 50.0
	sim._refresh_ui()
