extends SceneTree
## 층 공사 크레인: 짐과 두더지가 순간이동하지 않고, 쌓인 짐을 비켜 가고, 끝나기 전에 모두 치워지는지 (대표님 2026-12-27)
func _initialize(): run()
func run():
	await process_frame
	var w = load("res://shop3d/works.gd").new()
	root.add_child(w)
	w.setup()
	assert(not w.crane.ready_made)   # 층을 올리기 전에는 불러오지 않는다
	var cell := 21.6/7
	for site in [[3*cell,6*cell,1],[3*cell,6*cell,2],[4*cell,8*cell,1],[4*cell,8*cell,4]]:
		w.fit_site(site[0],site[1],0.0,Vector2(0,3*cell),site[2])
		var c = w.crane
		var total := 480.0
		var last := {}
		var t := 0.0
		var carried := {}
		var bump := 0.0
		var most := 0
		var pairs := {}
		var through := 0.0
		while t < total:
			w.pose(total-t,total,0.05)
			for who in c.crew+c.loads+[c.hook]:
				if not c.visible or not who.is_visible_in_tree():
					last.erase(who)
					continue
				if last.has(who): assert(last[who].distance_to(who.position)<0.8)
				last[who] = who.position
			var out: Array = c.crew.slice(1).filter(func(m): return c.visible and m.visible and m.position.y>c.drop.y-0.01)
			for i in out.size():
				for j in i: if out[i].position.distance_to(out[j].position)<0.9: bump += 0.05; pairs[[c.crew.find(out[j]),c.crew.find(out[i])]] = pairs.get([c.crew.find(out[j]),c.crew.find(out[i])],0.0)+0.05
				for heap in c.heaps: if Vector2(out[i].position.x-heap.x,out[i].position.z-heap.z).length()<1.5: through += 0.05
			most = maxi(most,c.heaps.size()-3)
			for s in c.stacks: assert(s.multimesh.visible_instance_count<=s.multimesh.instance_count)
			for i in 3:
				if c.visible and c.loads[i].visible and c.loads[i].position.y>c.drop.y+3.8: carried[i] = true
			t += 0.05
		assert(carried.size()==3 and not c.crew.any(func(m): return m.visible))
		print("겹침 ",snappedf(bump,.1),"초 뚫음 ",snappedf(through,.1),"초 쌓인 짐 ",most," 짝 ",pairs)
		assert(most>=5)
		assert(bump<6.0 and through<0.5)
		# 저장했다 켠 것처럼 바로 그 시각을 펼쳐도 같은 자리
		w.pose(total-200.0,total,0.05)
		var spot: Vector3 = c.hook.position
		w.pose(total-90.0,total,0.05)
		w.pose(total-200.0,total,0.0)
		assert(c.hook.position.is_equal_approx(spot))
	w.fit_site(cell,cell,0.0,Vector2(cell,3*cell))
	w.pose(500,960,0.05)
	assert(not w.crane.visible)   # 가게를 넓히는 공사에는 크레인이 없다
	print("크레인 OK")
	quit()
