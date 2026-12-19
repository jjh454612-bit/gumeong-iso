extends SceneTree
# 강화 목록 / 정보 창 / 강화 창 / 모으는 중 / 성공 / 실패 를 실제 창으로 찍는다. -- cheat 로 실행.
var shots: Array[Image] = []
func _initialize() -> void:
	run.call_deferred()
func snap() -> void:
	await process_frame
	shots.append(root.get_texture().get_image())
func wait(sec: float) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000)
	while Time.get_ticks_msec() < end: await process_frame
func run() -> void:
	var s = load("res://shop3d/shop.tscn").instantiate()
	root.add_child(s)
	for i in 12: await process_frame
	var w = s.layout.upgrade
	var target = null
	for f in s.sim.furniture:
		if s.sim.Upgrade.eligible(f) and not s.sim.is_counter(f): target = f; break
	w.open_list(); await wait(0.4); await snap()
	w.hide(); w.info(target); await wait(0.4); await snap()
	w.hide(); w.open(target); await wait(0.4); await snap()
	w._attempt(true)
	await wait(0.5); await snap()
	await wait(0.75); await snap()
	await wait(1.4)
	target.pity = -60
	w._attempt(false)
	await wait(1.3); await snap()
	var iw := shots[0].get_width(); var ih := shots[0].get_height()
	var sheet := Image.create(iw * 2, ih * 3, false, shots[0].get_format())
	for i in shots.size(): sheet.blit_rect(shots[i], Rect2i(0, 0, iw, ih), Vector2i((i % 2) * iw, (i / 2) * ih))
	sheet.resize(iw, ih * 3 / 2)
	sheet.save_png(ProjectSettings.globalize_path("res://tools/cap_upgrade.png"))
	for i in shots.size(): shots[i].save_png(ProjectSettings.globalize_path("res://tools/cap_upgrade_%d.png" % i))
	quit()
