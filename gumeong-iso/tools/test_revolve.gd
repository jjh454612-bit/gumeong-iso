extends "res://tools/test_press_all.gd"
# 백화점 회전문: 날개 셋은 한 방향으로만 돌고, 드나드는 손님은 기둥과 날개를 뚫지 않는다 (대표님 2026-12-27)
func run():
	seed(5); stage = "백화점"
	await fresh()
	var f = shop.front
	assert(f.rotor and f.building.find_child("회전문",true,false)==null)
	assert(absf(f.rotor.global_position.z-11.0)<0.05)   # 벽 한가운데: 반은 안, 반은 밖
	for one in [["cvs_counter",Vector2i(2,3)],["shelf",Vector2i(3,0)],["shelf",Vector2i(7,0)],["shelf",Vector2i(5,-3)]]:
		var g: Dictionary = sim.make_fixture(one[0])
		sim.furniture.append(g)
		assert(sim._find_place(g,one[1],0,1))
		if one[0]=="shelf": g.slots.fill("candy")
		shop.build_fixture(g)
	sim._rebuild_nav()
	var last: float = f.rotor.rotation.y
	var seen := {}
	var turned := 0.0
	var close := 9.0
	var beside := {}
	var narrow := 1.0
	var jump := 0.0
	var where := {}
	var cut := 9.0
	var near := 0
	var alone := 0
	for n in [sim,shop,f]: n.set_process(false)   # 시간을 직접 넘긴다
	for i in 6000:
		if i%120==0 and sim.customers.size()<14: sim._spawn_customer()
		for c in sim.customers.duplicate():
			if not sim._update_customer(c,1/30.0): sim.customers.erase(c); c.node.queue_free()
		shop._process(1/30.0); f._process(1/30.0)
		if i%2000==1999: for g in sim.furniture: if g.kind=="shelf": g.slots.fill("candy")
		if i%200==0: await process_frame
		var now: float = f.rotor.rotation.y
		assert(now>=last-0.0001,"거꾸로 돎")
		turned += now-last; last = now
		var inside := []
		for cu in sim.customers:
			if cu.get("floor",1)!=1 or cu.state not in ["enter","in","exit"]:
				where.erase(cu.node.get_instance_id())
				continue
			var body = shop.actors.get(cu.node.get_instance_id())
			if not body: continue
			var away: Vector3 = body.position-f.rotor.global_position
			away.y = 0
			var key: int = cu.node.get_instance_id()
			if where.has(key) and where[key].distance_to(away)>0.2: print("튐 ",cu.state," ",where[key]," ",away," ",cu.has("gate"))
			if where.has(key): jump = maxf(jump,where[key].distance_to(away))
			where[key] = away
			if cu.has("gate") and absf(away.z)<0.6 and absf(away.x)>1.8:   # 옆문을 지나는 순간에는 활짝 열려 있다
				beside[cu.state] = beside.get(cu.state,0)+1
				if absf(f.swing[(cu.gate+1)/2])<0.75 and beside.size()<9: print("덜 열림 ",i," ",cu.state," ",away.snappedf(.01)," 문 ",f.swing," ",cu.gate," ",cu.path)
				narrow = minf(narrow,absf(f.swing[(cu.gate+1)/2]))
			elif not cu.has("gate") and away.length()<1.5: inside.append([away,cu])
		for one in inside:
			var away: Vector3 = one[0]
			seen[one[1].state] = seen.get(one[1].state,0)+1
			if away.length()<0.75: print("기둥 ",i," ",one[1].state," ",away.snappedf(.01)," 원래 ",(shop.world_point(one[1].pos)-f.rotor.global_position).snappedf(.01)," ",one[1].path.slice(0,2))
			close = minf(close,away.length())
			if inside.size()==1 and away.length()<1.1:
				var gap := absf(wrapf(atan2(away.x,away.z)-now,-PI/3,PI/3))   # 가장 가까운 날개까지
				cut = minf(cut,gap)
				alone += 1
				if gap<0.44: near += 1   # 둘이 엇갈린 직후 잠깐은 날개가 가까울 수 있다
	print("지나간 장면 ",seen," 돈 바퀴 ",snappedf(turned/TAU,.1)," 기둥까지 ",snappedf(close,.01)," 날개까지 ",snappedf(rad_to_deg(cut),1)," 가까운 비율 ",near,"/",alone)
	print("옆문 ",beside," 가장 덜 열린 때 ",snappedf(narrow,.01)," 한 번에 움직인 거리 ",snappedf(jump,.001))
	assert(beside.size()>=1 and narrow>0.75 and jump<0.2)
	assert(seen.size()>=2 and turned>1.0 and close>0.7 and cut>0.1 and near<alone*0.05)
	print("OK"); quit()
