extends "res://tools/cap_buttons_1221.gd"
## 발주창 확인 (2026-12-21)

func run() -> void:
	OUT2 = "res://outputs/그림틀1221/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT2))
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.cheat = false
	var path := "res://.godot/cap_order_%d_"%Time.get_ticks_usec()
	sim.layout_path = path+"layout.cfg"
	sim.decor_path = path+"decor.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("merchant","mart",true)
	cfg.set_value("calendar","weather","sun")
	cfg.set_value("calendar","elapsed",32.0)
	cfg.set_value("wallet","money",150000)
	cfg.set_value("wallet","gems",500)
	cfg.save(sim.decor_path)
	root.add_child(shop)
	sim.set_process(false)
	shop.apply_quality(2)
	await wait(1.2)
	sim.cheat = true   # 물건 전부 보이게 (확인용)
	sim._set_mode("edit")
	for k in ["shelf_candy","shelf"]:
		shop.layout.add_fixture(k)
		sim.furniture.back().cell = Vector2i(4 if k=="shelf" else 2,-2)
		shop.layout.confirm()
	sim._set_mode("play")
	sim.set_process(false)
	await wait(0.5)
	sim._toggle_order()
	await wait(0.6)
	await shot("10_발주",sim.order_panel)
	var first: String = sim.items_by_cost().filter(func(it): return sim._max_count(it.id)>0)[0].id
	print("펼침 ",first," ",sim._max_count(first))
	sim._order(first)
	await wait(0.6)
	await shot("11_발주_펼침",sim.order_panel)
	print("엄격 측정 어긋남 ",fails)
	quit()
