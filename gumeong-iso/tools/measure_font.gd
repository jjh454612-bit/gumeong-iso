extends SceneTree
# 글씨체별로 칸 가운데 정렬했을 때 실제 잉크가 위아래로 얼마나 쏠리는지 잰다(픽셀, 360 높이 기준).
const FONTS := {"주아보정": "res://fonts/jua_centered.tres"}
const SIZES := [10, 12, 13, 14, 15, 16, 18, 20, 22, 28]
const TEXTS := ["발주 건설 강화", "1,500 99,999"]
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	var bg := ColorRect.new(); bg.color = Color.WHITE; bg.size = Vector2(640, 360); root.add_child(bg)
	var boxes := []
	var y := 2
	for fname in FONTS:
		var f: Font = load(FONTS[fname])
		for t in TEXTS.size():
			for i in SIZES.size():
				var px: int = SIZES[i]
				var h := px + 14
				var x := 2 + i * 63
				var l := Label.new(); l.text = TEXTS[t]
				l.add_theme_font_override("font", f); l.add_theme_font_size_override("font_size", px)
				l.add_theme_color_override("font_color", Color.BLACK)
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				l.clip_text = true
				l.position = Vector2(x, y); l.size = Vector2(61, h)
				root.add_child(l)
				boxes.append([fname, t, px, Rect2(x, y, 61, h)])
			y += SIZES.back() + 16
	for i in 20: await process_frame
	var img := root.get_texture().get_image()
	var k := float(img.get_height()) / 360.0
	var out := "글씨체,글자,크기,위간격,아래간격,쏠림(위-아래)/2\n"
	for b in boxes:
		var r: Rect2 = b[3]
		var top := -1; var bot := -1
		for py in range(int(r.position.y * k), int(r.end.y * k)):
			var ink := false
			for px2 in range(int(r.position.x * k), int(r.end.x * k)):
				if img.get_pixel(px2, py).r < 0.5: ink = true; break
			if ink:
				if top < 0: top = py
				bot = py
		var gap_top := (top - r.position.y * k) / k
		var gap_bot := (r.end.y * k - 1 - bot) / k
		out += "%s,%d,%d,%.2f,%.2f,%.2f\n" % [b[0], b[1], b[2], gap_top, gap_bot, (gap_top - gap_bot) / 2.0]
	var fa := FileAccess.open(ProjectSettings.globalize_path("res://tools/measure_font.csv"), FileAccess.WRITE)
	fa.store_string(out); fa.close()
	quit()
