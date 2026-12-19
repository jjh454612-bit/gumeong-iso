extends SceneTree
# 글씨체 바꾼 뒤 주요 창을 실제 창으로 찍는다: 기본 화면 / 발주 / 연구 / 건설 / 평점(리뷰) / 직원. -- cheat 로 실행.
var shots: Array[Image] = []

func _initialize() -> void:
	run.call_deferred()

func snap() -> void:
	for i in 12: await process_frame
	shots.append(root.get_texture().get_image())

func run() -> void:
	var s = load("res://shop3d/shop.tscn").instantiate()
	root.add_child(s)
	for i in 12: await process_frame
	var sim = s.sim
	await snap()
	sim._toggle_order(); await snap(); sim._toggle_order()
	sim.decor.open_research(0); await snap(); sim.decor.modal.hide()
	sim.decor.open_build_tab(0); await snap(); sim.decor.modal.hide()
	sim.records.open_rating(); await snap()
	for c in sim.records.get_children(): if c is CanvasItem: c.hide()
	sim.staff.open(); await snap()
	for i in shots.size(): shots[i].save_png(ProjectSettings.globalize_path("res://tools/cap_ui_%d.png" % i))
	var w := shots[0].get_width() / 2; var h := shots[0].get_height() / 2
	var sheet := Image.create(w * 2, h * 3, false, shots[0].get_format())
	for i in shots.size():
		var im := shots[i]; im.resize(w, h)
		sheet.blit_rect(im, Rect2i(0, 0, w, h), Vector2i((i % 2) * w, (i / 2) * h))
	sheet.save_png(ProjectSettings.globalize_path("res://tools/cap_ui.png"))
	quit()
