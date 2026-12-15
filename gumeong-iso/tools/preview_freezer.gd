extends SceneTree
# 대표님 보기용: 냉동고 놓고 아이스크림 채운 가게. 저장은 따로. 창을 닫으면 끝.
func _initialize():
	run.call_deferred()
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	shop.sim.layout_path = "user://preview_freezer_layout.cfg"
	shop.sim.decor_path = "user://preview_freezer_decor.cfg"
	root.add_child(shop)
	await create_timer(0.5).timeout
	var sim = shop.sim
	var f = null
	for x in sim.furniture:
		if x.kind == "freezer": f = x
	if f == null:
		sim.money = 50000
		sim.decor.owned["freezer"] = true
		sim.decor.owned["icecream"] = true
		var layout = shop.layout
		sim._set_mode("edit")
		layout.add_fixture("freezer")
		for cell in [Vector2i(6,1),Vector2i(1,1),Vector2i(4,4),Vector2i(5,3),Vector2i(1,3)]:
			layout.check(cell)
			layout.commit()
			if sim.validate()=="" and layout.error=="": break
		layout.confirm()
		await create_timer(0.2).timeout
		if sim.edit_mode: layout.finish()
		for x in sim.furniture:
			if x.kind == "freezer": f = x
	for i in f.slots.size(): f.slots[i] = "icecream"
	sim._refresh_ui()
