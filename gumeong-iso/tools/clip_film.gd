extends "res://tools/test_press_all.gd"
# 동물별 짧은 홍보영상 장면을 한 장씩 뽑는다: -- <공사|투자|입점|배달> [미리]  (진짜 저장은 건드리지 않는다)
# 액자와 글씨는 promo/clip.py가 얹는다 (대표님 2026-12-27)
var eye := Camera3D.new()
var name_text := ""
var shot_no := 0
var peek := false
var marks := {}
func quiet():
	shop.floor_switch.panel.modulate.a = 0
	if town.dept and town.dept.hud: town.dept.hud.modulate.a = 0
	if sim.notice is CanvasItem: sim.notice.modulate.a = 0
	sim.weather = "sun"
func empty_road():
	for n in [shop.traffic,shop.front.bus_line,shop.front.underground]:
		if n == null: continue
		n.set_process(false)
		for k in ["car","bus"]:
			if k in n and n.get(k): n.get(k).hide()
	sim.merchant.rolling = false
	if sim.merchant.car: sim.merchant.car.hide()
	shop.post.stage = ""; shop.post.set_process(false); shop.post.truck.hide()
func grab():
	quiet()
	shot_no += 1
	if peek and shot_no%30 != 15: return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("res://promo/clips/%s/%04d.jpg" % [name_text,shot_no-1],.97)
func aim(at: Vector3, size: float, yaw := 45.0, pitch := 38.0, away := 90.0):
	eye.rotation_degrees = Vector3(-pitch,yaw,0)
	eye.position = at+eye.global_basis.z*away
	eye.size = size
	eye.make_current()
func soft(t: float) -> float: return smoothstep(0,1,t)
## seconds 동안 찍는다. act(0~1)이 카메라와 장면을 움직인다
func roll(seconds: float, act: Callable):
	var n := int(seconds*30)
	for i in n:
		act.call(float(i)/maxi(n-1,1))
		await process_frame
		act.call(float(i)/maxi(n-1,1))
		await grab()
func mark(what: String): marks[what] = marks.get(what,[])+[shot_no]
func lift(chat): chat.root.position.y = -130
func run():
	var args := OS.get_cmdline_user_args()
	name_text = args[0]
	peek = args.has("미리")
	DirAccess.make_dir_recursive_absolute("res://promo/clips/"+name_text)
	for f in DirAccess.get_files_at("res://promo/clips/"+name_text): DirAccess.remove_absolute("res://promo/clips/"+name_text+"/"+f)
	AudioServer.set_bus_mute(0,true)
	seed(7)
	stage = {"공사":"백화점","투자":"편의점","입점":"백화점","배달":"백화점","계약":"백화점"}[name_text]
	await fresh()
	sim.regular_talk.set_process(false)
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.near = 0.5; eye.far = 400
	root.add_child(eye)
	sim.hud_root.hide(); sim.notice.hide()
	shop.front.wanted_up = true
	sim.month = 4; sim.weather = "sun"
	empty_road()
	aim(Vector3.ZERO,40)
	await frames(40)
	await call({"공사":"build_clip","투자":"owl_clip","입점":"dept_clip","배달":"truck_clip","계약":"meet_clip"}[name_text])
	var f := FileAccess.open("res://promo/clips/%s/때.json" % name_text,FileAccess.WRITE)
	f.store_string(JSON.stringify(marks)); f.close()
	print("OK ",name_text," ",shot_no," ",marks)
	quit()

func build_clip():
	var m = sim.merchant
	m.adding_floor = true
	m.remaining = m.duration()
	m.scaffold(); d.refresh()
	var c = m.works.crane
	var total: float = m.duration()
	var clock := [START_AT(c,4,5.0)]
	var step := func(speed: float):
		clock[0] += speed/60.0   # 한 장에 두 번 불린다
		m.works.pose(total-clock[0],total,speed/60.0)
	c.outside = true
	m.works.pose(total-clock[0],total,0.0)
	mark("망치")
	await roll(3.0,func(t): step.call(2.2); aim(Vector3(4,21,-9).lerp(Vector3(4,24,-10),soft(t)),lerpf(88,74,soft(t))))
	for one in [[2,2.4,11.0,45.0,4,14.6],[1,2.8,12.0,20.0,5,17.4],[2,3.4,11.0,45.0,5,1.0]]:
		clock[0] = START_AT(c,one[4],one[5]); m.works.pose(total-clock[0],total,0.0); m.works.pose(total-clock[0],total,0.0)
		var at := [c.crew[one[0]].position]
		mark("망치")
		await roll(one[1],func(t): step.call(1.4); at[0] = at[0].lerp(c.crew[one[0]].position,0.06); aim(at[0]+Vector3(0,1.3,0),lerpf(one[2],one[2]*.85,soft(t)),one[3],26,12))
	# 다 올라간다
	clock[0] = total-0.05
	aim(Vector3(4,19,-9),88)
	await roll(0.6,func(t): aim(Vector3(4,19,-9),88))
	mark("완성")
	m.remaining = 0.05
	m.tick(0.1)
	shop.front.wanted_up = true
	await roll(3.4,func(t): aim(Vector3(4,19,-9),lerpf(88,80,soft(t))))
func START_AT(c, k: int, u: float) -> float:
	var span: float = sim.merchant.duration()-26.0-36.0
	return 13.0+k*maxf(26.0,span/floori(span/26.0))+u

## 가게를 채운다: 실제로 놓이는 자리만 찾아 놓고 물건을 가득 넣는다
func furnish(list: Array):
	for f in sim.furniture.duplicate():
		if f.kind == "shelf":
			f.model.queue_free(); sim.furniture.erase(f)
	for one in list:
		var f: Dictionary = sim.make_fixture(one[0])
		sim.furniture.append(f)
		if not sim._find_place(f,one[1],one[2],1): sim.furniture.pop_back(); print("못 놓음 ",one); continue
		var goods: Array = sim.ITEMS.map(func(it): return it.id).filter(func(id): return sim.STORAGE.get(id,"shelf") == f.storage)
		if not goods.is_empty():
			for j in f.slots.size(): f.slots[j] = goods[(sim.furniture.size()*3+j/10)%goods.size()]
			f.want = f.slots.duplicate()
		shop.build_fixture(f)
	sim._refresh_ui()

func owl_clip():
	furnish([["cvs_shelf",Vector2i(2,2),0],["cvs_shelf",Vector2i(4,2),0],["cvs_shelf",Vector2i(2,4),0],["cvs_shelf",Vector2i(4,4),0],["cvs_fridge",Vector2i(6,1),0],["cvs_fridge",Vector2i(1,0),0],["cvs_fridge",Vector2i(3,0),0]])
	var v = sim.investor
	sim.year = 1
	v.checked = v.month_id(); v.visit = v.month_id(); v.depart_at = 500.0; v.began = 0.0
	sim.day_t = 0.0
	var t := [0.0]
	var go := func(speed: float):
		t[0] += speed/60.0
		sim.day_t = t[0]
		v.tick(speed/60.0)
	mark("차")
	await roll(3.0,func(u): go.call(1.12); aim(Vector3(6.5,2.6,19),lerpf(17,13,soft(u)),12,14))
	t[0] = 9.55
	mark("문")
	await roll(3.4,func(u): go.call(1.0); aim(Vector3(7.4,1.6,16.8).lerp(Vector3(7.9,1.5,15.9),soft(u)),lerpf(8.4,7.0,soft(u)),-97,17,7))
	t[0] = 14.0; go.call(0.1); v.mark.modulate.a = 0
	mark("걷기")
	var x := [1.5]
	await roll(4.0,func(u):
		x[0] -= 2.3/60.0
		var pair := [[v.boss,0.0,14.6],[v.aide,2.1,14.2]]
		for one in pair:
			one[0].show()
			one[0].position = Vector3(x[0]+one[1],0,one[2]); one[0].rotation.y = -PI/2+0.25
			one[0].get_node("Walk").advance(2.3/60.0,1/60.0)
		aim(Vector3(x[0]+0.8,1.7,14.4),lerpf(8.6,7.2,soft(u)),8,12))

## 온몸 모형을 하나 세운다
func pet(id: String, holder: Node3D) -> Node3D:
	var a: Node3D = shop.model(id,holder)
	load("res://shop3d/walk.gd").new().bind(a,id)
	return a
func stroll(a: Node3D, move: Vector3, turn := 0.0):
	a.position += move
	a.rotation.y = atan2(move.x,move.z)+turn
	a.get_node("Walk").advance(move.length(),1/60.0)

func dept_clip():
	var b = town.books
	b.data.floors = 3
	sim.money = 900000000; d.gems = 99999
	var full := ["roibeu","espre","chanal","gossi","pureot","carbo","kkochi","goyangid","mini","apollo"]
	b.data.offers = full.duplicate()
	for n in 10: b.put(full[n],1,n)
	b.talks.clear()
	# 고급차가 백화점 앞에 서고, 회전문 칸에 들어가 문과 같이 돌며 안으로 들어간다 (내리는 순간은 어색해서 뺌, 대표님 2026-12-27)
	for i in 2:
		var ride: Node3D = shop.model(["lux_sedan_pearl","lux_suv_gold"][i])
		ride.scale = Vector3.ONE*0.92
		var road: float = shop.front.sidewalk.road
		var gate: Vector3 = shop.front.rotor.global_position
		shop.front.set_process(false)
		shop.front.rotor.rotation.y = 0.0
		var park := Vector3(gate.x+7.6,0.72,road+2.2)
		mark("차")
		await roll(2.4,func(u):
			var gone := 30.0*pow(1.0-minf(u*2.4/2.0,1.0),2)
			ride.position = park+Vector3.RIGHT*gone
			for w in ride.get_children():
				if w.name.begins_with("Wheel"): w.rotation.z = -gone/0.8
			aim(Vector3(gate.x+2.5,2.6,16),lerpf(21,18,soft(u)),14,12))
		var who := pet(["manager_flamingo","manager_gazelle"][i],shop)
		var from := Vector3(gate.x+4.6,0,gate.z+3.9)
		var near := Vector3(gate.x+0.5,0,gate.z+3.0)
		var mouth := Vector3(gate.x,0,gate.z+1.9)
		var end := Vector3(gate.x,0,gate.z-3.0)
		var road_in: Array[Vector3] = [from,near,mouth,end]
		var whole := from.distance_to(near)+near.distance_to(mouth)+mouth.distance_to(end)
		who.position = from; who.rotation.y = -PI/2
		mark("걷기")
		await roll(3.8,func(u):
			var left: float = u*whole
			var to := from
			for k in 3:
				var part := road_in[k].distance_to(road_in[k+1])
				to = road_in[k].move_toward(road_in[k+1],minf(left,part))
				if left <= part: break
				left -= part
			to = shop.front.through(to,false)   # 게임 손님과 똑같이 칸을 따라 돈다
			var off: Vector3 = to-gate
			var angle := PI if off.z < -1.7 else atan2(maxf(off.x,0.0),off.z)
			if off.z < 1.7: shop.front.rotor.rotation.y = angle+PI/3
			else: shop.front.rotor.rotation.y = lerpf(-0.35,PI/3+0.02,clampf(u*2.2,0,1))
			var step: Vector3 = to-who.position
			who.position = to
			if step.length() > 0.001: who.rotation.y = lerp_angle(who.rotation.y,atan2(step.x,step.z),0.12)
			who.get_node("Walk").advance(step.length(),1/60.0)
			aim(Vector3(gate.x+lerpf(1.6,0.1,soft(minf(u*1.9,1))),1.9,gate.z+1),lerpf(11.0,8.4,soft(u)),14,15))
		ride.free(); who.free()
	await dept()
	var dp = town.dept
	eye.environment = dp.cam.environment
	await frames(40)
	for i in 2:
		var star := pet(["manager_flamingo","manager_gazelle"][i],dp.world)
		star.position = Vector3([-7.0,7.0][i],0.09,4.6)
		for w in dp.walkers.find_children("*","Node3D",true,false): if w.get_node_or_null("Walk") and w.global_position.z > -1.0: w.hide()
		mark("걷기")
		await roll(2.5,func(u):
			stroll(star,Vector3([2.6,-2.6][i]/60.0,0,0),[-0.3,0.3][i])
			aim(star.position+Vector3([1.0,-1.0][i],1.7,0),lerpf(9,7.4,soft(u)),0,18,10))
		star.hide()
	await meet_clip()

## 꼭짓점 색으로 칠한 소품을 불러온다
func prop(id: String, holder: Node3D) -> Node3D:
	var path := "res://promo/things/%s.glb" % id
	var o := Node3D.new(); holder.add_child(o)
	if not FileAccess.file_exists(path): return o
	var doc := GLTFDocument.new(); var state := GLTFState.new()   # 홍보 폴더는 게임이 불러오지 않는 곳이라 바로 읽는다
	assert(doc.append_from_file(ProjectSettings.globalize_path(path),state) == OK)
	var g := doc.generate_scene(state); o.add_child(g)
	var coat := StandardMaterial3D.new(); coat.vertex_color_use_as_albedo = true; coat.roughness = 0.8
	for m in o.find_children("*","MeshInstance3D",true,false): m.material_override = coat
	return o
## 오른팔을 앞으로 뻗는다: up 0이면 수평, 음수면 아래로. 손끝 자리를 돌려준다
func reach(a: Node3D, up: float, side: float, long: float) -> Vector3:
	var arm: Node3D
	for one in a.get_node("Walk").arms: if one.position.x < 0: arm = one
	arm.rotation = Vector3(-PI/2-up,0,0)
	arm.rotation.y = side
	arm.scale = Vector3(1,long,1)
	return arm.global_transform*Vector3(0,-0.55,0)
## 회의실: 계약서에 싸인하고 고양이 사장님과 악수한다 (대표님 2026-12-27)
func meet_clip():
	eye.environment = null
	var room := Node3D.new(); root.add_child(room)
	room.position = Vector3(0,400,0)
	prop("meeting",room)
	var top := 0.62
	if room.get_child(0).get_child_count() == 0:   # 세트가 오기 전 자리 재기용
		shop.block(room,Vector3(0,0.31,-0.3),Vector3(2.2,0.62,1.3),"7a4a2c")
		shop.block(room,Vector3(0,-0.05,0),Vector3(16,0.1,9),"d9b98a")
		shop.block(room,Vector3(0,3.5,-3.5),Vector3(16,7,0.1),"f6e8cf")
	for i in 2:
		var cat := pet("cat",room)
		var who := pet(["manager_flamingo","manager_gazelle"][i],room)
		cat.rotation.y = PI/2-0.5; who.rotation.y = -PI/2+0.4   # 얼굴이 보이게 카메라 쪽으로 조금 돌린다
		var papers := []
		var pens := []
		for k in 2:
			var paper := prop("contract",room)
			paper.position = Vector3([-0.62,0.62][k],top+0.005,[-0.1,-0.5][k]); paper.rotation.y = [PI/2,-PI/2][k]
			papers.append(paper); pens.append(prop("pen",room))
		cat.position = Vector3(-1.8,0,-0.65); who.position = Vector3(1.8,0,0.15)
		cat.get_node("Walk").advance(0,1/60.0); who.get_node("Walk").advance(0,1/60.0)
		mark("싸인")
		await roll(2.3,func(u):
			var t: float = u*2.3
			for k in 2:
				var a: Node3D = [cat,who][k]
				var w := sin(t*13.0+k*1.7)
				a.get_node("Walk").torso.rotation.x = 0.10+0.015*sin(t*6.5+k)
				var hand := reach(a,-0.42+0.03*w,[0.5,-0.4][k],1.45)
				var tip: Vector3 = papers[k].global_position+Vector3([-0.05,0.05][k],0.02,0.12*sin(t*2.4+k)+0.05*w)
				pens[k].global_position = tip
				var y := (hand+Vector3(0,0.25,0)-tip).normalized()
				var x := y.cross(Vector3.BACK).normalized()
				pens[k].global_basis = Basis(x,y,x.cross(y))
			aim(room.position+Vector3(0,1.0,0),lerpf(6.2,5.5,soft(u)),0,17,14))
		for k in 2: pens[k].position = Vector3([-0.35,0.35][k],top+0.07,0.2); pens[k].rotation = Vector3(PI/2,0.5,0)
		cat.position = Vector3(-1.06,0,1.2); who.position = Vector3(1.1,0,1.95)
		mark("악수")
		await roll(2.4,func(u):
			var t: float = u*2.4
			var meet := soft(minf(t/0.45,1))
			var shake := sin(maxf(t-0.5,0)*11.0)*0.13*(1.0-smoothstep(1.7,2.2,t))
			for k in 2:
				var a: Node3D = [cat,who][k]
				a.get_node("Walk").torso.rotation.x = 0.06*meet+0.02*sin(t*11.0)
				reach(a,lerpf(-1.2,0.0,meet)+shake,[0.5,-0.4][k],lerpf(1.1,1.92,meet))
			aim(room.position+Vector3(0,1.15,1.5),lerpf(5.6,5.0,soft(u)),0,12,14))
		cat.free(); who.free()
		for o in papers+pens: o.free()

func truck_clip():
	var v = shop.delivery
	v.prep_time = 0.0
	for it in sim.ITEMS.slice(0,9):
		sim.pending[it.id] = {"amount":10,"remaining":10,"time":5.0,"free":false}
	sim._refresh_ui(); shop.sim.order_panel.hide(); sim.order_dim.hide()
	v.enqueue()
	Engine.time_scale = 1.25
	await frames(3)
	mark("차")
	var at := [Vector3(0,1,19)]
	var follow := func(size: float, sharp: float):
		var p: Vector3 = v.driver.global_position
		at[0] = at[0].lerp(Vector3(clampf(p.x,-14,22),1.0,p.z),sharp)
		aim(at[0],size)
	await roll(3.8,func(u): follow.call(lerpf(38,22,soft(u)),0.03))
	mark("문")
	await roll(8.0,func(u): follow.call(lerpf(22,14.5,soft(u)),0.045))
	Engine.time_scale = 1.0
