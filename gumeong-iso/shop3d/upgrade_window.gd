extends ColorRect

const CornerText = preload("res://shop3d/corner_text.gd")
const Corner = preload("res://shop3d/corner.gd")
const CornerInfo = preload("res://shop3d/corner_info.gd")
var corner_info: CornerInfo
const Upgrade = preload("res://shop3d/upgrade.gd")
const UI = preload("res://shop3d/storefront.gd")
var layout
var sim
var fixture: Dictionary
var card: Panel
var stock_label: Label
var balances: Array[HBoxContainer] = []

func setup(owner_layout) -> void:
	layout = owner_layout
	sim = layout.sim
	theme = sim.mode_btn.theme
	color = UI.DIM
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()

func _sheet(title: String, height: int, width := 328, close := Callable()) -> void:
	corner_info = null
	balances.clear()
	stock_label = null
	if is_instance_valid(card):
		remove_child(card)
		card.queue_free()
	card = sim._dialog(self,Vector2(width,height))
	var heading: Label = sim._sheet_header(card,title,close if close.is_valid() else hide)
	if width == W and Corner.GOODS.has(fixture.get("kind","")): heading.add_theme_font_size_override("font_size",20)
	move_to_front()
	show()

func _text(value: String, y: int, px := 14) -> Label:
	return sim._catalog_caption(card,value,Rect2(12,y,304,24),px)

func _amount(parent: Control, area: Rect2, amount: int, currency := "coin", title := "") -> void:
	var row: HBoxContainer = sim._price_row(parent,area,amount,currency,title,14)
	sim._catalog_price(row,18)
	if Corner.GOODS.has(fixture.get("kind","")): row.get_node("Amount").size_flags_vertical = Control.SIZE_EXPAND_FILL

func _identity(f: Dictionary) -> void:
	var level: int = f.stars
	_text(sim.label_of(f.kind),49,16)
	var stars := _text("★".repeat(level)+"☆".repeat(Upgrade.MAX_STARS-level),73,18)
	stars.accessibility_name = "%d성" % level

func other_window_open() -> bool:
	return (sim.drop_open or sim.investor.panel.visible or sim.staff.visible
		or sim.order_panel.visible or sim.decor.modal.visible or sim.regulars.visible
		or sim.merchant.panel.visible or sim.contest.window.visible)

func _process(_delta: float) -> void:
	if not visible or sim.edit_mode: return
	if other_window_open():
		hide()
		return
	if corner_info != null: corner_info.refresh(sim,fixture)
	if not balances.is_empty(): _refresh_balances()
	if stock_label != null:
		_refresh_stock()

func _refresh_balances() -> void:
	for i in balances.size():
		var row := balances[i]
		var amount: Label = row.get_node("Amount")
		var value: String = sim._comma(sim.money if i == 0 else sim.decor.gems)
		if amount.text == value: continue
		amount.text = value
		row.accessibility_name = ("동전 " if i == 0 else "다이아 ") + value
		if amount.has_node("Ink"):
			amount.get_node("Ink").free()
			amount.add_theme_color_override("font_color",UI.TEXT)
	if not busy and buttons.size() == 2:
		buttons[0].disabled = sim.money < Upgrade.price(fixture)
		buttons[1].disabled = sim.decor.gems < Upgrade.gem_price(fixture)

func _refresh_stock() -> void:
	var slots: Array = fixture.slots
	stock_label.text = "%d / %d칸" % [slots.size()-slots.count(""),slots.size()]

# 정보 창: 정보만 보여 준다 (대표님 2026-12-19: 강화·팔기 버튼과 안내 문구 없음)
func info(f: Dictionary) -> void:
	if visible or sim.edit_mode or layout.installed_index(f)<0 or not Upgrade.eligible(f): return
	fixture = f
	if Corner.GOODS.has(f.kind):
		from_list = false
		_sheet(sim.label_of(f.kind),326,W)
		corner_info = CornerInfo.new()
		corner_info.build(self,f)
		CornerText.center(card)
		return
	_sheet("가구 정보",268,300)
	var circle := _panel(card,Rect2(106,54,88,88),_flat(Color.WHITE,44,Color("ebddc6"),2))
	var pic := TextureRect.new()
	pic.texture = sim.decor.preview_texture(f.kind)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.position = Vector2(-6,12)
	pic.size = Vector2(100,64)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	circle.add_child(pic)
	if f.stars:
		var badge := _panel(card,Rect2(174,54,36,20),_flat(UI.RED,10,UI.INK,2))
		_label(badge,"+%d" % f.stars,Rect2(0,0,36,20),12,Color.WHITE)
	_label(card,sim.label_of(f.kind),Rect2(0,146,300,24),17)
	_star_row(card,Vector2(100,170),20,16,f.stars)
	var rows: Array = []
	if sim.is_counter(f):
		rows.append(["계산 시간","%d%% 단축" % (f.stars*Upgrade.CHECKOUT_REDUCTION)])
	else:
		rows.append(["진열",""])
	rows.append(["매력도","%d" % sim.staff.fixture_charm(f)])
	for i in rows.size():
		var r := _panel(card,Rect2(16,198+i*30,268,26),_flat(Color("f4e8d6"),10))
		_label(r,rows[i][0],Rect2(12,0,90,26),13,UI.MUTED,HORIZONTAL_ALIGNMENT_LEFT)
		var value := _label(r,rows[i][1],Rect2(100,0,156,26),14,UI.TEXT,HORIZONTAL_ALIGNMENT_RIGHT)
		if rows[i][0] == "진열":
			stock_label = value
			_refresh_stock()

func _info_attempt(guaranteed: bool) -> void:
	if not visible or corner_info == null: return
	open(fixture)
	_attempt(guaranteed,true)

func _star_color(i: int, level: int) -> Color:
	if i < level - Upgrade.MAX_STARS: return Color("72d8ff")
	return GOLD if i < level else STAR_OFF

func _star_row(parent: Control, at: Vector2, step: int, px: int, level: int) -> void:
	for i in Upgrade.MAX_STARS:
		var star := _label(parent,"★",Rect2(at.x+i*step,at.y,step,px+8),px,_star_color(i,level))
		star.add_theme_color_override("font_outline_color",UI.INK)
		star.add_theme_constant_override("outline_size",3)
	parent.get_child(parent.get_child_count()-1).accessibility_name = "%d성" % level

func _edit(selling: bool) -> void:
	if not visible or sim.edit_mode or layout.installed_index(fixture)<0: return
	sim._set_mode("edit")
	if selling: _request_sale(true)
	else: open(fixture)

# ---------- 강화 창 (대표님 2026-12-18: 성의 있게, 효과 넣어서) ----------
const GOLD := Color("ffd447")
const STAR_OFF := Color("e8d9c3")
const STAGE := Color("33261e")
const W := 448
const H := 304
var stage: Control
var ring: Panel
var art: TextureRect
var star_labels: Array[Label] = []
var buttons: Array[Button] = []
var busy := false
var from_list := false

func _tw() -> Tween:
	return create_tween().set_ignore_time_scale(true)

func _flat(fill: Color, radius: int, edge := Color.TRANSPARENT, border := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.set_corner_radius_all(radius)
	s.border_color = edge
	s.set_border_width_all(border)
	s.anti_aliasing = true
	return s

func _panel(parent: Control, area: Rect2, style: StyleBoxFlat) -> Panel:
	var p := Panel.new()
	p.position = area.position
	p.size = area.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel",style)
	parent.add_child(p)
	return p

func _label(parent: Control, text: String, area: Rect2, px: int, color := UI.TEXT, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l: Label = sim._catalog_caption(parent,text,area,px)
	l.add_theme_color_override("font_color",color)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l

# 화살표 글리프를 섞으면 대체 글꼴의 줄 높이 때문에 숫자가 내려간다.
func _transition(parent: Control, area: Rect2, before: String, after: String) -> void:
	var half := (area.size.x-22)/2
	var y := area.position.y
	var center := area.get_center()
	_label(parent,before,Rect2(area.position.x,y,half,area.size.y),14,UI.TEXT,HORIZONTAL_ALIGNMENT_RIGHT)
	_label(parent,after,Rect2(center.x+11,y,half,area.size.y),14,UI.TEXT,HORIZONTAL_ALIGNMENT_LEFT)
	parent.draw.connect(func():
		parent.draw_line(center-Vector2(6,0),center+Vector2(6,0),UI.MUTED,1.5,true)
		parent.draw_polyline(PackedVector2Array([center+Vector2(2,-4),center+Vector2(6,0),center+Vector2(2,4)]),UI.MUTED,1.5,true))

func open(f: Dictionary) -> void:
	if layout.installed_index(f)<0 or not Upgrade.eligible(f): return
	fixture = f
	busy = false
	buttons.clear()
	star_labels.clear()
	var level: int = f.stars
	var corner := Corner.GOODS.has(f.kind)
	var full := level == Upgrade.max_level(f)
	_sheet("코너 강화" if corner else "가구 강화",H,W,open_list if from_list else hide)
	# 왼쪽: 흰 동그라미 안 가구, 아래 별 (대표님 2026-12-19: 배경 없앰, 가구는 안 움직임)
	stage = Control.new()
	stage.position = Vector2(14,57)
	stage.size = Vector2(196,233)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(stage)
	ring = _panel(stage,Rect2(31,14,134,134),_flat(Color.WHITE,67,Color("ebddc6"),2))
	ring.pivot_offset = ring.size/2
	art = TextureRect.new()
	art.texture = sim.decor.preview_texture(f.kind)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.position = Vector2(18,34)
	art.size = Vector2(160,96)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(art)
	var badge := _panel(stage,Rect2(138,12,44,24),_flat(UI.RED if level else Color("e9d9c2"),12,UI.INK if level else Color.TRANSPARENT,2 if level else 0))
	_label(badge,"+%d" % level,Rect2(0,0,44,24),14,Color.WHITE if level else UI.MUTED)
	for i in Upgrade.MAX_STARS:
		var s := _label(stage,"★",Rect2(18+i*32,166,32,34),26,_star_color(i,level))
		s.add_theme_color_override("font_outline_color",UI.INK)
		s.add_theme_constant_override("outline_size",4)
		s.pivot_offset = s.size/2
		star_labels.append(s)
	if corner and not full:
		_transition(stage,Rect2(0,204,196,24),"%d강"%level,"%d강"%(level+1))
	else:
		_label(stage,"최고 단계" if full else "%d성 → %d성" % [level,level+1],Rect2(0,204,196,24),14,UI.MUTED)
	# 오른쪽: 이름, 다음 단계에서 달라지는 것, 확률, 버튼
	var x := 222
	var cw := W-x-14
	_label(card,sim.label_of(f.kind),Rect2(x,57,cw,26),20 if corner else 18,UI.TEXT,HORIZONTAL_ALIGNMENT_LEFT)
	var next := mini(level+1,Upgrade.max_level(f))
	var rows: Array = []
	if corner:
		rows.append(["물품별 칸","%d칸" % Corner.capacity(level),"%d칸" % Corner.capacity(next)])
		rows.append(["판매가","+%d%%" % (level*5),"+%d%%" % (next*5)])
	elif sim.is_counter(f):
		rows.append(["계산 시간","%d%% 단축" % (level*Upgrade.CHECKOUT_REDUCTION),"%d%% 단축" % (next*Upgrade.CHECKOUT_REDUCTION)])
	else:
		var count := Upgrade.capacity(f.base_slots,next)
		rows.append(["진열","%d칸" % f.slots.size(),"%d칸" % count])
	var charm: int = sim.staff.fixture_charm(f)
	rows.append(["매력","%d" % charm,"%d" % (charm+(Corner.CHARM_STEP if corner else 1))])
	for i in rows.size():
		var r := _panel(card,Rect2(x,84+i*22 if corner else 87+i*31,cw,20 if corner else 28),_flat(Color("f4e8d6"),10))
		_label(r,rows[i][0],Rect2(10,0,64,r.size.y),14 if corner else 13,UI.MUTED,HORIZONTAL_ALIGNMENT_LEFT)
		var changed: bool = not full and rows[i][1] != rows[i][2]
		if corner and changed:
			_transition(r,Rect2(74,0,cw-84,r.size.y),rows[i][1],rows[i][2])
		else:
			_label(r,rows[i][1]+("  →  "+rows[i][2] if changed else ""),Rect2(66,0,cw-76,r.size.y),14,UI.TEXT,HORIZONTAL_ALIGNMENT_RIGHT)
	if full:
		var done := _panel(card,Rect2(x,153,cw,64),_flat(Color("fff1c4"),14,Color("e8c25a"),2))
		_label(done,"★ 최고 단계 달성 ★",Rect2(0,0,cw,64),17)
	else:
		var chance := Upgrade.chance(f)
		var box := _panel(card,Rect2(x,153,cw,64),_flat(Color("fffdf8"),14,Color("ebddc6"),2))
		_label(box,"성공 확률",Rect2(12,3,90,30),13,UI.MUTED,HORIZONTAL_ALIGNMENT_LEFT)
		_label(box,"%d%%" % chance,Rect2(cw-104,2,92,34),22 if corner else 24,UI.TEXT,HORIZONTAL_ALIGNMENT_RIGHT)
		var bar := _panel(box,Rect2(12,34,cw-24,10),_flat(Color("eadfce"),5))
		var base := Upgrade.chance({"stars":level,"pity":0,"kind":f.kind,"base_slots":f.base_slots})
		var fill := _panel(bar,Rect2(0,0,maxf(10,(cw-24)*base/100.0),10),_flat(GOLD.darkened(0.08),5))
		if chance > base:
			_panel(bar,Rect2(fill.size.x-5,0,maxf(10,(cw-24)*(chance-base)/100.0+5),10),_flat(Color("ff9d4d"),5))
		var note := "실패하면 다음 확률 +%d%%" if chance == base else "실패 보정 +%d%% 적용 중"
		if not corner: note = "실패하면 다음엔 +%d%%p" if chance == base else "실패 보정 +%d%%p 적용 중"
		_label(box,note % (Upgrade.PITY_STEP if chance == base else chance-base),Rect2(12,45,cw-24,14),10,UI.MUTED,HORIZONTAL_ALIGNMENT_LEFT)
		var cost := Upgrade.price(f)
		var gems := Upgrade.gem_price(f)
		var available: int = sim.money-(layout.total_cost() if sim.edit_mode else 0)
		var bw := (cw-6)/2
		var normal: Button = sim.decor.action_button(card,Rect2(x,223,bw,52),"")
		_label(normal,"강화 도전",Rect2(0,4,bw,22),14,UI.INK)
		_amount(normal,Rect2(0,26,bw,22),cost)
		normal.accessibility_name = "강화 도전 동전 "+sim._comma(cost)
		normal.disabled = available < cost
		normal.pressed.connect(_attempt.bind(false))
		var sure: Button = sim.decor.action_button(card,Rect2(x+bw+6,223,cw-bw-6,52),"")
		sure.add_theme_stylebox_override("normal",UI.box(Color("8fe0ff"),11,2))
		sure.add_theme_stylebox_override("hover",UI.box(Color("b0eaff"),11,2))
		sure.add_theme_stylebox_override("pressed",UI.box(Color("6fcdf0"),11,1))
		_label(sure,"확정 강화",Rect2(0,4,cw-bw-6,22),14,UI.INK)
		_amount(sure,Rect2(0,26,cw-bw-6,22),gems,"diamond")  # 확정 강화는 다이아만 (대표님 2026-12-19)
		sure.accessibility_name = "확정 강화 다이아 %s" % sim._comma(gems)
		sure.disabled = sim.decor.gems < gems
		sure.pressed.connect(_attempt.bind(true))
		buttons.append_array([normal,sure])
	var foot := _panel(card,Rect2(x,279,cw,16),_flat(Color.TRANSPARENT,0))
	var money_row: HBoxContainer = sim._price_row(foot,Rect2(0,0,cw/2,16),sim.money,"coin","",11)
	sim._catalog_price(money_row,13)
	var gem_row: HBoxContainer = sim._price_row(foot,Rect2(cw/2,0,cw/2,16),sim.decor.gems,"diamond","",11)
	sim._catalog_price(gem_row,13)
	# 팔기는 배치 화면 오른쪽 아래 팔기 칸으로 끌어서 (대표님 2026-12-19)
	if corner:
		balances.append_array([money_row,gem_row])
		CornerText.center(card)
	card.pivot_offset = card.size/2
	card.scale = Vector2.ONE*0.9
	card.modulate.a = 0
	var pop := _tw().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(card,"scale",Vector2.ONE,0.2)
	pop.tween_property(card,"modulate:a",1.0,0.12)

func _attempt(guaranteed: bool, back_to_info := false) -> void:
	if busy or not visible or layout.installed_index(fixture)<0: return
	var before: int = fixture.stars
	var next_chance := 0
	var message := Upgrade.attempt(sim,fixture,guaranteed,randi_range(0,99))
	if message.is_empty(): return
	if message == "저장하지 못했어요":
		layout.shop.popup(message,fixture.cell,Color.WHITE)
		return
	busy = true
	if not balances.is_empty(): _refresh_balances()
	for b in buttons: b.disabled = true
	var blocker := Control.new()
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	card.add_child(blocker)
	var success: bool = fixture.stars > before
	if not success: next_chance = Upgrade.chance(fixture)
	# 1) 모으기: 동그라미 빛이 커지고 반짝이가 올라간다 (가구는 움직이지 않음)
	ShopAudio.play("box")
	var glow := _tw().set_parallel()
	glow.tween_property(ring,"scale",Vector2.ONE*1.25,0.9).set_trans(Tween.TRANS_SINE)
	glow.tween_property(ring,"self_modulate",Color(1,1,1,3.0),0.9)
	for i in 16:
		_spark(Vector2(randf_range(40,156),randf_range(110,150)),"✦",GOLD if i%3 else Color("fff4c2"),randf_range(0,0.75),Vector2(randf_range(-8,8),-randf_range(60,95)),randi_range(12,17))
	await glow.finished
	if not is_instance_valid(blocker) or blocker.get_parent() != card or not visible: return
	# 2) 결과
	var flash := _panel(stage,Rect2(ring.position,ring.size),_flat(Color.WHITE if success else UI.INK,67))
	flash.modulate.a = 0.9 if success else 0.35
	_tw().tween_property(flash,"modulate:a",0.0,0.45)
	if success:
		ShopAudio.play("unlock")
		var index := before % Upgrade.MAX_STARS
		var s: Label = star_labels[index]
		if s.has_node("Ink"):
			s.get_node("Ink").queue_free()
			s.add_theme_constant_override("outline_size",4)
		s.add_theme_color_override("font_color",_star_color(index,fixture.stars))
		s.scale = Vector2.ZERO
		var pop := _tw().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pop.tween_property(s,"scale",Vector2.ONE*1.6,0.22)
		pop.tween_property(s,"scale",Vector2.ONE,0.16)
		var center := s.position+s.size/2
		for i in 16:
			var a := TAU*i/16.0
			_spark(center,"★",GOLD if i%2 else Color("fff4c2"),0.0,Vector2.from_angle(a)*randf_range(60,95),randi_range(13,18))
		for i in 12:
			var a := TAU*i/12.0
			_spark(Vector2(98,81),"✦",Color("fff4c2"),0.05,Vector2.from_angle(a)*randf_range(70,100),randi_range(14,19))
		ring.self_modulate = Color(1,1,1,4)
		_tw().tween_property(ring,"self_modulate",Color.WHITE,0.6)
		var full: bool = fixture.stars == Upgrade.max_level(fixture)
		var sub := "%d강이 됐어요" if Corner.GOODS.has(fixture.kind) else "%d성이 됐어요"
		_result("최고 단계!" if full else "강화 성공!",GOLD,sub % fixture.stars)
		if full: ShopAudio.play("jingle")
	else:
		ShopAudio.play("pop")
		art.modulate = Color(0.55,0.55,0.55)
		_tw().tween_property(art,"modulate",Color.WHITE,0.6)
		for i in 8:
			var a := TAU*i/8.0
			_spark(Vector2(98,81),"●",Color("9aa7b2"),0.0,Vector2.from_angle(a)*randf_range(35,55),randi_range(11,14))
		_result("아깝다…",Color("c9d3dc"),"다음 확률 %d%%" % next_chance)
	await get_tree().create_timer(1.5,true,false,true).timeout
	if not visible or not is_instance_valid(blocker) or blocker.get_parent() != card: return
	if back_to_info:
		hide()
		info(fixture)
	else:
		open(fixture)

func _spark(at: Vector2, glyph: String, color: Color, delay: float, travel: Vector2, px: int) -> void:
	var l := _label(stage,glyph,Rect2(at-Vector2(10,10),Vector2(20,20)),px,color)
	l.set_meta("live_text",true)
	l.pivot_offset = Vector2(10,10)
	l.modulate.a = 0
	var t := _tw().set_parallel()
	t.tween_property(l,"modulate:a",1.0,0.08).set_delay(delay)
	t.tween_property(l,"position",l.position+travel,0.6).set_delay(delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(l,"scale",Vector2.ONE*0.4,0.6).set_delay(delay)
	t.tween_property(l,"modulate:a",0.0,0.3).set_delay(delay+0.3)
	t.chain().tween_callback(l.queue_free)

func _result(title: String, color: Color, sub: String) -> void:
	var plate := _panel(stage,Rect2(10,44,176,74),UI.box(UI.PAPER,14,3))
	var big := _label(plate,title,Rect2(0,6,176,38),24,color)
	big.add_theme_color_override("font_outline_color",UI.INK)
	big.add_theme_constant_override("outline_size",5)
	_label(plate,sub,Rect2(0,44,176,22),13,UI.TEXT)
	plate.pivot_offset = plate.size/2
	plate.scale = Vector2.ONE*1.4
	plate.modulate.a = 0
	var t := _tw().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(plate,"scale",Vector2.ONE,0.25)
	t.tween_property(plate,"modulate:a",1.0,0.12)

func _request_sale(confirm := false) -> void:
	var refund := Upgrade.stock_refund(sim,fixture)
	if not confirm and not Corner.GOODS.has(fixture.kind) and fixture.stars < 3 and refund == 0:
		_sell()
		return
	_sheet("가구 팔기",212)
	_text("강화한 가구예요. 정말 팔까요?" if fixture.stars >= 3 else ("재고를 반품하고 가구를 팔까요?" if refund else "가구를 팔까요?"),55,16)
	_amount(card,Rect2(12,84,304,24),Upgrade.sale(fixture),"coin","판매가")
	if refund: _amount(card,Rect2(12,110,304,24),refund,"coin","재고 반품")
	var cancel: Button = sim.decor.action_button(card,Rect2(16,149,144,44),"취소")
	UI.button(cancel)
	cancel.pressed.connect(open.bind(fixture))
	sim.decor.action_button(card,Rect2(168,149,144,44),"팔기").pressed.connect(_sell)

func _sell() -> void:
	if not layout.sell(fixture):
		hide()
		layout.shop.popup("팔지 못했어요",fixture.cell,Color.WHITE)

## 강화 탭: 가게에 놓인 강화할 수 있는 가구를 한눈에 보고 바로 강화 (대표님 2026-12-18)
func open_list() -> void:
	from_list = false
	var items: Array = []
	for f in sim.furniture:
		if Upgrade.eligible(f) and layout.installed_index(f) >= 0: items.append(f)
	_sheet("강화",320)
	var scroll: ScrollContainer = sim._catalog_scroll(card,57)
	scroll.size.y = card.size.y - 57 - 13
	var list := Control.new()
	list.custom_minimum_size = Vector2(310,UI.ROW_STEP*maxi(1,items.size())-UI.GAP)
	scroll.add_child(list)
	if items.is_empty():
		sim._catalog_caption(list,"강화할 수 있는 가구가 없어요",Rect2(0,0,310,UI.ROW_HEIGHT),14)
		return
	for i in items.size():
		var f: Dictionary = items[i]
		var row := UI.item_row(list,UI.ROW_STEP*i)
		var circle := _panel(row,Rect2(8,6,40,40),_flat(Color.WHITE,20,Color("ebddc6"),2))
		var icon := TextureRect.new()
		icon.texture = sim.decor.preview_texture(f.kind)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(3,8)
		icon.size = Vector2(34,24)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		circle.add_child(icon)
		var title: Label = sim._catalog_caption(row,sim.label_of(f.kind),Rect2(58,0,150,UI.ROW_HEIGHT/2.0),14)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		title.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_star_row(row,Vector2(56,UI.ROW_HEIGHT/2.0+1),16,13,f.stars)
		var go: Button = sim.decor.action_button(row,Rect2(216,9,82,34),"강화" if f.stars < Upgrade.max_level(f) else "최고")
		go.pressed.connect(func(): from_list = true; open(f))
