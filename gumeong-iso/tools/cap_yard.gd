extends SceneTree
# 편의점·중형마트 단계 가게 오른쪽 마당을 실제 창으로 찍는다(임시 저장 파일 사용).
var shots: Array[Image] = []

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	for stage in [1, 2]:
		var s = load("res://shop3d/shop.tscn").instantiate()
		s.sim.layout_path = "res://.godot/capyard_l.cfg"
		s.sim.decor_path = "res://.godot/capyard_d.cfg"
		var cfg := ConfigFile.new()
		cfg.set_value("merchant", "expanded", true)
		cfg.set_value("merchant", "mart", stage == 2)
		cfg.save(s.sim.decor_path)
		root.add_child(s)
		for i in 8: await process_frame
		s.front.wanted_up = true
		s.front._place(true)
		s.sim.decor.built.ParasolSet = true
		for id in ["Flowerpot", "Mailbox", "Streetlamp"]: s.sim.decor.built[id] = true
		s.sim.decor.refresh()
		s.sim.weather = "sun"
		var cam := Camera3D.new()
		s.add_child(cam)
		var target: Vector3 = s.post.mailbox.global_position + Vector3(-1.5, 1, -2.5)
		cam.position = target + Vector3(6, 11, 15)
		cam.look_at(target)
		cam.fov = 45
		cam.make_current()
		for i in 20: await process_frame
		shots.append(root.get_texture().get_image())
		s.free()
		await process_frame
	var w := shots[0].get_width(); var h := shots[0].get_height()
	var sheet := Image.create(w, h * 2, false, shots[0].get_format())
	for i in shots.size(): sheet.blit_rect(shots[i], Rect2i(0, 0, w, h), Vector2i(0, i * h))
	sheet.resize(w / 2, h)
	sheet.save_png(ProjectSettings.globalize_path("res://tools/cap_yard.png"))
	quit()
