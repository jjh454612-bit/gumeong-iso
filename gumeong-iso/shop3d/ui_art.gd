extends RefCounted
## 제미나이 그림 UI 부품을 창에 입히는 도우미 (대표님 2026-12-21: 꾸밈은 코드 말고 늘 제미나이 그림)

const ArtBox = preload("res://shop3d/art_box.gd")
const CornerText = preload("res://shop3d/corner_text.gd")
const FRAME = preload("res://shop3d/ui_art/n_frame.png")
const CARD = preload("res://shop3d/ui_art/n_card.png")   # 밝은 카드 (얇은 베이지 테두리)
const PANEL = preload("res://shop3d/ui_art/n_panel.png")   # 카드 안쪽 베이지 칸
const HELP = preload("res://shop3d/ui_art/n_help.png")
const KNOB = preload("res://shop3d/ui_art/n_knob.png")
const CARET = preload("res://shop3d/ui_art/n_caret.png")   # 접기 꺾쇠 (시안에서 오림)
const CLOSE = preload("res://shop3d/ui_art/n_close.png")
const PHOTO = preload("res://shop3d/ui_art/photo.png")
const STAR_ON = preload("res://shop3d/ui_art/star_on.png")
const STAR_SKY = preload("res://shop3d/ui_art/star_sky.png")   # 6강부터: 같은 별 그림을 하늘색으로 (tools/make_sky_star.gd)
const STAR_OFF = preload("res://shop3d/ui_art/star_off.png")
const TITLE = preload("res://shop3d/ui_art/n_plate.png")
const ARROW_DOWN = preload("res://shop3d/ui_art/arrow_down.png")   # 줄어듦(좋아짐)
const ARROW_UP = preload("res://shop3d/ui_art/arrow_up.png")   # 늘어남

const FRAME_SCALE := 0.4   # 나무 테두리 약 8칸, 안쪽 줄까지 14칸
const PAD := Vector2(6,6)   # 나무 테두리만큼 창을 넓히고 안쪽 내용을 그만큼 민다
const PAD_WIDE := Vector2(13,13)   # 내용이 가장자리까지 차 있는 창: 귀퉁이 장식에 안 닿게
const PLATE_Y := -15.0   # 간판 가운데가 나무 테두리에 걸침 (대표님 2026-12-22: 반쯤 걸치게)
const FILTER := CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

static func frame() -> StyleBox:
	return ArtBox.make(FRAME,Vector4(75,75,75,75),FRAME_SCALE)

## 밝은 카드 판
static func card_box() -> StyleBox:
	return ArtBox.make(CARD,Vector4(40,40,40,40),0.25)

## 누를 수 없는 정보 줄: 납작한 샌드 칸
static func info_row() -> StyleBox:
	return ArtBox.make(PANEL,Vector4(40,40,40,40),0.2)

## 그림 한 장을 가로세로 같은 비율로 (사진틀·배지)
static func picture(parent: Control, tex: Texture2D, area: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.texture_filter = FILTER
	t.position = area.position
	t.size = area.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t

## 그림마다 다른 둘레 여백을 잘라 내고 실제 모양을 칸 가운데에 꽉 맞춘다 (대표님 2026-12-24)
static var trims := {}
static func fitted(parent: Control, id: String, tex: Texture2D, area: Rect2) -> TextureRect:
	var icon := picture(parent,tex,area)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_fit(icon,id,tex)
	return icon

static func _fit(icon: TextureRect, id: String, tex: Texture2D) -> void:
	if not trims.has(id):
		if DisplayServer.get_name()=="headless": return
		icon.hide()
		if tex is ViewportTexture:   # 3D 사진은 찍힌 다음에 잘라 낸다
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			if not is_instance_valid(icon): return
		if not trims.has(id):
			var img := tex.get_image()
			if img.is_compressed(): img.decompress()
			var mask := BitMap.new()
			mask.create_from_image_alpha(img,0.3)   # 거의 투명한 그림자 끝은 모양으로 치지 않는다
			var solid := Rect2i()
			for poly in mask.opaque_to_polygons(Rect2i(Vector2i.ZERO,img.get_size()),4.0):
				for p in poly:
					var dot := Rect2i(Vector2i(p),Vector2i.ZERO)
					solid = dot if solid==Rect2i() else solid.merge(dot)
			if not solid.has_area(): solid = Rect2i(Vector2i.ZERO,img.get_size())
			if tex is ViewportTexture:
				img = img.get_region(solid)
				img.generate_mipmaps()
				trims[id] = ImageTexture.create_from_image(img)
			else:   # 그림 파일은 베끼지 않고 그 자리만 보여 준다 (기억 공간 아끼기)
				var part := AtlasTexture.new()
				part.atlas = tex
				part.region = solid
				trims[id] = part
	icon.texture = trims[id]
	icon.show()

## 목록 줄 왼쪽의 정해진 틀: 동그란 받침 36칸과 그 안에 드는 그림. 줄마다 이 자리, 글씨는 NAME_X 부터 (대표님 2026-12-24)
const NAME_X := 54.0
static func badge(row: Control, id: String, tex: Texture2D, room := Vector2(27,27)) -> TextureRect:
	picture(row,CIRCLE,Rect2(8,5,36,36))
	return fitted(row,id,tex,Rect2(Vector2(26,23)-room/2,room))

## 가구 카드(92×76)의 세로 자리: 이름 윗선과 값 아랫선이 안쪽 테두리에서 똑같이 떨어진다 (대표님 2026-12-24)
const CARD_TOP := 4.0
const CARD_TALL := 76.0
const CARD_COST := Rect2(0,56,92,16)   # 값이나 "보관 중"
const CARD_COIN := 12
const CARD_ACT := Rect2(13,54,66,15)   # 주황 버튼
const CARD_PIC := Rect2(17,22,58,32)
const CARD_PIC_ACT := Rect2(17,22,58,30)
const CARD_HEART := 32.0   # 매력도가 있으면 그림은 왼쪽, 매력도는 오른쪽 (서로 안 겹치게)

## 별 줄: 찬 별은 금색 별 그림, 빈 칸은 파인 별 그림. 5성 넘는 단계는 하늘색으로
static func stars(parent: Control, at: Vector2, px: float, step: float, level: int, max_stars: int) -> Control:
	var box := Control.new()
	box.position = at
	box.size = Vector2(step*(max_stars-1)+px,px)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.accessibility_name = "%d성" % level
	parent.add_child(box)
	for i in max_stars:
		var on := i < level
		picture(box,(STAR_SKY if i < level - max_stars else STAR_ON) if on else STAR_OFF,Rect2(i*step,0,px,px*266.0/278.0))
	return box

## 창 하나를 그림 틀로 바꾼다
## 크기를 나무 테두리만큼 넓히고 내용은 그대로 안쪽으로 민다. 제목은 명찰판, X는 오른쪽 위 귀퉁이에 걸침
static func dress(card: Control, heading: Label = null, pad := PAD) -> void:
	# 예전 코드 판(둥근 네모)이 새 틀 밑에 비치지 않게 모든 창에서 지운다 (대표님 2026-12-22: 예전 것 삭제)
	for c in card.draw.get_connections(): card.draw.disconnect(c.callable)
	card.texture_filter = FILTER
	var bg: Panel = null
	if card is Panel: card.add_theme_stylebox_override("panel",frame())
	else:
		# 옛 그림 판(직원 카드 등)은 그림을 지우고 같은 나무 틀을 뒤에 깐다
		if card is TextureRect: card.texture = null
		bg = Panel.new()
		bg.name = "ArtFrame"
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg.add_theme_stylebox_override("panel",frame())
		card.add_child(bg)
		card.move_child(bg,0)
	# 간판이 안쪽으로 내려오는 만큼 위 여백을 더 준다
	var top := 6.0 if pad == PAD_WIDE else 0.0
	card.position -= pad+Vector2(0,top)
	card.size += pad*2+Vector2(0,top)
	for child in card.get_children():
		if child is Control and child != bg: child.position += pad+Vector2(0,top)
	if bg:
		bg.position = Vector2.ZERO
		bg.size = card.size
	if heading:
		# 나무 간판은 창 위 가운데 (대표님이 고른 시안 2026-12-22). 글씨는 크림색에 갈색 테두리
		heading.add_theme_font_size_override("font_size",18)
		heading.add_theme_color_override("font_color",Color("fff3d6"))
		heading.add_theme_color_override("font_outline_color",Color("7a4319"))
		heading.add_theme_constant_override("outline_size",5)
		var font: Font = heading.get_theme_font("font")
		var w := maxf(140.0,roundf((font.get_string_size(heading.text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+76.0)/2.0)*2.0)
		var plate := Panel.new()
		plate.name = "TitlePlate"
		plate.position = Vector2(roundf((card.size.x-w)/2.0),PLATE_Y)
		plate.size = Vector2(w,38)
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.texture_filter = FILTER
		plate.add_theme_stylebox_override("panel",ArtBox.make(TITLE,Vector4(100,60,100,60),0.24))
		card.add_child(plate)
		card.move_child(plate,heading.get_index())
		heading.position = plate.position
		heading.size = plate.size
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		CornerText.center(card,[heading])
	var x: Button = null
	for child in card.get_children():
		if child is Button and child.accessibility_name == "닫기": x = child
	if x:
		var art := TextureButton.new()
		art.texture_normal = CLOSE
		art.ignore_texture_size = true
		art.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		art.texture_filter = FILTER
		art.accessibility_name = "닫기"
		# 오른쪽 위 귀퉁이 장식을 완전히 덮는다
		art.position = Vector2(card.size.x-28,-8)
		art.size = Vector2(36,36)
		# 예전 X 버튼은 지우고, 거기 달려 있던 닫기 동작만 그림 X로 옮긴다
		for c in x.pressed.get_connections(): art.pressed.connect(c.callable)
		card.add_child(art)
		x.free()

## 그림 둘레의 투명 여백을 잘라낸 그림 (사진틀 안을 꽉 채우려고)
static func trimmed(tex: Texture2D) -> Texture2D:
	if tex == null: return tex
	var img := tex.get_image()
	if img == null: return tex
	if img.is_compressed(): img.decompress()
	# 거의 투명한 그림자 픽셀(알파 0.15 미만)은 여백으로 본다
	var lo := Vector2i(img.get_width(),img.get_height())
	var hi := Vector2i(-1,-1)
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x,y).a >= 0.15:
				lo = lo.min(Vector2i(x,y)); hi = hi.max(Vector2i(x,y))
	var used := Rect2i(lo,hi-lo+Vector2i.ONE)
	if used.size.x <= 0 or used.size.y <= 0: return tex
	return ImageTexture.create_from_image(img.get_region(used))

const BTN_YELLOW = preload("res://shop3d/ui_art/n_btn_orange.png")
const BTN_RED = preload("res://shop3d/ui_art/n_btn_red.png")
const BTN_CREAM = preload("res://shop3d/ui_art/n_btn_cream.png")
const BTN_BLUE = preload("res://shop3d/ui_art/n_btn_grey.png")
const TRACK = preload("res://shop3d/ui_art/n_track.png")
const PILL = preload("res://shop3d/ui_art/n_pill.png")

## 버튼에 제미나이 그림 판을 입힌다 (주황: 보통, 연회색: 보조·다이아, 빨강·크림은 art로)
static func button(b: Button, blue := false, art: Texture2D = null, tint := Color.WHITE) -> Button:
	var box = ArtBox.make(art if art else (BTN_BLUE if blue else BTN_YELLOW),Vector4(36,34,36,38),0.25)
	box.tint = tint
	box.content_margin_top = 2   # 전체 최소 높이를 유지하고 아래 턱까지 포함한다.
	box.content_margin_bottom = 2
	for state in ["normal","hover","pressed","disabled","focus","hover_pressed"]:
		b.add_theme_stylebox_override(state,box)
	b.texture_filter = FILTER
	if b.has_meta("pressable"): return b   # 판만 바꿀 때 누름 동작이 겹쳐 붙지 않게
	b.set_meta("pressable",true)
	# 눌렀을 때 살짝 들어가 보이게, 못 누르면 흐리게
	b.button_down.connect(func(): b.pivot_offset = b.size/2; b.scale = Vector2.ONE*0.96)
	b.button_up.connect(func(): b.scale = Vector2.ONE)
	b.pivot_offset = b.size/2
	return b

## 못 누르는 버튼은 흐리게 (그림 판은 그대로)
static func dim(b: Button) -> void:
	b.modulate = Color(1,1,1,0.55) if b.disabled else Color.WHITE

## 막대 바탕 (샌드 홈)과 흰 알약 채움 (색은 곱해서)
static func track() -> StyleBox:
	return ArtBox.make(TRACK,Vector4(26,20,26,20),0.25)

static func pill(tint: Color, inset := 0.0) -> StyleBox:
	var box = ArtBox.make(PILL,Vector4(24,17,24,17),0.25)
	box.tint = tint
	box.inset = inset
	return box

const CIRCLE = preload("res://shop3d/ui_art/n_circle.png")   # 물건 그림 뒤 베이지 동그라미
const ROW_STEP := 50.0   # 목록 한 줄 46 + 사이 4

## 목록 창 판 (시안 2026-12-22): 폭 384, 안쪽 목록 높이 inner. 간판과 나무 틀은 다 채운 뒤 dress()로
static func place(card: Control, screen_h: float, inner: float) -> void:
	card.size = Vector2(384,24+inner+14)
	card.position = Vector2(-12,roundf((screen_h-card.size.y)/2.0)+3)

## 탭이 있는 목록 창에서 줄이 놓이는 판. 네 줄이 딱 맞고 위로 탭이 이어진다 (대표님 2026-12-27)
const BOARD := Rect2(14,63,356,4*50-4+16)

## 목록 한 줄: 밝은 카드
static func list_row(parent: Control, y: float) -> Panel:
	var r := Panel.new()
	r.position = Vector2(0,y)
	r.size = Vector2(352,46)
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	r.texture_filter = FILTER
	r.add_theme_stylebox_override("panel",card_box())
	parent.add_child(r)
	return r

## 주황 버튼 글씨: 크림색에 갈색 테두리 (발주 버튼과 같게)
static func orange_text(c: Control) -> void:
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_disabled_color"]:
		c.add_theme_color_override(state,Color("fff8e6"))
	c.add_theme_color_override("font_outline_color",Color("9a4f14"))
	c.add_theme_constant_override("outline_size",4)

## 도움말 "?"를 간판 글씨 바로 옆에 (dress 뒤에 부른다)
static func help_beside(card: Control, heading: Label) -> void:
	var help: Button = card.get_node_or_null("Help")
	var plate: Control = card.get_node_or_null("TitlePlate")
	if help == null or plate == null: return
	for c in help.draw.get_connections(): help.draw.disconnect(c.callable)
	for c in help.get_children(): c.free()
	var word := ceilf(heading.get_theme_font("font").get_string_size(heading.text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x)
	help.size = Vector2(36,36)
	help.position = plate.position+Vector2(roundf((plate.size.x+word)/2)-1,1)
	picture(help,HELP,Rect2(8,8,20,20))
	card.move_child(help,-1)

## 여러 개 중 하나를 고르는 버튼: 고른 것은 밝은 크림, 나머지는 어두운 베이지
static func segment(b: Button, on: bool) -> void:
	button(b,false,BTN_CREAM,Color.WHITE if on else Color(0.9,0.83,0.74))
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(state,Color("4a3426") if on else Color("8c7058"))
	b.add_theme_constant_override("outline_size",0)

## 별점 (소수점까지): 빈 별 위에 금색 별을 값만큼만
static func rating(parent: Control, at: Vector2, px: float, step: float, value: float) -> void:
	var tall := px*266.0/278.0
	for i in 5:
		picture(parent,STAR_OFF,Rect2(at.x+i*step,at.y,px,tall))
		var part := clampf(value-i,0.0,1.0)
		if part <= 0.0: continue
		var cut := AtlasTexture.new()
		cut.atlas = STAR_ON
		cut.region = Rect2(0,0,STAR_ON.get_width()*part,STAR_ON.get_height())
		picture(parent,cut,Rect2(at.x+i*step,at.y,px*part,tall))

const MUSIC = preload("res://shop3d/ui_art/n_music.png")
const MUSIC_OFF = preload("res://shop3d/ui_art/n_music_off.png")
const SPEAKER = preload("res://shop3d/ui_art/n_speaker.png")
const SPEAKER_OFF = preload("res://shop3d/ui_art/n_speaker_off.png")
const MOVE = preload("res://shop3d/ui_art/n_move.png")
const PREV = preload("res://shop3d/ui_art/n_prev.png")
const NEXT = preload("res://shop3d/ui_art/n_next.png")
const COIN_PLUS = preload("res://shop3d/ui_art/n_coin_plus.png")   # 더하기까지 한 장
const GEM_PLUS = preload("res://shop3d/ui_art/n_gem_plus.png")
const VACANCY = preload("res://shop3d/ui_art/n_vacancy.png")   # 직원 자리 비었음
const UP = preload("res://shop3d/ui_art/n_up.png")   # 층 버튼 화살표
const DOWN = preload("res://shop3d/ui_art/n_down.png")
const HEART = preload("res://shop3d/ui_art/n_heart.png")
const TAG = preload("res://shop3d/ui_art/n_tag.png")

## 메뉴 줄처럼 턱 없는 카드 버튼
static func card_button(b: Button) -> void:
	for state in ["normal","hover","pressed","disabled","focus","hover_pressed"]:
		b.add_theme_stylebox_override(state,card_box())
	b.texture_filter = FILTER
	b.pivot_offset = b.size/2
	b.button_down.connect(func(): b.pivot_offset = b.size/2; b.scale = Vector2.ONE*0.96)
	b.button_up.connect(func(): b.scale = Vector2.ONE)

## 작은 알약 꼬리표
static func tag_box(tint := Color.WHITE) -> StyleBox:
	var box = ArtBox.make(TAG,Vector4(44,42,44,42),0.2)
	box.tint = tint
	return box

## 그림 한 장이 곧 버튼. 누르는 자리는 grow만큼 넉넉하게
static func picture_button(parent: Control, tex: Texture2D, area: Rect2, name_text: String, grow := 0.0) -> Button:
	var b := Button.new()
	b.position = area.position-Vector2.ONE*grow
	b.size = area.size+Vector2.ONE*grow*2
	b.accessibility_name = name_text
	for state in ["normal","hover","pressed","disabled","focus","hover_pressed"]:
		b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	parent.add_child(b)
	var pic := picture(b,tex,Rect2(Vector2.ONE*grow,area.size))
	pic.name = "Pic"
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	b.pivot_offset = b.size/2
	b.button_down.connect(func(): b.scale = Vector2.ONE*0.94)
	b.button_up.connect(func(): b.scale = Vector2.ONE)
	return b

const WOOD = preload("res://shop3d/ui_art/n_wood.png")
const TRAY = preload("res://shop3d/ui_art/n_tray.png")
const TAB_ON = preload("res://shop3d/ui_art/n_tab_on.png")
const TAB_OFF = preload("res://shop3d/ui_art/n_tab_off.png")

## 건축 띠의 부품들 (2026-12-22)
static func wood() -> StyleBox: return ArtBox.make(WOOD,Vector4(56,56,56,56),0.4)
static func tray() -> StyleBox: return ArtBox.make(TRAY,Vector4(50,50,50,50),0.28)
static func tab(on: bool) -> StyleBox: return ArtBox.make(TAB_ON if on else TAB_OFF,Vector4(50,50,50,10),0.28)
## 왼쪽에 하트가 그려진 분홍 배지 (높이 14)
static func heart_badge() -> StyleBox: return ArtBox.make(HEART,Vector4(88,44,44,44),14.0/90.0)
static func small_orange() -> StyleBox: return ArtBox.make(BTN_YELLOW,Vector4(36,34,36,38),0.15)
