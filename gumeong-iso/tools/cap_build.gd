extends SceneTree
# 건설 창 아이콘 탭과 배치 화면 보관·팔기 칸을 실제 창으로 찍는다. -- cheat 로 실행.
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
	sim.decor.open_build_tab(0); await wait(0.6)
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tools/cap_build_0.png"))
	sim.decor.modal.hide()
	sim._set_mode("edit"); await wait(0.6)
	s.layout._light(s.layout.sell_zone,true)
	await wait(0.2)
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tools/cap_build_1.png"))
	s.layout.cancel()
	quit()
