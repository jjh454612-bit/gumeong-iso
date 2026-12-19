extends SceneTree
# 글씨 정렬 검사: 화면마다 보이는 모든 글씨의 실제 잉크가 칸 가운데에 있는지 잰다. -- cheat 로 실행.
# 칸 = 글씨를 감싼 버튼·패널(배경이 있는 부모). 그런 부모가 없으면 글씨 자기 칸.
var rows := PackedStringArray(["화면,글씨,크기,칸,위,아래,왼,오,세로쏠림,가로쏠림"])

func _initialize() -> void:
	run.call_deferred()

func box_of(l: Label) -> Rect2:
	var p := l.get_parent()
	while p is Control:
		if (p is Button or p is Panel or p is PanelContainer) and p.get_global_rect().size.y <= l.size.y + 40:
			return p.get_global_rect()
		if p is Container: p = p.get_parent(); continue
		break
	return l.get_global_rect()

func audit(screen: String, root_node: Node) -> void:
	for i in 10: await process_frame
	var img := root.get_texture().get_image()
	var k := float(img.get_height()) / 360.0
	for l in root_node.find_children("*", "Label", true, false):
		if not l.is_visible_in_tree() or l.text.strip_edges() == "" or l.modulate.a < 0.9: continue
		if l.get_global_transform().get_scale() != Vector2.ONE: continue
		var col: Color = l.get_theme_color("font_color")
		var lr: Rect2 = l.get_global_rect()
		var top := 99999; var bot := -1; var left := 99999; var right := -1
		for py in range(maxi(0, int(lr.position.y * k)), mini(img.get_height(), int(lr.end.y * k))):
			for px in range(maxi(0, int(lr.position.x * k)), mini(img.get_width(), int(lr.end.x * k))):
				var c := img.get_pixel(px, py)
				if absf(c.r - col.r) + absf(c.g - col.g) + absf(c.b - col.b) < 0.12:
					top = mini(top, py); bot = maxi(bot, py); left = mini(left, px); right = maxi(right, px)
		if bot < 0: continue
		if l.vertical_alignment != VERTICAL_ALIGNMENT_CENTER: continue
		var b := lr
		var gt := top / k - b.position.y; var gb := b.end.y - (bot + 1) / k
		var gl := left / k - b.position.x; var gr := b.end.x - (right + 1) / k
		var v := (gt - gb) / 2.0
		var h := (gl - gr) / 2.0 if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER else 0.0
		rows.append("%s,%s,%d,%s,%.1f,%.1f,%.1f,%.1f,%.2f,%.2f" % [screen, l.text.replace(",", " ").replace("\n", "/").left(16), l.get_theme_font_size("font_size"), "부모" if b != lr else "자기", gt, gb, gl, gr, v, h])

func run() -> void:
	var s = load("res://shop3d/shop.tscn").instantiate()
	root.add_child(s)
	for i in 12: await process_frame
	var sim = s.sim
	await audit("기본", s)
	sim._toggle_order(); await audit("발주", s); sim._toggle_order()
	sim.decor.open_research(0); await audit("연구", s); sim.decor.modal.hide()
	sim.decor.open_build_tab(0); await audit("건설", s); sim.decor.modal.hide()
	sim.records.open_rating(); await audit("평점", s)
	var fa := FileAccess.open(ProjectSettings.globalize_path("res://tools/audit_text.csv"), FileAccess.WRITE)
	fa.store_string("\n".join(rows)); fa.close()
	quit()
