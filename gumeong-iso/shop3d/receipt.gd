extends ColorRect
# 영수증 (대표님 2026-12-21 확정, 12-25 기록 창 대신). 달이 끝나면 저절로 뜨고, 상단 버튼으로는 이번 달을 실시간으로 본다.
# 좌우 화살표로 지난달들을 넘긴다. 종이와 아이콘은 제미나이 그림을 똑바로 세운 것 (tools/make_receipt_art.gd)
const UIArt = preload("res://shop3d/ui_art.gd")
const CornerText = preload("res://shop3d/corner_text.gd")
const PAPER = preload("res://shop3d/ui_art/n_receipt.png")
const SIZE := Vector2(206,312)
const LEFT := 16.0
const WIDE := 174.0   # 글줄 폭 (양옆 16)
const UPDATE := 0.4

var sim
var board: Control
var button: Control
var page := 0   # 0 = 이번 달, 1 = 지난달 …
var waiting := false   # 달이 끝나 띄울 영수증이 있음
var cells := {}
var prices := {}
var shown := []   # 지금 적힌 인기 물품 순서
var tick := 0.0
var moving: Tween

func setup(game) -> void:
	sim = game
	hide()
	theme = sim.mode_btn.theme
	color = sim.Storefront.DIM
	sim.center_overlay(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	button = Control.new()
	button.name = "Receipt"
	button.size = Vector2(26,26)
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sim.hud_root.add_child(button)
	var tap := UIArt.picture_button(button,load("res://art/blender_ui/receipt.png"),Rect2(0,0,26,26),"매출 영수증",3.0)   # 메뉴 버튼과 같은 크기, 글씨 없이 (대표님 2026-12-25)
	tap.pressed.connect(func():
		if sim.drop_open: sim._toggle_drop()
		open(0))
	sim._place_date()

## 볼 수 있는 지난달들. 발주 비용을 적기 전의 옛 장부는 뺀다
func past() -> Array:
	return sim.records.months.filter(func(m): return m.has("order"))

func book() -> Dictionary:
	if page > 0: return past()[-page]
	var cur: Dictionary = sim.records.cur
	return {"y":cur.y,"m":cur.m,"sales":cur.sales,"order":cur.get("order",0),"wage":sim.staff.payroll(),
		"guests":cur.guests,"regulars":cur.get("regulars",0),"top":sim.records.top(cur.sold)}

static func profit(b: Dictionary) -> int: return b.sales-b.order-b.wage

func open(which := 0) -> void:
	page = clampi(which,0,past().size())
	waiting = false
	_build()
	sim.goals.missions.add("receipt")
	show()
	move_to_front()
	_slide()
	CornerText.center(board)

func close() -> void:
	if not visible or (moving and moving.is_running() and board.scale.x < 1.0): return
	# 접히면서 상단 영수증 아이콘으로 들어간다
	if moving: moving.kill()
	var to: Vector2 = button.get_global_rect().get_center()-global_position-SIZE/2
	moving = create_tween().set_ignore_time_scale(true).set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	moving.tween_property(board,"position",to,0.22)
	moving.tween_property(board,"scale",Vector2.ONE*0.12,0.22)
	moving.chain().tween_callback(hide)

func _slide() -> void:
	if moving: moving.kill()
	var home: Vector2 = Vector2((size.x-SIZE.x)/2,(sim.SH-SIZE.y)/2).round()
	board.scale = Vector2.ONE
	board.position = Vector2(home.x,sim.SH)
	moving = create_tween().set_ignore_time_scale(true)
	moving.tween_property(board,"position",home,0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _build() -> void:
	var at := Vector2((size.x-SIZE.x)/2,(sim.SH-SIZE.y)/2).round()
	if board:
		board.hide()
		board.queue_free()
	board = Control.new()
	board.size = SIZE
	board.pivot_offset = SIZE/2
	board.position = at
	add_child(board)
	UIArt.picture(board,PAPER,Rect2(Vector2.ZERO,SIZE)).stretch_mode = TextureRect.STRETCH_SCALE
	cells = {}
	prices = {}
	shown = []
	var b := book()
	_text(["구멍가게","편의점","중형마트","대형마트","백화점"][sim.merchant.stage()]+" 영수증",Rect2(LEFT,11,WIDE,18),14,HORIZONTAL_ALIGNMENT_CENTER)
	_text("%d년 %d월%s" % [b.y,b.m," · 진행 중" if page == 0 else ""],Rect2(LEFT,29,WIDE,15),11,HORIZONTAL_ALIGNMENT_CENTER)
	_dash(46)
	_money("sales","매출",54,b.sales)
	_money("order","발주 비용",70,-b.order)
	_money("wage","월급",86,-b.wage)
	_dash(104)
	_money("profit","순이익",112,profit(b),13)
	if page > 0 and past().size() > page:   # 지난달과 비교는 끝난 달끼리만
		var before := profit(past()[-page-1])
		if before != 0:
			var rate := clampi(roundi((profit(b)-before)*100.0/absf(before)),-999,999)
			var rise := _text("%+d%%" % rate,Rect2(LEFT+42,112,40,16),10,HORIZONTAL_ALIGNMENT_LEFT)
			rise.add_theme_color_override("font_color",Color("3f9a72" if rate >= 0 else "c8503c"))
	_dash(130)
	_text("손님",Rect2(LEFT,139,80,14),11)
	cells.guests = _text("%d명" % b.guests,Rect2(LEFT+80,139,WIDE-80,14),11,HORIZONTAL_ALIGNMENT_RIGHT)
	_text("새 단골",Rect2(LEFT,155,80,14),11)
	cells.regulars = _text("%d명" % b.regulars,Rect2(LEFT+80,155,WIDE-80,14),11,HORIZONTAL_ALIGNMENT_RIGHT)
	_dash(172)
	_text("많이 팔린 품목",Rect2(LEFT,181,WIDE,14),11,HORIZONTAL_ALIGNMENT_CENTER)
	shown = b.top.map(func(t): return t[0])
	for i in b.top.size():
		var id: String = b.top[i][0]
		var y: float = 197.0+17*i
		UIArt.fitted(board,"art:"+id,load(sim._icon_path(id)),Rect2(LEFT,y,18,16))
		_text(item_title(id),Rect2(LEFT+24,y,100,16),11)
		cells["top%d" % i] = _text("%d개" % b.top[i][1],Rect2(LEFT+120,y,WIDE-120,16),11,HORIZONTAL_ALIGNMENT_RIGHT)
	for key in ["guests","regulars","top0","top1","top2"]: if cells.has(key): cells[key].set_meta("steady",true)
	UIArt.picture_button(board,UIArt.CLOSE,Rect2(SIZE.x-19,-11,32,32),"닫기",3.0).pressed.connect(close)
	if page < past().size(): _turn(UIArt.PREV,-46.0,"이전 달",1)
	if page > 0: _turn(UIArt.NEXT,SIZE.x+14.0,"다음 달",-1)

func _turn(art: Texture2D, x: float, title: String, step: int) -> void:
	UIArt.picture_button(board,art,Rect2(x,SIZE.y/2-16,32,32),title,4.0).pressed.connect(func():
		if moving and moving.is_running(): return
		page = clampi(page+step,0,past().size())
		_build()
		CornerText.center(board))

func item_title(id: String) -> String:
	var title: String = sim.Corner.item_name(id)
	return title if title else sim._item(id).name

func _text(text: String, area: Rect2, px: int, side := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l: Label = sim._catalog_caption(board,text,area,px)
	l.horizontal_alignment = side
	l.add_theme_constant_override("outline_size",0)
	return l

func _dash(y: float) -> void:
	var l := _text("- ".repeat(25).strip_edges(),Rect2(LEFT,y,WIDE,6),9,HORIZONTAL_ALIGNMENT_CENTER)
	l.clip_text = true
	l.add_theme_color_override("font_color",Color("b9a88f"))

func _money(key: String, title: String, y: float, amount: int, px := 11) -> void:
	_text(title,Rect2(LEFT,y,80,16),px)
	var row: HBoxContainer = sim._price_row(board,Rect2(LEFT+74,y,WIDE-74,16),amount,"coin","",px)
	sim._catalog_price(row,13)
	row.alignment = BoxContainer.ALIGNMENT_END
	prices[key] = row
	_ink(key,amount)

func _ink(key: String, amount: int) -> void:
	var l: Label = prices[key].get_node("Amount")
	var text: String = sim._comma(amount)
	if l.text != text: l.text = text
	prices[key].accessibility_name = "동전 "+text
	if key == "profit": l.add_theme_color_override("font_color",Color("c8503c" if amount < 0 else "3f9a72"))

## 이번 달을 보는 동안 숫자가 바뀐 줄만 다시 적는다
func _refresh() -> void:
	var b := book()
	if b.top.map(func(t): return t[0]) != shown or (sim.records.cur.m != sim.month):
		_build()
		CornerText.center(board)
		return
	_ink("sales",b.sales)
	_ink("order",-b.order)
	_ink("wage",-b.wage)
	_ink("profit",profit(b))
	var words := {"guests":"%d명" % b.guests,"regulars":"%d명" % b.regulars}
	for i in b.top.size(): words["top%d" % i] = "%d개" % b.top[i][1]
	var changed: Array = []
	for key in words:
		if cells[key].text == words[key]: continue
		cells[key].text = words[key]
		changed.append(cells[key])
	if changed: CornerText.center(board,changed)

func _process(delta: float) -> void:
	tick -= delta
	if tick > 0: return
	tick = UPDATE*Engine.time_scale
	if visible:
		if page == 0 and not (moving and moving.is_running()): _refresh()
	elif waiting and sim.goals.sim and sim.goals._quiet() and not sim.closed:
		open(1)
