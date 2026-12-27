extends HBoxContainer
## HBox는 칸과 접근성 구조를 유지한다. 숫자는 Label이 갱신될 때만 화면 픽셀 단위로 배치한다.
const TextInk = preload("res://shop3d/corner_text.gd")
var _button: Button
var _title: Label

const SAMPLE := 4
const GAP := 3.0
static var alphabets := {}
static var icons := {}
var _picture: Texture2D
var _trimmed: Texture2D
var _destination: Rect2

func setup(amount: Label, auto_width: bool) -> void:
	if DisplayServer.get_name() == "headless": return
	# 카드 아래 가격, 매입·판매 칸, 지갑 등은 자기 칸을 유지한다.
	var b := get_parent_control()
	if b is Button and b.has_meta("pressable"):
		var label := get_child(0) as Label
		if not label:
			for child in b.get_children():
				if child is Label: label = child
		bind_button(b,label)
	amount.set_meta("live_text",true)  # CornerText가 숫자를 문자열별로 다시 확대·축소하지 않게 한다.
	# 독립된 칸은 글자 폭이 바뀌어도 늘리지 않는다. 자동 폭 줄만 HBox 최소 폭에 금액을 포함한다.
	if auto_width or get_parent() is Container:
		amount.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	amount.visible_characters = 0
	amount.draw.connect(_draw_amount.bind(amount))
	sort_children.connect(amount.queue_redraw)
	if not is_inside_tree(): await tree_entered
	get_viewport().size_changed.connect(amount.queue_redraw)

# 같은 글꼴·크기·테두리마다 한 번만 만든다. 기준선 원점에 맞춰 여백을 붙인 뒤
# 모든 숫자에 똑같은 축소율을 적용한다. 쉼표 꼬리와 부호는 줄 높이에 포함하지 않는다.
static func _alphabet(font: Font, px: int, outline: int) -> Dictionary:
	var rid := font.get_rids()[0]
	var key := [rid,px,outline]
	if alphabets.has(key): return alphabets[key]
	var ts := TextServerManager.get_primary_interface()
	var chars := {}
	var centers := []
	for c in "0123456789,-+":
		var glyph := ts.font_get_glyph_index(rid,px*SAMPLE,c.unicode_at(0),0)
		var layers := []
		var ink := Rect2()
		for stroke in ([outline,0] if outline else [0]):
			var sz := Vector2i(px,stroke)*SAMPLE
			ts.font_render_glyph(rid,sz,glyph)
			var idx := ts.font_get_glyph_texture_idx(rid,sz,glyph)
			var atlas := ts.font_get_texture_image(rid,sz,idx)
			var uv := Rect2i(ts.font_get_glyph_uv_rect(rid,sz,glyph))
			var offset := ts.font_get_glyph_offset(rid,sz,glyph)/SAMPLE
			var origin := offset.floor()
			var pad := Vector2i((offset-origin)*SAMPLE)
			var extent := Vector2i((Vector2(pad+uv.size)/SAMPLE).ceil())
			var img := Image.create_empty(extent.x*SAMPLE,extent.y*SAMPLE,false,atlas.get_format())
			img.blit_rect(atlas,uv,pad)
			img.resize(extent.x,extent.y,Image.INTERPOLATE_LANCZOS)
			img.fix_alpha_edges()
			if layers.is_empty():
				ink = TextInk.ink_bounds(img)
				img = img.get_region(ink)
				ink.position += origin
				origin = ink.position
			layers.append([ImageTexture.create_from_image(img),origin])
		chars[c] = { "ink":ink, "layers":layers, "advance":ts.font_get_glyph_advance(rid,px*SAMPLE,glyph).x/SAMPLE }
		if c.is_valid_int(): centers.append(ink.get_center().y)
	chars.mid = (centers.min()+centers.max())/2.0
	alphabets[key] = chars
	return chars

func _icon_size(icon: TextureRect, scale_px: float) -> Vector2:
	var size_px := Vector2i((icon.size*scale_px).round())
	if not _picture:
		_picture = icon.texture
		icon.texture = null
		icon.draw.connect(_draw_icon.bind(icon))
	var key := [_picture,size_px]
	if not icons.has(key):
		var img := _picture.get_image()
		if img.is_compressed(): img.decompress()
		if icon.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED:
			size_px = Vector2i((_picture.get_size()*minf(float(size_px.x)/_picture.get_width(),float(size_px.y)/_picture.get_height())).round())
		img.resize(size_px.x,size_px.y,Image.INTERPOLATE_LANCZOS)
		var box := TextInk.ink_bounds(img,0.5)
		icons[key] = ImageTexture.create_from_image(img.get_region(box))
	_trimmed = icons[key]
	return _trimmed.get_size()

func _draw_icon(icon: TextureRect) -> void:
	icon.draw_texture_rect(_trimmed,_destination,false)

func bind_button(b: Button, label: Label) -> void:
	_button = b
	_title = label
	var amount: Label = get_node("Amount")
	b.resized.connect(amount.queue_redraw)
	if label: label.set_meta("price_amount",amount)

# 부모마다 화면 점에 반올림된다. 가격 줄이나 제목 칸이 옮겨져도 버튼 원점으로 환산한다.
func _offset(node: Control, s: float) -> Vector2:
	var result := Vector2.ZERO
	while node != _button:
		result += (node.position.round()*s).round()
		node = node.get_parent_control()
	return result

func _button_start(s: float, width: float, height: float) -> Vector2:
	var center := (_button.size*s).round()/2
	var start := Vector2(ceilf(center.x-width/2-0.5),center.y)   # 딱 반 점이면 왼쪽으로 (버튼 그림 오른쪽 끝 한 점은 흐려서 안 보인다)
	var glyphs := _title.get_node_or_null("Ink") as TextureRect if _title else null
	if glyphs:
		var ink: Rect2 = glyphs.get_meta("bounds")
		var at := center-ink.size/2
		if position.y > 0 and get_parent() == _button:
			# 두 줄의 간격은 기존 줄 중심 거리로 정하고, 전체 높이를 가운데 맞춘다.
			var spacing := roundf((position.y+size.y/2-_title.position.y-_title.size.y/2)*s)
			var block_height := ceilf((ink.size.y+height)/2+spacing)
			var top := floorf(center.y-block_height/2)
			at.x = floorf(at.x)
			at.y = top
			start.y = top+block_height-height/2
		else:
			var gap := roundf((GAP if _title.get_parent() == self else 6.0)*s)
			at.x = floorf(center.x-(ink.size.x+gap+width)/2)
			start.x = at.x+ink.size.x+gap
			start.y = floorf(center.y-height/2)+height/2
		TextInk.place_button_ink(glyphs,(at.round()-ink.position-_offset(_title,s))/s)
	return start-_offset(self,s)

func _draw_amount(amount: Label) -> void:
	if amount.text.is_empty(): return
	var s := get_viewport().get_stretch_transform().y.y
	var chars := _alphabet(amount.get_theme_font("font"),roundi(amount.get_theme_font_size("font_size")*s),roundi(amount.get_theme_constant("outline_size")*s))
	var width := 0.0
	var ink := Rect2()
	var offsets := []
	for c in amount.text:
		if not chars.has(c): return
		var rect: Rect2 = chars[c].ink
		offsets.append(roundf(width))
		rect.position.x += roundf(width)
		ink = ink.merge(rect) if ink.has_area() else rect
		width += chars[c].advance
	var icon := get_node_or_null("Icon") as TextureRect
	var art := _icon_size(icon,s) if icon else Vector2.ZERO
	var gap := roundf(GAP*s)
	var total := ink.size.x + (art.x+gap if icon else 0.0)
	var title := get_child(0) as Label
	var prefix := title.size.x*s+gap if title and title != amount else 0.0
	# 글자 크기와 기준선은 유지하고, 폭이 좁은 매입 칸에서만 자간을 조금 좁힌다.
	var excess := total+prefix-size.x*s
	if excess > 0 and offsets.size() > 1:
		var tighten := minf(excess/(offsets.size()-1),s/3)
		for i in offsets.size(): offsets[i] -= roundf(i*tighten)
		total -= roundf((offsets.size()-1)*tighten)
	var left := (size.x*s-prefix-total)*0.5
	if alignment == ALIGNMENT_BEGIN: left = 0
	if alignment == ALIGNMENT_END: left = size.x*s-prefix-total
	if prefix: title.position.x = left/s
	var x := roundf(left+prefix)
	var mid := size.y*s/2
	if _button:
		var start := _button_start(s,total,art.y)
		x = start.x
		mid = start.y
	if icon:
		_destination = Rect2(Vector2(x,roundf(mid-art.y/2))/s,art/s)
		# 두 노드의 원점을 일치시켜 각자 픽셀에 맞춰질 때 생기는 간격 오차를 없앤다.
		icon.position = Vector2.ZERO
		icon.queue_redraw()
		x += art.x+gap
	amount.position = Vector2.ZERO
	var base := Vector2(x-ink.position.x,roundf(mid-chars.mid))
	var colors := [amount.get_theme_color("font_outline_color"),amount.get_theme_color("font_color")]
	var count: int = chars["0"].layers.size()
	for layer in count:
		for i in offsets.size():
			var part: Array = chars[amount.text[i]].layers[layer]
			var at: Vector2 = base+part[1]+Vector2(offsets[i],0)
			amount.draw_texture_rect(part[0],Rect2(at/s,part[0].get_size()/s),false,colors[2-count+layer])
