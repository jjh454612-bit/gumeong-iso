extends SceneTree
# 집마다 동물들이 3분 동안 막히지 않고 다니는지: -- 집번호(0~6) [마릿수]
func _initialize():
	var n := int(OS.get_cmdline_user_args()[0])
	var w = load("res://tools/home_walkers.gd").new()
	root.add_child(w)
	w.set_process(false)
	w.begin(null,null,n,int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 0)
	var far := {}
	for i in 30*180:
		w.step(1.0/30)
		if i%30 == 0:
			for p in w.people: far[Vector2i(p.at/3.0)] = true
	print("%s 동물 %d 물건과 %.2f 제일오래막힘 %.1f 포기 %d 관통 %d 다녀간 자리 %d 곳" % [w.map.name,w.people.size(),w.stats.wall,w.stats.longest,w.stats.stuck,w.stats.gave,far.size()])
	print("FAIL" if w.stats.stuck > 0 or w.stats.wall < 0.5 else "PASS")
	quit()
