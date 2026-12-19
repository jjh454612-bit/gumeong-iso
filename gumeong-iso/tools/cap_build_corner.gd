extends SceneTree
# 건설 창 코너 분류(설치비 표시)를 실제 창으로 찍고 가격 글씨 여백을 잰다. -- cheat 로 실행.
func _initialize() -> void:
	run.call_deferred()
func wait(sec: float) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000)
	while Time.get_ticks_msec() < end: await process_frame
func run() -> void:
	var s = load("res://shop3d/shop.tscn").instantiate()
	root.add_child(s)
	for i in 12: await process_frame
	var sim = s.sim
	sim.money = 2000000
	sim.decor.open_build_tab(0); await wait(0.3)
	sim.decor.open_build_tab(sim.decor.tab_titles.find("코너")); await wait(0.6)
	var img := root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://tools/cap_build_corner.png"))
	var scale: float = img.get_height()/float(root.get_visible_rect().size.y) if root.get_visible_rect().size.y>0 else 1.0
	for id in sim.CORNERS:
		var b = sim.decor.buttons.get(id)
		if b == null: continue
		for l in [b.get_node("Price/Amount"), b.get_node("State")]:
			if not l.is_visible_in_tree(): continue
			var r: Rect2 = l.get_global_rect()
			print(id," ",l.name," ",l.text," ",r)
	quit()
