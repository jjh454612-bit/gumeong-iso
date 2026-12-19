extends RefCounted

# 폰트의 줄 높이 대신 실제 글자 외곽을 기준으로 칸에 맞춘다.
# 창을 만들 때 한 번만 투명 판에 모아 그린다. 바뀌는 재고 숫자는 일반 Label을 쓴다.
static func center(card: Control) -> void:
	if DisplayServer.get_name() == "headless": return
	await card.get_tree().process_frame
	if not is_instance_valid(card) or not card.is_visible_in_tree(): return
	var scale := card.get_viewport().get_stretch_transform().get_scale().y
	var sample_scale := clampf(scale*2,3,5)
	var sheet := SubViewport.new()
	sheet.transparent_bg = true
	sheet.disable_3d = true
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	card.add_child(sheet)
	var samples := {}
	var y := 0
	var width := 1
	for l: Label in card.find_children("*","Label",true,false):
		if l.text.is_empty() or not l.is_visible_in_tree() or l.has_meta("live_text"): continue
		var copy := Label.new()
		copy.add_theme_font_override("font",l.get_theme_font("font"))
		copy.add_theme_font_size_override("font_size",roundi(l.get_theme_font_size("font_size")*sample_scale))
		copy.add_theme_color_override("font_color",l.get_theme_color("font_color"))
		var outline := roundi(l.get_theme_constant("outline_size")*sample_scale)
		copy.add_theme_constant_override("outline_size",outline)
		copy.add_theme_color_override("font_outline_color",l.get_theme_color("font_outline_color"))
		copy.text = l.text
		sheet.add_child(copy)
		copy.reset_size()
		var pad := outline+4
		copy.position = Vector2(pad,y+pad)
		var size := Vector2i(copy.size.ceil())+Vector2i.ONE*pad*2
		samples[l] = [Rect2i(0,y,size.x,size.y),l.text]
		width = maxi(width,size.x)
		y += size.y
	sheet.size = Vector2i(width,maxi(1,y))
	await RenderingServer.frame_post_draw
	if not is_instance_valid(sheet) or not sheet.is_inside_tree(): return
	var page := sheet.get_texture().get_image()
	sheet.queue_free()
	for l: Label in samples:
		if not is_instance_valid(l) or l.text != samples[l][1]: continue
		var cell := page.get_region(samples[l][0])
		var ink := cell.get_used_rect()
		if not ink.has_area(): continue
		var glyphs := TextureRect.new()
		glyphs.name = "Ink"
		glyphs.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		glyphs.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		glyphs.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var margin := ((l.size-Vector2(ink.size)/sample_scale)/2).round()
		glyphs.size = l.size-margin*2
		glyphs.position = margin
		var pixels := cell.get_region(ink)
		var target := Vector2i((glyphs.size*scale).round())
		if target.x < 1 or target.y < 1:
			glyphs.free()
			continue
		pixels.resize(target.x,target.y,Image.INTERPOLATE_LANCZOS)
		pixels.fix_alpha_edges()
		glyphs.texture = ImageTexture.create_from_image(pixels)
		if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT: glyphs.position.x = 0
		if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT: glyphs.position.x = l.size.x-glyphs.size.x
		l.add_child(glyphs)
		l.add_theme_color_override("font_color",Color.TRANSPARENT)
		l.add_theme_constant_override("outline_size",0)
