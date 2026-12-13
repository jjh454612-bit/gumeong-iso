extends SceneTree
# 영업 몇 초 뒤 발주 창을 연 화면을 저장. 인자: 저장 경로 [초]
func _initialize():
	run.call_deferred()
func run():
	var a := OS.get_cmdline_user_args()
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(float(a[1]) if a.size() > 1 else 15.0).timeout
	g._toggle_order()
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0])
	quit()
