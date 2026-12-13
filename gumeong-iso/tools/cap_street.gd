extends SceneTree
# 가게 앞 거리 확인용: 과자를 줄이고 발주해 택배 차가 오게 한 뒤, 정해진 초에 화면 저장. 인자: 저장 경로, 초
func _initialize():
	run.call_deferred()
func run():
	var a := OS.get_cmdline_user_args()
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await create_timer(1.0).timeout
	for f in g.furniture:
		if f.kind != "shelf": continue
		for i in f.slots.size():
			if f.slots[i] == "snack" and i >= 4: f.slots[i] = ""
	g.money = 9000
	g._order("snack")
	g._place_order("snack", 10)
	await create_timer(float(a[1]) - 1.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0])
	quit()
