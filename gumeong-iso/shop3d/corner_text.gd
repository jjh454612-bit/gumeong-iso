extends RefCounted

# 노드 위치 자체는 게임 좌표로 반올림되므로 버튼 글씨는 그리기 좌표로 화면 한 점씩 옮긴다.
static func place_button_ink(glyphs: TextureRect, at: Vector2) -> void:
	if glyphs.texture:
		var tex := glyphs.texture
		glyphs.texture = null
		glyphs.position = Vector2.ZERO
		glyphs.draw.connect(func():
			glyphs.draw_texture_rect(tex,Rect2(glyphs.get_meta("at"),glyphs.size),false))
	glyphs.set_meta("at",at)
	glyphs.queue_redraw()

# 폰트의 줄 높이 대신 실제 글자 외곽을 기준으로 칸에 맞춘다.
# 창을 만들 때 한 번만 투명 판에 모아 그린다. 바뀌는 재고 숫자는 일반 Label을 쓴다.
## only를 주면 그 글씨들만(바뀌는 글씨 포함) 다시 그린다. 글씨가 바뀔 때마다 부르면 된다.
static func center(card: Control, only: Array = []) -> void:
	if DisplayServer.get_name() == "headless": return
	await card.get_tree().process_frame
	if not is_instance_valid(card): return
	if not card.is_visible_in_tree():
		for l in only: if is_instance_valid(l): _wipe(l)
		return
	var scale := card.get_viewport().get_stretch_transform().get_scale().y
	var sample_scale := clampf(scale*2,3,5)
	var sheet := SubViewport.new()
	sheet.transparent_bg = true
	sheet.disable_3d = true
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	card.add_child(sheet)
	var samples := {}
	var digits := {}
	var y := 0
	var width := 1
	var targets: Array = only if not only.is_empty() else card.find_children("*","Label",true,false)
	for item in targets:
		if not is_instance_valid(item): continue
		var l: Label = item
		if l.text.is_empty() or not l.is_visible_in_tree() or (only.is_empty() and l.has_meta("live_text")):
			if not only.is_empty(): _wipe(l)
			continue
		# 앞 글씨 그림은 새 그림이 다 될 때까지 둔다. 먼저 지우면 바뀔 때마다 글씨가 떨린다 (대표님 2026-12-25)
		var copy := Label.new()
		copy.add_theme_font_override("font",l.get_theme_font("font"))
		copy.add_theme_font_size_override("font_size",roundi(l.get_theme_font_size("font_size")*sample_scale))
		copy.add_theme_color_override("font_color",l.get_meta("ink_color",l.get_theme_color("font_color")))
		var outline := roundi(l.get_theme_constant("outline_size")*sample_scale)
		if l.has_meta("ink_outline"): outline = roundi(l.get_meta("ink_outline")*sample_scale)
		copy.add_theme_constant_override("outline_size",outline)
		copy.add_theme_color_override("font_outline_color",l.get_theme_color("font_outline_color"))
		copy.text = l.text
		if l.get_meta("even_ink",false) and l.visible_characters_behavior == TextServer.VC_CHARS_AFTER_SHAPING:
			copy.add_theme_constant_override("line_spacing",roundi(l.get_theme_constant("line_spacing")*sample_scale))
		copy.horizontal_alignment = l.horizontal_alignment   # 두 줄 글씨는 줄끼리도 가운데
		sheet.add_child(copy)
		copy.reset_size()
		if l.has_meta("steady"): _steady(copy)
		var pad := outline+4
		copy.position = Vector2(pad,y+pad)
		var size := Vector2i(copy.size.ceil())+Vector2i.ONE*pad*2
		samples[l] = [Rect2i(0,y,size.x,size.y),l.text]
		width = maxi(width,size.x)
		y += size.y
		if _number(l.text):   # 같은 글씨체로 0~9를 한 줄 더 그려 숫자의 공통 높이를 잰다
			var key := [copy.get_theme_font("font"),copy.get_theme_font_size("font_size"),outline]
			if not digits.has(key):
				var all := copy.duplicate()
				all.text = "0123456789"
				sheet.add_child(all)
				all.reset_size()
				all.position = Vector2(pad,y+pad)
				var room := Vector2i(all.size.ceil())+Vector2i.ONE*pad*2
				digits[key] = Rect2i(0,y,room.x,room.y)
				width = maxi(width,room.x)
				y += room.y
			samples[l].append(digits[key])
	sheet.size = Vector2i(width,maxi(1,y))
	await RenderingServer.frame_post_draw
	if not is_instance_valid(sheet) or not sheet.is_inside_tree(): return
	var page := sheet.get_texture().get_image()
	if page == null: return   # 화면 없이 돌릴 때
	sheet.queue_free()
	for item in samples:
		if not is_instance_valid(item): continue
		var l: Label = item
		if l.text != samples[l][1]:   # 그리는 사이 또 바뀌었다
			_wipe(l)
			continue
		var cell := page.get_region(samples[l][0])
		var ink := cell.get_used_rect()
		var tall: Image
		if not ink.has_area(): continue
		if samples[l].size() > 2:   # 숫자는 0~9 전체 높이로 똑같이 잘라, 값이 달라도 크기와 줄이 같다
			var line := page.get_region(samples[l][2]).get_used_rect()
			var extra := mini(line.size.y/4,mini(line.position.y,cell.get_height()-line.end.y))   # 쉼표 꼬리·빗금 자리
			ink = Rect2i(ink.position.x,line.position.y-extra,ink.size.x,line.size.y+extra*2)
			tall = page.get_region(samples[l][2]).get_region(Rect2i(line.position.x,ink.position.y,line.size.x,ink.size.y))
		var glyphs := TextureRect.new()
		glyphs.name = "Ink"
		glyphs.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		glyphs.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		glyphs.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# 글자마다 늘이거나 줄이지 않는다: 잉크 크기 그대로, 자리는 화면 점에 맞춰 가운데 (대표님 2026-12-24 "숫자 삐뚤빼뚤")
		var pixels := cell.get_region(ink)
		var target := Vector2i((Vector2(ink.size)/sample_scale*scale).round())
		glyphs.size = Vector2(target)/scale
		glyphs.position = ((l.size-glyphs.size)/2*scale).round()/scale
		if target.x < 1 or target.y < 1:
			glyphs.free()
			continue
		pixels.resize(target.x,target.y,Image.INTERPOLATE_LANCZOS)
		if l.get_meta("even_ink",false):
			# 칸과 글씨 폭·높이의 홀짝이 다르면 양쪽 여백이 한 점 차이 난다.
			var bounds := ink_bounds(pixels,0.5)
			var extra := Vector2i((l.size*scale).round()-bounds.size)%2
			if bounds.has_area() and extra != Vector2i.ZERO:
				pixels = pixels.get_region(Rect2i(bounds))
				target = pixels.get_size()+extra
				pixels.resize(target.x,target.y,Image.INTERPOLATE_LANCZOS)
				glyphs.size = Vector2(target)/scale
			# 밝은 이름표 글씨에는 투명 판의 가장자리 색이 다시 곱해지지 않게 한다.
			var color: Color = l.get_meta("ink_color",l.get_theme_color("font_color"))
			if color.get_luminance() > 0.5 and l.get_theme_constant("outline_size") == 0:
				for row in target.y:
					for col in target.x:
						color.a = pixels.get_pixel(col,row).a
						pixels.set_pixel(col,row,color)
		pixels.fix_alpha_edges()
		glyphs.texture = ImageTexture.create_from_image(pixels)
		if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT: glyphs.position.x = 0
		if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT: glyphs.position.x = l.size.x-glyphs.size.x
		_wipe(l)
		l.add_child(glyphs)
		var button := l.get_parent_control()
		if l.has_meta("price_amount"):
			glyphs.set_meta("bounds",ink_bounds(pixels,0.5))
			l.get_meta("price_amount").queue_redraw()
		elif button is Button and (l.name == "Caption" or (button.has_meta("pressable") and button.get_child_count() == 1)):
			var visible := ink_bounds(pixels,0.5)
			var at := ((button.size*scale).round()/2-visible.get_center()).floor()
			if button.icon and button.icon_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
				at.x = roundf(button.get_theme_stylebox("normal").content_margin_right*scale)
			place_button_ink(glyphs,(at-(l.position.round()*scale).round())/scale)
		else:   # 노드 자리는 게임 좌표(화면 3점)로 반올림되므로 화면 한 점 단위로 직접 그린다 (대표님 2026-12-25)
			var seen := ink_bounds(pixels,0.5)
			var middle := seen.get_center().y
			if tall:   # 숫자는 0~9가 실제로 보이는 높이의 가운데
				tall.resize(maxi(1,roundi(tall.get_width()/sample_scale*scale)),target.y,Image.INTERPOLATE_LANCZOS)
				middle = ink_bounds(tall,0.5).get_center().y
			var slip := (l.position-l.position.round())*scale
			var spot := (l.size*scale/2-Vector2(seen.get_center().x,middle)+slip-Vector2.ONE*0.5).ceil()   # 딱 반 점이면 왼쪽 위로
			if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT: spot.x = roundf(slip.x)-seen.position.x
			if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT: spot.x = roundf(l.size.x*scale+slip.x)-seen.end.x
			place_button_ink(glyphs,spot/scale)
		if not l.has_meta("ink_color"):
			l.set_meta("ink_color",l.get_theme_color("font_color"))
			l.set_meta("ink_outline",l.get_theme_constant("outline_size"))
		l.add_theme_color_override("font_color",Color.TRANSPARENT)
		l.add_theme_constant_override("outline_size",0)

## 글씨를 그대로 두고, 글자 외곽의 가운데가 칸 가운데에서 얼마나 벗어나는지 잰다 (한 글자씩 나오는 대사처럼 그림으로 못 바꾸는 글씨용)
static func drift(l: Label) -> Vector2:
	if DisplayServer.get_name() == "headless": return Vector2.ZERO
	var zoom: float = l.get_viewport().get_stretch_transform().get_scale().y   # 화면과 같은 배율이라야 글자 자리가 똑같다
	var sheet := SubViewport.new()
	sheet.transparent_bg = true
	sheet.disable_3d = true
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	sheet.size = Vector2i((l.size*zoom).ceil())
	var copy := Label.new()
	copy.add_theme_font_override("font",l.get_theme_font("font"))
	copy.add_theme_font_size_override("font_size",l.get_theme_font_size("font_size"))   # 글자 사이가 실제와 같게 크기는 그대로 두고 확대만
	copy.add_theme_constant_override("line_spacing",l.get_theme_constant("line_spacing"))
	copy.horizontal_alignment = l.horizontal_alignment
	copy.vertical_alignment = l.vertical_alignment
	copy.text = l.text
	copy.size = l.size
	copy.scale = Vector2.ONE*zoom
	sheet.oversampling_override = zoom
	sheet.add_child(copy)
	l.add_child(sheet)
	await RenderingServer.frame_post_draw
	if not is_instance_valid(sheet) or not sheet.is_inside_tree(): return Vector2.ZERO
	var ink := sheet.get_texture().get_image().get_used_rect()
	sheet.queue_free()
	return (Vector2(ink.get_center())+Vector2(ink.size%2)/2.0)/zoom-l.size/2 if ink.has_area() else Vector2.ZERO

# 색이 다른 글씨 여러 개(예: 등급 글자 + "등급")를 한 덩어리로 보고, 합친 외곽을 칸 가운데에 맞춘다.
static func center_group(box: Control) -> void:
	if DisplayServer.get_name() == "headless": return
	if not box.is_inside_tree(): return
	await box.get_tree().process_frame
	if not is_instance_valid(box) or not box.is_visible_in_tree(): return
	var scale := box.get_viewport().get_stretch_transform().get_scale().y
	var sample_scale := clampf(scale*2,3,5)
	var labels: Array = box.find_children("*","Label",true,false)
	if labels.is_empty(): return
	var sheet := SubViewport.new()
	sheet.transparent_bg = true
	sheet.disable_3d = true
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	sheet.size = Vector2i((box.size*sample_scale).ceil())+Vector2i(16,16)
	box.add_child(sheet)
	for l: Label in labels:
		var copy := Label.new()
		copy.add_theme_font_override("font",l.get_theme_font("font"))
		copy.add_theme_font_size_override("font_size",roundi(l.get_theme_font_size("font_size")*sample_scale))
		copy.add_theme_color_override("font_color",l.get_theme_color("font_color"))
		copy.add_theme_constant_override("outline_size",roundi(l.get_theme_constant("outline_size")*sample_scale))
		copy.add_theme_color_override("font_outline_color",l.get_theme_color("font_outline_color"))
		copy.horizontal_alignment = l.horizontal_alignment
		copy.vertical_alignment = l.vertical_alignment
		copy.text = l.text
		copy.position = l.position*sample_scale+Vector2(8,8)
		copy.size = l.size*sample_scale
		sheet.add_child(copy)
	await RenderingServer.frame_post_draw
	if not is_instance_valid(sheet) or not sheet.is_inside_tree(): return
	var page := sheet.get_texture().get_image()
	if page == null: return   # 화면 없이 돌릴 때
	sheet.queue_free()
	var ink := page.get_used_rect()
	if not ink.has_area(): return
	var glyphs := TextureRect.new()
	glyphs.name = "Ink"
	glyphs.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glyphs.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	glyphs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var target := Vector2i((Vector2(ink.size)/sample_scale*scale).round())
	glyphs.size = Vector2(target)/scale
	glyphs.position = ((box.size-glyphs.size)/2*scale).round()/scale
	if target.x < 1 or target.y < 1:
		glyphs.free()
		return
	var pixels := page.get_region(ink)
	pixels.resize(target.x,target.y,Image.INTERPOLATE_LANCZOS)
	pixels.fix_alpha_edges()
	glyphs.texture = ImageTexture.create_from_image(pixels)
	box.add_child(glyphs)
	place_button_ink(glyphs,(box.size*scale/2-ink_bounds(pixels,0.5).get_center()-Vector2.ONE*0.5).ceil()/scale)
	for l: Label in labels:
		l.add_theme_color_override("font_color",Color.TRANSPARENT)
		l.add_theme_constant_override("outline_size",0)

## 숫자마다 같은 폭을 줘서, 숫자가 바뀌어도 옆 글자가 밀리지 않게 한다 (대표님 2026-12-25 발주 글씨 떨림)
static func _steady(copy: Label) -> void:
	var font := copy.get_theme_font("font")
	var px := copy.get_theme_font_size("font_size")
	var cell := 0.0
	for d in 10: cell = maxf(cell,font.get_string_size(str(d),HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)
	var plain := copy.duplicate()
	var x := 0.0
	for c in copy.text:
		var w := font.get_string_size(c,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		var room := cell if c in "0123456789" else w
		var one := plain.duplicate()
		one.text = c
		one.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		one.position = Vector2(x+(room-w)/2,0)
		copy.add_child(one)
		x += room
	plain.free()
	copy.text = ""
	copy.custom_minimum_size.x = ceilf(x)
	copy.size = Vector2(ceilf(x),copy.size.y)

static func _number(text: String) -> bool:
	for c in text:
		if c not in "0123456789,.%/+- ": return false
	return true

## 예전 글자 그림을 지우고 원래 글씨 색을 돌려놓는다 (글씨가 바뀌었을 때)
static func _wipe(l: Label) -> void:
	for child in l.get_children():
		if child.name == "Ink" or child.name.begins_with("Ink"):
			l.remove_child(child)
			child.queue_free()
	if l.has_meta("ink_color"):
		l.add_theme_color_override("font_color",l.get_meta("ink_color"))
		l.add_theme_constant_override("outline_size",l.get_meta("ink_outline",0))
		l.remove_meta("ink_color")
		l.remove_meta("ink_outline")

# 테두리를 포함한 실제 외곽. 거의 투명한 가장자리는 제외한다.
static func ink_bounds(img: Image, threshold := 0.25) -> Rect2:
	var mask := BitMap.new()
	mask.create_from_image_alpha(img,threshold)
	# 네 변에서 안쪽으로, 글씨를 만날 때까지만 본다 (폰에서도 가볍게)
	var x0 := 0; var y0 := 0; var x1 := img.get_width(); var y1 := img.get_height()
	while y0 < y1 and not _any(mask,x0,x1,y0,y0+1): y0 += 1
	while y1 > y0 and not _any(mask,x0,x1,y1-1,y1): y1 -= 1
	while x0 < x1 and not _any(mask,x0,x0+1,y0,y1): x0 += 1
	while x1 > x0 and not _any(mask,x1-1,x1,y0,y1): x1 -= 1
	return Rect2(x0,y0,x1-x0,y1-y0)

static func _any(mask: BitMap, x0: int, x1: int, y0: int, y1: int) -> bool:
	for y in range(y0,y1):
		for x in range(x0,x1):
			if mask.get_bit(x,y): return true
	return false

## 버튼 글씨를 글자 외곽 기준으로 버튼 가운데에 맞춘다 (버튼 자체 글씨는 줄 높이 때문에 1~4칸씩 어긋남)
static func caption(b: Button) -> Label:
	var l := Label.new()
	l.name = "Caption"
	l.text = b.text
	l.add_theme_font_override("font",b.get_theme_font("font"))
	l.add_theme_font_size_override("font_size",b.get_theme_font_size("font_size"))
	l.add_theme_color_override("font_color",b.get_theme_color("font_disabled_color" if b.disabled else "font_color"))
	# 버튼에 준 글씨 테두리(주황 버튼)는 그대로 가져온다
	l.add_theme_constant_override("outline_size",b.get_theme_constant("outline_size"))
	l.add_theme_color_override("font_outline_color",b.get_theme_color("font_outline_color"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size = b.size
	if b.accessibility_name.is_empty(): b.accessibility_name = b.text
	b.text = ""
	b.add_child(l)
	center(b,[l])
	return l
