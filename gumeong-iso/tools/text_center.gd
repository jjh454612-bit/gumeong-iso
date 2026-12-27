extends "res://tools/text_shake.gd"
## 모든 창에서 글씨(와 아이콘) 덩어리가 자기 칸 한가운데인지 화면 점으로 잰다 (대표님 2026-12-25). 숨은 화면에서 돌린다.
## 칸 = 눈에 보이는 바깥 테두리(버튼 아래 턱 포함). 줄마다: 창|종류|글씨|왼 오른 위 아래(점)|차이

var z := 1.0
var cells := 0
var off := 0

func frame() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func is_box(c: Node) -> bool:
	if c is TextureRect: return c.get_child_count() > 0 and c.name != "Icon"
	if c is Panel: return not c.get_theme_stylebox("panel") is StyleBoxEmpty
	if c is PanelContainer: return not c.get_theme_stylebox("panel") is StyleBoxEmpty
	if c is BaseButton: return true
	return c is NinePatchRect or c is ColorRect

func box_of(l: Control) -> Control:
	var up := l.get_parent()
	while up is Control:
		if is_box(up): return up
		up = up.get_parent()
	return null

## 실제로 그려지는 자리: 게임은 부모마다 자리를 게임 좌표로 반올림한다
func drawn(c: Control) -> Rect2:
	var at := Vector2.ZERO
	var up: Node = c
	while up is Control:
		at += up.position.round()
		up = up.get_parent()
	return Rect2(at,c.size)

func seen_in(c: Control) -> Rect2:
	var room := Rect2(Vector2.ZERO,Vector2(sim.SW,sim.SH))
	var up := c.get_parent()
	while up is Control:
		if up.clip_contents: room = room.intersection(up.get_global_rect())
		up = up.get_parent()
	return room

## 두 그림이 다른 점들의 줄별 자리
func change(a: Image, b: Image, r: Rect2i, comma := false) -> Rect2i:
	r = r.intersection(Rect2i(Vector2i.ZERO,a.get_size()))
	if not r.has_area(): return Rect2i()
	var pa := a.get_region(r); pa.convert(Image.FORMAT_RGB8)
	var pb := b.get_region(r); pb.convert(Image.FORMAT_RGB8)
	var da := pa.get_data(); var db := pb.get_data()
	var x0 := r.size.x; var x1 := -1; var y0 := r.size.y; var y1 := -1
	var wide := []
	for y in r.size.y:
		var from := r.size.x; var to := -1; var i := y*r.size.x*3
		for x in r.size.x:
			if absi(da[i]-db[i])+absi(da[i+1]-db[i+1])+absi(da[i+2]-db[i+2]) > 60:
				if x < from: from = x
				to = x
			i += 3
		wide.append(to-from+1)
		if to >= 0:
			x0 = mini(x0,from); x1 = maxi(x1,to); y0 = mini(y0,y); y1 = y
	if x1 < 0: return Rect2i()
	if comma:   # 쉼표 꼬리만 있는 맨 아래 줄은 뺀다
		while y1 > y0 and wide[y1] < (y1-y0)*0.42: y1 -= 1
	return Rect2i(r.position+Vector2i(x0,y0),Vector2i(x1-x0+1,y1-y0+1))

func show(n: int, _total: int, title: String) -> void:
	for i in 50: await process_frame
	z = root.get_stretch_transform().get_scale().y
	var groups := {}
	for l: Label in root.find_children("*","Label",true,false):
		if l.text.strip_edges().is_empty() or not l.is_visible_in_tree() or l.name == "Bang": continue
		var b := box_of(l)
		if b == null: continue
		groups.get_or_add(b,[]).append(l)
	for b: BaseButton in root.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and b.text.strip_edges() != "": print("못 잼|%s|버튼 자체 글씨|%s" % [title,b.text])
	var normal: Image = await frame()
	for b in groups:
		var g: Rect2 = b.get_global_rect()
		if not seen_in(b).grow(1).encloses(g) or not g.has_area(): continue
		var list: Array = groups[b]
		var area := Rect2i((g.grow(8).position*z).floor(),(g.grow(8).size*z).ceil())
		var whole: bool = b is BaseButton or (list.size() == 1 and g.size.y < 200) or (g.size.y < 60 and g.size.x < 200)
		if whole:
			var items: Array = b.get_children().filter(func(c): return c is CanvasItem and c.visible)
			var old := items.map(func(c): return c.modulate)
			for c in items: c.modulate.a = 0
			var bare: Image = await frame()
			var was: Color = b.modulate; b.modulate.a = 0
			var gone: Image = await frame()
			b.modulate = was
			for i in items.size(): items[i].modulate = old[i]
			var ink := change(normal,bare,area,list.size() == 1 and "," in list[0].text and b.find_child("Price",true,false) == null)
			var box := change(bare,gone,area)
			var text := " / ".join(list.map(func(l): return l.text.replace("\n"," ")))
			if not box.has_area() or box.size.x < 8: continue
			tell(title,"버튼" if b is BaseButton else "칸",text,ink,box)
			if list.size() > 1 and not b is BaseButton:   # 제목 칸과 값 칸이 나뉜 카드: 글씨마다도 본다
				for l: Label in list:
					if l.get_parent() == b: await solo(title,l,normal)
		else:   # 글씨가 여럿인 큰 판: 글씨마다 자기 자리(라벨 칸) 안에서 본다
			var old := list.map(func(l): return l.modulate)
			for l in list: l.modulate.a = 0
			var bare: Image = await frame()
			for i in list.size(): list[i].modulate = old[i]
			for l: Label in list:
				var r := drawn(l)
				var ink := change(normal,bare,Rect2i((r.position*z).floor(),(r.size*z).ceil()),"," in l.text)
				var side: String = {HORIZONTAL_ALIGNMENT_LEFT:"왼쪽줄",HORIZONTAL_ALIGNMENT_RIGHT:"오른쪽줄"}.get(l.horizontal_alignment,"가운데줄")
				tell(title,side,l.text.replace("\n"," "),ink,Rect2i((r.position*z).round(),(r.size*z).round()))
	if "shot" in OS.get_cmdline_user_args(): normal.save_png("res://.godot/tc_%s%02d.png" % ["b" if "뒤" in OS.get_cmdline_user_args() else "c" if "밖" in OS.get_cmdline_user_args() else "a",n])

func solo(title: String, l: Label, normal: Image) -> void:
	var was := l.modulate
	l.modulate.a = 0
	var bare: Image = await frame()
	l.modulate = was
	var r := drawn(l)
	tell(title,"가운데줄" if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER else "왼쪽줄",l.text,change(normal,bare,Rect2i(r.position*z,r.size*z),"," in l.text),Rect2i((r.position*z).round(),(r.size*z).round()))

func tell(title: String, kind: String, text: String, ink: Rect2i, box: Rect2i) -> void:
	if not ink.has_area(): return
	cells += 1
	var l := ink.position.x-box.position.x; var r := box.end.x-ink.end.x
	var t := ink.position.y-box.position.y; var b := box.end.y-ink.end.y
	var wrong: bool = absi(t-b) > 1 or (absi(l-r) > 1 and not kind in ["왼쪽줄","오른쪽줄"])
	if wrong: off += 1
	if wrong: print("자리 ",text," 칸",box," 글씨",ink)
	print("%s|%s|%s|%s|%d %d %d %d|%s" % ["다름" if wrong else "맞음",title,kind,text,l,r,t,b,Vector2(l-r,t-b)/2.0])

func run() -> void:
	root.disable_3d = true   # 뒤 장면이 움직이면 잴 수 없다
	if root.size != Vector2i(2340,1080):   # 폰과 같은 크기(배율 3)로. 일반 창은 모니터보다 크면 줄어든다
		root.borderless = true
		root.size = Vector2i(2340,1080)
		for i in 6: await process_frame
	print("화면 ",root.size)
	await super()

func quit_note() -> void: print("칸 ",cells," 다른 곳 ",off)
