extends SceneTree
# 편의점 단계 벽 아래 띠 모서리를 실제 창으로 가까이 찍는다(앞벽 올림·내림).
var shots: Array[Image] = []

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var s = load("res://shop3d/shop.tscn").instantiate()
	s.sim.layout_path = "res://.godot/cappillar_l.cfg"
	s.sim.decor_path = "res://.godot/cappillar_d.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("merchant", "expanded", true)
	cfg.set_value("merchant", "mart", false)
	cfg.save(s.sim.decor_path)
	root.add_child(s)
	for i in 8: await process_frame
	var cam := Camera3D.new()
	s.add_child(cam)
	cam.fov = 30
	# [앞벽 올림?, 보는 곳, 카메라 위치]
	var spots := [
		[true, Vector3(-12.3, 0.8, 12.6), Vector3(-7, 4, 18)],
		[true, Vector3(15.4, 0.8, 12.6), Vector3(20, 4, 18)],
		[true, Vector3(15.4, 0.8, -18.8), Vector3(22, 4, -12)],
		[false, Vector3(-12.0, 0.8, 11.6), Vector3(-7, 4, 17)],
		[false, Vector3(15.1, 0.8, -18.0), Vector3(9, 4, -12)],
		[false, Vector3(15.1, 0.8, -18.0), Vector3(20, 4, -12)],
	]
	for spot in spots:
		s.front.wanted_up = spot[0]
		s.front._place(spot[0])
		cam.position = spot[2]
		cam.look_at(spot[1])
		cam.make_current()
		for i in 12: await process_frame
		shots.append(root.get_texture().get_image())
	var w := shots[0].get_width(); var h := shots[0].get_height()
	var sheet := Image.create(w * 2, h * 3, false, shots[0].get_format())
	for i in shots.size(): sheet.blit_rect(shots[i], Rect2i(0, 0, w, h), Vector2i((i % 2) * w, (i / 2) * h))
	sheet.resize(w, h * 3 / 2)
	sheet.save_png(ProjectSettings.globalize_path("res://tools/cap_pillar.png"))
	quit()
