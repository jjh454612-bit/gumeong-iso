extends Control

const STREET = preload("res://art/opening/street_loop.png")
const CLOUDS = [
	preload("res://art/opening/cloud_1.png"),
	preload("res://art/opening/cloud_2.png"),
	preload("res://art/opening/cloud_3.png"),
	preload("res://art/opening/cloud_4.png"),
	preload("res://art/opening/cloud_5.png"),
	preload("res://art/opening/cloud_6.png"),
]
# Starting x fraction, centre y, width and drift speed.
const CLOUD_PATHS = [
	Vector4(0.37, 57, 137, 4), Vector4(0.76, 34, 98, 3),
	Vector4(1.08, 85, 79, 5), Vector4(0.10, 111, 91, 3.6),
	Vector4(0.57, 97, 67, 4.5), Vector4(1.34, 43, 128, 3.2),
]
const LEFT = preload("res://art/opening/branch_left.png")
const RIGHT = preload("res://art/opening/branch_right.png")
const WALKERS = [
	preload("res://art/opening/cat.png"),
	preload("res://art/opening/rabbit.png"),
	preload("res://art/opening/chick.png"),
	preload("res://art/opening/penguin.png"),
]
const MOVING_FEET := [true, true, true, true] # 고양이, 토끼, 병아리, 펭귄
const BODIES = [
	preload("res://art/opening/walk/cat_body.png"),
	preload("res://art/opening/walk/rabbit_body.png"),
	preload("res://art/opening/walk/chick_body.png"),
	preload("res://art/opening/walk/penguin_body.png"),
]
# 뒷발, 앞발 순서. 발 조각의 회전 중심과 몸에 붙는 점은 각 PNG의 좌상단 기준 픽셀.
# 원화에서 이미 벌어진 다리를 기본 각도로 모은 뒤 양쪽으로 흔든다.
const FEET = [
	[
		[preload("res://art/opening/walk/cat_foot_back.png"), Vector2(72,45), Vector2(155,384), -23],
		[preload("res://art/opening/walk/cat_foot_front.png"), Vector2(72,45), Vector2(191,384), 31],
	], [
		[preload("res://art/opening/walk/rabbit_foot_back.png"), Vector2(72,45), Vector2(119,453), -20],
		[preload("res://art/opening/walk/rabbit_foot_front.png"), Vector2(72,45), Vector2(154,453), 33],
	], [
		[preload("res://art/opening/walk/chick_foot_back.png"), Vector2(46,15), Vector2(130,376), -23],
		[preload("res://art/opening/walk/chick_foot_front.png"), Vector2(14,18), Vector2(146,381), 25],
	], [
		[preload("res://art/opening/walk/penguin_foot_back.png"), Vector2(33,22), Vector2(125,373), -9],
		[preload("res://art/opening/walk/penguin_foot_front.png"), Vector2(30,15), Vector2(146,379), 22],
	],
]
const HEIGHTS = [72.0, 78.0, 51.0, 61.0]
const STEPS = [22, 21, 25, 23]
const DURATION := 9.0
const LOGO_AT := 0.3 # 로고가 뜨는 시각 (대표님 2026-12-18: 거의 바로 뜨게)
const START_TIME := 0.6
# Original pan at 640×360, allowing for the half-ramp lost at startup.
const SPEED := (1493.0 - 640.0 * 430.0 / 360.0) / (DURATION - START_TIME / 2)
var pan := 0.0
var cloud_pan := PackedFloat64Array()
var prompt := Label.new()
const LETTERS = [
	preload("res://art/opening/logo/l0.png"), preload("res://art/opening/logo/l1.png"),
	preload("res://art/opening/logo/l2.png"), preload("res://art/opening/logo/l3.png"),
	preload("res://art/opening/logo/l4.png"), preload("res://art/opening/logo/l5.png"),
	preload("res://art/opening/logo/l6.png"),
]
# 원본 logo.png 좌표로 측정한 중심, 회전 전 크기, 시계 방향 각도.
const LOGO_SIZE := Vector2(693,433)
const LETTER_POSES = [
	[Vector2(114.25,163.25), Vector2(165.75,178), -7.5],
	[Vector2(255.5,147.75), Vector2(154.75,187), -2.5],
	[Vector2(407.5,146), Vector2(169.25,179.25), 2.25],
	[Vector2(549.25,160), Vector2(163.5,174.5), 7.25],
	[Vector2(204,310.75), Vector2(141.25,164), -3.0],
	[Vector2(337,308.25), Vector2(149,164.5), 0.0],
	[Vector2(465.5,311.5), Vector2(140.5,161.5), 4.0],
]
const PLATE_TIME := 0.35
const POP_STEP := 0.05
const POP_TIME := 0.28
const WAVE_STEP := 0.14
const JUMP_TIME := 0.30
const SQUASH_TIME := 0.14
var logo: TextureRect
var letters: Array[TextureRect] = []
var elapsed := 0.0
var breeze := 0.0
var end_time := 0.0
var entering := false

func _ready() -> void:
	ShopAudio.start_opening()
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	cloud_pan.resize(CLOUDS.size())
	prompt.hide()
	prompt.text = "화면을 터치해 주세요"
	prompt.accessibility_name = prompt.text
	prompt.add_theme_font_override("font", preload("res://fonts/jua_centered.tres"))
	prompt.add_theme_font_size_override("font_size", 20)
	prompt.add_theme_color_override("font_color", Color("482918"))
	prompt.add_theme_color_override("font_outline_color", Color.WHITE)
	prompt.add_theme_constant_override("outline_size", 6)
	add_child(prompt)
	prompt.reset_size()

func _process(delta: float) -> void:
	breeze += delta
	var start := clampf((breeze - delta) / START_TIME, 0, 1)
	var end := minf(breeze / START_TIME, 1)
	var distance := SPEED * (delta - START_TIME * (end - start) * (1 - (start + end) / 2))
	pan = fposmod(pan + distance, STREET.get_width())
	for i in CLOUDS.size():
		var path: Vector4 = CLOUD_PATHS[i]
		var drift := delta * path.w + distance * _zoom() * (0.09 + i * 0.008)
		cloud_pan[i] = fposmod(cloud_pan[i] + drift, size.x * 1.5 + path.z)
	if elapsed < LOGO_AT:
		elapsed = minf(elapsed + delta, LOGO_AT)
		if elapsed >= LOGO_AT:
			_show_logo()
	else:
		end_time += delta
		_arrange_end()
	queue_redraw()

func _input(event: InputEvent) -> void:
	if (event is InputEventScreenTouch and event.pressed and not event.canceled) or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		get_viewport().set_input_as_handled()
		if elapsed < LOGO_AT:
			_show_logo()
		elif end_time >= 0.4:
			begin()

func _show_logo() -> void:
	elapsed = LOGO_AT
	logo = TextureRect.new()
	logo.texture = preload("res://art/opening/logo/plate.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.size = Vector2(258,161)
	logo.pivot_offset = logo.size / 2
	add_child(logo)
	var ratio := logo.size / LOGO_SIZE
	for i in LETTERS.size():
		var letter := TextureRect.new()
		letter.texture = LETTERS[i]
		letter.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		letter.size = LETTER_POSES[i][1] * ratio
		letter.rotation_degrees = LETTER_POSES[i][2]
		letter.pivot_offset = letter.size * Vector2(0.5,1)
		logo.add_child(letter)
		letters.append(letter)
	_arrange_end()
	prompt.show()
	logo.scale = Vector2.ONE * 0.75
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(logo,"scale",Vector2.ONE,PLATE_TIME)

func _animate_letters() -> void:
	var last := letters.size() - 1
	var wave := end_time - PLATE_TIME - last * POP_STEP - POP_TIME
	var cycle := last * WAVE_STEP + JUMP_TIME + SQUASH_TIME + 1.5
	for i in letters.size():
		var letter := letters[i]
		var pop := end_time - PLATE_TIME - i * POP_STEP
		letter.visible = pop >= 0
		if not letter.visible:
			continue
		# 아래쪽 축을 기준으로 회전해도 정지 중심이 원본과 일치하도록 보정.
		var center: Vector2 = LETTER_POSES[i][0] * logo.size / LOGO_SIZE
		letter.position = center - letter.pivot_offset + Vector2(0, letter.size.y / 2).rotated(letter.rotation)
		letter.scale = Vector2.ONE
		if pop < POP_TIME:
			letter.scale = Tween.interpolate_value(Vector2.ONE * 0.15, Vector2.ONE * 0.85,
				pop, POP_TIME, Tween.TRANS_BACK, Tween.EASE_OUT)
		elif wave >= 0:
			var t := fposmod(wave, cycle) - i * WAVE_STEP
			if t >= 0 and t < JUMP_TIME:
				var u := t / JUMP_TIME
				letter.position.y -= letter.size.y * 0.15 * 4 * u * (1 - u)
			elif t >= JUMP_TIME and t < JUMP_TIME + SQUASH_TIME:
				var squash := sin(PI * (t - JUMP_TIME) / SQUASH_TIME)
				letter.scale += Vector2(0.06, -0.10) * squash

func _arrange_end() -> void:
	var phase := end_time * TAU / 1.6
	logo.position = Vector2(size.x / 2, size.y * 0.36) - logo.pivot_offset
	_animate_letters()
	prompt.position = Vector2(size.x / 2, size.y * 0.92 - sin(phase) * 2.5) - prompt.size / 2
	prompt.modulate.a = 0.675 + 0.325 * cos(phase)

func _zoom() -> float:
	return maxf(size.y / 430.0, size.x / STREET.get_width())

func _draw() -> void:
	var zoom := _zoom()
	var extent := STREET.get_size() * zoom
	var offset := Vector2(-pan * zoom, size.y * 0.88 - 530 * zoom)
	_draw_sky()
	draw_texture_rect(STREET, Rect2(offset, extent), false)
	draw_texture_rect(STREET, Rect2(offset + Vector2(extent.x, 0), extent), false)
	var stride := minf(66 * zoom, size.x * 0.1)
	var t := fposmod(breeze, DURATION * 2) / DURATION
	for i in WALKERS.size():
		_draw_walker(i, size.x * 0.45 + (1.5 - i) * stride, t, zoom)
	var branch_scale := minf(0.44, size.x / 1200)
	draw_set_transform(Vector2(-8,-10), sin(breeze * 1.23) * 0.043, Vector2.ONE * branch_scale)
	draw_texture(LEFT, Vector2.ZERO)
	draw_set_transform(Vector2(size.x + 8,-10), sin(breeze * 1.04 + 2) * 0.04, Vector2.ONE * branch_scale)
	draw_texture(RIGHT, Vector2(-RIGHT.get_width(),0))
	_draw_petals()
	draw_set_transform(Vector2.ZERO, 0)

func _draw_sky() -> void:
	var top := Color("b9e2ef")
	var bottom := Color("fff8e7")
	draw_polygon([Vector2.ZERO, Vector2(size.x,0), size, Vector2(0,size.y)], [top, top, bottom, bottom])
	for i in CLOUDS.size():
		var path: Vector4 = CLOUD_PATHS[i]
		var tex: Texture2D = CLOUDS[i]
		var dims := tex.get_size() * (path.z / tex.get_width())
		var x := path.x * size.x - cloud_pan[i]
		x = fposmod(x + dims.x / 2, size.x * 1.5 + dims.x) - dims.x / 2
		draw_texture_rect(tex, Rect2(Vector2(x,path.y) - dims / 2, dims), false)

func _draw_walker(i: int, x: float, t: float, zoom: float) -> void:
	walker(self, i, Vector2(x, size.y * 0.88), t * STEPS[i] * PI, zoom)

## 걷는 동물 하나. 로딩 화면의 고양이도 이걸로 그린다
static func walker(on: CanvasItem, i: int, foot: Vector2, phase: float, zoom: float, soft := 1.0) -> void:
	var hop := absf(sin(phase))
	var squash := maxf(0.0, 1.0 - hop * 4.0)
	var stretch := (0.065 * hop - 0.11 * squash) * soft   # soft가 작으면 덜 눌린다
	var h: float = HEIGHTS[i]
	var tex: Texture2D = BODIES[i] if MOVING_FEET[i] else WALKERS[i]
	var w := h * tex.get_width() / tex.get_height()
	on.draw_set_transform(foot, 0, Vector2(1, 0.22) * zoom)
	on.draw_circle(Vector2.ZERO, w * 0.42, Color(0.24, 0.13, 0.09, 0.23 - hop * 0.07))
	foot.y -= hop * h * 0.095 * zoom
	var sway := sin(phase) * 0.07
	var body_scale := Vector2(1 - stretch, 1 + stretch) * zoom
	if MOVING_FEET[i]:
		var pixel := h / tex.get_height()
		var origin := Vector2(tex.get_width() * 0.5, tex.get_height())
		var leg_scale := Vector2.ONE.lerp(body_scale / zoom, 0.25) * pixel * zoom
		for side in 2:
			var part: Array = FEET[i][side]
			var pivot: Vector2 = part[1]
			var hip: Vector2 = part[2]
			var direction := 1.0 if side == 1 else -1.0
			var swing := sin(phase) * direction
			var offset := (hip - origin) * pixel * body_scale
			var lift := maxf(0, cos(phase) * direction)
			offset += Vector2(swing * 0.052, -lift * 0.028) * h * zoom
			on.draw_set_transform(foot + offset.rotated(sway), sway + deg_to_rad(part[3] - swing * 20), leg_scale)
			on.draw_texture(part[0], -pivot)
	on.draw_set_transform(foot, sway, body_scale)
	on.draw_texture_rect(tex, Rect2(-w / 2, -h, w, h), false)

func _draw_petals() -> void:
	for i in 24:
		var a := breeze * (1.5 + 0.17 * (i % 6)) + i * 7.1
		var fall := fposmod(i * 91.7 + breeze * (18 + i % 13), size.y + 16)
		var x := fposmod(i * 173.4 + breeze * (13 + i % 9), size.x + 16) - 8
		if i < 10:
			var origin := minf(135, size.x * 0.22) * (0.3 + 0.07 * i)
			x = origin + fall * 0.55 if i % 2 == 0 else size.x - origin - fall * 0.28
		var pos := Vector2(x + sin(a) * 9, fall + cos(a) * 4 - 8)
		draw_set_transform(pos, a * 0.8, Vector2(1, 0.16 + 0.42 * absf(cos(a))))
		draw_circle(Vector2.ZERO, 2.5 + i % 3, Color(1, 0.68, 0.75, 0.77), true, -1, true)

func begin() -> void:
	if entering:
		return
	entering = true
	await get_tree().create_timer(0.22).timeout
	preload("res://shop3d/loading.gd").open(self)   # 가게 그림과 팁을 보여 주며 가게를 연다
