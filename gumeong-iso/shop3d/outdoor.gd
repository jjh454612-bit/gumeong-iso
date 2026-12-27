extends Node3D
## 바깥 물건 자유 배치 (대표님 2026-12-26: "밖에도 자유롭게 배치했으면. 딱 주변 몇 칸만").
## 가게 앞 벽을 따라 한 줄, 오른쪽 잔디 세 칸 반, 뒤쪽 두 칸 안에서 배치 화면에서 끌어 옮긴다.
## 우편함은 갈매기가 걸어오는 앞줄에서 좌우로만.
const PROPS := {   # 바닥에 차지하는 반 크기(가로, 세로), 높이
	"SandwichBoard":[Vector2(1.1,0.77),2.7], "Mailbox":[Vector2(0.86,0.9),3.4],
	"Flowerpot":[Vector2(1.0,1.0),2.6], "RightPot":[Vector2(0.9,0.9),2.3], "Flowerpot_001":[Vector2(0.95,0.95),2.4],
	"Streetlamp":[Vector2(0.6,0.6),8.1], "Streetlamp_001":[Vector2(0.6,0.6),8.1],
	"ParasolSet":[Vector2(2.9,2.6),5.8], "Platform":[Vector2(2.85,1.95),1.4]}
const SMALL := ["SandwichBoard","Flowerpot","RightPot","Flowerpot_001","Streetlamp","Streetlamp_001"]   # 앞줄에 놓을 수 있는 것
const SOLID := {"ParasolSet":Vector2(2.7,1.0),"Platform":Vector2(1.7,1.95)}   # 앉으러 갈 때 못 지나가는 부분
const STRIP := 11.87      # 앞줄 가운데 (손님은 이보다 찻길 쪽으로 다닌다)
const WIDE := 10.8        # 오른쪽 잔디 세 칸 반
const DEEP := 6.17        # 뒤쪽 두 칸
const STEP := 0.7
var spots := {}           # 이름 → Vector3(구역, x, z). 구역 0 앞줄, 1 오른쪽 잔디(가게 끝에서 잰 거리), 2 뒤쪽
var shop
var sim
var marker := MeshInstance3D.new()
var zones: Array[MeshInstance3D] = []

func setup(game) -> void:
	shop = game
	sim = game.sim
	for i in 4:
		var m: MeshInstance3D = marker if i==3 else MeshInstance3D.new()
		m.mesh = PlaneMesh.new()
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.albedo_color = Color(0.61,0.95,0.84,0.4)
		m.mesh.material = paint
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.hide()
		add_child(m)
		if i<3: zones.append(m)
	apply()

static func family(id: String) -> String:   # 화분 셋, 가로등 둘은 한 물건이다
	return "Flowerpot" if id in ["RightPot","Flowerpot_001"] else id.trim_suffix("_001")

func node(id: String) -> Node3D: return shop.post.mailbox if id=="Mailbox" else shop.get_node("Yard/"+id)
func at(id: String) -> Vector2:
	var p: Vector3 = node(id).global_position
	return Vector2(p.x,p.z)
const SEATS := ["Platform","ParasolSet"]
## 대형마트부터는 평상과 파라솔이 없다 (대표님 2026-12-27). 산 파라솔의 매력도는 그대로 남는다
func gone(id: String) -> bool: return id in SEATS and (sim.merchant.large_mart or sim.merchant.big_site())
## 대형마트 공사장이 평상 자리까지 덮는 동안 그 안에 있던 화분 같은 것도 안 보인다
func covered(id: String) -> bool:
	return gone(id) or (shop and id!="Mailbox" and PROPS.has(id) and sim.merchant.big_site() and sim.merchant.site().has_point(at(id)))
func shown(id: String) -> bool: return not covered(id) and (id in ["Mailbox","Platform"] or sim.decor.built.has(family(id)))

## 대형마트로 바뀌는 순간 앉아 있거나 앉으러 가던 손님은 집으로 돌려보낸다
func clear_seats() -> void:
	for cu in sim.customers:
		if not cu.has("seat"): continue
		cu.erase("seat")
		if cu.state=="rest":
			cu.state = "return_walk"
			cu.path = cu.backtrack
		else:
			cu.state = "away"
			cu.path = sim.street_route(cu,false)

func _dirt() -> Rect2:   # 넓히는 동안 가게 오른쪽 흙바닥
	var m = sim.merchant
	if m.remaining<=0 or m.adding_floor or m.stage()>=m.ROOMS.size()-1: return Rect2()
	var x: float = 10.8+m.extra(m.stage()).x
	return Rect2(x,-40,10.8+m.extra(m.stage()+1).x-x,50.8)

func _size() -> Vector2:   # 공사 중이면 다 지은 크기
	var m = sim.merchant
	return m.extra(m.stage()+int(m.remaining>0 and not m.adding_floor))
func _wall() -> float: return 0.35 if sim.merchant.stage()==0 and sim.merchant.remaining<=0 else 2.9   # 편의점부터는 외벽이 두껍다
func side() -> float: return 10.8+_size().x+_wall()
func rear() -> float: return -10.8-_size().y-_wall()

func area(zone: int) -> Rect2:
	match zone:
		0: return Rect2(-10.6,STRIP-1.05,side()+WIDE+10.6,2.1)
		1: return Rect2(side(),rear()-DEEP,WIDE,10.6-rear()+DEEP)
		_: return Rect2(-10.8,rear()-DEEP,side()+10.8,DEEP)

func box(id: String, p: Vector2) -> Rect2:
	var half: Vector2 = PROPS[id][0]
	return Rect2(p-half,half*2)

## 손가락이 가리키는 자리를 놓을 수 있는 구역 안으로 당긴다
func fit(id: String, p: Vector2) -> Vector3:
	var half: Vector2 = PROPS[id][0]
	if id=="Mailbox": return Vector3(1,clampf(p.x,side()+0.9,side()+WIDE-0.9),10.85+shop.yard_z)
	var best := Vector3(1,p.x,p.y)
	var near := INF
	for zone in ([0,1,2] if id in SMALL else [1,2]):
		var r := area(zone).grow_individual(-half.x,-half.y,-half.x,-half.y)
		var q := Vector2(clampf(p.x,r.position.x,r.end.x),STRIP if zone==0 else clampf(p.y,r.position.y,r.end.y))
		if zone==0: q.x = clampf(p.x,area(0).position.x+half.x,area(0).end.x-half.x)
		var d := q.distance_to(p)
		if d < near-0.001:
			near = d
			best = Vector3(zone,q.x,q.y)
	return best

func trouble(id: String, p: Vector2) -> String:
	var mine := box(id,p)
	if id!="Mailbox" and sim.merchant.big_site() and mine.intersects(sim.merchant.site()): return "공사 중이에요"
	if p.y>10.8 and id!="Mailbox" and absf(p.x-sim.door_x())<2.1+PROPS[id][0].x: return "문 앞은 비워 주세요"
	for other in PROPS:
		if other!=id and shown(other) and node(other).visible and mine.intersects(box(other,at(other))): return "다른 물건과 겹쳐요"
	for tree in shop.get_node("Yard").get_children():
		if tree.name.begins_with("Tree") and mine.grow(1.0).has_point(Vector2(tree.position.x,tree.position.z)): return "나무가 있어요"
	for f in sim.furniture:
		if f.kind=="freezer" and f.cell.y==sim.ROWS and mine.intersects(Rect2(f.model.position.x-1.6,10.8,3.2,2.6)): return "다른 물건과 겹쳐요"
	return ""

func put(id: String, spot: Vector3) -> void:
	node(id).global_position = Vector3(spot.y,node(id).global_position.y,spot.z)

func keep(id: String, spot: Vector3) -> void:
	spots[id] = _pack(spot)
	apply()

func _pack(s: Vector3) -> Vector3:
	if s.x==1: return Vector3(1,s.y-shop.yard_shift,s.z-shop.yard_z)
	return Vector3(2,s.y,s.z-rear()) if s.x==2 else s
func _unpack(s: Vector3) -> Vector3:
	if s.x==1: return Vector3(1,s.y+shop.yard_shift,s.z+shop.yard_z)
	return Vector3(2,s.y,s.z+rear()) if s.x==2 else s

## 저장된 자리에 세운다. 가게가 커져서 구역이 달라졌으면 가까운 자리로 당긴다
func apply() -> void:
	if not shop or not shop.post.mailbox: return
	for id in spots:
		var s := _unpack(spots[id])
		put(id,fit(id,Vector2(s.y,s.z)))
	for bush in shop.get_node("Yard").get_children():   # 물건을 놓은 자리의 덤불은 치운다
		if not bush.name.begins_with("Bush"): continue
		if (sim.merchant.big_site() and sim.merchant.site().grow(1.0).has_point(Vector2(bush.position.x,bush.position.z))) or _dirt().has_point(Vector2(bush.position.x,bush.position.z)):
			bush.hide()
			continue
		bush.visible = not spots.keys().any(func(id): return shown(id) and box(id,at(id)).grow(0.7).has_point(Vector2(bush.position.x,bush.position.z)))

func pick(cam: Camera3D, p: Vector2) -> String:
	if sim.current_floor!=1: return ""
	var eye := cam.project_ray_origin(p)
	var ray := cam.project_ray_normal(p)
	var near := INF
	var found := ""
	for id in PROPS:
		if not shown(id) or not node(id).visible: continue
		var half: Vector2 = PROPS[id][0]*1.15
		var o := at(id)
		var hit = AABB(Vector3(o.x-half.x,0,o.y-half.y),Vector3(half.x*2,PROPS[id][1],half.y*2)).intersects_ray(eye,ray)
		if hit!=null and eye.distance_squared_to(hit)<near:
			near = eye.distance_squared_to(hit)
			found = id
	return found

func show_zones(id: String) -> void:
	for i in 3:
		var r := area(i)
		zones[i].visible = id!="" and (i==1 if id=="Mailbox" else (i>0 or id in SMALL))
		if id=="Mailbox": r = Rect2(r.position.x,9.7+shop.yard_z,r.size.x,2.2)
		zones[i].mesh.size = r.size
		zones[i].position = Vector3(r.get_center().x,0.05+i*0.004,r.get_center().y)
	marker.visible = id!=""

func mark(id: String, p: Vector2, ok: bool) -> void:
	marker.mesh.size = PROPS[id][0]*2.0+Vector2.ONE*0.3
	marker.position = Vector3(p.x,0.085,p.y)
	marker.mesh.material.albedo_color = Color(0.12,0.82,0.46,0.8) if ok else Color(1,0.12,0.1,0.8)

## 앞줄의 이 구간에 무엇이 서 있는지 (지나가는 손님이 비켜 가도록)
func in_front(from: float, to: float) -> bool:
	return SMALL.any(func(id): return shown(id) and at(id).y>10.8 and at(id).x>=from and at(id).x<to)

## 문 오른쪽 앞줄에 선 물건들의 왼쪽 끝과 오른쪽 끝
func right_row(door: float) -> Vector2:
	var row := Vector2(INF,-INF)
	for id in PROPS:
		if not shown(id) or not node(id).visible: continue
		var p := at(id)
		var half: Vector2 = PROPS[id][0]
		if p.y+half.y>11.4 and p.x>door+1: row = Vector2(minf(row.x,p.x-half.x),maxf(row.y,p.x+half.x))
	return row

## 앞줄 물건을 피하려면 이 x에서 적어도 얼마나 찻길 쪽으로 나와 있어야 하는지
var row_edges := []
var row_at := -1
func edge(x: float) -> float:
	if row_at<0 or Engine.get_process_frames()-row_at>30:   # 가끔만 다시 모은다
		row_at = Engine.get_process_frames()
		row_edges.clear()
		for id in PROPS:
			if not shown(id) or not node(id).visible: continue
			var half: Vector2 = PROPS[id][0]*0.85
			var p := at(id)
			if p.y+half.y>11.4: row_edges.append(Vector3(p.x,half.x,p.y+half.y))
	var need := -INF
	for r: Vector3 in row_edges: need = maxf(need,r.z-maxf(0,absf(x-r.x)-r.y))
	return need

# ── 옮긴 의자까지 가는 길
func _blocked(p: Vector2) -> bool:
	if p.y>12.95: return false
	if p.x<side()+0.4 and p.y>rear()-0.4 and p.y<11.7: return true
	for id in PROPS:
		if not shown(id) or not node(id).visible: continue
		var half: Vector2 = SOLID.get(id,PROPS[id][0])
		if absf(p.x-at(id).x)<half.x+0.45 and absf(p.y-at(id).y)<half.y+0.45: return true
	for tree in shop.get_node("Yard").get_children():
		if tree.visible and (tree.name.begins_with("Tree") or tree.name.begins_with("Bush")) and p.distance_to(Vector2(tree.position.x,tree.position.z))<1.3: return true
	return false

func open(p: Vector2) -> bool:
	return area(1).merge(area(2)).grow(1.5).has_point(p) and not _blocked(p)

## 의자까지 길을 찾아서 가는지. 구멍가게는 좁아서 옮기지 않아도 화분 사이로 길을 찾는다
func routed() -> bool: return not spots.is_empty() or (sim.merchant.stage()==0 and not sim.merchant.roomy)

## 물건 자리가 바뀌었을 때만 길 판을 다시 만든다
var ways: AStarGrid2D
var ways_key := []
func _ways(from: Vector2) -> AStarGrid2D:
	var key := [from,side()]
	for id in PROPS: key.append(at(id) if shown(id) and node(id).visible else null)
	if ways and key==ways_key: return ways
	ways_key = key
	ways = AStarGrid2D.new()
	ways.region = Rect2i(0,0,ceili((side()+WIDE+1.5-from.x)/STEP),ceili((16.0-from.y)/STEP))
	ways.cell_size = Vector2.ONE*STEP
	ways.offset = from
	ways.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	ways.update()
	for y in ways.region.size.y:
		for x in ways.region.size.x:
			if _blocked(from+Vector2(x,y)*STEP): ways.set_point_solid(Vector2i(x,y))
	return ways

## 인도에서 goal까지. 막혔으면 빈 배열
func route(goal: Vector2) -> Array:
	var from := Vector2(-11.5,rear()-DEEP-1.5)
	var grid := _ways(from)
	var gate := Vector2(clampf(goal.x,side()+2.0,side()+WIDE-1.5),15.7)
	var a := Vector2i(((gate-from)/STEP).round())
	var b := Vector2i(((goal-from)/STEP).round())
	if not grid.is_in_boundsv(b) or _blocked(goal): return []
	if grid.is_point_solid(b):   # 칸이 살짝 걸치면 바로 옆 빈칸으로
		var near := [Vector2i(0,1),Vector2i(1,0),Vector2i(-1,0),Vector2i(1,1),Vector2i(-1,1),Vector2i(0,-1)].map(func(v): return b+v).filter(func(c): return grid.is_in_boundsv(c) and not grid.is_point_solid(c))
		if near.is_empty(): return []
		b = near[0]
	if grid.is_point_solid(a): return []
	var way := Array(grid.get_point_path(a,b))
	if way.is_empty(): return []
	# 곧게 이어지는 점은 뺀다
	var out := [gate]
	for i in range(1,way.size()-1):
		if (way[i]-way[i-1]).normalized().dot((way[i+1]-way[i]).normalized())<0.999: out.append(way[i])
	out.append(goal)
	return out

## 의자를 옮겼으면 앉으러 가거나 앉아 있던 손님은 인도로 나와 제 갈 길을 간다
func release() -> void:
	for cu in sim.customers:
		if cu.state not in ["to_seat","rest","return_walk"]: continue
		cu.erase("seat")
		cu.pos = Vector2(side()+3.0,14.2)/shop.CELL+Vector2(3,3)
		cu.state = "away"
		cu.path = sim.street_route(cu,false).slice(1)
