extends RefCounted

# 마당의 잔디와 도로는 -0.01, 실내 바닥은 0. 보도와 경계석은 한 평면으로 잇는다.
const TOP := -0.002
const CURB := 0.4
const FRONT := 10.8
const EDGE := 16.7
const ROAD := EDGE + CURB   # 주차장 없는 가게의 도로 시작선
const FAR := 400.0  # 마당 160 × 5
var paving := MeshInstance3D.new()
var surface := SurfaceTool.new()
# 주차장이 생기면 도로를 주차장 끝선까지 앞으로 보낸다 (대표님 2026-12-22: 주차장과 도로 안 겹치게)
var road := ROAD
var lawn_node: MeshInstance3D
var plain_lawn: ArrayMesh
var verge := MeshInstance3D.new()
var verge_rects: Array[Rect2] = []
var edges: Array[Vector2] = []   # 인도 안쪽 경계석이 지나가는 구간
var paved: Array[Vector2] = []   # 그중 건너편도 보도블록이라 선을 긋지 않는 구간

func setup(yard: Node3D, weather: Material) -> void:
	var walk := yard.get_node("LeftSidewalk")
	for piece in walk.get_children():
		piece.free()
	walk.add_child(paving)
	paving.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paving.material_overlay = weather
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://shop3d/sidewalk.gdshader")
	paving.material_override = finish

	# 원경에 복제하기 전에 마당에서 기존 보도·줄눈·경계석만 걷어낸다.
	var lawn: MeshInstance3D = yard.get_node("Lawn")
	var ground := ArrayMesh.new()
	for i in lawn.mesh.get_surface_count():
		var mat := lawn.mesh.surface_get_material(i)
		if mat.resource_name in ["B5A998","E6D7BE","EADCC5","E5D6C0","F8EBD4"]:
			continue
		var arrays := lawn.mesh.surface_get_arrays(i)
		# 도로 표시가 주차장·보도와 같은 높이에서 깜빡이지 않게 노면과 보도 사이에 둔다.
		if mat.resource_name in ["FAF1DD","FFCF62"]:
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for j in points.size():
				points[j].y -= 0.004
			arrays[Mesh.ARRAY_VERTEX] = points
		_append(ground, arrays, mat)
	lawn.mesh = ground
	lawn_node = lawn
	plain_lawn = ground
	yard.add_child(verge)
	verge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	verge.material_overlay = weather
	_begin()
	_street(-FAR, FAR)
	paving.mesh = surface.commit()

## 편의점 바닥은 인도 쪽으로 조금 나온다. 그만큼 인도를 도려내 두 면이 겹쳐 깜빡이지 않게 (대표님 2026-12-24)
func fit_floor(x0: float, x1: float, z1: float) -> void:
	_begin()
	_rect(-FAR, FRONT, x0, EDGE)
	_rect(x0, z1, x1, EDGE)
	_rect(x1, FRONT, FAR, EDGE)
	_rect(-FAR, EDGE, FAR, ROAD, true)
	paving.mesh = surface.commit()

## 도로와 건너편 잔디를 통째로 옮긴다. 양옆으로 이어 붙인 원경도 같은 모양을 쓴다.
func _move_road(to: float) -> void:
	road = to
	preload("res://shop3d/mart_parking.gd").road = to
	var moved := ArrayMesh.new()
	for i in plain_lawn.get_surface_count():
		var arrays := plain_lawn.surface_get_arrays(i)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for j in points.size():
			if points[j].z > 79.0: points[j].z = FAR   # 멀리 빠졌을 때 땅 끝 이음새가 안 보이게
			elif points[j].z > ROAD-0.05: points[j].z += road-ROAD
		arrays[Mesh.ARRAY_VERTEX] = points
		_append(moved, arrays, plain_lawn.surface_get_material(i))
	var before := lawn_node.mesh
	for part in lawn_node.get_parent().get_children():
		if part is MeshInstance3D and part.mesh == before: part.mesh = moved

## 다 깐 보도를 반영하고, 보도와 도로 사이 화단을 채운다.
func _finish() -> void:
	# 인도 안쪽 경계석. 양쪽이 다 보도블록인 구간은 흰 선 없이 잇는다 (대표님 2026-12-24)
	paved.sort_custom(func(a,b): return a.x < b.x)
	for e in edges:
		var at: float = e.x
		for p in paved:
			if p.x < at or p.y > e.y: continue
			_rect(at,EDGE,p.x,ROAD,true)
			_rect(p.x,EDGE,p.y,ROAD)
			at = p.y
		_rect(at,EDGE,e.y,ROAD,true)
	paving.mesh = surface.commit()
	verge.mesh = null
	if verge_rects.is_empty(): return
	var grass := SurfaceTool.new()
	grass.begin(Mesh.PRIMITIVE_TRIANGLES)
	grass.set_normal(Vector3.UP)
	for r in verge_rects:
		var a := Vector3(r.position.x,-0.01,r.position.y)
		var b := Vector3(r.end.x,-0.01,r.position.y)
		var c := Vector3(r.end.x,-0.01,r.end.y)
		var d := Vector3(r.position.x,-0.01,r.end.y)
		for p in [a,b,c,a,c,d]: grass.add_vertex(p)
	verge.mesh = grass.commit()
	verge.mesh.surface_set_material(0,plain_lawn.surface_get_material(0))

func _begin() -> void:
	verge_rects.clear()
	edges.clear()
	paved.clear()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_normal(Vector3.UP)
	_rect(-EDGE, -79.2, -FRONT, FRONT)
	_rect(-ROAD, -79.2, -EDGE, FRONT, true)

## 인도와 경계석. 어느 단계든 폭과 자리가 같다 (대표님 2026-12-22: 인도·도로는 그대로 두고 사이에 주차장만)
func _street(left: float, right: float) -> void:
	_rect(left, FRONT, right, EDGE)
	edges.append(Vector2(left,right))

## 주차장이 없는 자리: 인도와 도로 사이를 잔디로 채우고 도로 쪽에 경계석
func _beside(left: float, right: float, from := ROAD) -> void:
	var edge := road-CURB
	verge_rects.append(Rect2(left,from,right-left,edge-from))
	_rect(left, edge, right, road, true)

# 줄눈은 셰이더에서 같은 월드 좌표를 사용한다. 각 사각형은 모서리만 공유한다.
func _rect(x0: float, z0: float, x1: float, z1: float, curb := false) -> void:
	surface.set_uv(Vector2(float(curb), 0))
	var a := Vector3(x0, TOP, z0)
	var b := Vector3(x1, TOP, z0)
	var c := Vector3(x1, TOP, z1)
	var d := Vector3(x0, TOP, z1)
	for p in [a,b,c,a,c,d]:
		surface.add_vertex(p)

## 정류장과 지하철역 자리. 주차장 왼쪽 화단에 보도블록 터를 깐다 (대표님 2026-12-24)
var stop_x := 0.0      # 정류장 쉼터 가운데
var subway_x := 0.0    # 지하철역 가운데 (0이면 없음)
const SUBWAY_Z := 20.6
func _left_side(limit: float, subway: bool, joined := false) -> void:
	stop_x = minf(-9.0,limit-CURB-7.6)
	subway_x = stop_x-14.6 if subway else 0.0
	var at := -FAR
	if subway:
		var x0 := subway_x-5.0
		var x1 := subway_x+7.2
		var z1 := SUBWAY_Z+3.4
		_beside(at,x0-CURB)
		# 계단 구멍을 비워 두고 둘레만 깐다
		paved.append(Vector2(x0,x1))
		_rect(x0,ROAD,x1,SUBWAY_Z-2.4)
		_rect(x0,SUBWAY_Z+2.4,x1,z1)
		_rect(x0,SUBWAY_Z-2.4,subway_x-3.9,SUBWAY_Z+2.4)
		_rect(subway_x+4.5,SUBWAY_Z-2.4,x1,SUBWAY_Z+2.4)
		_rect(x0-CURB,ROAD,x0,z1,true)
		_rect(x1,ROAD,x1+CURB,z1,true)
		_rect(x0-CURB,z1,x1+CURB,z1+CURB,true)
		_beside(x0-CURB,x1+CURB,z1+CURB)
		at = x1+CURB
	var left := stop_x-5.4
	var right := stop_x+7.6
	_beside(at,left-CURB)
	_rect(left,ROAD,right,road-CURB)
	_rect(left-CURB,ROAD,left,road-CURB,true)
	_rect(right,ROAD,right+CURB,road-CURB,not joined)   # 옆도 보도블록이면 선 없이
	paved.append(Vector2(left,right+CURB if joined else right))
	_rect(left-CURB,road-CURB,right+CURB,road,true)
	_beside(right+CURB,limit)

## 앞뒤로 긴 것을 가로로 눕혀 가운데를 맞춘다
func _lay(part: MeshInstance3D, center: Vector3) -> void:
	part.rotation.y = PI/2
	var box: AABB = part.global_transform*part.get_aabb()
	var gap := center-box.get_center()
	part.global_position += Vector3(gap.x,0,gap.z)

func fit_parking(building: Node3D) -> void:
	var lot: MeshInstance3D = building.get_node("보도와주차장")
	var asphalt := _bounds(lot, "747477")
	for part in [lot, building.get_node("전기차충전기")]: part.position.z += ROAD-asphalt.position.z   # 인도 끝에 붙인다
	asphalt = _bounds(lot, "747477")
	_strip_slabs(lot, false)
	for part in [lot, building.get_node("전기차충전기")]:
		part.position.y += TOP - asphalt.end.y
	var left := asphalt.position.x
	var right := asphalt.end.x
	_move_road(asphalt.end.z)
	_begin()
	_street(-FAR, FAR)
	_rect(17.57, -23.83, 19.97, FRONT)
	# 가게 앞과 충전기 사이 잔디 자리는 카트 거치대. 카트는 도로와 나란히 가로로 (대표님 2026-12-24)
	_left_side(-12.6-CURB,false,true)
	var middle := left-CURB-4.9   # 충전 자리 경계석에 바로 붙인다
	# 정류장부터 충전 자리까지 잔디 없이 보도블록 (대표님 2026-12-24)
	paved.append(Vector2(-12.6-CURB,left-CURB))
	_rect(-12.6-CURB, ROAD, left-CURB, road-CURB)
	_rect(-12.6-CURB, road-CURB, left-CURB, road, true)
	var center := Vector3(middle,0,(ROAD+road-CURB)*0.5)
	var carts: MeshInstance3D = building.get_node("카트한줄")
	_lay(building.get_node("카트차양"),center)
	_lay(carts,center+Vector3(0,0,-0.85))
	var second: MeshInstance3D = carts.duplicate()
	second.name = "카트둘째줄"
	building.add_child(second)
	_lay(second,center+Vector3(0,0,0.85))
	# 쇠파이프 거치대는 앞쪽 카트만 잡아 주고 나머지는 뒤로 줄줄이 나온다
	var rack: Node3D = preload("res://shop3d/models/store/카트거치대.glb").instantiate()
	rack.name = "카트거치대"
	# 카트와 같은 은색이면 묻혀서, 지붕 기둥과 같은 진한 쇠 색
	var roof: Mesh = building.get_node("카트차양").mesh
	for i in roof.get_surface_count():
		if roof.surface_get_material(i).resource_name != "535960": continue
		for part in rack.find_children("*","MeshInstance3D",true,false): part.material_override = roof.surface_get_material(i)
	building.add_child(rack)
	rack.global_position = Vector3((carts.global_transform*carts.get_aabb()).position.x-0.2,TOP,center.z)
	_rect(left-CURB, ROAD, left, road, true)
	_rect(right, ROAD, right+CURB, road, true)
	_beside(right+CURB, FAR)
	_finish()

func fit_ramp(ramp: MeshInstance3D, department := false) -> void:
	for previous in paving.get_children(): previous.free()
	var lane := _bounds(ramp, "898984")
	var left := lane.position.x
	var right := lane.end.x
	var outer := right + 1.89
	_strip_slabs(ramp, true)
	ramp.position.y += TOP - lane.end.y
	_begin()
	# 회전 공간을 포함한 네 차종의 주차면. 경사로 왼쪽 경계석까지 보도를 잇는다.
	var lot := (preload("res://shop3d/models/store/백화점_주차장.glb") if department else preload("res://shop3d/models/store/대형마트_주차장.glb")).instantiate()
	paving.add_child(lot)
	lot.global_transform = Transform3D.IDENTITY
	var lots: Array[AABB] = []
	if department: lot.global_position=Vector3(3,0.12,-9.89)
	# 주차장 앞선을 인도 끝에 붙인다
	var front: AABB = lot.get_child(0).global_transform*lot.get_child(0).get_aabb() if department else _bounds(lot.get_child(0), "747477")
	lot.global_position.z += ROAD-front.position.z
	if department:
		for i in [0,17]:
			var part: MeshInstance3D=lot.get_child(i)
			lots.append(part.global_transform*part.get_aabb())
	else: lots.append(_bounds(lot.get_child(0), "747477"))
	_move_road(lots[0].end.z)
	_stretch(ramp, lane.end.z)
	_street(-FAR, left-CURB)
	_left_side(lots[0].position.x-CURB,true)
	for i in lots.size():
		var x0 := lots[i].position.x
		var x1 := lots[i].end.x
		var next := lots[i+1].position.x-CURB if i+1 < lots.size() else left-CURB
		_rect(x0-CURB, ROAD, x0, road, true)
		# 다음 주차장이나 경사로까지 남은 자리. 좁으면 경계석 하나로 잇는다.
		if next-x1 < CURB*2:
			_rect(x1, ROAD, next, road, true)
		else:
			_rect(x1, ROAD, x1+CURB, road, true)
			if department:   # 백화점 앞은 잔디 없이 보도로 잇는다 (대표님 2026-12-27)
				_rect(x1+CURB, ROAD, next, road-CURB)
				_rect(x1+CURB, road-CURB, next, road, true)
			else: _beside(x1+CURB, next)
	_rect(left-CURB, FRONT, left, road, true)
	_rect(right, -37.21, outer, FRONT)
	_rect(right, FRONT, right+CURB, road, true)
	_street(right+CURB, FAR)
	_beside(right+CURB, FAR)
	_finish()

## 경사로 바깥 끝을 새 도로 시작선까지 늘인다. 화살표와 기둥은 제자리.
func _stretch(ramp: MeshInstance3D, end: float) -> void:
	var longer := ArrayMesh.new()
	for i in ramp.mesh.get_surface_count():
		var arrays := ramp.mesh.surface_get_arrays(i)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for j in points.size():
			if (ramp.global_transform*points[j]).z > end-0.3: points[j].z += (road-end)/ramp.global_basis.get_scale().z
		arrays[Mesh.ARRAY_VERTEX] = points
		_append(longer, arrays, ramp.mesh.surface_get_material(i))
	ramp.mesh = longer

# 주차면의 실제 꼭짓점으로 경계석 위치를 정한다. 모델 좌표를 반올림하면 틈이 생긴다.
static func _bounds(part: MeshInstance3D, finish: String) -> AABB:
	for i in part.mesh.get_surface_count():
		if part.mesh.surface_get_material(i).resource_name != finish: continue
		var verts: PackedVector3Array = part.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		var box := AABB(verts[0], Vector3.ZERO)
		for point in verts: box = box.expand(point)
		return part.global_transform * box
	push_error("주차장 노면을 찾을 수 없습니다.")
	return AABB()

static func _append(mesh: ArrayMesh, arrays: Array, mat: Material) -> void:
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(mesh.get_surface_count()-1, mat)

# 중형마트의 줄눈과 바퀴 멈춤턱, 대형마트의 옆 보도와 지하 벽이 각각 한 재질을 공유한다.
static func _strip_slabs(part: MeshInstance3D, ramp: bool) -> void:
	var result := ArrayMesh.new()
	for i in part.mesh.get_surface_count():
		var mat := part.mesh.surface_get_material(i)
		if not ramp and mat.resource_name == "DED4C5": continue
		var arrays := part.mesh.surface_get_arrays(i)
		if mat.resource_name == "C1B8AC":
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var keep := PackedInt32Array()
			for j in range(0, indices.size(), 3):
				var p := part.global_transform * ((verts[indices[j]] + verts[indices[j+1]] + verts[indices[j+2]]) / 3.0)
				var wall := p.x < 39.55 or p.y > 0.03
				var stop := p.x > 12.0 and p.z > 15.0 and p.y > -0.1
				if (wall if ramp else stop):
					keep.append_array(indices.slice(j, j+3))
			arrays[Mesh.ARRAY_INDEX] = keep
		_append(result, arrays, mat)
	part.mesh = result
