extends Node3D
# 백화점 한 층 구경용 시점: 끌면 이동, 휠이나 두 손가락으로 확대, 오른쪽 단추로 끌면 돌리기
var cam := Camera3D.new()
var yaw := 45.0
var pitch := 38.0
var zoom := 46.0
var pan := Vector3(0,0,0)
var fingers := {}
var back: Array[Node3D] = []   # 뒤쪽(-z)에 선 벽: 뒤에서 볼 때 숨긴다
var left: Array[Node3D] = []
var floors: Array[Node3D] = []
func show_floor(n: int):
	for i in floors.size(): floors[i].visible = i == n
func buttons():
	var layer := CanvasLayer.new()
	add_child(layer)
	for i in floors.size():
		var b := Button.new()
		b.text = "%d층" % (i+1) if i < 5 else ["큰 매장","영화관"][i-5]
		b.add_theme_font_override("font",load("res://fonts/Jua-Regular.ttf"))
		b.add_theme_font_size_override("font_size",26)
		b.position = Vector2([20,96,172,248,324,20,139][i],20 if i < 5 else 82)
		b.size = Vector2([68,68,67,67,68,111,100][i],54)  # 글씨가 정확히 가운데 오는 폭
		b.focus_mode = Control.FOCUS_NONE
		for state in ["normal","hover","pressed"]:
			var box := StyleBoxFlat.new()
			box.bg_color = Color("2f2926") if state != "pressed" else Color("6b5442")
			box.set_corner_radius_all(10)
			box.content_margin_top = 5 if i < 6 else 4  # 글씨체가 위로 떠서 보정
			box.content_margin_left = 0
			box.content_margin_right = 0
			b.add_theme_stylebox_override(state,box)
		b.pressed.connect(show_floor.bind(i))
		layer.add_child(b)
func _ready():
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.far = 400
	cam.current = true
	place()
func place():
	cam.size = zoom
	cam.rotation_degrees = Vector3(-pitch,yaw,0)
	cam.position = pan+cam.basis.z*120.0
	for w in back: w.visible = cam.basis.z.z > -0.02
	for w in left: w.visible = cam.basis.z.x > -0.02
func slide(delta: Vector2):
	var k := zoom/get_viewport().get_visible_rect().size.y
	var forward := Vector3(cam.basis.z.x,0,cam.basis.z.z).normalized()
	pan += -cam.basis.x*delta.x*k-forward*delta.y*k/sin(deg_to_rad(pitch))
	pan = pan.clamp(Vector3(-24,0,-32),Vector3(24,0,32))
func _unhandled_input(e):
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: zoom = maxf(10,zoom*0.9)
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom = minf(80,zoom*1.1)
	elif e is InputEventMouseMotion:
		if e.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			yaw -= e.relative.x*0.3
			pitch = clampf(pitch+e.relative.y*0.2,18,70)
		elif e.button_mask & MOUSE_BUTTON_MASK_LEFT: slide(e.relative)
	elif e is InputEventScreenTouch:
		if e.pressed: fingers[e.index] = e.position
		else: fingers.erase(e.index)
	elif e is InputEventScreenDrag and fingers.size() == 2:
		var other: Vector2 = fingers[fingers.keys()[1] if fingers.keys()[0] == e.index else fingers.keys()[0]]
		zoom = clampf(zoom*fingers[e.index].distance_to(other)/maxf(1,e.position.distance_to(other)),10,80)
		fingers[e.index] = e.position
	place()
