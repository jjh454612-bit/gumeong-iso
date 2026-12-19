extends Node3D

const DIR := "res://shop3d/models/works/"
const PARK := Vector3(-6.5, 0, -17.6)
const DRIVE := 5.5
const WALK := 2.5
# 망치는 뒤 가림벽 안쪽, 삽은 오른쪽 가림벽 바깥의 나무 전까지.
const STOPS := [Vector3(-1.5, 0, -15.3), Vector3(15.5, 0, -15.4)]

var park := PARK
var stops := STOPS.duplicate()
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
	_model("Bricks", STOPS[0] + Vector3(1.22, 0, 1.32), rear_guides)
	_model("Bricks", Vector3(5, 0, -15.5), rear_guides)
	_model("Barrier", Vector3(13.85, 0, 9.6), side_guides)
	for x in [11.7, 16.0]:
		_model("Cone", Vector3(x, 0, 9.6), side_guides)
	_model("Bricks", Vector3(12.3, 0, 5.7), side_guides)
	for i in STOPS.size():
		var mole := _model("Mole", STOPS[i], self)
		crew.append(mole)
		var gait := preload("res://shop3d/walk.gd").new()
		gait.bind(mole, "mole")
		var tool := _model("MoleHammer" if i == 0 else "MoleShovel", Vector3(0.34, -0.21, 0.16), gait.arms[1])
		tool.name = "Tool"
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

func fit_site(width: float, depth: float) -> void:
	park = PARK + Vector3.FORWARD * depth
	stops[0] = STOPS[0] + Vector3.FORWARD * depth
	stops[1] = STOPS[1] + Vector3.RIGHT * width
	rear_guides.position.z = -depth
	side_guides.position.x = width

# 남은 시간에서 장면을 복원하므로 중간 저장이나 배속 변경 때도 따로 시계를 돌리지 않는다.
func pose(remaining: float, duration: float, dt: float) -> void:
	visible = remaining > 0
	if not visible: return
	var elapsed := duration - remaining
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
		var t := leg - DRIVE - i * 0.35
		mole.visible = t > 0
		if not mole.visible: continue
		# 트럭 오른쪽과 가림벽 시작점 사이에서 안팎 두 길로 나눈다.
		var start := park + Vector3(3.4, 0, 2.3 if i == 0 else -1.1)
		var dest: Vector3 = stops[i]
		# 오른쪽 작업자는 뒷벽을 돌아서 이동하고 철수할 때도 같은 길을 따른다.
		var corner := Vector3(dest.x, 0, start.z)
		var distance := start.distance_to(dest) if i == 0 else start.distance_to(corner) + corner.distance_to(dest)
		var duration_walk := WALK if i == 0 else distance / 3.6
		var u := clampf(t / duration_walk, 0, 1)
		if i == 1:
			var split := start.distance_to(corner) / distance
			if u < split:
				dest = corner
				u /= split
			else:
				start = corner
				u = (u - split) / (1.0 - split)
		var route := dest - start
		mole.position = start.lerp(dest, u)
		var heading := atan2(route.x, route.z)
		if elapsed > remaining: heading -= PI
		var work := smoothstep(duration_walk, duration_walk + 0.45, t)
		mole.rotation.y = lerp_angle(heading, 0.0, work)
		gait.advance(distance * minf(dt, duration_walk) / duration_walk if u < 1 else 0.0, dt)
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
