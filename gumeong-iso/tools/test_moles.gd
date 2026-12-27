extends SceneTree
## 공사장 두더지가 순간이동 없이 흙바닥 안에서만 돌아다니다 끝나기 전에 트럭으로 돌아오는지 (대표님 2026-12-27)
func _initialize(): run()
func run():
	await process_frame
	var w = load("res://shop3d/works.gd").new()
	root.add_child(w)
	w.setup()
	var c := 21.6/7
	# 가게 오른쪽 끝, 뒤쪽 끝, 넓힌 칸, 오른쪽·뒤쪽 흙바닥, 걸리는 시간
	for site in [[-c,-2*c,0.0,Vector2(2*c,3*c),240.0],[c,c,0.0,Vector2(c,3*c),960.0],[2*c,4*c,3*c,Vector2(4*c,2*c),1440.0],
			[3*c,6*c,0.0,Vector2(0,3*c),480.0],[-c,-2*c,0.0,Vector2(2*c,3*c),45.0]]:
		w.fit_site(site[0],site[1],site[2],site[3])
		var total: float = site[4]
		var last := [null,null]
		var been := [{},{}]
		var t := 0.0
		while t < total:
			w.pose(total-t,total,0.05)
			for i in 2:
				var mole = w.crew[i]
				if not mole.visible:
					if last[i]!=null: assert(last[i].distance_to(w.ways[i][0])<0.3)   # 사라질 때는 늘 트럭 옆
					last[i] = null
					continue
				var p: Vector3 = mole.position
				if last[i]!=null: assert(last[i].distance_to(p)<0.2)
				last[i] = p
				been[i][Vector2i(p.x,p.z)] = true
				var wall := -10.8-site[1] as float
				assert(p.z<wall-0.6 or p.x>10.8+site[0]+0.6)                 # 가게 안으로 안 들어간다
				assert(p.z>wall-site[3].y+0.6 and p.z<8.5)                      # 뒤 가림막과 앞 가림대 안쪽
				assert(p.x<10.8+site[0]+maxf(site[3].x,4.8)-0.6)
			if w.crew[0].visible and w.crew[1].visible: assert(w.crew[0].position.distance_to(w.crew[1].position)>1.5)
			t += 0.05
		assert(last==[null,null])
		if total>100: assert(been[0].size()>6 and been[1].size()>6)
	w.free()
	# 층 올리는 가림막은 가게 안을 볼 때 숨고 겉에서는 보인다. 가게를 넓히는 공사장은 늘 보인다
	var shop = load("res://shop3d/shop.tscn").instantiate()
	root.add_child(shop)
	await process_frame
	var m = shop.sim.merchant
	m.scaffolding = Node3D.new()
	m.works.add_child(m.scaffolding)
	for adding in [true,false]:
		m.adding_floor = adding
		for up in [false,true]:
			shop.front.wanted_up = up
			shop.front._process(0.1)
			assert(shop.front.shown_up==up and m.scaffolding.visible==(up or not adding))
	print("두더지 OK")
	quit()
