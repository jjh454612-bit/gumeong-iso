extends SceneTree
# 손님이 떨거나, 서로 걸리거나, 모퉁이에 끼거나, 느린 거북이 뒤에 막히는지 잰다 (대표님 2026-12-25)
# 뒤에 붙는 숫자: 가게 단계 (0 구멍가게, 1 편의점, 2 중형마트)
var shop; var sim
func _initialize(): run.call_deferred()
func put(kind: String, slots := true):
	var f: Dictionary = sim.make_fixture(kind)
	for y in range(sim.first_row,sim.ROWS):
		for x in sim.COLS:
			f.cell = Vector2i(x,y); sim.furniture.append(f)
			if sim.validate()=="": shop.build_fixture(f); return f
			sim.furniture.pop_back()
func run():
	var stage := int(OS.get_cmdline_args()[-1]); seed(1)
	shop = load("res://shop3d/shop.tscn").instantiate(); sim = shop.sim
	var p := "user://test_walkers_%d_" % Time.get_ticks_usec(); sim.layout_path = p+"l.cfg"; sim.decor_path = p+"d.cfg"
	var cfg := ConfigFile.new()
	for k in ["expanded","mart","large_mart"].slice(0,stage): cfg.set_value("merchant",k,true)
	cfg.set_value("wallet","money",3000000); cfg.save(sim.decor_path)
	root.add_child(shop); sim.goals.daily.popped = true; shop.weather_fx.set_process(false)
	await process_frame
	sim.decor.built["Flowerpot"] = true; sim.decor.built["SandwichBoard"] = true
	for k in (["shelf","shelf","shelf","freezer"] if stage==0 else ["cvs_shelf","shelf_double","shelf_double","cvs_fridge"]): put(k)
	sim._rebuild_nav()
	for id in sim.GUESTS.slice(0,40): sim.members[id] = true
	var data := {}; var out := {}; var walk := 0.0; var n := {}
	var frames := 75*60
	var slow := {}   # 거북이 뒤에서도 제 속도로 가는지: 손님 번호 → [걸은 초, 간 거리, 걸음 속도]
	for i in frames:
		await process_frame
		sim.investor.waiting = false
		if i%120==0:
			for f in sim.furniture:
				if not f.has("slots") or not f.has("storage"): continue
				for j in f.slots.size():
					if f.slots[j]=="":
						var ids: Array = sim.ITEMS.filter(func(it): return f.storage in sim.places_for(it.id))
						if ids: f.slots[j] = ids[0].id
		if i%6==0:
			for x in sim.customers.size():
				for y in x:
					var A = sim.customers[x]; var B = sim.customers[y]
					if A.state in ["pass","away","enter"] and B.state in ["pass","away","enter"] and A.pos.distance_to(B.pos)<0.3:
						out["겹침"] = out.get("겹침",0.0)+0.1
						A.pair = A.get("pair",0)+1   # 한 번 30초나 겹친 판이 있었다 (2026-12-26). 또 나오면 누가 어디서인지 남긴다
						if A.pair%30==0: print("  같이 ",A.pair*0.1,"초 ",A.state,"/",B.state," ",A.animal,"/",B.animal," 자리",A.pos,B.pos," 길",A.path.slice(0,2),B.path.slice(0,2)," 온길 ",A.get("via",""),"/",B.get("via",""))
		for cu in sim.customers:
			var id: int = cu.node.get_instance_id(); var actor = shop.actors.get(id)
			if actor==null: continue
			var d: Dictionary = data.get_or_add(id,{"pos":cu.pos,"yaw":actor.rotation.y,"dy":0.0,"flips":[],"dm":Vector2.ZERO,"turns":[],"mark":cu.pos,"at":i,"goal":null})
			var dy := wrapf(actor.rotation.y-d.yaw,-PI,PI); var dm: Vector2 = cu.pos-d.pos
			var street: bool = cu.state in ["pass","away"]
			var w := Vector2((cu.pos.x-3)*shop.CELL,(cu.pos.y-3)*shop.CELL)
			var where := ("모퉁이" if w.x<-9 and w.y>8 and w.x>-17 else "왼쪽길" if w.x<-9 and w.y<=8 else "앞길") if street else ("문" if cu.state=="enter" or (w.y>9 and cu.state=="exit") else "안")
			if not cu.path.is_empty(): walk += 1.0/60; n[where] = n.get(where,0.0)+1.0/60
			if absf(dy)>0.006:
				if signf(dy)!=signf(d.dy) and d.dy!=0: d.flips.append(i)
				d.dy = dy
			if dm.length()>0.0005:
				if d.dm!=Vector2.ZERO and absf(d.dm.angle_to(dm))>0.3: d.turns.append(i)
				d.dm = dm
			while d.flips and d.flips[0]<i-60: d.flips.pop_front()
			while d.turns and d.turns[0]<i-60: d.turns.pop_front()
			if d.flips.size()>=4: out["떨림 "+where] = out.get("떨림 "+where,0.0)+1.0/60
			if d.turns.size()>=6: out["꺾임 "+where] = out.get("꺾임 "+where,0.0)+1.0/60
			var waits: bool = cu.path.is_empty() or cu.state in ["topay","pay"] or cu.has("boarding") or cu.get("via","")=="bus" or cu.get("taking",0.0)>0
			if waits or cu.pos.distance_to(d.mark)>0.25: d.mark = cu.pos; d.at = i
			elif i-d.at>90:
				out["걸림 "+where] = out.get("걸림 "+where,0.0)+1.0/60
				if i-d.at==150: print("  걸림 ",where," ",cu.state," ",cu.animal," 자리",w.snapped(Vector2.ONE*.1)," 다음",(Vector2(cu.path[0])-Vector2(3,3))*shop.CELL," 남은길",cu.path.size()," 가까운이",sim.customers.filter(func(o): return o.pos.distance_to(cu.pos)<0.9).size()-1)
			if not d.has("turtle"):   # 넷 중 하나는 거북이처럼 느리게
				d.turtle = data.size()%4==0
				if d.turtle: cu.pace = 0.28
			if street and not d.turtle and not cu.has("via") and cu.path.size()>0:
				var s: Array = slow.get_or_add(id,[0.0,0.0,cu.pace])
				s[0] += 1.0/60; s[1] += dm.length()
			d.pos = cu.pos; d.yaw = actor.rotation.y
	for k in n: n[k] = roundi(n[k])
	for k in out: out[k] = snappedf(out[k],0.1)
	var held: Array = slow.values().filter(func(s): return s[0]>5.0 and s[1] < s[0]*s[2]*0.85)
	print("단계 ",stage," 걸은 초 ",n," → ",out," 제 속도로 못 간 손님 ",held.size(),"/",slow.size())
	var total := func(word: String):
		var t := 0.0
		for k in out: if k.begins_with(word): t += out[k]
		return t
	var bad: bool = total.call("떨림")>3.0 or total.call("걸림")>0.5 or total.call("겹침")>10.0 or held.size()>1
	print("walkers: ","FAIL" if bad else "PASS")
	quit(1 if bad else 0)
