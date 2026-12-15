extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var shop = load("res://shop3d/store.tscn").instantiate()
	root.add_child(shop)
	for pair in [["앞칸",20],["뒤칸",20],["계산매대",9],["음료_",20]]:
		var slots = shop.find_children(pair[0]+"*", "Node3D", true, false)
		print(pair[0], slots.size())
		assert(slots.size() == pair[1])
	var guest = CharacterBody3D.new()
	var shape = CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	guest.add_child(shape)
	guest.position = Vector3(0,1,6)
	root.add_child(guest)
	await create_timer(0.7).timeout
	assert(shop.left.position.x < -1.6 and shop.right.position.x > 1.6)
	guest.position.z = 0
	await create_timer(0.7).timeout
	assert(is_zero_approx(shop.left.position.x) and is_zero_approx(shop.right.position.x))
	print("자동문 열림과 닫힘 확인")
	quit()
