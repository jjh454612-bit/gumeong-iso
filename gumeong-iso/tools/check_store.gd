extends SceneTree
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	var s = load("res://shop3d/shop.tscn").instantiate()
	root.add_child(s)
	for i in 40: await process_frame
	for c in s.get_node("Store").get_children() + s.get_node("Store/Front").get_children():
		if not (c is Node3D) or not c.is_visible_in_tree(): continue
		var box := AABB(); var first := true
		for m in ([c] if c is MeshInstance3D else []) + c.find_children("*","MeshInstance3D",true,false):
			if not m.is_visible_in_tree(): continue
			var b: AABB = m.global_transform * m.get_aabb()
			if first: box = b; first = false
			else: box = box.merge(b)
		if not first: print(c.name, "  x ", snappedf(box.position.x,0.1), "~", snappedf(box.end.x,0.1), " z ", snappedf(box.position.z,0.1), "~", snappedf(box.end.z,0.1), " y ", snappedf(box.position.y,0.01))
	var sim = s.sim
	var a: Vector3 = s.cell_position(Vector2i(0, sim.first_row))
	var b: Vector3 = s.cell_position(Vector2i(sim.COLS-1, sim.ROWS-1))
	print("칸 범위 ", a, " ~ ", b, " 칸 ", sim.COLS, "x", sim.ROWS, " 첫줄 ", sim.first_row, " 칸크기 ", s.CELL)
	quit()
