extends "res://tools/dept_view.gd"
# 집 구경용 시점. 단추로 집을 바꾸면 크기에 맞게 확대가 바뀐다
var fits: Array[float] = []
var names: Array[String] = []
const NUDGE := [[-0.5,-1],[0.5,-0.5],[0.75,-1],[1.4,-1],[1.85,-1],[0.5,-1],[2,-0.5]]   # 글자마다 다른 여백 보정 (왼쪽, 위)
func show_floor(n: int):
	super(n)
	zoom = fits[n]
	pan = Vector3(0,1.6,0)
	place()
func slide(delta: Vector2):
	var keep := pan
	super(delta)
	var k := zoom/get_viewport().get_visible_rect().size.y
	var forward := Vector3(cam.basis.z.x,0,cam.basis.z.z).normalized()
	pan = keep-cam.basis.x*delta.x*k-forward*delta.y*k/sin(deg_to_rad(pitch))
	pan = pan.clamp(Vector3(-40,1.6,-34),Vector3(40,1.6,34))
func buttons():
	var layer := CanvasLayer.new()
	add_child(layer)
	for i in names.size():
		var b := Button.new()
		b.text = names[i]
		b.add_theme_font_override("font",load("res://fonts/Jua-Regular.ttf"))
		b.add_theme_font_size_override("font_size",18)
		b.position = Vector2(14,18+i*47)
		b.focus_mode = Control.FOCUS_NONE
		for state in ["normal","hover","pressed"]:
			var box := StyleBoxFlat.new()
			box.bg_color = Color("2f2926") if state != "pressed" else Color("6b5442")
			box.set_corner_radius_all(10)
			box.content_margin_top = 3+maxf(0,NUDGE[i][1])
			box.content_margin_bottom = maxf(0,-NUDGE[i][1])
			box.content_margin_left = maxf(0,NUDGE[i][0])
			box.content_margin_right = maxf(0,-NUDGE[i][0])
			b.add_theme_stylebox_override(state,box)
		b.size = Vector2(104.5 if i in [1,3] else 104.0,41.5 if i in [0,3,4,5] else 41.0)   # 글자 점 수가 홀수면 칸도 반 점 크게
		b.pressed.connect(show_floor.bind(i))
		layer.add_child(b)
