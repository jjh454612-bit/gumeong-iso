extends RefCounted

const INK := Color("18354a")
const PAPER := Color("fff9e9")
const MINT := Color("92d9c4")
const SUN := Color("ffcf54")
const RED := Color("ff6656")

static func box(fill: Color, radius := 12, depth := 2, edge := INK) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.set_content_margin_all(0)
	b.set_corner_radius_all(mini(radius,10 if depth >= 4 else 6))
	b.border_color = edge.lerp(fill,0.66) if edge == INK else edge
	b.set_border_width_all(1)
	b.shadow_color = Color("11274119")
	b.shadow_size = 3 if depth >= 4 else 0
	b.shadow_offset.y = b.shadow_size
	return b

static func skin(c: Control, fill: Color, radius := 12, depth := 2) -> void:
	var style := box(fill,radius,depth)
	c.draw.connect(func(): c.draw_style_box(style,Rect2(Vector2.ZERO,c.size)))

static func awning(c: Control) -> void:
	var stripe := box(RED,5,0)
	stripe.corner_radius_top_left = 0
	stripe.corner_radius_top_right = 0
	var cream := stripe.duplicate() as StyleBoxFlat
	cream.bg_color = PAPER
	c.draw.connect(func():
		var count := 2*roundi(c.size.x/38)+1
		var w := (c.size.x-24)/count
		for i in count:
			c.draw_style_box(stripe if i%2==0 else cream,Rect2(12+i*w,0,w+1,10))
	)

static func sheet(c: Control) -> void:
	skin(c,PAPER,16,4)


# 공통 창 스타일
const TEXT := Color("4a3426")
const MUTED := Color("8c7058")
const DIM := Color("1e140fb3")   # 창 뒤를 더 어둡게 (제미나이: 팝업과 배경 경계가 헐거움, 2026-12-21)
const GAP := 4
const ROW_HEIGHT := 52
const ROW_STEP := ROW_HEIGHT + GAP
const HUD := "fffdf8f0"

static func surface(fill := "fffdf8", edge := "ebddc6", radius := 12) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.set_content_margin_all(0)
	style.bg_color = Color(fill)
	style.set_corner_radius_all(radius)
	if edge:
		style.set_border_width_all(1)
		style.border_color = Color(edge)
	return style

static func decorate(c: Control, style: StyleBoxFlat) -> void:
	c.draw.connect(func(): c.draw_style_box(style,Rect2(Vector2.ZERO,c.size)))

static func button(b: Button, fill := "fffdf8", edge := "ebddc6", ink := TEXT, radius := 12) -> void:
	var normal := surface(fill,edge,radius)
	b.add_theme_stylebox_override("normal",normal)
	b.add_theme_stylebox_override("hover",normal)
	b.add_theme_stylebox_override("pressed",surface("f3e8d6","dcc8a8",radius))
	b.add_theme_stylebox_override("disabled",surface("f3e8d6","ebddc6",radius))
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(state,ink)
	b.add_theme_color_override("font_disabled_color",MUTED)

static func item_row(parent: Control, y: int) -> Panel:
	var row := Panel.new()
	row.position.y = y
	row.size = Vector2(310,ROW_HEIGHT)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_stylebox_override("panel",surface("fffdf8","ebddc6",16))
	parent.add_child(row)
	return row

## 메뉴 버튼: 돈·다이아 칸과 같은 크림색 칸 + 갈색 둥근 선 세 줄 (굵기·간격·위아래 여백 똑같이)
## 윗줄 칸: 어두운 반투명 알약, 흰 글씨 (대표님 2026-12-17 참고 사진)
const HUD_DARK := "2e2118a6"
static func hud_pill() -> StyleBoxFlat:
	return surface(HUD_DARK,"",13)

static func menu_icon(c: Control) -> void:
	decorate(c,hud_pill())
	var line := StyleBoxFlat.new()
	line.bg_color = Color.WHITE
	line.set_corner_radius_all(1)
	c.draw.connect(func():
		# 26칸 기준: 선 길이 12, 굵기 2, 간격 3 → 위아래 여백 7로 대칭
		var w := 12.0
		var x := (c.size.x-w)*0.5
		var top := (c.size.y-12.0)*0.5
		for k in 3:
			c.draw_style_box(line,Rect2(x,top+k*5.0,w,2.0)))
