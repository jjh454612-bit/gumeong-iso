extends SceneTree
# 층마다 손님이 서로·물건에 걸리지 않고 도는지. -- 손님수 층(0~4)
func _initialize():
	var n := int(OS.get_cmdline_user_args()[0])
	var floor_ := int(OS.get_cmdline_user_args()[1])
	var w = load("res://tools/dept_walkers.gd").new()
	root.add_child(w)
	w.set_process(false)
	w.begin(null,null,floor_,n)
	var t0 := Time.get_ticks_msec()
	while w.stats.time < 180 and Time.get_ticks_msec()-t0 < 45000: w.step(1.0/30)
	var s: Dictionary = w.stats
	print("%d층 손님 %d 시간 %.0f초 겹침 %.1f초 제일가까움 %.2f 물건과 %.2f 제일오래막힘 %.1f 포기 %d 한매장최대 %d 한걸음 %.2fms" % [floor_+1,n,s.time,s.overlap,s.closest,s.wall,s.longest,s.stuck,s.most,(Time.get_ticks_msec()-t0)/(s.time*30)])
	print("관통 ",s.gave," 구경자리 ",w.map.shops.map(func(x): return [x.name,x.shelves.size()]))
	print("구경 ",s.browse,"\n계산 ",s.pay)
	for x in s.where.slice(0,16): print("막힘 ",x)
	quit()
