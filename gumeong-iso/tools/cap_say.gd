extends SceneTree
# 손님 머리 위 혼잣말이 제자리에 뜨는지 실제 창으로 찍는다. -- cheat 로 실행.
func _initialize() -> void:
	run.call_deferred()

func _visible(s, cu) -> bool:
	var n = s.actors.get(cu.node.get_instance_id())
	if not (n is Node3D): return false
	var p: Vector2 = s.camera.unproject_position(n.global_position)
	return Rect2(Vector2(80, 80), Vector2(480, 220)).has_point(p)

func run() -> void:
	var s = load("res://shop3d/shop.tscn").instantiate()
	root.add_child(s)
	var seen := []
	for i in 1500:
		await process_frame
		seen = s.sim.customers.filter(func(cu): return _visible(s, cu))
		if seen.size() >= 2: break

	var lines := ["안녕하세요", "감사합니다", "아…", "없네…", "좋다!"]
	for i in mini(seen.size(), lines.size()):
		s.say_cooldown = 0.0
		s.say(seen[i], lines[i])

	for i in 12: await process_frame
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tools/cap_say.png"))
	quit()
