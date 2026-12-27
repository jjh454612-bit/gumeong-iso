extends Node3D

const DIR := "res://shop3d/models/works/"
const PARK := Vector3(-6.5, 0, -17.6)
const DRIVE := 5.5
const WALK := 2.5
const PACE := 3.0
const LANE := -15.3   # 뒤 공사장에서 오가는 길
# 망치 두더지가 나중에 내려 먼저 돌아온다. 좁은 길에서 서로 겹치지 않는다
const OUT := [1.4, 0.0]

var park := PARK
var stops := [Vector3(-1.5, 0, LANE), Vector3(11.2, 0, LANE)]   # 저마다 처음 일하는 자리
var ways: Array = [[], []]    # 트럭에서 첫 자리까지 지나는 곳
var rounds: Array = [[], []]  # 첫 자리부터 한 바퀴. [자리, 일(1)·숨 고르기(2)·지나가기(0), 초]
var plans: Array = []
var crane := preload("res://shop3d/crane.gd").new()   # 층을 올릴 때만 선다
var towering := false
var plan_time := 0.0
var second_bricks: Node3D
var truck: Node3D
var crew: Array[Node3D] = []
var guides := Node3D.new()
var rear_guides := Node3D.new()
var side_guides := Node3D.new()
var chips: Array[MeshInstance3D] = []

func _model(id: String, at: Vector3, parent: Node3D) -> Node3D:
	var part: Node3D = load(DIR + id + ".glb").instantiate()
	parent.add_child(part)
	part.position = at
	return part

func setup() -> void:
	truck = _model("WorkTruck", PARK, self)
	truck.rotation.y = -PI * 0.5
	add_child(guides)
	guides.add_child(rear_guides)
	guides.add_child(side_guides)
	_model("Barrier", Vector3(4, 0, -13.2), rear_guides)
	for x in [1.9, 6.1, 10.2]:
		_model("Cone", Vector3(x, 0, -13.2), rear_guides)
	_model("Bricks", Vector3(-0.28, 0, LANE + 1.32), rear_guides)
	second_bricks = _model("Bricks", Vector3(8.22, 0, LANE + 1.32), rear_guides)
	_model("Barrier", Vector3(13.85, 0, 9.6), side_guides)
	for x in [11.7, 16.0]:
		_model("Cone", Vector3(x, 0, 9.6), side_guides)
	_model("Bricks", Vector3(12.3, 0, 5.7), side_guides)
	add_child(crane)
	crane.hide()
	for i in 2:
		var mole := _model("Mole", stops[i], self)
		crew.append(mole)
		var gait := preload("res://shop3d/walk.gd").new()
		gait.bind(mole, "mole")
		var tool := _model("MoleHammer" if i == 0 else "MoleShovel", Vector3(0.34, -0.21, 0.16), gait.arms[1])
		if i == 0: preload("res://shop3d/crane.gd").grip(tool)
		else: tool.name = "Tool"
		var grit := BoxMesh.new()
		grit.size = Vector3(0.12, 0.1, 0.1)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("ce7856" if i == 0 else "99714d")
		grit.material = mat
		for j in 5:
			var chip := MeshInstance3D.new()
			chip.mesh = grit
			mole.add_child(chip)
			chips.append(chip)

var wide_guides: Node3D   # 넓은 공사장 앞을 막는 것
## strip: 오른쪽 흙바닥 너비, 뒤쪽 흙바닥 길이. 두더지는 이 안에서만 돌아다닌다 (대표님 2026-12-27 "자연스럽게 움직이게")
func fit_site(width: float, depth: float, wide := 0.0, strip := Vector2(6.17, 9.26), floors := 0) -> void:
	towering = floors > 0
	crane.visible = false
	if towering: crane.fit(width, depth, floors)
	if wide_guides: wide_guides.free()
	wide_guides = Node3D.new()
	guides.add_child(wide_guides)
	wide_guides.position.x = width
	if wide > 0:   # 우편함 자리는 비워 둔다
		_model("Barrier", Vector3(20.05, 0, 9.6), wide_guides)
		_model("Cone", Vector3(22.1, 0, 9.6), wide_guides)
	park = PARK + Vector3.FORWARD * depth
	rear_guides.position.z = -depth
	side_guides.position.x = width
	# 벽과 가림막 사이가 좁으면 고깔 하나만 세운다
	var narrow := strip.x < 5.0
	for part in side_guides.get_children(): part.visible = not narrow
	side_guides.get_child(1).visible = strip.x > 0
	side_guides.get_child(1).position.x = 13.15 if narrow else 11.7
	var back := 0.0 if towering else clampf(strip.y - 6.2, 0.0, 2.5)   # 크레인 받침 앞으로만 다닌다
	second_bricks.position.z = LANE + 1.32 - back
	var z := LANE - depth
	var gate := Vector3(-3.1, 0, z)
	stops[0] = Vector3(-1.5, 0, z)
	ways[0] = [gate]
	rounds[0] = [[stops[0], 1, 11.0], [Vector3(7, 0, z - back), 1, 13.0], [gate, 2, 3.0]]
	var x := 10.8 + width
	ways[1] = [gate]
	if strip.x >= 9.0:   # 대형마트 공사: 오른쪽 넓은 흙바닥
		var lane := Vector3(x + 3.0, 0, -3)
		stops[1] = Vector3(x + 5.4, 0, 1.5)
		ways[1].append_array([Vector3(lane.x, 0, z), lane])
		rounds[1] = [[stops[1], 1, 12.0], [Vector3(x + 9.6, 0, 4.6), 1, 10.0], [stops[1], 0, 0.0], [lane, 0, 0.0],
			[Vector3(x + 5.6, 0, z + 2.0), 1, 10.0], [lane, 0, 0.0]]
	elif not narrow:   # 편의점 공사: 가게 오른쪽을 오르내린다
		stops[1] = Vector3(x + 3.8, 0, -2)
		ways[1].append(Vector3(x + 3.8, 0, z))
		rounds[1] = [[stops[1], 1, 11.0], [Vector3(x + 3.8, 0, 4.2), 1, 10.0], [Vector3(x + 3.8, 0, z), 1, 9.0]]
	else:   # 오른쪽이 좁으면 뒤뜰에서만
		stops[1] = Vector3(17.5 if towering else 15.0, 0, z)
		rounds[1] = [[stops[1], 1, 11.0], [Vector3(11.2, 0, z - back), 1, 10.0], [Vector3(13.4, 0, z), 2, 2.5]]
	plan_time = 0.0

## 걷기와 일하기를 이어 붙인 시간표. 공사가 끝나기 전에 트럭으로 돌아오도록 일하는 시간을 늘려 맞춘다
func _walk(from: Vector3, to: Vector3) -> Array:
	return [from.distance_to(to) / PACE, from, to, 0]

func _plan(i: int, duration: float) -> Dictionary:
	var there := []
	var points: Array = ways[i] + [stops[i]]
	for k in points.size()-1: there.append(_walk(points[k], points[k+1]))
	var home := []
	for k in range(points.size()-1, 0, -1): home.append(_walk(points[k], points[k-1]))
	var way := 0.0
	for seg in there: way += seg[0]
	var once := 0.0
	var toil := 0.0
	var circle: Array = rounds[i]
	for k in circle.size():
		once += circle[k][0].distance_to(circle[(k+1) % circle.size()][0]) / PACE
		toil += circle[k][2]
	var total: float = duration - DRIVE*2 - OUT[i]*2
	var spare: float = total - way*2 - 6.0
	var n := maxi(0, floori(spare / (once + toil)))
	var more: float = (spare / n - once) / toil if n > 0 else 0.0
	var loop := []
	for k in circle.size():
		if circle[k][1] > 0: loop.append([circle[k][2]*more, circle[k][0], circle[k][0], circle[k][1]])
		loop.append(_walk(circle[k][0], circle[(k+1) % circle.size()][0]))
	var last := [maxf(0.1, total - way*2) if n == 0 else 6.0, stops[i], stops[i], 1]
	return {"there":there, "loop":loop, "last":last, "home":home, "n":n, "way":way, "once":once + toil*more, "total":total}

func _piece(plan: Dictionary, k: int) -> Array:
	if k < 0: return []
	if k < plan.there.size(): return plan.there[k]
	k -= plan.there.size()
	var laps: int = plan.n * plan.loop.size()
	if k < laps: return plan.loop[k % plan.loop.size()]
	k -= laps
	if k == 0: return plan.last
	return plan.home[k-1] if k <= plan.home.size() else []

func _find(plan: Dictionary, t: float) -> Array:   # 지금 몇 번째 토막이고 그 안에서 몇 초째인지
	var k := 0
	if t >= plan.way:
		k = plan.there.size()
		t -= plan.way
		var lap: int = mini(plan.n, floori(t / plan.once))
		k += lap * plan.loop.size()
		t -= lap * plan.once
	while true:
		var seg := _piece(plan, k)
		if seg.is_empty(): return [k-1, _piece(plan, k-1)[0]]
		if t < seg[0]: return [k, t]
		t -= seg[0]
		k += 1
	return []

func _heading(seg: Array, other: float) -> float:
	return other if seg.is_empty() else atan2(seg[2].x-seg[1].x, seg[2].z-seg[1].z)

# 남은 시간에서 장면을 복원하므로 중간 저장이나 배속 변경 때도 따로 시계를 돌리지 않는다.
func pose(remaining: float, duration: float, dt: float) -> void:
	visible = remaining > 0
	if not visible: return
	var elapsed := duration - remaining
	if plan_time != duration:
		plan_time = duration
		plans = [_plan(0, duration), _plan(1, duration)]
	if towering: crane.pose(elapsed, duration, dt)
	var leg := minf(elapsed, remaining)
	var drive := smoothstep(0.0, DRIVE, leg)
	truck.position = park + Vector3(0, 0, -38.0 * (1.0 - drive))
	truck.rotation.z = 0.012 * sin(leg * 15.0) * sin(PI * drive)
	var size := smoothstep(DRIVE, DRIVE + WALK, leg)
	guides.visible = size > 0
	for group in guides.get_children():
		for part in group.get_children():
			part.scale = Vector3.ONE * maxf(0.001, size)
	for i in crew.size():
		var mole := crew[i]
		var gait = mole.get_node("Walk")
		var plan: Dictionary = plans[i]
		var t: float = elapsed - DRIVE - OUT[i]
		mole.visible = t > 0 and t < plan.total
		if not mole.visible: continue
		var now := _find(plan, t)
		var seg := _piece(plan, now[0])
		var before := _piece(plan, now[0]-1)
		var after := _piece(plan, now[0]+1)
		t = now[1]
		var work := 0.0
		if seg[3] == 0:
			mole.position = seg[1].lerp(seg[2], t / seg[0])
			var heading := _heading(seg, 0.0)
			# 길이 꺾이는 데서는 몸을 천천히 돌린다
			mole.rotation.y = heading if before.is_empty() or before[3] > 0 else lerp_angle(_heading(before, heading), heading, smoothstep(0.0, 0.5, t))
			gait.advance(PACE * minf(dt, seg[0]), dt)
		else:
			mole.position = seg[1]
			var settled := smoothstep(0.0, 0.7, t)
			var leaving := smoothstep(seg[0] - 0.7, seg[0], t)
			var face := 0.0 if seg[3] == 1 else (-PI * 0.5 if i == 0 else PI * 0.25)
			mole.rotation.y = lerp_angle(lerp_angle(_heading(before, face), face, settled), _heading(after, face), leaving)
			if seg[3] == 1: work = settled * (1.0 - leaving)
			gait.advance(0.0, dt)
		var arm: Node3D = gait.arms[1]
		var tool: Node3D = arm.get_node("Tool")
		# 망치는 벽돌 위로, 삽은 땅 쪽으로 내리친다.
		var phase := fposmod(elapsed / (1.38 if i == 0 else 1.94) + i * 0.4, 1.0)
		var strike := smoothstep(0.34, 0.51, phase) - smoothstep(0.59, 0.98, phase)
		gait.torso.rotation.x += work * (0.05 + 0.26 * strike)
		gait.torso.position.y -= work * 0.11 * strike
		arm.rotation.x = lerpf(-0.6, -1.94 + 1.38 * strike, work)
		tool.rotation.x = lerpf(1.35, (1.98 if i == 0 else 2.48) + 0.32 * strike, work)
		# 도구가 닿는 순간 벽돌 조각과 흙이 튀었다가 떨어진다.
		var flight := clampf((phase - 0.49) / 0.33, 0, 1)
		for j in 5:
			var chip := chips[i * 5 + j]
			chip.visible = work == 1.0 and flight > 0.0 and flight < 1.0
			if not chip.visible: continue
			var offset := Vector3(0.94, 0.52 if i == 0 else 0.05, 1.02)
			offset += Vector3(sin(j * 2.4), 0, cos(j * 2.4)) * flight * 0.74
			offset.y += (2.0 + 0.3 * j) * flight * (1.0 - flight)
			chip.position = offset
			chip.rotation.x = j + flight * TAU
			chip.scale = Vector3.ONE * (1.0 - flight * flight)
