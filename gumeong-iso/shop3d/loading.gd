extends CanvasLayer
# 가게 여는 동안 보여 주는 화면 (대표님 2026-12-27: 회색 화면 대신 우리 가게 그림과 팁, 아래에 막대와 0/100%)
# 오프닝 위로 부드럽게 나타나고, 가게가 뒤에서 다 준비되면 걷힌다. 그 사이 회색 화면이 보이지 않는다.

const SHOP := "res://shop3d/shop.tscn"
const FONT := preload("res://fonts/jua_centered.tres")
const Walk := preload("res://shop3d/opening.gd")
const ArtBox := preload("res://shop3d/art_box.gd")
const PHOTO := preload("res://art/loading/shop_2d.webp")   # 우리 구멍가게 안을 그린 그림 (제미나이, 대표님 2026-12-27)
# 바로 써먹을 수 있는 것만 (대표님 2026-12-27). 모두 게임 규칙과 맞는지 확인한 것
const TIPS := [
	"같은 가구를 여러 개 놓아도 매력도는 안 올라요",
	"가구를 강화하면 매력도도 같이 올라요",
	"쓰레기가 쌓이면 매력도가 떨어져요",
	"대화 스탯이 높은 알바가 단골을 잘 만들어요",
	"단골이 주는 선물로 가게나 집을 꾸밀 수 있어요",
	"줄이 길어지면 계산대부터 강화하세요",
	"물건 재고가 없으면 평점 1점을 받을 수도 있어요",
	"가격을 내리면 물품이 더 많이 팔릴 확률이 올라가요",
	"강화에 실패하면 성공 확률이 2%씩 올라요",
	"행운 스탯이 높은 알바가 다이아를 잘 받아요",
]
const CROP := 0.72     # 넓은 폰에서 위아래가 잘릴 때 위쪽을 더 잘라 아래 마룻바닥을 남긴다
const TIP_WIDTH := 330.0
const BAR := Vector2(TIP_WIDTH+78,20)   # 팁 판보다 양쪽으로 똑같이 39씩 길다. 숫자는 길이에 안 넣는다
const EDGE := 3.8      # 막대 나무 테두리 두께
const WAIST := 24.0    # 고양이 발 높이. 막대가 허리쯤에 온다 (대표님 2026-12-27)
const CAT := 0.56      # 채워지는 끝에 선 고양이. 막대보다 크다
const READ := 70.0    # 가게를 다 읽었을 때
const BUILT := 90.0   # 가게를 다 세웠을 때
const SETTLE := 8     # 가게가 처음 그려지는 동안 기다리는 장면 수
const FADE := 0.3

var cover := Control.new()
var bar := ProgressBar.new()
var count := Label.new()
var tip := ""
var cat := Control.new()
var stride := 0.0
var goal := 0.0
var shop: Node
var old: Node

## 오프닝 위에 덮고 가게를 연다
static func open(from: Node) -> void:
	var screen = load("res://shop3d/loading.gd").new()
	screen.old = from
	from.get_tree().root.add_child(screen)

func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(cover)
	if tip == "": tip = TIPS.pick_random()
	cover.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	cover.draw.connect(_paint)
	cover.resized.connect(cover.queue_redraw)
	# 막대만 화면 한가운데, 숫자는 그 오른쪽 밖
	var row := Control.new()
	row.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	row.offset_left = -BAR.x/2
	row.offset_right = BAR.x/2
	row.offset_top = -33
	row.offset_bottom = -13
	cover.add_child(row)
	var groove := Panel.new()
	groove.size = BAR
	groove.add_theme_stylebox_override("panel",ArtBox.make(preload("res://art/loading/bar.png"),Vector4(63,62,63,62),BAR.y/125.0))
	row.add_child(groove)
	bar.show_percentage = false
	bar.step = 0.0
	bar.position = Vector2.ONE*EDGE
	bar.size = BAR-Vector2.ONE*EDGE*2
	var fill := ArtBox.make(preload("res://art/loading/fill.png"),Vector4(42,42,42,42),(BAR.y-EDGE*2)/84.0)
	fill.inset = 0.01   # 아주 짧을 때도 동그라미는 지킨다
	bar.add_theme_stylebox_override("background",StyleBoxEmpty.new())
	bar.add_theme_stylebox_override("fill",fill)
	row.add_child(bar)
	cat.draw.connect(func(): Walk.walker(cat,0,Vector2(bar.position.x+maxf(bar.size.y,bar.size.x*bar.value/100.0),WAIST),stride,CAT,0.25))
	row.add_child(cat)
	count = _words("0/100%",15)
	count.position = Vector2(BAR.x+17,0)
	count.size = Vector2(72,BAR.y)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(count)
	# 팁 판: 글씨 길이와 상관없이 막대와 같은 폭의 한가운데
	var board := Panel.new()
	board.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	board.offset_left = -TIP_WIDTH/2
	board.offset_right = TIP_WIDTH/2
	board.offset_top = -92
	board.offset_bottom = -58
	board.add_theme_stylebox_override("panel",ArtBox.make(preload("res://art/loading/panel.png"),Vector4(50,50,50,50),0.17))
	cover.add_child(board)
	var words := _words(tip,15)
	words.add_theme_color_override("font_color",Color("5a3825"))
	words.add_theme_constant_override("outline_size",0)
	words.set_anchors_preset(Control.PRESET_FULL_RECT)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board.add_child(words)
	cover.modulate.a = 0.0
	var show := create_tween()
	show.tween_property(cover,"modulate:a",1.0,FADE)
	show.tween_callback(_begin)

func _paint() -> void:
	var whole := PHOTO.get_size()
	var zoom := maxf(cover.size.x/whole.x,cover.size.y/whole.y)
	var spare := whole*zoom-cover.size
	cover.draw_texture_rect(PHOTO,Rect2(Vector2(-spare.x*0.5,-spare.y*CROP),whole*zoom),false)

func _words(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font",FONT)
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",Color.WHITE)
	label.add_theme_color_override("font_outline_color",Color("482918"))
	label.add_theme_constant_override("outline_size",6)
	return label

func _input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()   # 걷히기 전에는 아무것도 안 눌린다

func _process(dt: float) -> void:
	# 한꺼번에 튀지 않게 목표까지 부드럽게 채운다. 뒤로 가는 일은 없다
	var step := minf(dt,0.05)
	bar.value = move_toward(bar.value,goal,maxf((goal-bar.value)*6.0,30.0)*step)
	count.text = "%d/100%%" % int(bar.value)
	stride += step*9.0
	cat.queue_redraw()

func _begin() -> void:
	if is_instance_valid(old): old.queue_free()   # 다 덮였으니 오프닝은 치운다
	var scene: PackedScene
	if ResourceLoader.load_threaded_request(SHOP) == OK:
		var part := []
		while ResourceLoader.load_threaded_get_status(SHOP,part) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			# 읽은 만큼 채우되, 큰 덩어리를 읽는 동안에도 조금씩 나아간다
			goal = maxf(float(part[0])*READ,minf(goal+get_process_delta_time()*14.0,READ-4.0))
			await get_tree().process_frame
		scene = ResourceLoader.load_threaded_get(SHOP)
	if scene == null: scene = load(SHOP)
	goal = READ
	await _reach()
	shop = scene.instantiate()
	get_tree().root.add_child(shop)
	get_tree().current_scene = shop
	goal = BUILT
	for i in SETTLE: await get_tree().process_frame
	goal = 100.0
	await _reach()
	await get_tree().create_timer(0.12,true,false,true).timeout
	var hide_cover := create_tween()
	hide_cover.tween_property(cover,"modulate:a",0.0,FADE)
	hide_cover.tween_callback(queue_free)

func _reach() -> void:
	while bar.value < goal-0.5: await get_tree().process_frame
	bar.value = goal
	count.text = "%d/100%%" % int(goal)
	await get_tree().process_frame
