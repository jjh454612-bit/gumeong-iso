extends SceneTree
# 보관함 확인: 강화한 진열대를 보관 → 건설 보관함에서 꺼내 다시 놓기 → 별 그대로, 돈 안 듦
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var s = load("res://shop3d/shop.tscn").instantiate()
	root.add_child(s)
	for i in 40: await process_frame
	var sim = s.sim
	var lay = s.layout
	var target = null
	for f in sim.furniture:
		if f.get("base_slots",0) > 0: target = f; break
	target.stars = 2
	var kind: String = target.kind
	var count: int = sim.furniture.size()
	var before_storage: int = sim.decor.storage.size()
	sim._set_mode("edit")
	var ok: bool = lay.sell(target,true)
	print("보관 성공 ", ok, " 가구 ", count, "→", sim.furniture.size(), " 보관함 ", before_storage, "→", sim.decor.storage.size())
	sim.decor.open_build_tab(0)
	print("건설 분류 ", sim.decor.tab_titles)
	sim.decor.modal.hide()
	var money: int = sim.money
	lay.add_stored(sim.decor.storage.size()-1)
	var placed = sim.furniture.back()
	print("꺼냄 ", placed.kind == kind, " 별 ", placed.stars, " 보관함 ", sim.decor.storage.size(), " 결제 예정 ", lay.total_cost())
	lay.confirm()
	print("배치 완료 뒤 돈 차이 ", sim.money - money, " 배치 모드 ", sim.edit_mode)
	quit()
