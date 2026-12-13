extends SceneTree
# 메뉴를 펼친 화면 저장. 인자: 저장 경로
func _initialize():
	run.call_deferred()
func run():
	var a := OS.get_cmdline_user_args()
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(6.0).timeout
	g._toggle_drop()
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0])
	quit()
