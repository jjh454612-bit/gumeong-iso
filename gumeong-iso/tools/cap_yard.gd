extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	root.add_child(shop)
	await create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://outputs/yard.png")
	shop.close = true
	shop.pan = Vector3(0,0,17)
	shop.orbit_distance = 33
	shop.frame_shop()
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://outputs/yard_street.png")
	quit()
