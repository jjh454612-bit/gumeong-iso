extends Node3D
# 확인용: 백화점 층마다 손님들이 구경하고 계산하고 나온다. 길 지도는 tools/dept_walk.json (dept_walk_map.js)
const Walk := preload("res://shop3d/walk.gd")
const KINDS := ["cat","chick","rabbit","elephant","lion","tiger","penguin","fennec","horse","otter","arcticfox","hamster","hen","pig","giraffe","turtle","bear","duck","sheep","deer"]
const SPEED := 2.6
const BODY := 1.55      # 두 손님 사이 가운데 거리
var map: Dictionary
var dist: PackedByteArray
var grid := AStarGrid2D.new()
var people: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var stats := {"time":0.0,"overlap":0.0,"closest":99.0,"wall":99.0,"longest":0.0,"stuck":0,"browse":{},"pay":{},"most":0,"gave":0,"where":[]}
func begin(shop, dept, number := 0, count := 20):
	rng.seed = 7+number
	map = JSON.parse_string(FileAccess.get_file_as_string("res://tools/dept_walk.json")).floors[number]
	dist = Marshalls.base64_to_raw(map.dist)
	grid.region = Rect2i(0,0,int(map.w),int(map.h))
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in int(map.h): for x in int(map.w):
		var d := dist[y*int(map.w)+x]
		if d < 8: grid.set_point_solid(Vector2i(x,y))
		elif d < 14: grid.set_point_weight_scale(Vector2i(x,y),1.0+(14-d)*0.12)
	find_shelves()
	for i in count:
		var at := aisle()
		for k in 60:
			if people.all(func(p): return p.at.distance_to(at) > 2.2): break
			at = aisle()
		var actor: Node3D = null
		if dept:
			actor = dept.put(shop,KINDS[i%KINDS.size()],Vector3(at.x,0.02,at.y),rng.randf()*360)
			actor.reparent(self)
			Walk.new().bind(actor,preload("res://shop3d/guest_variants.gd").model_id(KINDS[i%KINDS.size()]))
		people.append({"at":at,"v":Vector2.ZERO,"path":PackedVector2Array(),"wait":rng.randf()*2.0,"plan":[],"goal":at,"look":Vector2.ZERO,"still":0.0,"node":actor,"base":actor.position.y if actor else 0.0,"job":"","through":0.0,"shop":-1})
func cell(p: Vector2) -> Vector2i: return Vector2i(roundi((p.x-map.x0)/map.step),roundi((p.y-map.z0)/map.step))
func spot(c: Vector2i) -> Vector2: return Vector2(map.x0+c.x*map.step,map.z0+c.y*map.step)
func room(p: Vector2) -> float:   # 가장 가까운 물건까지
	var c := cell(p)
	if not grid.is_in_boundsv(c): return 0.0
	return dist[c.y*int(map.w)+c.x]*0.1
func aisle() -> Vector2:
	for k in 200:
		var p := Vector2(rng.randf_range(-6.6,6.6),rng.randf_range(-26,26))
		if room(p) > 1.2: return p
	return Vector2(0,4)
func inside(p: Vector2, s: Dictionary) -> bool: return p.x > s.x0 and p.x < s.x1 and p.y > s.z0 and p.y < s.z1
func taken(p: Vector2, me: Dictionary) -> bool:
	return people.any(func(o): return o != me and o.goal.distance_to(p) < 2.0)
func disc(at: Vector2, r: int) -> Array[Vector2i]:   # 손님이 서 있는 자리를 막고, 막은 칸을 돌려준다
	var out: Array[Vector2i] = []
	for y in range(-r,r+1): for x in range(-r,r+1):
		var q := cell(at)+Vector2i(x,y)
		if x*x+y*y <= r*r and grid.is_in_boundsv(q) and not grid.is_point_solid(q):
			grid.set_point_solid(q)
			out.append(q)
	return out
func find_shelves():   # 물건 바로 앞이면서, 서 있어도 뒤로 다른 손님이 지나갈 수 있는 자리
	for s in map.shops:
		var good := []
		var gate := Vector2(s.x1+1.5 if s.side > 0 else s.x0-1.5,(s.z0+s.z1)/2)
		var pay := Vector2(s.pay[0],s.pay[1])
		for k in 500:
			if good.size() >= 14: break
			var p := Vector2(rng.randf_range(s.x0+1,s.x1-1),rng.randf_range(s.z0+1,s.z1-1))
			var d := room(p)
			if d < 0.85 or d > 1.2 or p.distance_to(Vector2(s.staff[0],s.staff[1])) < 2.6 or p.distance_to(pay) < 1.8: continue
			if good.any(func(g): return g[0].distance_to(p) < 0.7): continue
			if grid.get_id_path(open(gate),cell(p)).is_empty(): continue
			var shut := disc(p,7)
			var ok := not grid.get_id_path(open(gate),open(pay)).is_empty()
			for q in shut: grid.set_point_solid(q,false)
			if not ok: continue
			var look := Vector2(room(p-Vector2(0.4,0))-room(p+Vector2(0.4,0)),room(p-Vector2(0,0.4))-room(p+Vector2(0,0.4)))
			good.append([p,look.normalized()])
		s.shelves = good
func shelf(n: int, me: Dictionary) -> Array:
	var free: Array = map.shops[n].shelves.filter(func(g): return not taken(g[0],me) and g[0].distance_to(me.at) > 1.5)
	return [] if free.is_empty() else free[rng.randi()%free.size()]
func next(p: Dictionary):
	if p.plan.is_empty():
		# 붐비는 매장은 셋까지만
		for k in 12:
			var n := rng.randi()%10
			if n != p.shop and people.filter(func(o): return o.shop == n).size() < 3:
				p.shop = n
				p.plan = ["look","look","pay","out"] if rng.randf() < 0.6 else ["look","pay","out"]
				break
		if p.plan.is_empty():
			p.wait = 1.0
			return
	var job: String = p.plan[0]
	var s: Dictionary = map.shops[p.shop] if p.shop >= 0 else {}
	if job == "look":
		var found := shelf(p.shop,p)
		if found.is_empty():
			p.wait = 0.8
			return
		p.goal = found[0]
		p.look = found[1]
	elif job == "pay":
		var at := Vector2(s.pay[0],s.pay[1])
		var best := Vector2.INF
		for y in range(-8,9): for x in range(-8,9):
			var q := at+Vector2(x,y)*0.2
			if room(q) >= 0.85 and q.distance_to(at) < best.distance_to(at): best = q
		if best == Vector2.INF or taken(best,p):
			p.wait = 0.7      # 앞사람이 끝나기를 기다린다
			return
		p.goal = best
		p.look = Vector2(s.look[0],s.look[1])
	else:
		p.goal = aisle()
		p.look = Vector2.ZERO
		p.shop = -1
	p.job = job
	p.plan.pop_front()
	route(p)
func open(p: Vector2) -> Vector2i:   # 물건에 바짝 붙어 있으면 가장 가까운 트인 칸
	var c := cell(p)
	var best := c
	var near := 999
	if not grid.is_point_solid(c): return c
	for y in range(-8,9): for x in range(-8,9):
		var q := c+Vector2i(x,y)
		if x*x+y*y < near and grid.is_in_boundsv(q) and not grid.is_point_solid(q):
			near = x*x+y*y
			best = q
	return best
func route(p: Dictionary):
	var ids := grid.get_id_path(open(p.at),open(p.goal))
	if ids.is_empty(): return
	var out := PackedVector2Array()
	for c in ids: out.append(spot(c))
	p.path = out
func clear(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b)/0.2)
	for i in n+1:
		if room(a.lerp(b,float(i)/maxi(n,1))) < 0.79: return false
	return true
func step(dt: float):
	stats.time += dt
	for p in people:
		var want := Vector2.ZERO
		p.through = maxf(0,p.through-dt)
		if p.path.is_empty():
			p.wait -= dt
			if p.wait <= 0.0: next(p)
		if not p.path.is_empty():
			# 앞이 트인 가장 먼 점을 보고 걷는다
			var here := 0
			for k in mini(30,p.path.size()):
				if p.path[k].distance_to(p.at) <= p.path[here].distance_to(p.at): here = k
			if here > 0: p.path = p.path.slice(here)
			if p.path.size() > 1 and p.path[0].distance_to(p.at) < 0.3: p.path.remove_at(0)
			var aim: Vector2 = p.path[0]
			for k in ([20,12,7,4,2] if p.still < 0.5 else [2]):
				if p.path.size() > k and clear(p.at,p.path[k]):
					aim = p.path[k]
					break
			if p.still < 0.5 and p.path.size() <= 20 and clear(p.at,p.path[-1]): aim = p.path[-1]
			var left: float = p.at.distance_to(p.path[-1])
			if left < 0.25 or (p.job == "out" and left < 2.0):
				p.path = PackedVector2Array()
				p.wait = {"look":rng.randf_range(2.0,4.5),"pay":rng.randf_range(2.5,4.0)}.get(p.job,0.3)
				var name: String = map.shops[p.shop].name if p.shop >= 0 else ""
				if p.job in ["look","pay"]:
					var box: Dictionary = stats["browse" if p.job == "look" else "pay"]
					box[name] = box.get(name,0)+1
			else: want = (aim-p.at).normalized()*minf(SPEED,left*4.0)
		p.v = steer(p,want,dt)
		var before: Vector2 = p.at
		p.at += p.v*dt
		if want != Vector2.ZERO and p.v.length() < 0.35:
			p.still += dt
			stats.longest = maxf(stats.longest,p.still)
			if p.still > 0.25 and p.through <= 0.0:   # 막는 손님이 있으면 그대로 지나간다 (대표님 2026-12-23)
				p.through = 1.5
				stats.gave += 1
			if p.still > 10.0 and p.still-dt <= 10.0:   # 끝내 막히면 큰길로 물러난다
				stats.stuck += 1
				stats.where.append([p.at.snapped(Vector2(0.1,0.1)),map.shops[p.shop].name if p.shop >= 0 else "길",p.job,snappedf(room(p.at),0.1),people.filter(func(o): return o != p and o.at.distance_to(p.at) < 2.4).size(),p.path.size(),p.goal.snapped(Vector2(0.1,0.1))])
				p.goal = aisle()
				p.job = "out"
				p.plan = []
				p.shop = -1
				route(p)
		elif p.v.length() > 0.8: p.still = 0.0
		if p.node: show_one(p,before,dt)
	var most := {}
	for i in people.size():
		var p := people[i]
		stats.wall = minf(stats.wall,room(p.at))
		for j in range(i+1,people.size()):
			var d: float = p.at.distance_to(people[j].at)
			stats.closest = minf(stats.closest,d)
			if d < 1.4: stats.overlap += dt
		for n in map.shops.size(): if inside(p.at,map.shops[n]): most[n] = most.get(n,0)+1
	for n in most: stats.most = maxi(stats.most,most[n])
func steer(p: Dictionary, want: Vector2, _dt: float) -> Vector2:
	var near := [] if p.through > 0.0 else people.filter(func(o): return o != p and o.through <= 0.0 and o.at.distance_to(p.at) < 4.6)
	if want == Vector2.ZERO: return Vector2.ZERO
	var best := Vector2.ZERO
	var low := INF
	var speed := want.length()
	for k in 33:
		var v := Vector2.ZERO
		if k > 0: v = want.rotated([0,0.3,-0.3,0.6,-0.6,0.95,-0.95,1.35,-1.35,1.8,-1.8,2.3,-2.3,2.8,-2.8,PI][(k-1)%16])*(1.0 if k <= 16 else 0.5)
		if room(p.at+v*0.12) < (0.72 if p.still < 0.5 else 0.6) and room(p.at+v*0.12) <= room(p.at): continue
		if room(p.at+v*0.3) < (0.7 if p.still < 0.5 else 0.6) and room(p.at+v*0.3) < room(p.at): continue
		var cost: float = (v-want).length()+(v-p.v).length()*0.25
		# 마주치면 오른쪽으로
		if not near.is_empty() and want.cross(v) < 0: cost += 0.15*speed
		for o in near:
			var gap: Vector2 = o.at-p.at
			var rel: Vector2 = v-o.v
			var now := gap.length()
			if now < BODY:
				if v.dot(gap) > 0: cost += 14.0*v.length()
				else: cost -= 0.5*v.length()
				continue
			var t := clampf(gap.dot(rel)/maxf(rel.length_squared(),0.001),0.0,1.6)
			var close := (gap-rel*t).length()
			if close < BODY: cost += (BODY-close)*(9.0/(0.35+t))
		if cost < low:
			low = cost
			best = v
	return best
func show_one(p: Dictionary, before: Vector2, dt: float):
	var a: Node3D = p.node
	var up := 0.0
	for s in map.shops: if inside(p.at,s): up = 0.05
	a.position = Vector3(p.at.x,lerpf(a.position.y,p.base+up,minf(1,dt*10)),p.at.y)
	var face: Vector2 = p.v if p.v.length() > 0.3 else (p.look if p.path.is_empty() else Vector2.ZERO)
	if face != Vector2.ZERO: a.rotation.y = lerp_angle(a.rotation.y,atan2(face.x,face.y),1.0-exp(-dt*8))
	a.get_node("Walk").advance(before.distance_to(p.at)/a.scale.x,dt)
func ahead(seconds: float):   # 미리 돌려 두기
	for i in int(seconds*30): step(1.0/30)
func _process(dt: float):
	if is_visible_in_tree() and not people.is_empty(): step(minf(dt,0.05))
