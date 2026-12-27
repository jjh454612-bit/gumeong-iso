extends SceneTree
# 매장마다 손님이 물건을 보고 설 자리를 찾아 shop3d/dept/spots.json 으로. 모형을 바꾸면 node tools/dept_local.js 다음에 돌린다
func _initialize():
	var W = load("res://shop3d/dept/walkers.gd")
	var B = load("res://shop3d/dept/brands.gd")
	W.parts = JSON.parse_string(FileAccess.get_file_as_string("res://tools/dept_local.json"))
	for id in W.parts:
		if id.begins_with("dept_"): continue
		var slots := []
		for n in 10: slots.append(id if n in B.spots(id,0) and id != "cinema" else "")
		var w = W.new()
		root.add_child(w)
		w.set_process(false)
		w.rng.seed = 7
		w.begin(null,null,slots,0,id == "cinema")
		w.rng.seed = 7
		w.find_shelves()
		var s: Dictionary = w.map.shops[0]
		var mid := Vector2(s.x0+s.x1,s.z0+s.z1)/2
		W.parts[id].shelves = s.shelves.map(func(g): return [snappedf(g[0].x-mid.x,0.01),snappedf(g[0].y-mid.y,0.01),snappedf(g[1].x,0.01),snappedf(g[1].y,0.01)])
		print(id," 자리 ",s.shelves.size()," 큰길 ",w.aisles.size())
		w.free()
	var f := FileAccess.open("res://shop3d/dept/spots.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(W.parts))
	quit()
