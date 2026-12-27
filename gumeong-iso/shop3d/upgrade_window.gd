extends ColorRect

const CornerText = preload("res://shop3d/corner_text.gd")
const UIArt = preload("res://shop3d/ui_art.gd")
const BOX_H := 62   # 성공 확률 칸 높이 (아래 안내 글씨가 바닥에 붙지 않게, 2026-12-22)
const Corner = preload("res://shop3d/corner.gd")
const CornerInfo = preload("res://shop3d/corner_info.gd")
var corner_info: CornerInfo
const Upgrade = preload("res://shop3d/upgrade.gd")
const UI = preload("res://shop3d/storefront.gd")
var layout
var sim
var fixture: Dictionary
var card: Panel
var heading: Label
var stock_label: Label

func setup(owner_layout) -> void:
	layout = owner_layout
	sim = layout.sim
	theme = sim.mode_btn.theme
	color = UI.DIM
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()

func _sheet(title: String, height: int, width := 328, close := Callable()) -> void:
	corner_info = null
	buttons.clear()
	stock_label = null
	if is_instance_valid(card):
		remove_child(card)
		card.queue_free()
	card = sim._dialog(self,Vector2(width,height))
	heading = sim._sheet_header(card,title,close if close.is_valid() else hide)
	if width == CW and Corner.GOODS.has(fixture.get("kind","")): heading.add_theme_font_size_override("font_size",18)
	move_to_front()
	show()

func _text(value: String, y: int, px := 14) -> Label:
	return sim._catalog_caption(card,value,Rect2(12,y,304,24),px)

func _amount(parent: Control, area: Rect2, amount: int, currency := "coin", title := "", px := 14, icon := 18) -> void:
	var row: HBoxContainer = sim._price_row(parent,area,amount,currency,title,px)
	sim._catalog_price(row,icon)
	if Corner.GOODS.has(fixture.get("kind","")): row.get_node("Amount").size_flags_vertical = Control.SIZE_EXPAND_FILL

func _identity(f: Dictionary) -> void:
	var level: int = f.stars
	_text(sim.label_of(f.kind),49,16)
	var stars := _text("★".repeat(level)+"☆".repeat(Upgrade.MAX_STARS-level),73,18)
	stars.accessibility_name = "%d성" % level

func other_window_open() -> bool:
	return (sim.drop_open or sim.investor.panel.visible or sim.regular_talk.visible or sim.staff.visible
		or sim.order_panel.visible or sim.decor.modal.visible or sim.regulars.visible
		or sim.merchant.panel.visible or sim.contest.window.visible or sim.away.visible or sim.receipt.visible
		or sim.goals.visible or sim.daily_window.visible)

func _process(_delta: float) -> void:
	if not visible or sim.edit_mode: return
	if other_window_open():
		hide()
		return
	if corner_info != null: corner_info.refresh(sim,fixture)
	_refresh_buttons()
	if stock_label != null:
		_refresh_stock()

## 창을 켜 둔 동안 돈이 바뀌면 강화 버튼도 바로 켜지고 꺼지게
func _refresh_buttons() -> void:
	if not busy and buttons.size() == 2:
		buttons[0].disabled = sim.money < Upgrade.price(fixture)
		buttons[1].disabled = sim.decor.gems < Upgrade.gem_price(fixture)
		for b in buttons: UIArt.dim(b)

func _refresh_stock() -> void:
	var slots: Array = fixture.slots
	var text := "%d / %d칸" % [slots.size()-slots.count(""),slots.size()]
	if stock_label.get_meta("ink_text","") == text: return
	stock_label.text = text
	stock_label.set_meta("ink_text",text)
	CornerText.center(stock_label.get_parent(),[stock_label])

# 정보 창: 정보만 보여 준다 (대표님 2026-12-19: 강화·팔기 버튼과 안내 문구 없음)
func info(f: Dictionary) -> void:
	if visible or sim.edit_mode or layout.installed_index(f)<0 or not Upgrade.eligible(f): return
	fixture = f
	if Corner.GOODS.has(f.kind):
		from_list = false
		_sheet(sim.label_of(f.kind),CH,CW)
		corner_info = CornerInfo.new()
		corner_info.build(self,f)
		CornerText.center(card)
		return
	# 제미나이 그림 부품으로 다시 짬 (대표님 2026-12-21: 제미나이 평가 7.5점 이상)
	# 제목 명찰판은 창 위로 완전히 빼고, 왼쪽 이름·별·정보 칸 / 오른쪽 정면 가구 사진틀
	# 왼쪽 칸은 이름·별·정보 칸의 왼쪽 끝을 x=12 한 줄로 맞추고, 사이 간격은 8 → 12로 계단식 (제미나이 평가)
	_sheet("가구 정보",135,284)
	var frame := UIArt.picture(card,UIArt.PHOTO,Rect2(160,12,112,110.5))
	# 정면 사진: 가구 밑면이 사진 아래쪽에 닿게 찍어서, 사진틀 바닥 그림자(위에서 85칸)에 앉힌다
	var pic := TextureRect.new()
	pic.texture = sim.decor.preview_texture(f.kind,true)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_SCALE
	pic.position = Vector2(17,7)
	pic.size = Vector2(78,78)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(pic)
	# 강화 단계는 별로만 보여 준다 (대표님 2026-12-21: 동그라미 배지 뺌)
	_label(card,sim.label_of(f.kind),Rect2(12,11,136,24),19,UI.TEXT,HORIZONTAL_ALIGNMENT_LEFT)
	UIArt.stars(card,Vector2(12,42),18,23,f.stars,Upgrade.MAX_STARS)
	var rows: Array = []
	if sim.is_counter(f):
		var cut: int = Upgrade.checkout_cut(f.kind,f.stars)
		# 단축은 글씨 대신 초록 역삼각형 (대표님 2026-12-21). 0%면 줄어든 게 없으니 삼각형을 숨긴다
		rows.append(["계산 시간","%d%%" % cut,"down" if cut > 0 else ""])
	else:
		rows.append(["진열","",""])
	rows.append(["매력도","%d" % sim.staff.fixture_charm(f),""])
	for i in rows.size():
		# 누를 수 없는 정보 줄은 납작한 칸 (제미나이: 턱 있는 판은 버튼으로 오인)
		var r := _panel(card,Rect2(12,69+i*28,136,24),UIArt.info_row())   # 이름↔별, 별↔칸 간격을 같게 (실측 11칸, 대표님 2026-12-21: 좁은 쪽으로)
		r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_label(r,rows[i][0],Rect2(10,0,62,24),12,UI.MUTED,HORIZONTAL_ALIGNMENT_LEFT)
		# 수치 오른쪽 여백 10칸 = 이름 글씨 왼쪽 여백과 실측 같게 (대표님 2026-12-21), 삼각형이 있으면 삼각형(13칸) 앞에 3칸 띄움
		var arrow: bool = rows[i][2] != ""
		var value := _label(r,rows[i][1],Rect2(64,0,(136-10-64-16) if arrow else (136-10-64),24),14,UI.TEXT,HORIZONTAL_ALIGNMENT_RIGHT)
		if arrow: UIArt.picture(r,UIArt.ARROW_DOWN,Rect2(136-10-13,6,14,12))   # 투명 여백을 둘러 미리 줄인 그림(28×24): 꼭짓점이 잘리지 않고 오른쪽 여백이 실측 18화면칸
		if rows[i][0] == "진열":
			stock_label = value
			value.set_meta("live_text",true)
			_refresh_stock()
	UIArt.dress(card,heading,UIArt.PAD_WIDE)
	CornerText.center(card)

func _star_color(i: int, level: int) -> Color:
	if i < level - Upgrade.MAX_STARS: return Color("72d8ff")
	return GOLD if i < level else STAR_OFF

func _edit(selling: bool) -> void:
	if not visible or sim.edit_mode or layout.installed_index(fixture)<0: return
	sim._set_mode("edit")
	if selling: _request_sale(true)
	else: open(fixture)

# ---------- 강화 창 (대표님 2026-12-18: 성의 있게, 효과 넣어서) ----------
const GOLD := Color("ffd447")
const STAR_OFF := Color("e8d9c3")
const STAGE := Color("33261e")
const W := 380   # 작게 정리 (대표님 2026-12-21)
const H := 254   # 제목을 창 위 명찰판으로 빼서 줄임 (2026-12-21)
# 코너 정보 창 (대표님 2026-12-21: 너무 커서 줄임, 아래에 가격 조절 막대)
const CW := 392
const CH := 252   # 코너 이름을 창 위 명찰판으로 빼서 줄임 (2026-12-21)
var stage: Control
var ring: Control
var art: TextureRect
var star_labels: Array = []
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

func _panel(parent: Control, area: Rect2, style: StyleBox) -> Panel:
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
	var full := level >= Upgrade.limit(sim,f)
	var steps := Upgrade.max_level(f) > Upgrade.MAX_STARS   # 10강까지 가는 것
	# 창 높이는 정보 줄 수에 맞춘다: 이름 → 정보 칸 → 확률 → 버튼이 빈틈 없이 이어짐
	var n := 2 if sim.is_counter(f) else 3
	var box_y := 40+n*28+2
	# 최고 단계는 버튼이 없으니 창도 그만큼 줄인다 (레일로 바꾸는 버튼이 있을 때만 그대로)
	var changes: bool = full and sim.belt_allowed(f) and not sim.edit_mode
	var h := box_y+BOX_H+(46 if not full or changes else 0)+12
	_sheet("코너 강화" if corner else "가구 강화",h,W,open_list if from_list else hide)
	# 제미나이 그림 부품으로 다시 짬 (대표님 2026-12-21): 제목은 창 위 명찰판, 왼쪽 정면 사진틀·별, 오른쪽 정보 칸·확률·버튼
	stage = Control.new()
	# 왼쪽 묶음: 사진틀 위는 이름 윗줄, 단계 글씨 아래는 버튼 바닥에 맞추고 별은 그 사이 가운데 (제미나이 평가)
	stage.position = Vector2(12,12)
	stage.size = Vector2(150,h-24)
	var sh: float = h-24
	var ph := minf(sh-(42.0 if full else 66.0),151.0)
	var pw := roundf(ph*120.0/121.0)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(stage)
	ring = UIArt.picture(stage,UIArt.PHOTO,Rect2(roundf((150-pw)/2),0,pw,ph))
	ring.pivot_offset = ring.size/2
	art = TextureRect.new()
	art.texture = sim.decor.preview_texture(f.kind,true)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.position = ring.position+Vector2(roundf(pw*0.152),roundf(ph*0.063))
	art.size = Vector2.ONE*roundf(pw*0.696)
	if corner:
		# 코너 모형은 넓고 낮아서 사진을 사진틀 안쪽 폭 가득 (밑면 높이는 그대로)
		var big := roundf(pw*0.82)
		art.position = Vector2(ring.position.x+roundf((pw-big)/2),art.position.y+art.size.y-big)
		art.size = Vector2.ONE*big
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(art)
	# 강화 단계는 별로만 (동그라미 배지 없음, 대표님 2026-12-21)
	# 별은 사진틀 바닥에서 12칸, 단계 글씨 바닥은 버튼 바닥선 (제미나이 평가)
	var star_box := UIArt.stars(stage,Vector2(2,ph+12),26,30,level,Upgrade.MAX_STARS)
	var step_y: float = box_y+BOX_H+46-12-20
	for s in star_box.get_children():
		s.pivot_offset = s.size/2
		star_labels.append(s)
	if steps and not full:
		_label(stage,"%d강  →  %d강" % [level,level+1],Rect2(0,step_y,150,20),14,UI.TEXT)
	elif not full:
		_label(stage,"%d성 → %d성" % [level,level+1],Rect2(0,step_y,150,20),13,UI.MUTED)
	# 오른쪽: 이름, 다음 단계에서 달라지는 것, 확률, 버튼
	var x := 174
	var cw := W-x-12
	_label(card,sim.label_of(f.kind),Rect2(x,10,cw,24),19,UI.TEXT,HORIZONTAL_ALIGNMENT_LEFT)
	var next := mini(level+1,Upgrade.limit(sim,f))
	var rows: Array = []
	if corner:
		rows.append(["물품별 칸","%d칸" % Corner.capacity(level),"%d칸" % Corner.capacity(next)])
		rows.append(["판매가","+%d%%" % (level*5),"+%d%%" % (next*5)])
	elif sim.is_counter(f):
		rows.append(["계산 시간","%d%%" % (Upgrade.checkout_cut(f.kind,level)),"%d%%" % (Upgrade.checkout_cut(f.kind,next))])
	else:
		var count := Upgrade.capacity(f,next)
		rows.append(["진열","%d칸" % f.slots.size(),"%d칸" % count])
		rows.append(["판매가","+%d%%" % (Upgrade.sale_bonus(f.kind,level)),"+%d%%" % (Upgrade.sale_bonus(f.kind,next))])
	var charm: int = sim.staff.fixture_charm(f)
	rows.append(["매력도","%d" % charm,"%d" % (charm+Corner.CHARM_STEP if corner else sim.staff.charm_of(f.kind)+next)])
	var row_top := 40
	for i in rows.size():
		var r := _panel(card,Rect2(x,row_top+i*28,cw,24),UIArt.info_row())
		r.texture_filter = UIArt.FILTER
		_label(r,rows[i][0],Rect2(10,0,64,24),12,UI.MUTED,HORIZONTAL_ALIGNMENT_LEFT)
		var changed: bool = not full and rows[i][1] != rows[i][2]
		# 바뀌는 값은 글자 화살표로 한 줄, 오른쪽 끝은 아래 성공 확률 숫자와 같은 선 (제미나이 평가)
		_label(r,rows[i][1]+("  →  "+rows[i][2] if changed else ""),Rect2(64,0,cw-64-10,24),14,UI.TEXT,HORIZONTAL_ALIGNMENT_RIGHT)
	if full:
		var done := _panel(card,Rect2(x,box_y,cw,BOX_H),UIArt.info_row())
		done.texture_filter = UIArt.FILTER
		_label(done,"최고 단계 달성",Rect2(0,0,cw,BOX_H),15)
		if changes:
			var change: Button = UIArt.button(sim.decor.action_button(card,Rect2(x,box_y+BOX_H+6,cw,40),"레일 계산대로 바꾸기"))
			change.add_theme_font_size_override("font_size",14)
			CornerText.caption(change)
			change.pressed.connect(_to_belt)
	else:
		var chance := Upgrade.chance(f)
		var box := _panel(card,Rect2(x,box_y,cw,BOX_H),UIArt.info_row())
		box.texture_filter = UIArt.FILTER
		_label(box,"성공 확률",Rect2(10,11,80,20),12,UI.MUTED,HORIZONTAL_ALIGNMENT_LEFT)
		_label(box,"%d%%" % chance,Rect2(cw-90,10,80,22),18,UI.TEXT,HORIZONTAL_ALIGNMENT_RIGHT)
		var bar := _panel(box,Rect2(10,36,cw-20,12),UIArt.track())
		bar.texture_filter = UIArt.FILTER
		var base := Upgrade.chance({"stars":level,"pity":0,"kind":f.kind,"base_slots":f.base_slots})
		var inner := cw-20-5
		var fill := _panel(bar,Rect2(2.5,2.5,maxf(7,inner*base/100.0),7),UIArt.pill(GOLD))
		fill.texture_filter = UIArt.FILTER
		if chance > base:
			var extra := _panel(bar,Rect2(fill.position.x+fill.size.x-4,2.5,maxf(7,inner*(chance-base)/100.0+4),7),UIArt.pill(Color("ff9d4d")))
			extra.texture_filter = UIArt.FILTER
			bar.move_child(extra,fill.get_index())
		var cost := Upgrade.price(f)
		var gems := Upgrade.gem_price(f)
		var available: int = sim.money-(layout.total_cost() if sim.edit_mode else 0)
		var bw := (cw-6)/2
		var normal: Button = UIArt.button(sim.decor.action_button(card,Rect2(x,box_y+BOX_H+6,bw,40),""))
		_label(normal,"강화 도전",Rect2(0,2,bw,17),13,UI.INK)
		_amount(normal,Rect2(0,17,bw,17),cost,"coin","",13,13)
		normal.accessibility_name = "강화 도전 동전 "+sim._comma(cost)
		normal.disabled = available < cost
		UIArt.dim(normal)
		normal.pressed.connect(_attempt.bind(false))
		var sure: Button = UIArt.button(sim.decor.action_button(card,Rect2(x+bw+6,box_y+BOX_H+6,cw-bw-6,40),""),true)
		_label(sure,"확정 강화",Rect2(0,2,cw-bw-6,17),13,UI.INK)
		_amount(sure,Rect2(0,17,cw-bw-6,17),gems,"diamond","",13,13)  # 도전과 같은 높이, 확정 강화는 다이아만
		sure.accessibility_name = "확정 강화 다이아 %s" % sim._comma(gems)
		sure.disabled = sim.decor.gems < gems
		UIArt.dim(sure)
		sure.pressed.connect(_attempt.bind(true))
		buttons.append_array([normal,sure])
		sim.notice.watch(normal,func(): return not busy and sim.money-(layout.total_cost() if sim.edit_mode else 0) < Upgrade.price(f))
		sim.notice.watch(sure,func(): return not busy and sim.decor.gems < Upgrade.gem_price(f),true)
	# 팔기는 배치 화면 오른쪽 아래 팔기 칸으로 끌어서 (대표님 2026-12-19)
	UIArt.dress(card,heading,UIArt.PAD_WIDE)
	CornerText.center(card)
	card.pivot_offset = card.size/2
	card.scale = Vector2.ONE*0.9
	card.modulate.a = 0
	var pop := _tw().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(card,"scale",Vector2.ONE,0.2)
	pop.tween_property(card,"modulate:a",1.0,0.12)

func _to_belt() -> void:
	if busy or not visible: return
	if sim.make_belt(fixture):
		ShopAudio.play("up_max")
		layout.shop.popup("레일 계산대가 됐어요!",fixture.cell,GOLD)
		open(fixture)
	else:
		var f := fixture
		hide()
		layout.ask_belt(f)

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
	for b in buttons: b.disabled = true
	var blocker := Control.new()
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	card.add_child(blocker)
	var success: bool = fixture.stars > before
	if not success: next_chance = Upgrade.chance(fixture)
	# 별이 창 밖에서 휘리릭 돌며 날아와 빈 별 자리에 꽂힌다 (대표님 2026-12-26). 꽂히는 순간까지 성공인지 모른다
	var index := before % Upgrade.MAX_STARS
	var slot: TextureRect = star_labels[index]
	var sky: bool = before >= Upgrade.MAX_STARS
	var hub := stage.position+ring.position+ring.size/2
	var goal: Vector2 = stage.position+slot.get_parent().position+slot.position+slot.size/2
	fx = Control.new()
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(fx)
	var glow := _glow(hub,150,Color("ffe9a0") if not sky else Color("a8e6ff"))
	glow.modulate.a = 0.0
	_tw().tween_property(glow,"modulate:a",0.9,FLY)
	var star := _star(hub,34,sky)
	ShopAudio.play("up_charge")
	trail = 0.0
	var fly := _tw()
	fly.tween_method(_orbit.bind(star,hub,sky),0.0,1.0,FLY)
	# 사진 위로 솟아 커졌다가 한 번 숨을 고르고 내리꽂는다
	var top := hub-Vector2(0,ring.size.y*0.30)
	fly.tween_property(star,"position",top-star.size/2,0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fly.parallel().tween_property(star,"scale",Vector2.ONE*2.3,0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	fly.parallel().tween_property(star,"rotation",TAU*3,0.16)
	fly.tween_interval(0.14)
	fly.tween_property(star,"position",goal-star.size/2,0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fly.parallel().tween_property(star,"scale",Vector2.ONE*(slot.size.x/star.size.x),0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await fly.finished
	if not is_instance_valid(blocker) or blocker.get_parent() != card or not visible: return
	_tw().tween_property(glow,"modulate:a",0.0,0.35)
	if success:
		star.queue_free()
		slot.texture = UIArt.STAR_SKY if sky else UIArt.STAR_ON
		slot.scale = Vector2(1.7,0.6)   # 납작하게 눌렸다가 통 튀어 오른다
		var pop := _tw()
		pop.tween_property(slot,"scale",Vector2(0.85,1.45),0.09)
		pop.tween_property(slot,"scale",Vector2.ONE,0.42).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		# 옆 별들도 차례로 까딱
		for i in index:
			var hop := _tw()
			hop.tween_interval(0.04*(index-i))
			hop.tween_property(star_labels[i],"scale",Vector2.ONE*1.25,0.08)
			hop.tween_property(star_labels[i],"scale",Vector2.ONE,0.16)
		var burst := _glow(goal,60,Color("fff6d0"))
		var wave := _tw().set_parallel()
		burst.scale = Vector2.ONE*0.4
		wave.tween_property(burst,"scale",Vector2.ONE*3.2,0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		wave.tween_property(burst,"modulate:a",0.0,0.36)
		for i in 14:
			var a := TAU*i/14.0+randf_range(-0.15,0.15)
			_fling(goal,Vector2.from_angle(a)*randf_range(55,105),randf_range(8,15),sky,0.0)
		var full: bool = fixture.stars >= Upgrade.limit(sim,fixture)
		ShopAudio.play("up_max" if full else "up_hit")
		ring.self_modulate = Color(1.6,1.6,1.4)
		_tw().tween_property(ring,"self_modulate",Color.WHITE,0.5)
		if full:   # 마지막 단계는 창 전체에 별이 쏟아진다
			for i in 26: _fling(Vector2(randf_range(10,card.size.x-10),-20),Vector2(randf_range(-20,20),card.size.y+randf_range(0,40)),randf_range(12,22),sky,randf_range(0.05,0.8),1.0)
		var sub := ("%d강이 됐어요" if Upgrade.max_level(fixture) > Upgrade.MAX_STARS else "%d성이 됐어요") % fixture.stars
		_result("최고 단계!" if full else "강화 성공!",GOLD,sub,0.2)
	else:
		# 팅 하고 튕겨 나가 빛을 잃고 떨어진다
		ShopAudio.play("up_fail")
		var nudge := _tw()
		nudge.tween_property(slot,"scale",Vector2(1.2,0.8),0.06)
		nudge.tween_property(slot,"scale",Vector2.ONE,0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		for i in 5: _fling(goal,Vector2.from_angle(-PI*(0.15+0.7*i/4.0))*randf_range(25,45),7,sky,0.0)
		var from := star.position
		var away := 1.0 if index < 3 else -1.0
		var fall := _tw().set_parallel()
		fall.tween_method(func(p: float): star.position = from+Vector2(away*95*p,-150*p+330*p*p),0.0,1.0,0.75)
		fall.tween_property(star,"rotation",star.rotation+away*7.0,0.75)
		fall.tween_property(star,"self_modulate",Color(0.62,0.62,0.66),0.3)
		fall.tween_property(star,"modulate:a",0.0,0.2).set_delay(0.55)
		_result("아깝다…",Color("c9d3dc"),"다음 확률 %d%%" % next_chance,0.35)
	await get_tree().create_timer(1.5,true,false,true).timeout
	if not visible or not is_instance_valid(blocker) or blocker.get_parent() != card: return
	if back_to_info:
		hide()
		info(fixture)
	else:
		open(fixture)

# ---------- 강화 효과 조각 ----------
const FLY := 1.15        # 별이 도는 시간. up_charge 소리 길이와 같다
const GLOW = preload("res://shop3d/upgrade_glow.tres")
var fx: Control
var trail := 0.0

func _star(at: Vector2, px: float, sky: bool) -> TextureRect:
	var s := UIArt.picture(fx,UIArt.STAR_SKY if sky else UIArt.STAR_ON,Rect2(at-Vector2(px,px)/2,Vector2(px,px*266.0/278.0)))
	s.pivot_offset = s.size/2
	return s

func _glow(at: Vector2, px: float, tint: Color) -> TextureRect:
	var g := UIArt.picture(fx,GLOW,Rect2(at-Vector2(px,px)/2,Vector2(px,px)))
	g.pivot_offset = g.size/2
	g.modulate = tint
	return g

## 넓게 들어와 점점 좁고 빠르게 돈다. 지나간 자리에 작은 별이 남는다
func _orbit(p: float, star: TextureRect, hub: Vector2, sky: bool) -> void:
	var a := -0.6+TAU*2.6*p*p
	var r := lerpf(230.0,58.0,1.0-pow(1.0-minf(p/0.55,1.0),2.0))*(1.0-0.35*smoothstep(0.75,1.0,p))
	star.position = hub+Vector2(cos(a)*r,sin(a)*r*0.8)-star.size/2
	star.rotation = TAU*3*p*p
	star.scale = Vector2.ONE*lerpf(0.7,1.25,p)
	if p-trail < 0.028: return
	trail = p
	_fling(star.position+star.size/2,Vector2(randf_range(-6,6),randf_range(4,16)),randf_range(8,13),sky,0.0,0.45)

## 작은 별 하나가 날아가며 사라진다
func _fling(at: Vector2, travel: Vector2, px: float, sky: bool, delay: float, life := 0.6) -> void:
	var s := _star(at,px,sky)
	s.rotation = randf()*TAU
	if delay > 0.0: s.modulate.a = 0.0
	var t := _tw().set_parallel()
	if delay > 0.0: t.tween_property(s,"modulate:a",1.0,0.05).set_delay(delay)
	t.tween_property(s,"position",s.position+travel,life).set_delay(delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if life < 1.0 else Tween.EASE_IN)
	t.tween_property(s,"rotation",s.rotation+randf_range(-3,3),life).set_delay(delay)
	t.tween_property(s,"scale",Vector2.ONE*0.3,life).set_delay(delay)
	t.tween_property(s,"modulate:a",0.0,life*0.4).set_delay(delay+life*0.6)
	t.chain().tween_callback(s.queue_free)

func _result(title: String, color: Color, sub: String, delay := 0.0) -> void:
	var plate := _panel(stage,Rect2(-13,24,176,74),UIArt.frame())
	plate.texture_filter = UIArt.FILTER
	var big := _label(plate,title,Rect2(0,6,176,38),24,color)
	big.add_theme_color_override("font_outline_color",UI.INK)
	big.add_theme_constant_override("outline_size",5)
	_label(plate,sub,Rect2(0,44,176,22),13,UI.TEXT)
	plate.pivot_offset = plate.size/2
	plate.scale = Vector2.ONE*1.4
	plate.modulate.a = 0
	var t := _tw().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(plate,"scale",Vector2.ONE,0.25).set_delay(delay)
	t.tween_property(plate,"modulate:a",1.0,0.12).set_delay(delay)

func _request_sale(confirm := false) -> void:
	var refund := Upgrade.stock_refund(sim,fixture)
	# 같은 가구가 남아 있으면 강화도 남는다
	var prized: bool = fixture.stars >= 3 and Upgrade.family(sim,fixture).size()+Upgrade.stored(sim,fixture).size() <= 1
	if not confirm and not Corner.GOODS.has(fixture.kind) and not prized and refund == 0:
		_sell()
		return
	# 작게 정리 (대표님 2026-12-21): 280 폭, 글씨 13~14, 버튼 30
	var top := 86 + (24 if refund else 0)
	_sheet("가구 팔기",top+42,280)
	_label(card,"강화한 가구예요. 정말 팔까요?" if prized else ("재고를 반품하고 가구를 팔까요?" if refund else "가구를 팔까요?"),Rect2(12,24,256,24),14)
	_amount(card,Rect2(12,52,256,22),Upgrade.sale(fixture),"coin","판매가")
	if refund: _amount(card,Rect2(12,76,256,22),refund,"coin","재고 반품")
	var cancel: Button = sim.decor.action_button(card,Rect2(28,top,108,30),"취소")
	cancel.add_theme_font_size_override("font_size",13)
	UIArt.segment(cancel,true)
	cancel.pressed.connect(open.bind(fixture))
	var sell: Button = sim.decor.action_button(card,Rect2(144,top,108,30),"팔기")
	sell.add_theme_font_size_override("font_size",13)
	UIArt.button(sell)
	UIArt.orange_text(sell)
	sell.pressed.connect(_sell)
	CornerText.caption(cancel)
	UIArt.orange_text(CornerText.caption(sell))
	UIArt.dress(card,heading)
	CornerText.center(card)

func _sell() -> void:
	if not layout.sell(fixture):
		hide()
		layout.shop.popup("팔지 못했어요",fixture.cell,Color.WHITE)

## 강화 탭: 가게에 놓인 강화할 수 있는 가구를 한눈에 보고 바로 강화 (대표님 2026-12-18)
func open_list() -> void:
	from_list = false
	var items: Array = []
	for f in sim.furniture:
		if not Upgrade.eligible(f) or layout.installed_index(f) < 0: continue
		if Upgrade.shared(f) and items.any(func(o): return o.kind == f.kind): continue   # 같은 가구는 한 줄
		items.append(f)
	# 시안(2026-12-22): 발주창과 같은 틀에 줄마다 밝은 카드. 다섯 줄까지 딱 맞게 보인다
	var shown := clampi(items.size(),1,5)
	var inner := UIArt.ROW_STEP*shown-4
	_sheet("강화",int(inner)+38,384)
	UIArt.place(card,sim.SH,inner)
	card.position.x = roundf((sim.SW-card.size.x)/2)   # 이 창은 화면 왼쪽 끝이 기준
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(16,24)
	scroll.size = Vector2(352,inner)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(scroll)
	preload("res://shop3d/drag_scroll.gd").attach(scroll,null,UIArt.ROW_STEP)
	var list := Control.new()
	list.custom_minimum_size = Vector2(352,UIArt.ROW_STEP*maxi(1,items.size())-4)
	scroll.add_child(list)
	if items.is_empty(): _label(UIArt.list_row(list,0),"강화할 수 있는 가구가 없어요",Rect2(0,0,352,46),14)
	for i in items.size():
		var f: Dictionary = items[i]
		var row := UIArt.list_row(list,UIArt.ROW_STEP*i)
		UIArt.badge(row,f.kind,sim.decor.preview_texture(f.kind))
		_label(row,sim.label_of(f.kind),Rect2(54,5,200,19),15,UI.TEXT,HORIZONTAL_ALIGNMENT_LEFT)
		UIArt.stars(row,Vector2(54,26),14,17,f.stars,Upgrade.MAX_STARS)
		var top: bool = f.stars >= Upgrade.limit(sim,f)
		var go: Button = sim.decor.action_button(row,Rect2(290,9,54,28),"최고" if top else "강화")
		var change: bool = sim.belt_allowed(f)
		if change: go.text = "바꾸기"
		go.accessibility_name = sim.label_of(f.kind)+" "+go.text
		UIArt.button(go,top and not change)
		if not top or change: UIArt.orange_text(go)
		CornerText.caption(go)
		go.pressed.connect(func(): from_list = true; open(f))
	UIArt.dress(card,heading)
	CornerText.center(card)
