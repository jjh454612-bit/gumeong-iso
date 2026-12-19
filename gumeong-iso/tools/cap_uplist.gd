extends SceneTree
# 메뉴와 강화 탭을 실제 창으로 찍는다. -- cheat 로 실행.
var shots: Array[Image] = []
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	var s = load("res://shop3d/shop.tscn").instantiate()
	root.add_child(s)
	for i in 12: await process_frame
	s.sim._toggle_drop()
	for i in 30: await process_frame
	shots.append(root.get_texture().get_image())
	s.sim._menu_pick("강화")
	for i in 15: await process_frame
	shots.append(root.get_texture().get_image())
	var w := shots[0].get_width(); var h := shots[0].get_height()
	var sheet := Image.create(w, h * 2, false, shots[0].get_format())
	for i in 2: sheet.blit_rect(shots[i], Rect2i(0, 0, w, h), Vector2i(0, i * h))
	sheet.save_png(ProjectSettings.globalize_path("res://tools/cap_uplist.png"))
	quit()
