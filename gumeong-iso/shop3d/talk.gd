extends RefCounted
## 대화 상자 하나: 얼굴, 이름표, 한 글자씩 나오는 말. 부엉이 투자자와 단골 손님이 같이 쓴다 (대표님 2026-12-24)
## 크기·자리·글씨는 대표님이 부엉이 창에서 정한 그대로 (2026-12-19)
const UIArt = preload("res://shop3d/ui_art.gd")
const CornerText = preload("res://shop3d/corner_text.gd")
const HEIGHT := 84.0
const FACE_MID := 41.8   # 상자 그림의 안쪽 테두리 가운데 높이 (아래에 얇은 턱이 있다)

var sim
var panel: ColorRect
var root: Control
var box: Panel
var face: TextureRect
var tag: Panel
var talk: Label
var more: Label
var line := ""
var finished := Callable()
var started := false   # 등장하는 동안 눌러서 말이 이미 시작됐는지
var typing: Tween
var blink: Tween

## 얼굴 사진: 손님·부엉이 모형을 찍어 {"tex", "view", "wide"(그림 높이에 견준 모형 폭)}로
static func portrait(shop, holder: Node, id: String, outfit := -1) -> Dictionary:
	var view := SubViewport.new()
	view.size = Vector2i(320,360)
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	holder.add_child(view)
	var actor: Node3D = shop.model(id, view, outfit)
	actor.rotation.y = 0.35
	var cam := Camera3D.new()
	view.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.rotation_degrees = Vector3(-6,0,0)
	var bounds := AABB()
	var first := true
	for part in view.find_children("*","MeshInstance3D",true,false):
		var area: AABB = (cam.transform.inverse()*part.global_transform)*part.get_aabb()
		bounds = area if first else bounds.merge(area)
		first = false
	cam.size = maxf(bounds.size.y,bounds.size.x*360.0/320.0)*1.04
	cam.position = cam.basis*(bounds.get_center()+Vector3.BACK*20)
	cam.environment = Environment.new()
	cam.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color = Color.WHITE
	cam.environment.ambient_light_energy = 0.72
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-40,-30,0)
	key.light_energy = 0.5
	view.add_child(key)
	return {"tex":view.get_texture(),"view":view,"wide":bounds.size.x/cam.size}

func _tw() -> Tween:
	return panel.create_tween().set_ignore_time_scale(true)

## 화면을 비우고 새로 짠다. face_x는 얼굴 그림의 자리(대화 상자 왼쪽 끝에서), lift만큼 얼굴을 더 올린다
func build(game, holder: ColorRect, tex: Texture2D, who: String, face_x: float, lift := 0.0) -> void:
	sim = game
	panel = holder
	for child in panel.get_children():
		if child is SubViewport: continue
		panel.remove_child(child)
		child.queue_free()
	var sw: float = sim.SW
	var sh: float = sim.SH
	root = Control.new()
	root.position = Vector2(-floorf((sw-360.0)*0.5),0)
	root.size = Vector2(sw,sh)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(root)
	# 대화 상자: 화면 아래쪽에 넓게
	var bw := minf(sw-28, 400.0)  # 대화 상자 크기 줄임 (대표님 2026-12-19)
	box = Panel.new()
	box.position = Vector2(round((sw-bw)/2), sh-HEIGHT-12)
	box.size = Vector2(bw, HEIGHT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE   # 누르기는 화면 전체가 받는다
	box.texture_filter = UIArt.FILTER
	box.add_theme_stylebox_override("panel",UIArt.card_box())
	root.add_child(box)
	# 얼굴: 상자 왼쪽에 서서 위로 솟음. 상자 왼쪽 끝 밖으로 나온 팔은 잘라 낸다 (대표님 2026-12-19)
	face = TextureRect.new()
	face.texture = tex
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.size = Vector2(124,140)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := Control.new()
	frame.clip_contents = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.position = Vector2(box.position.x, box.position.y-face.size.y+36-lift)
	frame.size = Vector2(face.size.x+40, box.position.y-frame.position.y+20)
	root.add_child(frame)
	root.move_child(frame, 0)
	face.position = Vector2(face_x,20)
	frame.add_child(face)
	# 이름표는 얼굴 밑 (대표님 2026-12-19)
	tag = Panel.new()
	tag.size = Vector2(96,24)
	tag.position = Vector2(box.position.x, box.position.y-12)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.texture_filter = UIArt.FILTER
	tag.add_theme_stylebox_override("panel",UIArt.pill(Color("7a4319")))
	root.add_child(tag)
	sim._catalog_caption(tag,who,Rect2(0,0,96,24),12).add_theme_color_override("font_color",Color("ffe9b8"))
	# 대사: 한 글자씩
	talk = sim._catalog_caption(box,"",Rect2(28,16,box.size.x-56,HEIGHT-24),15)
	sim._speech(talk,15)
	talk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	talk.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	talk.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	more = sim._catalog_caption(box,"▼",Rect2(box.size.x-28,HEIGHT-26,20,20),12)
	more.add_theme_color_override("font_color",Color("c07a3a"))
	more.hide()

## 등장: 상자는 아래에서, 얼굴은 옆에서. 그다음 말을 시작한다
func enter(text: String, then: Callable) -> void:
	var box_y := box.position.y
	box.position.y += 40
	box.modulate.a = 0
	face.position.x -= 50
	face.modulate.a = 0
	tag.modulate.a = 0
	line = text
	finished = then
	started = false
	talk.text = text
	talk.visible_ratio = 0.0
	_aim(text)
	var t := _tw().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(box,"position:y",box_y,0.28)
	t.tween_property(box,"modulate:a",1.0,0.15)
	t.tween_property(face,"position:x",face.position.x+50,0.32).set_delay(0.06)
	t.tween_property(face,"modulate:a",1.0,0.15).set_delay(0.06)
	t.tween_property(tag,"modulate:a",1.0,0.15).set_delay(0.18)
	t.chain().tween_callback(func(): if not started: say(text,then))

func say(text: String, then: Callable) -> void:
	if not is_instance_valid(talk): return
	started = true
	line = text
	finished = then
	if blink: blink.kill()
	more.hide()
	more.position.y = HEIGHT-26
	talk.text = text
	talk.visible_ratio = 0.0
	if typing: typing.kill()
	_aim(text)
	typing = _tw()
	typing.tween_property(talk,"visible_ratio",1.0,text.length()*0.035)
	typing.tween_callback(_done)

## 두 줄이든 세 줄이든 글자 외곽의 가운데를 상자 가운데에 맞춘다
func _aim(text: String) -> void:
	var l := talk
	var off: Vector2 = await CornerText.drift(l)
	if not is_instance_valid(l) or l.text != text: return
	var scale: float = l.get_viewport().get_stretch_transform().get_scale().y
	l.position = ((Vector2(box.size.x/2,FACE_MID)-l.size/2-off)*scale).round()/scale

## 화면을 누르면 남은 말이 한 번에 나온다. 이미 다 나왔으면 false
func skip() -> bool:
	if not is_instance_valid(talk) or talk.visible_ratio >= 1.0: return false
	started = true
	if typing: typing.kill()
	talk.visible_ratio = 1.0
	_done()
	return true

func _done() -> void:
	if not is_instance_valid(more) or more.visible: return
	more.show()
	blink = more.create_tween().set_ignore_time_scale(true).set_loops()
	blink.tween_property(more,"position:y",more.position.y+3,0.35)
	blink.tween_property(more,"position:y",more.position.y,0.35)
	if finished.is_valid(): finished.call()

## 고르기 칸처럼 오른쪽에서 밀려 나오는 움직임
func slide(c: Control) -> void:
	c.show()
	var x := c.position.x
	c.position.x += 30
	c.modulate.a = 0
	var t := _tw().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(c,"position:x",x,0.25)
	t.tween_property(c,"modulate:a",1.0,0.15)

static func tapped(e: InputEvent) -> bool:
	return e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT
