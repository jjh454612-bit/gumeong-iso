extends SceneTree
## 12/21 창 정리 확인: 코너 정보(작게·막대 색·가격), 직원 카드, 알바 목록, 발주 가격, 메뉴 정보판, 건설→메뉴, 바깥 누르면 메뉴 닫기

const OUT := "res://outputs/창정리1221/"
var shop
var sim
var win
var f
var card: Control
var fails := 0

func _initialize() -> void:
	run.call_deferred()

func wait(seconds: float) -> void:
	await create_timer(seconds,true,false,true).timeout

func snap(id: String, measure_card: Control = null, strict := true) -> void:
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png(OUT+id+".png")
	print("캡처 ",id)
	if measure_card:
		card = measure_card
		var ink: Array = card.find_children("Ink","TextureRect",true,false)
		for child in ink: child.hide()
		await process_frame
		await RenderingServer.frame_post_draw
		measure(image,root.get_texture().get_image(),strict)
		measure_badge(image)
		for child in ink: child.show()

func measure(image: Image, background: Image, strict: bool) -> void:
	var scale := image.get_height()/360.0
	for l in card.find_children("*","Label",true,false):
		if not l.is_visible_in_tree() or l.text.strip_edges() == "": continue
		if l.get_parent().name == "GradeBadge": continue
		if l.modulate.a < 0.01 or l.self_modulate.a < 0.01: continue
		var col: Color = l.get_meta("ink_color",l.get_theme_color("font_color"))
		if col.a < 0.01 and not l.has_node("Ink"): continue
		var box: Rect2 = l.get_global_rect()
		var clipped := false
		var up: Node = l.get_parent()
		while up is Control:
			if up is ScrollContainer and not up.get_global_rect().encloses(box): clipped = true
			up = up.get_parent()
		if clipped or not Rect2(Vector2.ZERO,Vector2(image.get_size())/scale).encloses(box): continue
		var a := Vector2i((box.position*scale).round())
		var b := Vector2i((box.end*scale).round())
		var low := b
		var high := a
		for y in range(a.y,b.y):
			for x in range(a.x,b.x):
				var c := image.get_pixel(x,y)
				var painted := c != background.get_pixel(x,y) if l.has_node("Ink") else absf(c.r-col.r)+absf(c.g-col.g)+absf(c.b-col.b)<0.12
				if painted:
					low = low.min(Vector2i(x,y))
					high = high.max(Vector2i(x+1,y+1))
		if high.y <= low.y:
			print("  글씨 못 찾음 ",l.text)
			continue
		var gap := (low-a)-(b-high)
		if l.horizontal_alignment != HORIZONTAL_ALIGNMENT_CENTER: gap.x = 0
		var bad := gap != Vector2i.ZERO
		print("  ",l.text.replace("\n"," ")," 여백 차이 ",gap,"  ← 어긋남" if bad else "")
		if bad and strict: fails += 1

func measure_badge(image: Image) -> void:
	var scale := image.get_height()/360.0
	for badge in card.find_children("GradeBadge","Panel",true,false):
		if not badge.is_visible_in_tree(): continue
		var box: Rect2 = badge.get_global_rect()
		var clipped := false
		var up: Node = badge.get_parent()
		while up is Control:
			if up is ScrollContainer and not up.get_global_rect().encloses(box): clipped = true
			up = up.get_parent()
		if clipped: continue
		var a := Vector2i((box.position*scale).round())
		var b := Vector2i((box.end*scale).round())
		var low := b
		var high := a
		for y in range(a.y+2,b.y-2):
			for x in range(a.x+14,b.x-14):
				var c := image.get_pixel(x,y)
				if c.r+c.g+c.b < 2.85:
					low = low.min(Vector2i(x,y))
					high = high.max(Vector2i(x+1,y+1))
		var gap := (low-a)-(b-high)
		print("  등급 네모 ",box.size," 여백 차이 ",gap,"  ← 어긋남" if gap != Vector2i.ZERO else "")
		if gap != Vector2i.ZERO: fails += 1

func tap(at: Vector2) -> void:
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		Input.parse_input_event(e)
		await process_frame

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.cheat = false
	var path := "res://.godot/cap_win_%d_"%Time.get_ticks_usec()
	sim.layout_path = path+"layout.cfg"
	sim.decor_path = path+"decor.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("merchant","mart",true)
	cfg.set_value("calendar","weather","sun")
	cfg.set_value("calendar","elapsed",32.0)
	cfg.set_value("wallet","money",150000)
	cfg.set_value("wallet","gems",500)
	assert(cfg.save(sim.decor_path)==OK)
	root.add_child(shop)
	sim.set_process(false)
	shop.apply_quality(2)
	sim._set_mode("edit")
	assert(shop.layout.add_fixture("corner_meat"))
	f = sim.furniture.back()
	f.cell = Vector2i(4,-2)
	shop.layout.confirm()
	sim.set_process(false)
	win = shop.layout.upgrade
	await wait(1.2)
	# 1. 코너 정보 (직원 없음)
	win.info(f)
	await wait(0.4)
	await snap("01_코너정보_직원없음",win.card)
	win.hide()
	# 알바 뽑기
	sim.staff.recruit(f)
	seed(471)
	sim.staff.post(0)
	var person: Dictionary = sim.staff.applicants[0]
	person.progress = 1.0
	sim.staff.show_results()
	sim.staff.decide(person,true)
	sim.staff.hide()
	await wait(0.5)
	f.stars = 3
	var i := 0
	var limit: int = sim.Corner.capacity(f.stars)
	for id in f.stock:
		f.stock[id] = [limit, roundi(limit*0.6), roundi(limit*0.4), roundi(limit*0.26), roundi(limit*0.15), 1][i % 6]
		i += 1
	f.price_pct = 10
	win.info(f)
	await wait(0.4)
	await snap("02_코너정보_알바",win.card)
	# 가격 막대를 끌어 -15%로
	var slider: Control = win.card.find_children("*","Control",true,false).filter(func(c): return c.get_script() == preload("res://shop3d/price_slider.gd"))[0]
	slider._pick(slider._x_of(-15))
	await wait(0.2)
	print("코너 가격 ",f.price_pct)
	assert(f.price_pct == -15)
	await snap("03_코너정보_가격내림")
	win.hide()
	# 2. 코너 알바 카드
	sim.staff.card(f.employee)
	await wait(0.4)
	await snap("04_알바카드_코너",sim.staff.board)
	# 3. 일반 직원 (발주 맡음) 카드 + 자동 발주 스위치
	sim.staff.open()
	seed(9)
	sim.staff.post(0)
	var worker: Dictionary = sim.staff.applicants[0]
	worker.progress = 1.0
	sim.staff.show_results()
	sim.staff.decide(worker,true)
	await wait(0.3)
	sim.staff.card(worker)
	await wait(0.4)
	print("발주 맡음 ",sim.staff.is_orderer(worker))
	await snap("05_직원카드_자동발주켜짐",sim.staff.board)
	var sw: Button = sim.staff.board.find_child("AutoOrder",true,false)
	if sw:
		sw.pressed.emit()
		await wait(0.3)
		print("자동 발주 ",worker.get("auto_order",true))
		await snap("06_직원카드_자동발주꺼짐",sim.staff.board)
	# 4. 지원자 카드
	seed(33)
	sim.staff.post(0)
	sim.staff.card(sim.staff.applicants[0])
	await wait(0.4)
	await snap("07_지원자카드",sim.staff.board)
	# 5. 직원 목록
	sim.staff.open()
	await wait(0.4)
	await snap("08_직원목록",sim.staff.board,false)
	sim.staff.hide()
	# 6. 발주 가격
	sim._toggle_order()
	var pick: String = sim.ITEMS[0].id
	print("펼친 물건 ",pick)
	var r0: Dictionary = sim.order_rows[pick]
	r0.tune.show()
	sim.CornerText.center(r0.tune,r0.tune.find_children("*","Label",false,false))
	await wait(0.4)
	await snap("09_발주_가격",row_of(pick),true)
	var row: Dictionary = sim.order_rows[pick]
	var s2: Control = row.tune.get_child(1)
	s2._pick(s2._x_of(20))
	await wait(0.2)
	print("가격 ",sim.price_pct.get(pick,0)," 판매가 ",sim.sale_price(sim._item(pick))," 살 확률 ",sim.buy_chance(pick))
	await snap("10_발주_가격올림",row.tune)
	sim._toggle_order()
	# 7. 메뉴 열기 + 가게 정보판
	sim._toggle_drop()
	await wait(0.5)
	await snap("11_메뉴_가게정보",sim.side.list,false)
	# 8. 바깥 누르면 닫힘
	await tap(Vector2(sim.SW*0.45, sim.SH*0.6))
	await wait(0.4)
	print("바깥 누른 뒤 메뉴 열림 ",sim.drop_open)
	await snap("12_바깥누름_메뉴닫힘")
	# 9. 건설 열고 메뉴 누르기
	sim._bottom_pick("건설")
	await wait(0.4)
	await snap("13_건설열림")
	var mb: Control = sim.menu_button
	print("덮임 ",sim._menu_covered()," 보이는것 ",sim.decor.showing," 메뉴칸 ",mb.get_global_rect())
	await tap(root.get_final_transform() * mb.get_global_rect().get_center())
	await wait(0.5)
	print("건설 열림 ",sim.decor.modal.visible," 메뉴 열림 ",sim.drop_open)
	await snap("14_건설중_메뉴누름")
	print("엄격 측정 어긋남 ",fails)
	quit()

func row_of(id: String) -> Control:
	return sim.order_rows[id].tune
