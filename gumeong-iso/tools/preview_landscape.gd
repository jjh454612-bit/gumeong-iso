extends SceneTree
# 가로 화면 시험 보기 (대표님 2026-12-17): 프로젝트 설정은 그대로 두고 이 창만 가로로
func _initialize():
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_size = Vector2i(640,360)
	DisplayServer.window_set_size(Vector2i(1280,720))
	run.call_deferred()
func run():
	var tag := str(Time.get_unix_time_from_system())
	var shop = load("res://shop3d/shop.tscn").instantiate()
	shop.sim.layout_path = "user://shop_layout_preview_%s.cfg" % tag
	shop.sim.decor_path = "user://preview_start_%s_decor.cfg" % tag
	root.add_child(shop)
	await create_timer(0.3).timeout
	var sim = shop.sim
	sim.money = 1000000
	sim.decor.gems = 999
	sim._refresh_ui()
	sim.decor._refresh_gem_label()
	sim._save_stock()
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://outputs/landscape.png"))
