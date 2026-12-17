extends RefCounted

const LEFT := -12.44
const CELL := 21.6 / 7
const RIGHT := 10.8 + CELL + 1.64
const REAR := -10.8 - 2 * CELL - 1.997
const PILLAR := RIGHT - 1.29
const PANEL := PILLAR - 1.07
const FRONT := 12.79
const SHADES := ["ba6646","cc7852","d48b60","ae5c43"]

const GREEN := "188567"
const ORANGE := "ff862c"
const CREAM := "fff3d5"
const DARK := "35484c"
const STEEL := "849293"
const FONT := preload("res://fonts/NanumGothicBold.ttf")

# 각 면의 로컬 +Z가 바깥. 벽과 함께 움직이는 부품은 한 번에 그린다.
var face: Node3D
var poses: Array[Transform3D] = []
var colors: Array[Color] = []

func install(rise: Node3D) -> void:
	face = Node3D.new()
	face.name = "ConvenienceExterior"
	rise.add_child(face)
	_band()
	_plinth()
	_front()
	var base := face
	var side := Node3D.new()
	base.add_child(side)
	side.position = Vector3(RIGHT - 0.4, 0, 10.8)
	side.rotation.y = PI / 2
	face = side
	_side()
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = BoxMesh.new()
	batch.instance_count = poses.size()
	for i in poses.size():
		batch.set_instance_transform(i, poses[i])
		batch.set_instance_color(i, colors[i])
	var parts := MultiMeshInstance3D.new()
	parts.multimesh = batch
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	parts.material_override = mat
	parts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	base.add_child(parts)

# 각 층의 바깥선까지 앞뒤 조각을 뻗고, 그 사이에 양옆 조각을 끼운다.
# 원본 앞 간판 받침이 오른벽보다 넓어 그 끝에서도 띠를 한 번 꺾는다.
func _band() -> void:
	_band_layer(5.47, 1.39, -0.48, 0.0, CREAM)
	_band_layer(5.47, 0.91, 0.0, 0.075, GREEN)
	for i in 3:
		_band_layer(5.47 + (i-1)*0.255, 0.11, 0.075, 0.15, ORANGE)

func _band_layer(y: float, h: float, inner: float, outer: float, tint: String) -> void:
	var l := LEFT - outer
	var r := RIGHT + outer
	var tip := RIGHT + 0.175 + outer
	var back := REAR - outer
	var front := 12.99 + outer
	var turn := 11.59 - outer
	var d := outer - inner
	var z0 := back + d
	var z1 := front - d
	_box((l+r)/2, y, back+d/2, r-l, h, d, tint)
	_box(l+d/2, y, (z0+z1)/2, d, h, z1-z0, tint)
	_box(r-d/2, y, (z0+turn)/2, d, h, turn-z0, tint)
	_box((r-d+tip)/2, y, turn+d/2, tip-r+d, h, d, tint)
	_box(tip-d/2, y, (turn+d+z1)/2, d, h, z1-turn-d, tint)
	if tint == CREAM:
		_box((l+tip)/2, y, front-d/2, tip-l, h, d, tint)
	else:
		for span in [[l,-3.35],[4.05,tip]]:
			_box((span[0]+span[1])/2, y, front-d/2, span[1]-span[0], h, d, tint)

func _box(x: float, y: float, z: float, w: float, h: float, d: float, tint: String, angle := 0.0) -> void:
	var basis := Basis(Vector3.BACK, angle) * Basis.from_scale(Vector3(w,h,d))
	poses.append(face.transform * Transform3D(basis, Vector3(x,y,z)))
	colors.append(Color(tint))

func _disc(x: float, y: float, z: float, radius: float, tint: String) -> void:
	var disc := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.06
	mesh.radial_segments = 24
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mesh.material = mat
	disc.mesh = mesh
	disc.rotation.x = PI/2
	disc.position = Vector3(x,y,z)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face.add_child(disc)

func _sign(x: float, z: float) -> void:
	_box(x,5.47,z,7.6,1.76,0.24,CREAM)
	_box(x,5.47,z+0.13,7.38,1.56,0.08,GREEN)
	var label := Label3D.new()
	label.font = FONT
	label.font_size = 128
	label.pixel_size = 0.011
	label.text = "편의점"
	label.modulate = Color(CREAM)
	label.outline_size = 3
	label.outline_modulate = Color(CREAM)
	label.position = Vector3(x+0.79,5.49,z+0.2)
	face.add_child(label)
	_disc(x-2.38,5.25,z+0.21,0.39,ORANGE)
	for i in 4:
		_disc(x-2.95+i*0.38,5.99-absf(i-1.5)*0.18,z+0.21,0.16,ORANGE)

# 기둥의 가장 넓은 몰딩보다 바깥에 줄눈 면을 맞춘다.
func _plinth() -> void:
	var base := face
	# 유리 아래 두 단은 안쪽으로 후퇴하고, 양쪽 기둥은 네 단으로 감싼다.
	_bricks(-11.2, -1.74, 11.91, 2, 0.12)
	_bricks(1.74, PILLAR, 11.91, 2, 0.12)
	_bricks(LEFT, -11.2, FRONT, 4, 0.52, true)
	_bricks(PILLAR, RIGHT, FRONT, 4, 0.52, true)
	for dir in [-1,1]:
		var side := Node3D.new()
		base.add_child(side)
		face = side
		side.rotation.y = dir * PI/2
		var edge := RIGHT if dir > 0 else -LEFT
		var a := -FRONT if dir > 0 else REAR
		var b := -REAR if dir > 0 else FRONT
		_bricks(a+0.52, b-0.52, edge, 4, 0.52, false, Vector2(0.52, 0.52))
		# 앞 기둥에서 창 아래로 돌아가는 짧은 면
		var x := -11.2 if dir > 0 else -PILLAR
		if dir > 0:
			_bricks(-FRONT+0.52, -11.91, x, 4, 0.16, false, Vector2(0.52, 0))
		else:
			_bricks(11.91, FRONT-0.52, x, 4, 0.16, false, Vector2(0, 0.52))
	var back := Node3D.new()
	base.add_child(back)
	face = back
	back.rotation.y = PI
	_bricks(-RIGHT, -LEFT, -REAR, 4, 0.52, true)
	face = base

func _bricks(left: float, right: float, z: float, rows: int, depth: float, corner := false, extension := Vector2.ZERO) -> void:
	_box((right+left)/2, rows*0.19, z-depth/2, right-left, rows*0.38, depth, "e6c5a2")
	var lip := 0.08 if corner else 0.0
	_box((left+right)/2, rows*0.38, z+(0.08-depth)/2, right-left+2*lip, 0.07, depth+0.08, "95543c")
	# 모서리에서는 벽돌 표면만 연장해 줄눈 바탕과 윗마감이 겹치지 않게 한다.
	left -= extension.x
	right += extension.y
	var count := maxi(1, roundi((right-left)/0.98))
	var pitch := (right-left)/count
	for row in rows:
		for i in count + row%2:
			var start := left + (i - (row%2)*0.5)*pitch
			var a := maxf(left, start) + 0.0175
			var b := minf(right, start+pitch) - 0.0175
			if corner:
				if i == 0: a = left-0.045
				if i == count+row%2-1: b = right+0.045
			_box((a+b)/2, 0.19+row*0.38, z+0.0225, b-a, 0.34, 0.045, SHADES[(i*7+row+i/3)%4])

func _poster(x: float, z: float, art: Texture2D, paper: String) -> void:
	_box(x,2.78,z,1.96,2.45,0.15,"945537")
	_box(x,2.78,z+0.09,1.78,2.27,0.06,CREAM)
	_box(x,2.78,z+0.13,1.57,2.04,0.04,paper)
	_box(x,1.97,z+0.16,1.11,0.1,0.03,CREAM)
	var picture := Sprite3D.new()
	picture.texture = art
	picture.pixel_size = 1.52 / maxi(art.get_width(),art.get_height())
	picture.position = Vector3(x,2.9,z+0.19)
	face.add_child(picture)

func _lamp(x: float, z: float) -> void:
	_box(x,4.34,z,0.25,0.38,0.32,DARK)
	_box(x,4.44,z+0.28,0.16,0.14,0.6,DARK)
	_box(x,4.32,z+0.53,0.55,0.22,0.49,DARK)
	_box(x,4.16,z+0.53,0.43,0.16,0.39,"ffdf87")

func _front() -> void:
	_sign(0.35,13.08)
	# 유리 양 끝의 불투명 패널에만 액자 설치
	for x in [-10.1,PANEL]:
		_box(x,2.68,11.85,2.55,3.87,0.24,"eadfc8")
		_lamp(x,12.05)
	_poster(-10.1,12.03,preload("res://art/blender_ui/icecream.png"),"68c9c1")
	_poster(PANEL,12.03,preload("res://art/blender_ui/cupramen.png"),"ffa755")
	for x in [-5.7,5.6,9.2]:
		_box(x,2.46,11.72,0.14,3.13,0.13,"50867b")

func _side() -> void:
	_sign(8.1,0.57)
	for x in [3,6,17,27.8]:
		_lamp(x,0.1)
	_poster(3,0.08,preload("res://art/blender_ui/bananamilk.png"),"f2bc51")
	_poster(6,0.08,preload("res://art/blender_ui/cupcoffee.png"),"87c9bd")
	for x in [12,27.5]:
		_box(x,3.47,0.14,2.46,1.48,0.32,STEEL)
		_box(x,3.47,0.32,2.22,1.25,0.08,DARK)
		for i in 5:
			_box(x,3.03+0.22*i,0.4,2.18,0.1,0.21,"b0bcba")
	# 실외기 받침대와 배관, 계량기
	for x in [19.3,22.1]:
		_box(x,2.69,0.65,0.18,0.17,1.32,DARK)
		_box(x,2.35,0.15,0.18,0.75,0.28,DARK)
	_box(20.7,3.72,0.67,3.82,1.93,1.28,"d4d6cb")
	_disc(20.13,3.72,1.35,0.83,DARK)
	for i in 8:
		_box(20.13,3.72,1.4,1.61,0.045,0.04,STEEL,i*PI/8)
	_disc(20.13,3.72,1.46,0.25,"b8c5c4")
	for i in 6:
		_box(21.83,3.14+i*0.22,1.34,0.96,0.1,0.09,STEEL)
	for i in 2:
		var x := 24.0+i*1.42
		var y := 3.65+i*0.63
		_box((22.5+x)/2,y,0.27,x-22.5,0.15,0.2,STEEL)
		_box(x,(y+2.5)/2,0.27,0.15,y-2.35,0.2,STEEL)
		_box(x,2.4,0.3,1.03,1.18,0.56,STEEL)
		_box(x,2.4,0.61,0.84,0.98,0.1,"ccd3ce")
		_disc(x,2.53,0.72,0.3,DARK)
		_box(x,2.53,0.77,0.34,0.14,0.04,CREAM)
