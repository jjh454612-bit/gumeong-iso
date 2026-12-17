extends SceneTree
# 대표님 보기용: 편의점 확장권을 산 상태(가구 1개만 설치)로 건설 창을 열어 둔다. 착공 버튼을 누르고 있으면 체크리스트.
func _initialize():
	run.call_deferred()
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	shop.sim.layout_path = "user://preview_check_layout.cfg"
	shop.sim.decor_path = "user://preview_check_decor.cfg"
	root.add_child(shop)
	await create_timer(0.5).timeout
	var sim = shop.sim
	sim.money = 200000
	sim.merchant.permit = true
	sim._refresh_ui()
