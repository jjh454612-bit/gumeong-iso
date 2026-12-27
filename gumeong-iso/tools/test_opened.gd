extends SceneTree
# 단골이 늘어 물품이 열리면 "연구창에 …이/가 추가되었습니다" 알림이 물품마다 한 번 뜬다
var shop
var sim
func _initialize(): run.call_deferred()
func run():
	var prefix := "res://.godot/opened_%d_" % Time.get_ticks_usec()
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.layout_path = prefix+"layout.cfg"
	sim.decor_path = prefix+"decor.cfg"
	root.add_child(shop)
	for i in 4: await process_frame
	sim.goals.daily.last = 1 << 40
	paused = true
	sim.members.clear()
	sim.favorites.clear()
	var said := []
	for id in sim.GUESTS.slice(0,24):
		sim.notice.clear()
		var before: int = sim.members.size()
		for k in 4000:
			sim._satisfied_purchase({"animal":id,"item":sim.ITEMS[0],"pos":Vector2(3,3),"cell":Vector2i(3,3)})
			if sim.members.size() > before: break
		assert(sim.members.size() == before+1)
		var words := [sim.notice.showing.get_meta("words","")] if sim.notice.showing and sim.notice.showing.has_meta("words") else []
		for one in sim.notice.waiting: words.append(one[0])
		var fresh := words.filter(func(w): return w.begins_with("연구창에"))
		var due: Array = sim.Decor.THRESHOLDS.keys().filter(func(g): return sim.Decor.THRESHOLDS[g] == before+1 and not sim.decor.unlocked(g))
		assert(fresh.size() == due.size(),"%d명: %s" % [before+1,words])
		for w in fresh:
			assert(w.unicode_at(w.find(" 추가")-2) >= 0xAC00,w)   # 이름 끝이 한글이라야 이·가가 맞다
			said.append("%d %s" % [before+1,w])
	for line in said: print(line)
	assert(said.size() == 10)
	if DisplayServer.get_name() != "headless":
		paused = false
		sim.notice.clear()
		sim.notice.opened(sim.decor.job_title("mechpencil"))
		for i in 45: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/opened.png")
	print("OK 연구창 추가 알림")
	quit()
