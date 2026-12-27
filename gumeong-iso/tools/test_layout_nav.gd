extends SceneTree

func _initialize() -> void:
	run.call_deferred()   # 소리 같은 공용 부품이 준비된 뒤에 불러온다

func run() -> void:
	var sim = load("res://shop3d/simulation.gd").new()
	sim.furniture = [
		{"kind":"shelf", "cell":Vector2i(2, 1), "turn":1, "slots":[]},
		{"kind":"counter", "cell":Vector2i(1, 4), "turn":0},
	]
	sim._rebuild_nav()
	var original = sim.snapshot()
	var old_clerk = sim._owner_cell()
	# Move the counter and put the shelf facing the former clerk spot.
	sim.apply_layout([[Vector2i(0, 3), 1], [Vector2i(1, 6), 1]])
	var issue = sim.validate()
	print("validate=", issue, " blocked=", sim.blocked_cell, " path=", sim._path(sim.DOOR, old_clerk))
	var ok: bool = issue.is_empty() and not sim._path(sim.DOOR, old_clerk).is_empty()
	ok = ok and sim.astar.is_point_solid(sim._owner_cell()) and not sim.astar.is_point_solid(Vector2i(2, 1))
	sim.apply_layout(original)
	ok = ok and sim.astar.is_point_solid(old_clerk) and not sim.astar.is_point_solid(Vector2i(1, 6))
	# A real obstruction on both sides of a corner must still fail.
	sim.furniture.append({"kind":"shelf", "cell":Vector2i(1, 0), "turn":1, "slots":[]})
	sim.furniture[0].cell = Vector2i(0, 1)
	sim.furniture[0].turn = 2
	ok = ok and sim.validate(false).is_empty() and not sim.validate().is_empty() and sim.blocked_cell == Vector2i.ZERO
	sim.free()
	print("layout navigation: ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
