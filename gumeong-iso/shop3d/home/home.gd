extends Node3D
# 주인공이 사는 집 (대표님 2026-12-23). 지도나 퇴근으로 들어온다. 주인공 혼자 돌아다닌다
# 처음엔 텅 비어 있고 가구를 사서 마음대로 놓는다 (대표님 2026-12-24). 집 틀은 homes.json, 가구는 goods.gd
const Walk = preload("res://shop3d/walk.gd")
const Goods = preload("res://shop3d/home/goods.gd")
const SPEED := 2.6
const STEP := 0.25   # 길 찾기 칸
const BODY := 0.75   # 주인공 몸 반지름
const DOOR := 2.2    # 현관 앞에 비워 둘 깊이
var info: Dictionary
var items: Array = []   # {id, x, z, turn, node}
var cam := Camera3D.new()
var yaw := 45.0
var pitch := 38.0
var zoom := 21.0
var pan := Vector3(0,1.6,0)
var fingers := {}
var back: Array[Node3D] = []   # 뒤쪽 벽: 뒤에서 볼 때 거기 걸린 것과 함께 숨긴다
var left: Array[Node3D] = []
var hero: Node3D
var grid := AStarGrid2D.new()
var spots: Array[Vector2i] = []   # 가구나 벽 바로 앞
var free: Array[Vector2i] = []
var path := PackedVector2Array()
var at := Vector2.ZERO
var wait := 1.0
var look := Vector2.ZERO
var editor: Node   # 가구를 놓는 중이면 손짓을 먼저 받는다

## 집값 (임시, 2026-12-26): 원룸, 오피스텔, 투룸, 24평, 38평, 52평, 펜트하우스
const PRICES := [0,300000,1000000,3000000,8000000,20000000,60000000]

static func all() -> Array: return load("res://shop3d/home/homes.json").data

func setup(shop, number: int, saved: Array) -> void:
	info = all()[number]
	var shell: Node3D = load("res://shop3d/models/homes/house_%s.glb" % info.id).instantiate()
	add_child(shell)
	back.append(shell.get_node("Back"))
	left.append(shell.get_node("Left"))
	for it in info["items"]:   # 펜트하우스 승강기는 가구가 아니라 현관
		if it[0] == "lift":
			var lift: Node3D = load("res://shop3d/models/homes/lift.glb").instantiate()
			add_child(lift)
			lift.position = Vector3(it[1]-info.w/2.0,0,info.d/2.0-it[2])
			lift.rotation.y = deg_to_rad(it[3])
	for it in saved: if Goods.GOODS.has(it[0]): add(it[0],it[1],it[2],int(it[3]))
	_light(shop)
	hero = shop.model("cat",self)
	Walk.new().bind(hero,"cat")
	ways()
	at = spot(free.pick_random())
	hero.position = Vector3(at.x,0.02,at.y)
	zoom = (info.w+info.d)*0.5+6.0
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.far = 400
	place()

# ---------- 가구 ----------
func add(id: String, x: float, z: float, turn: int) -> Dictionary:
	var node := Goods.make(id)
	add_child(node)
	var it := {"id":id,"x":x,"z":z,"turn":turn,"node":node}
	items.append(it)
	pose(it)
	return it

func pose(it: Dictionary) -> void:
	it.node.position = Vector3(it.x,Goods.GOODS[it.id].get("lift",0.0),it.z)
	it.node.rotation.y = it.turn*PI/2

func remove(it: Dictionary) -> void:
	items.erase(it)
	it.node.queue_free()

func pack() -> Array: return items.map(func(it): return [it.id,it.x,it.z,it.turn])

func kind(id: String) -> String: return Goods.GOODS[id].kind

## 가구가 차지하는 바닥 네모들
func boxes(id: String, x: float, z: float, turn: int) -> Array[Rect2]:
	var g: Dictionary = Goods.GOODS[id]
	var size := Vector2(g.size.x,g.size.z)
	var parts: Array = g.get("parts",[Rect2(g.get("off",Vector2.ZERO)-size/2,size)])
	var out: Array[Rect2] = []
	for r: Rect2 in parts:
		var a := _spin(r.position,turn)
		var b := _spin(r.end,turn)
		out.append(Rect2(a.min(b)+Vector2(x,z),(a-b).abs()))
	return out

func _spin(p: Vector2, turn: int) -> Vector2:   # rotation.y 와 같은 방향
	match posmod(turn,4):
		1: return Vector2(p.y,-p.x)
		2: return -p
		3: return Vector2(-p.y,p.x)
	return p

func outline(id: String, x: float, z: float, turn: int) -> Rect2:
	var all_boxes := boxes(id,x,z,turn)
	var r: Rect2 = all_boxes[0]
	for b in all_boxes: r = r.merge(b)
	return r

func walls() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for w in info.walls:
		var a := Vector2(w[0]-info.w/2.0,info.d/2.0-w[1])
		var b := Vector2(w[2]-info.w/2.0,info.d/2.0-w[3])
		out.append(Rect2(a.min(b),(a-b).abs()).grow(0.15))
	if info.has("pool"):
		var p: Array = info.pool
		out.append(Rect2(p[0]-info.w/2.0,info.d/2.0-p[3],p[2]-p[0],p[3]-p[1]))
	for it in info["items"]:
		if it[0] == "lift": out.append(Rect2(it[1]-info.w/2.0-1.6,info.d/2.0-it[2]-1.6,3.2,3.2))
	return out

## 현관 앞 (오른쪽 앞벽의 문)
func doorway() -> Rect2:
	if info.gate == null: return Rect2()
	return Rect2(info.w/2.0-DOOR,info.d/2.0-info.gate[1],DOOR,info.gate[1]-info.gate[0])

## 손이 가리킨 곳에서 가장 가까운 놓을 자리 [x, z, turn]: 반 칸씩, 벽에는 딱 붙게
func fit(id: String, p: Vector2, turn: int) -> Array:
	if kind(id) == "wall":   # 가까운 쪽 벽에 건다
		var on_left: bool = p.x+info.w/2.0 < p.y+info.d/2.0
		var half: float = Goods.GOODS[id].size.x/2
		if on_left: return [-info.w/2.0,clampf(snappedf(p.y,0.5),-info.d/2.0+half,info.d/2.0-half),1]
		return [clampf(snappedf(p.x,0.5),-info.w/2.0+half,info.w/2.0-half),-info.d/2.0,0]
	var r := outline(id,0,0,turn)
	return [clampf(snappedf(p.x,0.5),-info.w/2.0-r.position.x+0.05,info.w/2.0-r.end.x-0.05),
		clampf(snappedf(p.y,0.5),-info.d/2.0-r.position.y+0.05,info.d/2.0-r.end.y-0.05),turn]

## 못 놓는 까닭. 놓을 수 있으면 빈 글자
func problem(id: String, x: float, z: float, turn: int, me = null) -> String:
	var what := kind(id)
	var mine := boxes(id,x,z,turn)
	if what == "wall":
		var g: Dictionary = Goods.GOODS[id]
		var along: float = info.d/2.0-z if turn == 1 else x+info.w/2.0
		var low: float = g.get("low",g.get("lift",0.0))
		for w in info.win.left if turn == 1 else info.win.back:
			if along+g.size.x/2 > w[0] and along-g.size.x/2 < w[1] and low+g.size.y > w[2] and low < w[3]: return "창문을 가려요"
	for b in mine:
		var r := b.grow(-0.03)
		if what in ["floor","rug"]:
			for w in walls(): if r.intersects(w): return "벽에 걸려요"
		if what == "floor" and r.intersects(doorway()): return "현관 앞은 비워 주세요"
		for it in items:
			if is_same(it,me) or kind(it.id) != what: continue
			for other in boxes(it.id,it.x,it.z,it.turn):
				if r.intersects(other): return "다른 가구와 겹쳐요"
	return ""

## 빈자리 찾기: 가운데부터 바깥으로
func vacancy(id: String) -> Array:
	var seats := []
	var nx := int(info.w)
	var nz := int(info.d)
	for i in range(-nx,nx+1): for k in range(-nz,nz+1): seats.append(Vector2(i,k)*0.5)
	seats.sort_custom(func(a,b): return a.length_squared() < b.length_squared())
	var seen := {}
	for turn in ([0] if kind(id) == "wall" else [0,1]):
		for p in seats:
			var s := fit(id,p,turn)
			if seen.has(s): continue
			seen[s] = true
			if problem(id,s[0],s[1],s[2]) == "": return s
	return []

# 실내 빛: 가게의 해와 하늘을 베껴 부드럽게
func _light(shop) -> void:
	var sun: DirectionalLight3D = shop.get_node("Sun").duplicate()
	sun.directional_shadow_max_distance = 260.0
	sun.rotation_degrees = Vector3(-77,20,0)
	sun.light_color = Color(1,0.93,0.82)
	sun.light_energy = 0.1175
	sun.shadow_opacity = 0.5
	sun.shadow_blur = 2.5
	add_child(sun)
	var air: Environment = shop.get_node("Environment").environment.duplicate()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color("4a3d38")
	air.ambient_light_color = Color(1,0.94,0.86)
	air.ambient_light_energy = 0.42
	air.fog_enabled = false
	cam.environment = air

# ---------- 돌아다니기 ----------
func cell(p: Vector2) -> Vector2i: return Vector2i(roundi((p.x+info.w/2.0)/STEP),roundi((p.y+info.d/2.0)/STEP))
func spot(c: Vector2i) -> Vector2: return Vector2(c)*STEP-Vector2(info.w,info.d)/2.0
func open_at(p: Vector2) -> bool:
	var c := cell(p)
	return grid.is_in_boundsv(c) and not grid.is_point_solid(c)

## 가구를 놓을 때마다 걸을 수 있는 자리를 다시 짠다
func ways() -> void:
	var size := Vector2i(roundi(info.w/STEP)+1,roundi(info.d/STEP)+1)
	grid.region = Rect2i(Vector2i.ZERO,size)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var blocks := walls()
	for it in items: if kind(it.id) == "floor": blocks.append_array(boxes(it.id,it.x,it.z,it.turn))
	var rim := ceili(BODY/STEP)
	grid.fill_solid_region(grid.region)
	grid.fill_solid_region(grid.region.grow(-rim),false)
	for b in blocks:
		var lo := cell(b.position-Vector2.ONE*BODY)
		var hi := cell(b.end+Vector2.ONE*BODY)
		for y in range(maxi(lo.y,0),mini(hi.y,size.y-1)+1): for x in range(maxi(lo.x,0),mini(hi.x,size.x-1)+1):
			var p := spot(Vector2i(x,y))
			if p.distance_to(p.clamp(b.position,b.end)) < BODY: grid.set_point_solid(Vector2i(x,y))
	# 가장 넓게 이어진 바닥에서만 다닌다
	var seen := {}
	free = []
	for y in size.y: for x in size.x:
		var from := Vector2i(x,y)
		if seen.has(from) or grid.is_point_solid(from): continue
		var group: Array[Vector2i] = [from]
		seen[from] = true
		var i := 0
		while i < group.size():
			for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				var q: Vector2i = group[i]+d
				if grid.is_in_boundsv(q) and not seen.has(q) and not grid.is_point_solid(q):
					seen[q] = true
					group.append(q)
			i += 1
		if group.size() > free.size(): free = group
	spots = []
	for c in free:
		for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			if grid.is_point_solid(c+d):
				spots.append(c)
				break
	path = PackedVector2Array()
	wait = 0.5
	look = Vector2.ZERO
	hero.visible = not free.is_empty()   # 발 디딜 틈이 없으면 잠깐 안 보인다
	if free.is_empty():
		free.append(Vector2i.ZERO)
		spots = []
	elif not cell(at) in free:   # 가구 밑에 깔렸으면 가장 가까운 빈 바닥으로
		var near := free[0]
		for c in free: if spot(c).distance_squared_to(at) < spot(near).distance_squared_to(at): near = c
		at = spot(near)

func _clear(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b)/0.1)
	for i in n+1: if not open_at(a.lerp(b,float(i)/maxi(n,1))): return false
	return true

func _process(dt: float) -> void:
	if hero.visible: step(minf(dt,0.05))

func step(dt: float) -> void:
	var before := at
	if path.is_empty():
		wait -= dt
		if wait <= 0.0 and not spots.is_empty():
			# 가구나 벽 앞에 가서 잠깐 보고, 다음 자리로
			var to: Vector2i = spots.pick_random()
			look = Vector2.ZERO
			for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]: if grid.is_point_solid(to+d): look += Vector2(d)
			for c in grid.get_id_path(cell(at),to): path.append(spot(c))
			wait = randf_range(1.5,4.5)
	else:
		# 앞이 트인 먼 점을 보고 곧게 걷는다
		var k := 0
		for n in [2,4,7,12,20]: if path.size() > n and _clear(at,path[n]): k = n
		if k > 0: path = path.slice(k)
		at = at.move_toward(path[0],SPEED*dt)
		if at.is_equal_approx(path[0]): path.remove_at(0)
	hero.position = Vector3(at.x,0.02,at.y)
	var face := at-before if at != before else look
	if face != Vector2.ZERO: hero.rotation.y = lerp_angle(hero.rotation.y,atan2(face.x,face.y),1.0-exp(-dt*8))
	hero.get_node("Walk").advance(before.distance_to(at),dt)

# ---------- 시점: 끌면 이동, 휠·두 손가락으로 확대와 돌리기 ----------
func place() -> void:
	cam.size = zoom
	cam.rotation_degrees = Vector3(-pitch,yaw,0)
	cam.position = pan+cam.basis.z*120.0
	for w in back: w.visible = cam.basis.z.z > -0.02
	for w in left: w.visible = cam.basis.z.x > -0.02
	for it in items:
		if kind(it.id) == "wall": it.node.visible = (left if it.turn == 1 else back)[0].visible

func floor_hit(p: Vector2, high := 0.0) -> Vector2:
	var hit = Plane(Vector3.UP,high).intersects_ray(cam.project_ray_origin(p),cam.project_ray_normal(p))
	return Vector2(hit.x,hit.z) if hit != null else Vector2.ZERO

func _slide(delta: Vector2) -> void:
	var k := zoom/get_viewport().get_visible_rect().size.y
	var forward := Vector3(cam.basis.z.x,0,cam.basis.z.z).normalized()
	pan -= cam.basis.x*delta.x*k+forward*delta.y*k/sin(deg_to_rad(pitch))
	pan = pan.clamp(Vector3(-info.w/2.0,1.6,-info.d/2.0),Vector3(info.w/2.0,1.6,info.d/2.0))

func _far() -> float: return (info.w+info.d)*0.5+14.0

func _unhandled_input(e: InputEvent) -> void:
	if editor and editor.take(e): return
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: zoom = maxf(10,zoom*0.9)
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom = minf(_far(),zoom*1.1)
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		yaw -= e.relative.x*0.3
		pitch = clampf(pitch+e.relative.y*0.2,18,70)
	elif e is InputEventScreenTouch:
		if e.pressed: fingers[e.index] = e.position
		else: fingers.erase(e.index)
	elif e is InputEventScreenDrag:
		if fingers.size() < 2: _slide(e.relative)
		else:
			var other: Vector2 = fingers[fingers.keys()[1] if fingers.keys()[0] == e.index else fingers.keys()[0]]
			var old: Vector2 = fingers.get(e.index,e.position)
			zoom = clampf(zoom*old.distance_to(other)/maxf(1,e.position.distance_to(other)),10,_far())
			yaw = wrapf(yaw+rad_to_deg(angle_difference((old-other).angle(),(e.position-other).angle())),-180,180)
		fingers[e.index] = e.position
	place()
