extends SceneTree
# 부엉이 대화창: 글자 나오는 중 / 다 나온 뒤 를 찍는다. -- cheat 로 실행.
var shots: Array[Image] = []
func _initialize() -> void:
	run.call_deferred()
func wait(sec: float) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000)
	while Time.get_ticks_msec() < end: await process_frame
func run() -> void:
	var s = load("res://shop3d/shop.tscn").instantiate()
	root.add_child(s)
	for i in 12: await process_frame
	var inv = s.sim.investor
	inv.visit = inv.month_id(); inv.depart_at = 1e9; s.sim.day_t = 14.0; inv.tick(0)
	inv.open()
	await wait(1.0); shots.append(root.get_texture().get_image())
	await wait(3.0); shots.append(root.get_texture().get_image())
	var iw := shots[0].get_width(); var ih := shots[0].get_height()
	var sheet := Image.create(iw, ih * 2, false, shots[0].get_format())
	for i in 2: sheet.blit_rect(shots[i], Rect2i(0, 0, iw, ih), Vector2i(0, i * ih))
	sheet.save_png(ProjectSettings.globalize_path("res://tools/cap_owl.png"))
	quit()
