extends SceneTree

const Variants = preload("res://shop3d/guest_variants.gd")
const Walk = preload("res://shop3d/walk.gd")

func _initialize() -> void:
	call_deferred("check_all")

func check_all() -> void:
	var sim = load("res://shop3d/simulation.gd").new()
	var count := 0
	for id in sim.GUESTS:
		var kind := Variants.model_id(id)
		var eligible := kind not in ["chick", "turtle"]
		assert(sim.STAFF_CANDIDATES.has(id) == eligible, id)
		var actor: Node3D = load("res://shop3d/models/" + kind + ".glb").instantiate()
		root.add_child(actor)
		Variants.dress(actor, id)
		var body := actor.get_node("Body")
		var original := body.get_child_count()
		var bag := actor.find_child("Bag", true, false) as MeshInstance3D
		if kind in ["bear", "penguin", "gibbon", "chick"]:
			assert(bag != null and bag.visible, id)
			if kind in ["bear", "penguin"]:
				assert(bag.get_parent() == actor.get_node("ArmR"), id)
		var extra := actor.get_node_or_null("scarf") as Node3D
		if extra == null:
			extra = actor.get_node_or_null("bib") as Node3D
		assert(Variants.set_employed(actor, true) == eligible, id)
		if bag: assert(bag.visible != eligible, id)
		var walk := Walk.new()
		walk.bind(actor, kind)
		walk.advance(0.2, 0.1)
		for repeat in 2:
			assert(Variants.set_employed(actor, true) == eligible, id)
			assert(body.get_child_count() == original + int(eligible), id)
			assert(body.has_node("StaffApron") == eligible, id)
			if extra: assert(extra.visible != eligible, id)
			if bag: assert(bag.visible != eligible, id)
			assert(Variants.set_employed(actor, false), id)
			assert(body.get_child_count() == original, id)
			if extra: assert(extra.visible, id)
			if bag: assert(bag.visible, id)
		actor.free()
		count += int(eligible)
	print("APRON PASS ", count, " / ", sim.GUESTS.size())
	sim.free()
	quit()

