extends Control

const FLOORS = ["식품관","생활·취미관","패션·명품관"]
const NAMES = ["딸기 제과점","숲속 커피","파도 초밥","달빛 쇼콜라","도토리 서점","곰돌이 완구","봄날 꽃집","별빛 오디오","리본 부티크","라일락 향수","루비 가방","오로라 보석","소풍 도시락","모닝 샌드","종이 정원","잉크 공방","레인 부티크","실크 헤어"]
const GOODS = ["딸기 케이크","카페라테","초밥 도시락","초콜릿 케이크","소설 세트","곰 인형","꽃다발","스피커","파란 원피스","꽃향기 향수","가죽 가방","다이아 반지","도시락","샌드위치","노트","볼펜","우산","샴푸"]
const COLORS = ["#d45562","#338477","#366eab","#854358","#547aa3","#c87a35","#508754","#655391","#4262a0","#b05c99","#ad4541","#25677c","#598657","#bf723c","#5879aa","#607156","#77519b","#b35564"]
const COST = [0,0,6,10,0,0,10,14,0,12,18,25,0,5,0,8,0,16]
const PRICE = [4500,3800,9500,12000,15000,18000,24000,42000,49000,62000,85000,120000,6500,5200,3500,8000,19000,29000]
const PETS = ["cat","dog","rabbit","penguin","chick","bear","gcat","turtle"]
const EDGE = "#492637"
var game
var level := 0
var clock := 0.0
var images := {}
var sales := {}

var focus_pet = null
var opening := {}
var gate := Button.new()

func setup(g):
	game = g
	build_walkways()
	clip_contents = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_top = g.scene_top
	offset_bottom = 0
	hide()
	g.ui_root.add_child(gate)
	gate.text = "백화점"
	gate.position = Vector2(276,g.scene_top+4)
	gate.size = Vector2(80,32)
	gate.pressed.connect(enter)
	gate.hide()
	for i in 12:
		images[i] = load("res://art_hd/mall/item%d.png" % i)
	for i in 6: images[12+i] = load("res://art_hd/items32/"+NEW_ART[i]+".png")
	for pet in PETS + ["fox"]:
		for dir in ["side","front","back"]:
			for f in 2:
				var key = "%s_%s%d" % [pet,dir,f]
				images[key] = load("res://art_hd/mall/"+key+".png" if pet=="fox" else "res://art_hd/anim/%s_%s_w%d.png" % [pet,dir,f])

func enter():
	if game.tenants.is_empty():
		game._toggle_sheet("upgrade")
		return
	game._close_sheet()
	game.market_bar.hide()
	game.hide()
	show()
	gate.hide()
	queue_redraw()

func _process(_delta):
	gate.visible = not visible and game.stage == 3 and game.phase == "open" and not game.sheet.visible
	if visible:
		if focus_pet != null:
			if not people.has(focus_pet) or focus_pet.i/6!=level:
				focus_pet = null
			else:
				pan = pan.lerp((Vector2(300,526)-focus_pet.p)*factor(),minf(1,_delta*8))
		queue_redraw()

var people := []
var spawn := {}
var zoom := 1.0
var pan := Vector2.ZERO
var down := Vector2.ZERO
var dragging := false
var moved := false
var fingers := {}
var pinch := 0.0

const LOTS = [
	[Vector2(19,38),Vector2(210,14),Vector2(401,38),Vector2(19,336),Vector2(396,531),Vector2(34,639)],
	[Vector2(48,16),Vector2(368,56),Vector2(400,353),Vector2(19,420),Vector2(55,661),Vector2(369,633)],
	[Vector2(21,72),Vector2(392,19),Vector2(19,353),Vector2(401,343),Vector2(58,633),Vector2(365,658)]
]
const HUB = [Vector2(316,367),Vector2(286,345),Vector2(300,404)]
const RADIUS = [Vector2i(104,133),Vector2i(92,116),Vector2i(90,127)]
# Left and right galleries connect independently to the atrium or main aisle.
const GALLERIES = [
	[Rect2i(12,245,576,58),Rect2i(316,451,272,58),Rect2i(12,549,288,58)],
	[Rect2i(286,264,302,58),Rect2i(12,351,274,52),Rect2i(12,609,288,39),Rect2i(300,551,288,58)],
	[Rect2i(12,266,576,58),Rect2i(12,555,576,58)]
]
const WINDOWS = [Vector2(442,312),Vector2(17,215),Vector2(230,12)]
const SEAT = [Vector2(499,401),Vector2(102,314),Vector2(300,123)]
var maps := []
var visitors := []
var leisure_at := 0.0

func origin(i:int) -> Vector2:
	return LOTS[i/6][i%6]

func build_walkways():
	for floor_id in 3:
		var grid := AStarGrid2D.new()
		grid.region = Rect2i(0,0,61,103)
		grid.cell_size = Vector2(10,10)
		grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		grid.update()
		for y in 103:
			for x in 61:
				var p := Vector2(x*10,y*10)
				var blocked := x<2 or x>58 or y<2 or p.distance_to(HUB[floor_id])<72
				for o in LOTS[floor_id]:
					if Rect2(o-Vector2(10,6),Vector2(200,178)).has_point(p): blocked = true
				if Rect2(SEAT[floor_id]-Vector2(43,24),Vector2(86,27)).has_point(p): blocked=true
				if Rect2(WINDOWS[floor_id]-Vector2(9,4),Vector2(158,82)).has_point(p): blocked=true
				if y>=90 and (x<24 or x>36): blocked=true
				grid.set_point_solid(Vector2i(x,y),blocked)
		maps.append(grid)

func follow(actor,pt:Vector2,goal:Vector2,f:int) -> Vector2:
	if actor.get("goal") != goal:
		actor.goal = goal
		var grid:AStarGrid2D = maps[f]
		actor.route = grid.get_point_path(Vector2i((pt/10).round()),Vector2i((goal/10).round()))
		actor.node = 1
	while actor.node<actor.route.size() and pt.distance_to(actor.route[actor.node])<1:
		actor.node += 1
	return actor.route[actor.node] if actor.node<actor.route.size() else goal

func leisure(delta):
	if clock>=leisure_at:
		leisure_at = clock+4.3
		for f in 3:
			var stop:Vector2 = SEAT[f]+Vector2(0,12)
			var pose := "front"
			var empty := []
			for j in range(f*6,f*6+6):
				if not game.tenants.has(str(j)): empty.append(j)
			if not empty.is_empty() and randf()<0.55:
				stop = origin(empty.pick_random())+Vector2(90,185)
				pose = "back"
			elif randf()<0.5:
				stop = HUB[f]+Vector2(0,97)
				pose = "back"
			visitors.append({"floor":f,"p":Vector2(290,899),"pet":PETS.pick_random(),"stop":stop,"pose":pose,"wait":0.0,"face":"back","flip":false,"leaving":false})
	for a in visitors.duplicate():
		if a.wait>0:
			a.wait-=delta
			continue
		var dest:Vector2 = Vector2(310,900) if a.leaving else a.stop
		var target := follow(a,a.p,dest,a.floor)
		var diff:Vector2 = target-a.p
		a.face = "side" if absf(diff.x)>absf(diff.y) else ("front" if diff.y>0 else "back")
		a.flip = diff.x<0
		a.p = a.p.move_toward(target,delta*57)
		if a.p==dest:
			if a.leaving: visitors.erase(a)
			else:
				a.face=a.pose
				a.wait=randf_range(2,4)
				a.leaving=true

func arrive(i:int):
	var o := origin(i)
	var lane := randf_range(282,298)
	var aisle := o.y+185
	var browse := o+Vector2(randi_range(34,84),149)
	var path := route(o,aisle,browse,lane)
	if i>=6: path[-1] = Vector2(457,890)
	people.append({"i":i,"pet":PETS.pick_random(),"p":Vector2(lane,1018) if i<6 else Vector2(133,890),"path":path,"step":0,"wait":0.0,"speed":randf_range(53,71),"face":"back","flip":false,"paid":false,"bag":false})

func route(o,aisle,browse,lane) -> Array:
	return [Vector2(o.x+70,aisle),o+Vector2(70,177),o+Vector2(70,173),Vector2(browse.x,o.y+173),browse,o+Vector2(133,149),o+Vector2(133,178),o+Vector2(106,178),Vector2(o.x+106,aisle),Vector2(315,873),Vector2(315,1020)]

func checkout(c):
	var i:int = c.i
	var amount:int = PRICE[brand(i)]
	game.money += amount
	game.ds.sales += amount
	game.ds.served += 1
	game.totals.served += 1
	game.best_day = maxi(game.best_day,game.ds.sales)
	game._loyalty({"kind":c.pet,"look":"mall_"+c.pet,"wait":0})
	game.ds["mall"] = int(game.ds.get("mall",0))+amount
	game.totals.sales += amount
	game.tenants[str(i)] = int(game.tenants[str(i)])+1
	sales[i] = clock
	c.paid = true
	c.bag = true
	if visible and level == i/6: game.play("coin")

func tick(delta):
	if game.tenants.is_empty(): return
	clock += delta
	inspect_floor(delta)
	leisure(delta)
	for k in game.tenants:
		var i := int(k)
		if clock >= float(spawn.get(i,i%4*1.7)):
			arrive(i)
			spawn[i] = clock + randf_range(9,14)
	for c in people.duplicate():
		if c.wait > 0:
			c.wait -= delta
			if c.wait <= 0 and c.step == 6: checkout(c)
			continue
		var goal:Vector2 = c.path[c.step]
		var target := follow(c,c.p,goal,c.i/6) if c.step in [0,9,10] else goal
		var diff:Vector2 = target-c.p
		c.face = "side" if absf(diff.x)>absf(diff.y) else ("front" if diff.y>0 else "back")
		c.flip = diff.x < 0
		c.p = c.p.move_toward(target,c.speed*delta)
		if c.p == goal:
			c.step += 1
			if c.step == 5 or c.step == 6:
				c.face = "back"
				c.wait = randf_range(1.3,2.5) if c.step==5 else 1.1
			var other := int(c.i) ^ 1
			if c.step == 9 and not c.has("second") and game.tenants.has(str(other)) and randf()<0.4:
				c.second = true
				c.i = other
				c.paid = false
				var o := origin(other)
				c.path = route(o,o.y+185,o+Vector2(55,149),c.p.x)
				if other>=6: c.path[-1] = Vector2(457,890)
				c.step = 0
			if c.step == c.path.size(): people.erase(c)

func factor() -> float:
	return minf(size.x/600.0,(size.y-104)/1020.0)*zoom

func center_map() -> Vector2:
	return Vector2(size.x/2,size.y/2+12)

func clamp_view():
	var limit := (Vector2(600,1020)*factor()-Vector2(size.x,size.y-104)).max(Vector2.ZERO)*0.5
	pan = pan.clamp(-limit,limit)

func magnify(amount:float, focus:Vector2):
	focus_pet = null
	var old := zoom
	zoom = clampf(zoom*amount,1,2.8)
	pan = focus-center_map()-(focus-center_map()-pan)*zoom/old
	clamp_view()

func _gui_input(event):
	if event is InputEventScreenTouch:
		if event.pressed: fingers[event.index] = event.position
		else: fingers.erase(event.index)
		if fingers.size()>=2:
			dragging = false
			pinch = fingers.values()[0].distance_to(fingers.values()[1])
		return
	if event is InputEventScreenDrag and fingers.size()>=2:
		fingers[event.index] = event.position
		var pts := fingers.values()
		var dist:float = pts[0].distance_to(pts[1])
		if pinch>0: magnify(dist/pinch,(pts[0]+pts[1])*0.5)
		pinch = dist
		return
	if event is InputEventMouseMotion and dragging:
		if down.distance_to(event.position)>5: moved = true
		if moved:
			focus_pet = null
			pan += event.relative
			clamp_view()
		return
	if not event is InputEventMouseButton: return
	var p:Vector2 = event.position
	if event.pressed and event.button_index in [4,5]:
		magnify(1.18 if event.button_index==4 else 1/1.18,p)
		return
	if event.button_index!=1: return
	if event.pressed:
		down = p
		dragging = true
		moved = false
		return
	if not dragging: return
	dragging = false
	if moved: return
	focus_pet = null
	if p.y<30 and p.x>274: game._club()
	elif p.y>=30 and p.y<64:
		level = clampi(int(p.x/120),0,2)
		pan = Vector2.ZERO
		game.play("click")
	elif p.y>size.y-40:
		if p.x>313: magnify(1.3,center_map())
		elif p.x>270: magnify(1/1.3,center_map())
		elif p.x>210:
			zoom = 1
			pan = Vector2.ZERO
	elif p.y>=64:
		var at := (p-center_map()-pan)/factor()+Vector2(300,510)
		if at.y>=895 and at.y<=1020 and (at.x<235 or at.x>365):
			transport_menu(at.x<235)
			return
		for c in people:
			if c.i/6==level and at.distance_to(c.p-Vector2(0,15))<21:
				focus_pet = c
				zoom = maxf(zoom,1.9)
				game.play("click")
				return
		for i in range(level*6,level*6+6):
			if Rect2(origin(i),Vector2(180,188)).has_point(at): details(i)
	accept_event()

var brands := {}
var declined := {}
var tour := {}
const POOLS = [[0,1,2,3,12,13],[4,5,6,7,14,15],[8,9,10,11,16,17]]
const NEW_ART = ["lunchbox","sandwich","note","pen","umbrella","shampoo"]

func brand(slot:int) -> int:
	return int(brands.get(str(slot),POOLS[slot/6][slot%6]))

func details(slot:int):
	var key := str(slot)
	if game.tenants.has(key):
		var b := brand(slot)
		var n := int(game.tenants[key])
		game._popup(NAMES[b],[[GOODS[b],game.fmt(PRICE[b])+"원"],["누적 판매","%d건" % n],["누적 매출",game.fmt(n*PRICE[b])+"원"]],[["닫기",game._noop]])
		return
	if not tour.is_empty():
		game._toast("지금은 "+NAMES[tour.b]+" 담당자가 방문 중이에요")
		return
	var choices := []
	for b in POOLS[slot/6]:
		if taken(b): continue
		var grade := ["일반","인기","명품"][tier(b)] as String
		choices.append([grade+"  ·  "+NAMES[b],invite.bind(slot,b)])
	choices.append(["닫기",game._noop])
	game._popup("%d층 %d호 · 입점 제안" % [slot/6+1,slot%6+1],["브랜드를 고르면 담당자가 방문해요."],choices)

func tier(b:int) -> int:
	return 0 if COST[b]==0 else (1 if COST[b]<15 else 2)

func taken(b:int) -> bool:
	for k in game.tenants:
		if brand(int(k))==b: return true
	return false

func invite(slot:int,b:int):
	if game.tenants.has(str(slot)) or taken(b) or not tour.is_empty() or not b in POOLS[slot/6]: return
	if int(declined.get(str(b),-1))==game.day:
		game._toast("다음 달에 다시 제안해 주세요")
		return
	var o := origin(slot)
	var y := o.y+185
	var x := o.x+90
	focus_pet = null
	tour = {"slot":slot,"b":b,"pos":Vector2(300,898),"points":[Vector2(300,832),Vector2(x-10,y),Vector2(x,y),Vector2(x,o.y+132)],"step":0,"wait":0.0,"face":"back"}
	zoom = 1.0
	pan = Vector2.ZERO
	game.play("bell")

func inspect_floor(delta):
	if tour.is_empty(): return
	if tour.wait>0:
		tour.wait -= delta
		return
	if tour.step<4:
		var goal:Vector2 = tour.points[tour.step]
		var target := follow(tour,tour.pos,goal,tour.slot/6) if tour.step<3 else goal
		tour.face = "back" if target.x==tour.pos.x else "side"
		tour.pos = tour.pos.move_toward(target,132*delta)
		if visible and level==int(tour.slot)/6 and not dragging and fingers.is_empty():
			pan.y = (510-tour.pos.y)*factor()
		if tour.pos==goal:
			tour.step += 1
			tour.wait = 1.1
		return
	if not visible or level!=int(tour.slot)/6 or is_instance_valid(game.popup_dim): return
	var slot:int = tour.slot
	var b:int = tour.b
	tour = {}
	var grade := tier(b)
	var traffic := 0
	for c in people:
		if int(c.i)/6==slot/6: traffic+=1
	var reason := ""
	if traffic < [0,2,4][grade]: reason="아직 이 층에 손님이 적네요."
	elif int(game.ds.get("mall",0)) < [0,10000,50000][grade]: reason="이번 달 백화점 매출이 아쉬워요."
	elif game.rep_avg() < [0.0,3.5,4.2][grade]: reason="평판이 조금 더 오르면 좋겠어요."
	var rows := [["층 방문객","%d명" % traffic],["이번 달 매출",game.fmt(game.ds.get("mall",0))+"원"],["평판","%.1f점" % game.rep_avg()]]
	if reason=="":
		sign_brand(slot,b,0)
		rows.push_front("여기라면 잘될 것 같아요. 입점할게요!")
		game._popup(NAMES[b]+" · 입점 완료",rows,[["환영해요!",game._noop]])
	else:
		declined[str(b)] = game.day
		game._save_game()
		rows.push_front(reason)
		rows.append(["설득 비용","다이아 %d개 / 보유 %d개" % [COST[b],game.gems]])
		var buttons := [["다음 달에",game._noop]]
		if game.gems>=COST[b]: buttons.append(["설득하기",sign_brand.bind(slot,b,COST[b])])
		else: rows.append("다이아가 부족해요.")
		game._popup(NAMES[b]+" · 입점 보류",rows,buttons)

func sign_brand(slot:int,b:int,cost:int):
	if game.tenants.has(str(slot)) or taken(b) or game.gems<cost: return
	game.gems -= cost
	brands[str(slot)] = b
	game.tenants[str(slot)] = 0
	opening[slot] = clock
	game.play("unlock")
	game._refresh_all()
	game._save_game()

func rect(x,y,w,h,col):
	draw_rect(Rect2(int(x),int(y),w,h),Color(col))

func label(s,x,y,w,col="#fff6da",sz=16):
	draw_string(game.font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_CENTER,w,sz,Color(col))

func animal(pet,dir,x,y,f,flip=false):
	var tex = images["%s_%s%d" % [pet,dir,f]]
	var w = tex.get_width()
	draw_texture_rect(tex,Rect2(round(x-w*0.5),int(y)-tex.get_height(),-w if flip else w,tex.get_height()),false)

func plant(x,y):
	rect(x-9,y-13,18,14,EDGE)
	rect(x-7,y-12,14,11,"#c57245")
	rect(x-9,y-14,18,4,"#ffb675")
	for j in [-8,0,8]:
		var h := 7 if j==0 else 0
		rect(x+j-6,y-23-h,12,11,"#235744")
		rect(x+j-5,y-25-h,9,10,"#489456")
		rect(x+j-4,y-24-h,5,4,"#9dc958")

func disk(x,y,w,h,col):
	for j in range(-h,h+1):
		var span := roundi(w*sqrt(maxf(0,1.0-float(j*j)/(h*h))))
		rect(x-span,y+j,span*2+1,1,col)

func star(x,y,r,col):
	for j in range(-r,r+1):
		var t := roundi(r*pow(1.0-absf(float(j)/r),3))
		rect(x-t,y+j,2*t+1,1,col)

func garden(x:int,y:int,pink=false):
	disk(x,y,19,6,"#54333344")
	rect(x-12,y-17,24,17,"#754441")
	rect(x-10,y-15,20,13,"#d98956")
	rect(x-8,y-14,4,10,"#ffc885")
	rect(x-14,y-20,28,6,"#fff1b1")
	rect(x-3,y-42,6,23,"#724036")
	for j in 7:
		var a := TAU*j/7.0
		var u := x+roundi(10*cos(a))
		var v := y-39+roundi(10*sin(a))
		disk(u,v,11,11,"#a74962" if pink else "#245950")
		disk(u,v-3,10,9,"#eb7890" if pink else "#4c9361")
		disk(u-2,v-6,7,5,"#ffafaa" if pink else "#89bf68")
		star(u-3,v-7,3,"#fff3b9")

func bench(x,y):
	rect(x-3,y+8,64,18,"#68263333")
	for u in [x+3,x+49]: rect(u,y+8,6,18,EDGE)
	rect(x,y,58,21,EDGE)
	for j in [2,7,14]:
		rect(x+2,y+j,54,4,"#ad5943")
		rect(x+2,y+j,54,2,"#f2ac67")
	for u in [x,x+54]: rect(u,y+8,4,9,"#ffdb83")

func arcade(x:int,y:int):
	rect(x,y,140,62,"#4d2c40")
	rect(x+4,y+4,132,53,"#bc754a")
	for j in 3:
		var u := x+8+j*42
		rect(u,y+8,40,46,"#693952")
		rect(u+3,y+11,34,40,"#82bfd3")
		rect(u+3,y+34,34,17,"#b8e6ec")
		for k in 19: rect(u+5+k,y+31-k,5,8,"#e5ffff")
		rect(u+19,y+10,3,41,"#fff0b8")
		rect(u+3,y+25,34,3,"#fff0b8")
	rect(x,y+54,140,4,"#ffe6a6")

func lounge():
	var p:Vector2 = SEAT[level]
	var x := int(p.x)
	var y := int(p.y)
	disk(x,y,69,30,"#ae7e6c")
	disk(x,y-3,66,29,"#fff1bf")
	disk(x,y-3,61,26,"#527763" if level==1 else "#924054")
	arcade(int(WINDOWS[level].x),int(WINDOWS[level].y))
	bench(x-29,y-19)
	for u in [x-52,x+52]: garden(u,y+6,level==1)
	transit()

func ride(f:int):
	level = f
	focus_pet = null
	pan = Vector2(0,-510*factor())
	clamp_view()
	game.play("click")
	game._toast("%d층 · %s" % [level+1,FLOORS[level]])

func transport_menu(lift:bool):
	if not lift and level!=1:
		ride(1)
		return
	var choices := []
	for f in [2,1,0]:
		if f!=level:
			choices.append(["%d층  ·  %s" % [f+1,FLOORS[f]],ride.bind(f)])
	choices.append(["닫기",game._noop])
	game._popup("엘리베이터" if lift else "에스컬레이터",["현재 %d층 · %s" % [level+1,FLOORS[level]]],choices)

func transit():
	var brass := "#f3bf67"
	var dark := "#37293c"
	for x in [24,374]:
		rect(x,902,202,112,EDGE)
		rect(x+3,905,196,106,brass)
		rect(x+6,908,190,100,"#775064")
		for k in 9: rect(x+8+k*21,910,2,96,"#956574")
	rect(64,913,122,90,dark)
	rect(68,917,114,86,brass)
	rect(74,922,102,80,dark)
	var gap := int(clampf(1.6+cos(clock*1.9)*2.5,0,1)*32)
	if gap>22: animal("bear","front",125,997,0)
	for side in [-1,1]:
		var x := 76 if side<0 else 126+gap
		rect(x,924,48-gap,75,"#91a6bb")
		rect(x+2,925,6,73,"#e0f1f5")
		rect(x+10,925,4,73,"#c0d9e5")
		rect(x,986,48-gap,9,"#66748c")
	rect(90,905,70,21,dark)
	label("%dF" % (level+1),90,922,70,"#fff3ab",20)
	rect(187,946,17,32,dark)
	for j in 2: rect(191,951+j*13,9,8,"#76f6c4" if j==0 else brass)
	plant(45,997)
	rect(63,1000,124,5,brass)
	for j in 2:
		var up := level==0 or (level==1 and j==0)
		var x := 386+j*93
		for k in 65:
			var y := 993-k
			var u := x+k/2
			rect(u,y,54,1,dark)
			rect(u+3,y,48,1,"#cae4ea")
			var t := (k+int(clock*24)*(-1 if up else 1)+999999)%9
			rect(u+8,y,38,1,brass if t==0 else ("#4e586e" if t<5 else "#869aad"))
		var step := int(clock*17+j*32)%65
		if not up: step=64-step
		animal("rabbit" if j==0 else "penguin","back" if up else "front",x+27+step/2,994-step,0)
		rect(x,994,55,16,dark)
		for k in 6:
			rect(x+26-2*k,996+(k if up else 5-k)*2,4+4*k,2,"#84ffd4" if up else "#ffcc70")

func plaza():
	var rug := ["#b83a51","#29796c","#503678"][level] as String
	var gold := "#e7ad52"
	rect(0,0,600,1020,"#cfae92")
	for y in range(0,1020,30):
		for x in range(0,600,30):
			var tile = [["#fff0dc","#f8dfc1"],["#fff5d9","#eedcbc"],["#eee6f4","#fbf6f1"]][level]
			rect(x,y,29,29,tile[int((x+y)%60==0)])
			rect(x,y,29,1,"#fffdf6")
			rect(x-2,y-2,4,4,"#b68569")
	for x in [0,588]:
		rect(x,0,12,1020,EDGE)
		rect(x+3,0,6,1020,gold)
	var hub:Vector2 = HUB[level]
	var radius:Vector2i = RADIUS[level]
	for j in [0,3,8,10]:
		var ink = gold if j==0 or j==8 else rug
		rect(258+j,372,84-j*2,648,ink)
		for lane:Rect2i in GALLERIES[level]:
			rect(lane.position.x,lane.position.y+j,lane.size.x,lane.size.y-j*2,ink)
		disk(hub.x,hub.y,radius.x-j,radius.y-j,ink)
	for y in range(525,987,39): star(300,y,10,"#ffdf95")
	for lane:Rect2i in GALLERIES[level]:
		for x in range(lane.position.x+18,lane.end.x,39):
			var y := lane.get_center().y
			if abs(x-300)>44 and Vector2(x,y).distance_to(hub)>137:
				star(x,y,6,"#fff0a3")
	lounge()
	for j in 6:
		rect(219+j*2,980+j*7,162-j*4,7,"#a56c56")
		rect(219+j*2,980+j*7,162-j*4,3,"#ffebc9")
	rect(254,972,92,48,rug)
	label("ENTRANCE" if level==0 else "LOBBY",254,1002,92,"#ffe6b1",14)
	var pivot:Vector2 = center_map()+pan+(HUB[level]-Vector2(300,510))*factor()
	draw_set_transform(pivot-Vector2(270,360)*factor(),0,Vector2.ONE*factor())
	for j in 24:
		var a := TAU*j/24
		star(270+roundi((radius.x-16)*cos(a)),360+roundi((radius.y-24)*sin(a)),5,"#ffdf94")
	for j in 4: disk(270,360,66-j*3,66-j*3,[gold,EDGE,gold,"#ffe6bd"][j])
	disk(272,391,57,21,"#7c464744")
	if level==0:
		for j in 5:
			disk(270,385-j*3,51-j*2,23-j,["#633744","#bc7861","#ffe6ad","#438795","#70d9e4"][j])
		for j in 12:
			var a := TAU*j/12
			star(270+roundi(36*cos(a)),373+roundi(13*sin(a)),2+int(clock*4+j)%3,"#e4ffff")
		for side in [-1,1]:
			for t in range(35):
				var y := 331-1.9*t+0.090*t*t
				rect(269+side*t,y,3,5,"#4daecb")
				if (int(clock*24)-t)%6<3: rect(269+side*t,y,2,3,"#eeffff")
		rect(263,332,14,43,"#bc7852")
		rect(266,332,6,43,"#fff2bf")
		for j in 3: disk(270,342-j*4,24,9,["#a35c47","#ffd990","#6adef4"][j])
		star(270,315,15,"#e18a39")
		star(270,313,11,"#fff287")
	elif level==1:
		for x in [245,295,270]: garden(x,385 if x!=270 else 353,true)
		bench(241,382)
		for j in 14: rect(227+(j*31)%87,300+int(clock*20+j*47)%95,4,3,"#f8909a")
	else:
		for j in 5: disk(270,389-j*4,44-j*3,14,[EDGE,gold,EDGE,gold,rug][j])
		for j in 50:
			var w := mini(16+j,50-j)
			rect(270-w,318+j,2*w+1,1,"#387be4")
			rect(270-w,318+j,w,1,"#62e0ed")
			rect(270-w/2,318+j,w/2,1,"#cbffff")
		for j in 6: star(232+j*15,311+(j*19)%48,3+int(clock*4+j)%6,"#ffffff")

func _draw():
	rect(0,0,360,size.y,"#4b3240")
	clamp_view()
	var s := factor()
	var start := center_map()+pan-Vector2(300,510)*s
	draw_set_transform(start,0,Vector2.ONE*s)
	plaza()
	for i in range(level*6,level*6+6):
		draw_set_transform(start+origin(i)*s,0,Vector2.ONE*s)
		shop(i)
	draw_set_transform(Vector2.ZERO)
	for i in range(level*6,level*6+6):
		var at := (start+origin(i)*s).round()
		var live: bool = game.tenants.has(str(i))
		var name_text := str(NAMES[brand(i)]) if live else "공실 %02d" % (i%6+1)
		var fs := 12 if s<0.86 else 16
		var mid := at.x+90*s
		var baseline := at.y+(14 if live else 17)*s+fs*0.37
		label(name_text,round(mid)-60,round(baseline),120,"#fff9dd",fs)
		if not live: label("+ 입점 제안",round(mid)-55,round(at.y+139*s+fs*0.37),110,"#fff6dd",fs)
		var age := clock-float(opening.get(i,-10))
		if age<2:
			for j in 48:
				var a := Vector2(mid+sin(j*9.3)*age*63,at.y+115*s-110*age+age*age*73+j%13)
				rect(a.x,a.y,3,4,["#ff606a","#fff0aa","#7bfddd","#ffa623"][j%4])
	draw_set_transform(start,0,Vector2.ONE*s)
	var crowd := people.filter(func(c): return c.i/6==level)
	crowd.append_array(visitors.filter(func(c): return c.floor==level))
	crowd.sort_custom(func(a,b): return a.p.y<b.p.y)
	for c in crowd:
		var p:Vector2 = c.p
		if is_same(c,focus_pet):
			disk(p.x,p.y,16,6,"#ffba46")
			disk(p.x,p.y,13,4,"#fff6ae")
		rect(p.x-10,p.y-3,20,4,"#582c3244")
		animal(c.pet,c.face,p.x,p.y,0 if c.wait>0 else int(clock*6)%2,c.flip)
		if c.has("pose"):
			if c.wait>0:
				var h := p.y-45+sin(clock*4)*2
				rect(p.x-5,h,4,4,"#dd3a55")
				rect(p.x+1,h,4,4,"#dd3a55")
				rect(p.x-3,h+3,6,3,"#dd3a55")
				rect(p.x-1,h+6,2,2,"#dd3a55")
			continue
		if c.bag:
			rect(p.x+8,p.y-14,7,7,EDGE)
			rect(p.x+10,p.y-13,3,4,"#ffe9b4")
			rect(p.x+5,p.y-10,13,11,EDGE)
			rect(p.x+6,p.y-9,11,9,"#ffbc56")
			rect(p.x+9,p.y-7,5,3,"#fff6db")
		if c.wait>0 and c.step==5:
			rect(p.x-12,p.y-60,25,24,EDGE)
			rect(p.x-11,p.y-59,23,22,"#fff9e6")
			rect(p.x-2,p.y-37,5,4,"#fff9e6")
			draw_texture_rect(images[brand(c.i)],Rect2(p.x-8,p.y-56,16,16),false)
	if not tour.is_empty() and int(tour.slot)/6==level:
		var p:Vector2 = tour.pos
		animal("bear",tour.face,p.x,p.y,int(clock*5)%2,p.x<270)
		rect(p.x-60,p.y-60,120,23,EDGE)
		label(["입구 확인","손님은 많을까?","상권 조사 중","자리 확인 중","검토 중"][tour.step],p.x-60,p.y-43,120)
	draw_set_transform(Vector2.ZERO)
	rect(0,0,360,64,"#392440")
	label("별빛 백화점",0,21,120,"#ffda82",18)
	label("입점 %d / 18" % game.tenants.size(),120,21,134)
	rect(275,3,81,24,"#725063")
	star(130,15,6,"#ffcd6b")
	star(260,15,6,"#ffcd6b")
	label("단골 수첩",270,21,90)
	for j in 3:
		rect(j*120,31,120,33,["#a34150","#237163","#614582"][j] if j==level else "#543751")
		rect(j*120,61,120,3,"#ffd776" if j==level else EDGE)
		label("%dF %s" % [j+1,FLOORS[j]],120*j,53,120)
	var y := size.y-40
	rect(0,y,360,40,"#392440")
	if focus_pet != null:
		var state := "쇼핑 중" if focus_pet.step<5 else ("귀가 중" if focus_pet.paid else "계산 중")
		label(NAMES[brand(focus_pet.i)]+" · "+state,0,y+26,210,"#ffdf82")
	else:
		label("매출  "+game.fmt(game.ds.get("mall",0))+"원",0,y+26,210,"#ffdf82")
	for j in 3:
		var x := [210,271,315][j] as int
		var w := 56 if j==0 else 40
		rect(x,y+4,w,32,"#795064")
		label(["전체","-","+"][j],x,y+26,w)

func shop(slot):
	var live = game.tenants.has(str(slot))
	var i := brand(slot)
	rect(-4,5,190,170,"#683c4144")
	rect(-3,-4,186,172,EDGE)
	rect(-1,-2,182,168,"#ffd798")
	if not live:
		rect(0,0,180,162,EDGE)
		var tint := ["#99445a","#267063","#564470"][level] as String
		rect(3,3,174,157,"#f4dfbd")
		rect(6,6,168,24,tint)
		var options := []
		for b in POOLS[level]:
			if not taken(b): options.append(b)
		for x in [7,63,119]:
			rect(x,32,54,92,"#855b49")
			rect(x+2,34,50,88,"#a2c1c9")
			rect(x+3,35,48,43,"#7896ab")
			for j in 43:
				rect(x+4+j,79-j,6,12,"#cde1e1")
				rect(x+4+j,97-j,3,4,"#d5e9e7")
			rect(x+22,32,2,18,EDGE)
			rect(x+16,46,15,6,"#e9ac4d")
			rect(x+19,52,9,4,"#fff4bd")
			if options.size()>0:
				var id = options[(slot+int((x-7)/56))%options.size()]
				rect(x+5,96,44,20,tint)
				rect(x+4,94,46,4,"#ffe2a2")
				draw_texture_rect(images[id],Rect2(x+11,60,32,32),false)
				star(x+7,66,3+int(clock*3+x)%4,"#fffae4")
		rect(4,120,172,6,tint)
		for j in 16:
			rect(6+j*10,127,10,33,"#dbbb9c" if j%2 else "#eacfad")
		for x in [20,160]: plant(x,149)
		rect(28,119,124,41,EDGE)
		rect(30,121,120,37,"#ffde94")
		rect(32,123,116,33,tint)

		return
	var color := Color(COLORS[i])
	rect(0,0,180,165,EDGE)
	rect(3,3,174,159,"#efd8b9")
	for y in range(28,161,13):
		for x in range(4,177,16):
			rect(x,y,15,12,["#ffebce","#e8c29d","#eadcf1"][level] if (x/16+y/13)%2 else ["#f8e3c4","#f5d6ac","#fff1f2"][level])
	rect(48,161,84,5,"#ffebce")
	rect(48,166,84,4,"#d29358")
	rect(55,155,70,23,color.darkened(.3))
	rect(57,157,66,19,"#ffe2a3")
	rect(58,158,64,17,color)
	for x in [64,90,116]: star(x,166,5,"#ffe6ab")
	for x in [14,166]: plant(x,165)
	rect(4,26,172,52,"#a66749")
	rect(6,27,168,47,"#ffda99")
	for x in range(8,170,8): rect(x,28,3,43,"#f1bc7b")
	for x in [9,119]:
		if i in [1,3,6,8,9,10,11] and (x==9 or i in [6,8,11]):
			if i==6:
				for j in 3:
					rect(x+4+j*15,60,12,13,EDGE)
					rect(x+5+j*15,61,10,10,"#db8256")
					draw_texture_rect(images[i],Rect2(x+j*15,39+(j%2)*4,22,24),false)
			elif i==8:
				rect(x,36,50,3,EDGE)
				for j in 2:
					rect(x+11+j*24,39,2,6,EDGE)
					draw_texture_rect(images[i],Rect2(x+j*24,42,26,28),false,Color.WHITE if j else Color("#ffc6da"))
			elif i==1:
				rect(x,34,50,38,EDGE)
				rect(x+2,36,46,34,"#304d44")
				label("CAFE",x,50,50,"#fff1bf",12)
				for j in 3: rect(x+8,54+j*4,32-j*4,1,"#c3cdb0")
			else:
				rect(x+2,33,47,45,"#53374c")
				rect(x+4,35,43,41,"#312a46")
				rect(x+9,66,33,6,"#d79f56")
				draw_texture(images[i],Vector2(x+10,35))
				for j in [7,40]:
					rect(x+j,46,5,1,"#fff6b7")
					rect(x+j+2,44,1,5,"#fff6b7")
			continue
		rect(x,33,52,43,EDGE)
		rect(x+2,35,48,39,"#89503c")
		for y in [37,55]:
			for k in 3:
				draw_texture_rect(images[i],Rect2(x+2+k*16,y,16,16),false)
			rect(x+1,y+15,50,3,"#edac69")
	rect(4,3,172,23,color)
	rect(4,3,172,2,color.lightened(.35))
	for x in [3,169]:
		rect(x,3,8,21,"#bf874c")
		rect(x+2,3,3,21,"#ffdc83")
	rect(4,24,172,2,color.darkened(.35))
	for x in range(4,175,11):
		rect(x,26,11,5, "#fff0cf" if (x/11)%2 else color.lightened(.25))
		rect(x+1,31,9,2, "#ffdfb6" if (x/11)%2 else color)

	for x in [16,159]:
		rect(x,11,5,5,"#ffd576")
		rect(x+2,9,1,9,"#fff6cb")
	for x in [6,169]: rect(x,33,4,45,EDGE)
	if live:
		animal("fox","front",90+roundi(sin(clock+i)*9),88,int(clock*3)%2)
		rect(26,81,128,38,EDGE)
		rect(28,83,124,33,color)
		rect(28,83,124,15,"#fff1c8")
		if i in [0,2,3,9,11]:
			rect(29,88,91,26,"#9bcdd6")
			rect(31,90,87,21,"#ebf6ef")
			for x in [33,54,75,96]:
				draw_texture_rect(images[i],Rect2(x,93,16,16),false)
				rect(x,91,7,1,"#ffffff")
			rect(122,100,29,13,color.darkened(.25))
		else:
			for x in range(32,150,20):
				rect(x,101,16,12,color.darkened(.23))
				rect(x+1,102,14,10,color.lightened(.12))
				rect(x+6,103,4,2,"#ffe7a1")
			for x in [34,56,78,100]:
				draw_texture_rect(images[i],Rect2(x,79,16,16),false)
		rect(125,78,21,17,EDGE)
		rect(127,80,17,12,"#efe2cb")
		rect(129,81,13,5,"#43616b")
		rect(132,82,7,2,"#94e3c0")
		if clock-float(sales.get(slot,-5))<1.6:
			rect(102,40,72,21,EDGE)
			label("+%d" % PRICE[i],102,56,72,"#ffde67")
