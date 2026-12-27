extends Node3D
## 층 올리는 공사: 건물 뒤 크레인이 자재를 옥상으로 나르고, 옥상 두더지들이 받아 쌓고 쓴다 (대표님 2026-12-27)
## 남은 시간만으로 장면을 만들기 때문에 저장했다 켜도 하던 자리에서 이어진다.
const DIR := "res://shop3d/models/works/"
const H := 6.81
const FOOT := 1.7          # 기둥이 시작하는 높이
const SECTION := 3.405     # 기둥 한 토막
const RAIL := 2.6          # 회전판에서 앞팔 아랫면까지
const HOOK := 1.6          # 갈고리 뭉치 높이
const STRAP := 0.9         # 갈고리에서 짐까지 끈
const RISE := 5.0          # 크레인이 솟는 시간
const START := 8.0         # 트럭이 서고 두더지가 내리는 시간 뒤부터 크레인이 솟는다
const CYCLE := 26.0        # 짐 하나를 나르는 시간
const PACE := 3.0
const LOADS := ["LoadBricks","LoadWall","LoadRebar"]
const TALL := [1.9, 2.8, 1.1]
const LIFE := 6             # 나른 짐은 이만큼 더 올 때까지 쌓여 있다가 다 쓰인다

var ready_made := false
var mast := MultiMeshInstance3D.new()
var base: Node3D
var top: Node3D
var trolley: Node3D
var hook: Node3D
var ropes: Array[MeshInstance3D] = []
var loads: Array[Node3D] = []
var crew: Array[Node3D] = []      # 뒤뜰에서 짐을 거는 두더지, 옥상에서 나르는 두더지, 망치 두더지
var stacks: Array[MultiMeshInstance3D] = []   # 나른 짐, 종류마다 한 번에 그린다
var deck: Node3D                  # 옥상에만 있는 것 (겉을 볼 때만)
var slots: Array[Vector3] = []    # 짐을 쌓는 자리. 앞줄부터 뒤로
var piles: Array[Node3D] = []     # 옥상에 쌓아 둔 자재
var beats: Array = [[],[],[],[]]  # 옥상을 돌아다니는 네 두더지가 들르는 자리 [자리, 보는 곳]
var heaps: Array = []             # 지금 쌓여 있는 것들의 자리 (시험에서 뚫는지 본다)
var routes: Array = [[],[],[],[]] # 들르는 자리에서 다음 자리까지의 길
var aisles: Array[float] = []     # 자재 줄 사이로 난 앞뒤 통로
var halls: Array[float] = []      # 옆으로 난 통로
var wait := Vector3.ZERO          # 나르는 두더지가 크레인을 기다리는 자리
var foot := Vector3.ZERO
var pick := Vector3.ZERO          # 짐을 거는 자리
var drop := Vector3.ZERO          # 옥상에 내려놓는 자리
var ladder := Vector3.ZERO        # 옥상으로 올라가는 자리
var bed := Vector3.ZERO           # 트럭 짐칸
var rail_y := 0.0
var travel := 0.0                 # 나를 때 갈고리 높이
var outside := true

func _model(id: String, parent: Node3D) -> Node3D:
	var part: Node3D = load(DIR+id+".glb").instantiate()
	parent.add_child(part)
	if not id.begins_with("Mole"):   # 색이 모양에 칠해져 있어 재질 하나를 같이 쓴다
		for piece in part.find_children("*","MeshInstance3D",true,false): piece.material_override = _paint()
		if part is MeshInstance3D: part.material_override = _paint()
	return part

var coat: StandardMaterial3D
func _paint() -> StandardMaterial3D:
	if not coat:
		coat = StandardMaterial3D.new()
		coat.vertex_color_use_as_albedo = true
		coat.roughness = 0.8
	return coat

func _many(view: MultiMeshInstance3D, id: String, parent: Node3D) -> void:
	var source: Node3D = load(DIR+id+".glb").instantiate()
	var part: MeshInstance3D = source if source is MeshInstance3D else source.find_children("*","MeshInstance3D",true,false)[0]
	view.multimesh = MultiMesh.new()
	view.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	view.multimesh.mesh = part.mesh
	view.material_override = _paint()
	source.free()
	parent.add_child(view)

## 층 공사를 처음 할 때만 불러온다
func _make() -> void:
	ready_made = true
	base = _model("CraneBase",self)
	_many(mast,"CraneMast",self)
	top = _model("CraneTop",self)
	trolley = _model("CraneTrolley",top)
	hook = _model("CraneHook",self)
	deck = Node3D.new()
	add_child(deck)
	for id in LOADS:
		var stack := MultiMeshInstance3D.new()
		_many(stack,id,deck)
		stack.multimesh.instance_count = LIFE/LOADS.size()+2
		stacks.append(stack)
	for id in LOADS: loads.append(_model(id,self))
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("a9793f")
	var line := CylinderMesh.new()
	line.top_radius = 0.07
	line.bottom_radius = 0.07
	line.height = 1.0
	line.radial_segments = 6
	line.rings = 0
	line.material = paint
	for i in 4:
		var rope := MeshInstance3D.new()
		rope.mesh = line
		add_child(rope)
		ropes.append(rope)
	for id in ["LoadBricks","LoadRebar","LoadWall"]: piles.append(_model(id,deck))
	for i in 7:
		var mole := _model("Mole",self if i==0 else deck)
		crew.append(mole)
		var gait := preload("res://shop3d/walk.gd").new()
		gait.bind(mole,"mole")
		if i>=2:
			grip(_model("MoleHammer",gait.arms[1]))

## 망치를 쥐여 준다: 머리는 내리치는 앞쪽을 보고, 손은 자루 아래쪽을 잡는다 (대표님 2026-12-27)
static func grip(hammer: Node3D) -> void:
	var hand := Node3D.new()
	hand.name = "Tool"
	hammer.get_parent().add_child(hand)
	hand.position = Vector3(0.34,-0.21,0.16)
	hammer.reparent(hand,false)
	hammer.transform = Transform3D(Basis(Vector3.UP,PI/2),Vector3(0,-0.16,0))

## width·depth는 건물이 커진 만큼, floors는 지금 층수
func fit(width: float, depth: float, floors: int) -> void:
	if not ready_made: _make()
	var back := -10.8-depth
	var roof := H*floors
	foot = Vector3(12,0,back-8.3)
	pick = Vector3(4.5,0,back-8.3)
	bed = Vector3(-6.5,2.7,back-8.3)
	drop = Vector3(10,roof,back+5.4)
	ladder = Vector3(-6.17,roof,back-0.9)
	# 짐이 옥상 가림막을 넘어갈 만큼 높게 세운다
	var parts := ceili((roof+14.2-FOOT-RAIL)/SECTION)
	rail_y = FOOT+parts*SECTION+RAIL
	travel = rail_y-1.6-HOOK
	mast.multimesh.instance_count = parts
	for i in parts: mast.multimesh.set_instance_transform(i,Transform3D(Basis(),Vector3(0,FOOT+i*SECTION,0)))
	mast.position = foot
	base.position = foot
	slots.clear()
	for row in 3:
		for x in [-6.5,-0.5,5.5]: slots.append(Vector3(x,roof,lerpf(3.0,back+13.5,row/2.0)))
	var row := [slots[0].z,slots[3].z,slots[6].z]
	wait = drop+Vector3(1.9,0,0)
	aisles.assign([-9.1,-3.5,2.5,8.5,10.8+width-3.4])
	halls.assign([7.6,(row[0]+row[1])/2,(row[1]+row[2])/2,back+4.2])
	# 오른쪽 넓은 자리에는 자재를 쌓아 두고 두 마리가, 짐 사이는 한 마리가, 가림막은 한 마리가 오가며 손본다
	var right := 10.8+width
	var store := [Vector3(right-6.6,roof,row[0]),Vector3(right-6.4,roof,row[1]),Vector3(right-6.6,roof,row[2])]
	for i in 3:
		piles[i].position = store[i]
		piles[i].rotation.y = [0.3,-0.25,0.15][i]
	beats[0] = [[store[0]+Vector3(-0.4,0,2.2),store[0]],[store[0]+Vector3(2.6,0,0.3),store[0]],[store[1]+Vector3(0.6,0,1.9),store[1]],[store[0]+Vector3(-2.6,0,-0.4),store[0]]]
	beats[1] = [[store[2]+Vector3(0.3,0,1.6),store[2]],[store[1]+Vector3(2.7,0,-0.6),store[1]],[store[1]+Vector3(-0.3,0,-2.0),store[1]],[store[2]+Vector3(2.6,0,0.2),store[2]]]
	beats[2] = []
	for k in [1,5,7,4]: beats[2].append([slots[k]+Vector3(0,0,-2.3),slots[k]])
	beats[3] = []
	for one in [Vector3(-9.1,roof,3.5),Vector3(-9.1,roof,-5.5),Vector3(-9.1,roof,back+11.0),Vector3(-9.1,roof,-1.0)]: beats[3].append([one,one+Vector3.LEFT*2])
	beats[3].append([Vector3(-3.5,roof,9.1),Vector3(-3.5,roof,12)])
	for i in 4:
		routes[i] = []
		for k in beats[i].size(): routes[i].append(_way(beats[i][k][0],beats[i][(k+1)%beats[i].size()][0]))

func _rope(i: int, from: Vector3, to: Vector3, show_it := true) -> void:
	var gap := from.distance_to(to)
	ropes[i].visible = show_it and gap > 0.02
	if not ropes[i].visible: return
	var up := (from-to)/gap
	var side := Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.BACK
	var x := side.cross(up).normalized()
	ropes[i].transform = Transform3D(Basis(x,up*gap,x.cross(up)),(from+to)*0.5)

func _angle(to: Vector3) -> float: return atan2(to.x-foot.x,to.z-foot.z)
func _far(to: Vector3) -> float: return Vector2(to.x-foot.x,to.z-foot.z).length()

## 두더지 하나를 세우거나 걷게 한다. 팔은 앞으로 드는 정도
func _stand(i: int, at: Vector3, look: Vector3, moving: bool, dt: float, arms := 0.0) -> void:
	var mole := crew[i]
	mole.show()
	var went := mole.position.distance_to(at)
	mole.position = at
	var way := look-at
	if Vector2(way.x,way.z).length() > 0.05:
		var yaw := atan2(way.x,way.z)
		mole.rotation.y = lerp_angle(mole.rotation.y,yaw,1.0-exp(-9.0*dt) if dt > 0 else 1.0)
	var gait = mole.get_node("Walk")
	gait.advance(minf(went,PACE*2*dt) if moving else 0.0,dt)
	if arms > 0:
		for arm in gait.arms: arm.rotation.x = lerpf(arm.rotation.x,-1.5,arms)

func _between(a: Vector3, b: Vector3, t: float, pace := PACE) -> Vector3:
	return a.move_toward(b,maxf(0.0,t)*pace)

func _stop(k: int) -> Vector3: return slots[posmod(k,slots.size())]   # k번째 짐을 놓는 자리
func _bench(k: int) -> Vector3: return _stop(k)+Vector3(0,0,2.3)     # 그 짐을 손보는 자리

func _near(list: Array[float], to: float) -> float:
	var best: float = list[0]
	for one in list: if absf(one-to) < absf(best-to): best = one
	return best

## 쌓인 자재를 뚫지 않게 통로로만 가는 길
func _way(a: Vector3, b: Vector3) -> Array:
	var y := a.y
	var from := _near(aisles,a.x)
	var to := _near(aisles,b.x)
	if from == to: return [a,Vector3(from,y,a.z),Vector3(from,y,b.z),b]
	var hall: float = halls[0]
	for one in halls: if absf(one-a.z)+absf(one-b.z) < absf(hall-a.z)+absf(hall-b.z)-0.01: hall = one
	return [a,Vector3(from,y,a.z),Vector3(from,y,hall),Vector3(to,y,hall),Vector3(to,y,b.z),b]

## 짐을 밀고 가는 길: 크레인 밑에서 뒤쪽 통로를 지나 짐 자리 오른편 통로로
func _haul(k: int) -> Array:
	var stop := _stop(k)
	return [drop,Vector3(stop.x+3.0,drop.y,drop.z),Vector3(stop.x+3.0,drop.y,stop.z),stop]

## 이어진 길을 따라 앞에서부터 far만큼 간 자리
func _along(points: Array, far: float) -> Vector3:
	for i in points.size()-1:
		var gap: float = points[i].distance_to(points[i+1])
		if far < gap: return points[i].move_toward(points[i+1],maxf(far,0.0))
		far -= gap
	return points[-1]
func _length(points: Array) -> float:
	var far := 0.0
	for i in points.size()-1: far += points[i].distance_to(points[i+1])
	return far

## 돌아다니는 두더지: 들를 자리를 돌며 두드리고 다음 자리로 걸어간다. [자리, 보는 곳, 걷는 중인지]
func _beat(i: int, t: float) -> Array:
	var stops: Array = beats[i]
	var round_time := 0.0
	for way in routes[i]: round_time += 7.0+_length(way)/PACE
	t = fposmod(t,round_time)
	for k in stops.size():
		if t < 7.0: return [stops[k][0],stops[k][1],false]
		t -= 7.0
		var way: Array = routes[i][k]
		var walk := _length(way)/PACE
		if t < walk: return [_along(way,t*PACE),_along(way,t*PACE+0.6),true]
		t -= walk
	return [stops[0][0],stops[0][1],false]

var count := 1
func pose(elapsed: float, duration: float, dt: float) -> void:
	var left := duration-elapsed
	var up := smoothstep(START,START+RISE,minf(elapsed,left))
	visible = up > 0.0
	if not visible: return
	deck.visible = outside
	var span := duration-(START+RISE)*2-36.0   # 끝에는 옥상 두더지가 내려올 시간을 둔다
	count = maxi(1,floori(span/CYCLE))
	var cycle := maxf(CYCLE,span/count)
	var time := elapsed-START-RISE
	var k := clampi(floori(time/cycle),0,count)     # 다 나르면 count가 되어 쉰다
	var u := time-k*cycle
	var idle := time < 0 or k >= count
	# 크레인이 땅에서 솟고, 끝나면 다시 내려간다
	var sink := -(rail_y+5.0)*(1.0-up)
	base.scale = Vector3.ONE*maxf(0.001,smoothstep(0.0,0.25,up))
	mast.position.y = sink
	# 어디를 보고 있는지: 0 싣는 자리, 1 옥상
	var turn := 0.0
	if not idle: turn = smoothstep(11.0,15.5,u)*(1.0-smoothstep(22.5,26.0,u))
	var from := _angle(pick)
	var yaw := lerp_angle(from,_angle(drop),turn)
	var reach := lerpf(_far(pick),_far(drop),turn)
	top.position = foot+Vector3(0,rail_y-RAIL+sink,0)
	top.rotation.y = yaw
	trolley.position = Vector3(0,RAIL,reach)
	var kind := k%LOADS.size()
	var low: float = TALL[kind]+STRAP+HOOK
	var hook_y := travel
	if not idle:
		hook_y = lerpf(travel,low,smoothstep(1.5,5.5,u)-smoothstep(7.5,12.5,u))
		if outside: hook_y = lerpf(hook_y,drop.y+low,smoothstep(15.5,18.0,u)-smoothstep(20.0,22.5,u))
	# 돌 때 줄이 살짝 뒤처져 흔들린다
	var swing := sin(PI*clampf((u-11.0)/6.0,0,1))*0.05*sin((u-11.0)*2.3) if not idle else 0.0
	var arm := Vector3(sin(yaw),0,cos(yaw))
	var hang := foot+arm*reach+Vector3(0,rail_y+sink,0)
	var length := hang.y-(hook_y+sink)
	hook.position = hang+Vector3(cos(yaw),0,-sin(yaw))*swing*length+Vector3.DOWN*length
	hook.rotation.y = yaw
	var side := Vector3(cos(yaw),0,-sin(yaw))*0.28
	_rope(0,hang+side+Vector3.DOWN*0.5,hook.position+side)
	_rope(1,hang-side+Vector3.DOWN*0.5,hook.position-side)
	_heap(time,cycle,up)
	for part in loads: part.hide()
	ropes[2].hide()
	ropes[3].hide()
	if time >= -13.0 and up > 0:
		_load(k,u,yaw,dt)
		if k+1 < count or time < 0: _load(k+1 if time >= 0 else 0,u-cycle if time >= 0 else time,yaw,dt)
		if k > 0: _load(k-1,u+cycle,yaw,dt)
	_ground(k,u,cycle,time,left,dt)
	_roof(k,u,cycle,time,left,dt)

func _push(k: int) -> float: return maxf(PACE,_length(_haul(k))/10.2)

## 짐 하나의 일생: 트럭에서 내려 밀려 오고, 매달려 올라가고, 옥상에서 밀려 가 쌓인다. t는 그 짐을 나르는 차례가 시작된 때부터
func _load(k: int, t: float, yaw: float, dt: float) -> void:
	if k < 0 or k >= count or t < -12.0: return
	var part := loads[k%LOADS.size()]
	var tall: float = TALL[k%LOADS.size()]
	var ground := Vector3(-0.6,0,pick.z)
	var size := 1.0
	var at := pick
	var turned := 0.0
	if t < -11.0:   # 짐칸에서 폴짝 내려온다
		var s := t+12.0
		at = bed.lerp(ground,s)+Vector3.UP*sin(PI*s)*1.6
		size = lerpf(0.5,1.0,s)
	elif t < 7.5: at = _between(ground,pick,t+10.0)
	elif t < 20.0:
		at = hook.position+Vector3.DOWN*(HOOK+STRAP+tall)
		turned = angle_difference(_angle(pick),yaw)
		if t > 18.0 and outside: at = drop
		var tip := hook.position+Vector3.DOWN*HOOK
		var wide := Vector3(cos(turned),0,-sin(turned))*0.85
		_rope(2,tip,at+Vector3.UP*tall+wide)
		_rope(3,tip,at+Vector3.UP*tall-wide)
	else:
		if not outside: return
		at = _along(_haul(k),(t-20.8)*_push(k))
		turned = angle_difference(_angle(pick),_angle(drop))
		if t >= _done(k): return   # 이제 쌓인 짐으로 그린다
	part.show()
	part.position = at
	part.rotation.y = turned
	part.scale = Vector3.ONE*size

func _done(k: int) -> float: return 20.8+_length(_haul(k))/_push(k)   # 짐이 자리에 닿는 때

## 나른 짐이 쌓여 있다가 하나씩 다 쓰여 줄어든다
func _heap(time: float, cycle: float, up: float) -> void:
	heaps.clear()
	for pile in piles:
		pile.scale = Vector3.ONE*maxf(0.001,up)
		heaps.append(pile.position)
	var turned := angle_difference(_angle(pick),_angle(drop))
	var used := [0,0,0]
	for k in count:
		var t := time-k*cycle-_done(k)
		if t < 0.0: break
		var size := (1.0-smoothstep(LIFE*cycle-4.0,LIFE*cycle,t))*up
		if size < 0.01: continue
		var kind := k%LOADS.size()
		stacks[kind].multimesh.set_instance_transform(used[kind],Transform3D(Basis(Vector3.UP,turned).scaled(Vector3.ONE*size),_stop(k)))
		used[kind] += 1
		heaps.append(_stop(k))
	for kind in stacks.size(): stacks[kind].multimesh.visible_instance_count = used[kind]

## 뒤뜰 두더지: 짐을 밀고 와서 걸어 주고, 다시 트럭으로 간다
func _ground(k: int, u: float, cycle: float, time: float, left: float, dt: float) -> void:
	var home := Vector3(-2.9,0,pick.z)
	var post := pick+Vector3(-2.3,0,0)
	var t := u if time >= 0 else time   # 다음 짐까지 남은 만큼 음수로
	if time >= 0 and u > 13.0 and k+1 < count: t = u-cycle
	if left < START+0.5 or time < -RISE+0.5:
		crew[0].hide()
		return
	if k >= count or (time >= 0 and k+1 >= count and u > 13.0):
		_stand(0,home,pick,false,dt)
	elif t < 7.5:
		var at := _between(home,post,t+10.0)
		var moving := t > -10.0 and at.distance_to(post) > 0.01
		_stand(0,at,pick,moving,dt,1.0 if moving else smoothstep(4.8,5.4,t))
	else:
		var at := _between(post,home,t-9.0)
		_stand(0,at,pick if t < 9.0 or at.distance_to(home) < 0.01 else home,at.distance_to(home) > 0.01 and t > 9.0,dt)

## 옥상 두더지 둘: 하나는 내려온 짐을 밀고 가고, 하나는 망치질한다
func _roof(k: int, u: float, cycle: float, time: float, left: float, dt: float) -> void:
	var rise := (ladder.y+2.4)/PACE   # 올라가서 안쪽까지 한 걸음
	for i in range(1,7):
		var goal: Vector3 = wait if i==1 else (_bench(0) if i==2 else beats[i-3][0][0])
		var climb: float = time+RISE-i*1.4+1.4          # 사다리를 오르기 시작한 뒤
		var back: float = left-START-RISE*0.5-i*1.4      # 내려가기 끝날 때까지
		if climb < 0 or back < 0:
			crew[i].hide()
			continue
		var inside := ladder+Vector3(0,0,2.4)
		if climb < rise or back < rise:
			var s := minf(climb,back)*PACE
			if s < ladder.y: _stand(i,ladder+Vector3.DOWN*(ladder.y-s),inside,false,dt,0.8)
			else: _stand(i,ladder.move_toward(inside,s-ladder.y),inside if climb < rise else ladder,true,dt)
			continue
		var exit_walk: float = (back-rise)*PACE
		var at: Vector3
		var look := goal
		var moving := false
		var arms := 0.0
		var hit := 0.0
		var road := _way(inside,goal)
		if climb-rise < _length(road)/PACE:
			at = _along(road,(climb-rise)*PACE)
			look = _along(road,(climb-rise)*PACE+0.6)
			moving = true
		elif i>=3:
			# 내려갈 때가 되면 하던 자리에서 멈춘다
			var over := maxf(0.0,24.0-(back-rise))
			var now := _beat(i-3,climb-rise-_length(road)/PACE-over)
			at = now[0]
			look = now[1]
			moving = now[2] and over <= 0.0
			hit = 0.0 if moving else 1.0
		elif i==1:
			var now := mini(k,count-1)
			var t := time-now*cycle
			if t < 16.5 and now > 0:   # 앞 짐을 놓고 돌아오는 길
				now -= 1
				t += cycle
			var path := [wait]+_haul(now)   # 짐보다 1.9 뒤에서 민다
			var far := _length(path)-1.9
			if t < 20.8:
				at = wait
				look = drop
				arms = smoothstep(16.5,17.5,t)
			elif t < _done(now)+0.6:
				var s := minf((t-20.8)*_push(now),far)
				at = _along(path,s)
				look = _along(path,s+1.0)
				moving = s < far
				arms = 1.0
			else:
				var s := far-(t-_done(now)-0.6)*_push(now)
				at = _along(path,maxf(s,0.0))
				moving = s > 0.0
				look = _along(path,s-0.6) if s > 0.6 else drop
		else:
			var now := mini(k,count-1)
			var t := time-now*cycle
			var path := _way(_bench(maxi(now-1,0)),_bench(now))
			var s := (t-12.0)*PACE
			at = _along(path,s)
			moving = now > 0 and s > 0.0 and s < _length(path)
			look = _along(path,s+0.6) if moving else (_stop(now) if t > 12.0 or now == 0 else _stop(now-1))
			if not moving and (now > 0 or t > _done(0)): hit = 1.0
		var way_home := _way(inside,at)
		if exit_walk < _length(way_home):   # 끝날 때는 사다리로 돌아간다
			at = _along(way_home,exit_walk)
			look = _along(way_home,exit_walk-0.6) if exit_walk > 0.6 else inside
			moving = true
			hit = 0.0
			arms = 0.0
		_stand(i,at,look,moving,dt,arms)
		if i>=2: _hammer(i,hit,time+i*0.47)

func _hammer(i: int, work: float, time: float) -> void:
	var gait = crew[i].get_node("Walk")
	var arm: Node3D = gait.arms[1]
	var phase := fposmod(time/1.38,1.0)
	var strike := smoothstep(0.34,0.51,phase)-smoothstep(0.59,0.98,phase)
	gait.torso.rotation.x += work*(0.05+0.2*strike)
	arm.rotation.x = lerpf(-0.6,-1.94+1.0*strike,work)
	arm.get_node("Tool").rotation.x = lerpf(1.35,1.9+0.32*strike,work)
