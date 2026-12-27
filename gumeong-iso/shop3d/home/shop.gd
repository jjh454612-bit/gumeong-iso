extends Control

signal picked(id: String)
signal stored_picked(index: int)
signal arrange
signal house_picked(number: int)
signal closed

const Goods = preload("res://shop3d/home/goods.gd")
const Home = preload("res://shop3d/home/home.gd")
const UI = preload("res://shop3d/storefront.gd")
const UIArt = preload("res://shop3d/ui_art.gd")
const CornerText = preload("res://shop3d/corner_text.gd")
const STATES := ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]
const TRAY_Y := 47.0
const W := 92
const GAP := 6

var _sim
var _strip: Control
var living := 0   # 지금 사는 집 번호

func setup(sim) -> void:
	_sim = sim
	theme = sim.mode_btn.theme
	size = Vector2(sim.SW, sim.SH)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.10)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func open(tab: int, box: Array) -> void:
	size = Vector2(_sim.SW, _sim.SH)
	if _strip:
		remove_child(_strip)
		_strip.queue_free()
	_strip = Control.new()
	_strip.position = Vector2(8, size.y - 154)
	_strip.size = Vector2(size.x - 16, 148)
	_strip.texture_filter = UIArt.FILTER
	add_child(_strip)
	var band := Panel.new()
	band.size = _strip.size
	band.add_theme_stylebox_override("panel", UIArt.wood())
	_strip.add_child(band)
	var titles := Goods.TABS.duplicate()
	if not box.is_empty(): titles.append("보관함")
	titles.append("집")
	if tab < 0 or tab >= titles.size(): tab = 0
	var selected := _tabs(band, titles, tab, box)
	var close := UIArt.picture_button(band, UIArt.CLOSE, Rect2(band.size.x-52, 9, 34, 34), "닫기", 3)
	close.pressed.connect(func():
		hide()
		closed.emit())
	var move := UIArt.picture_button(band, UIArt.MOVE, Rect2(band.size.x-94, 9, 34, 34), "배치", 3)
	move.pressed.connect(func():
		hide()
		arrange.emit())

	var tray := Panel.new()
	tray.position = Vector2(10, TRAY_Y)
	tray.size = Vector2(band.size.x-20, 92)
	tray.add_theme_stylebox_override("panel", UIArt.tray())
	_strip.add_child(tray)
	selected.reparent(_strip)
	var sc := ScrollContainer.new()
	sc.position = Vector2(7, 3)
	sc.size = Vector2(tray.size.x-14, 82)
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	tray.add_child(sc)
	preload("res://shop3d/drag_scroll.gd").attach(sc)

	var stored: bool = titles[tab] == "보관함"
	var houses: bool = titles[tab] == "집"
	var ids: Array = [] if houses else box if stored else Goods.GOODS.keys().filter(func(id): return Goods.GOODS[id].tab == tab and not Goods.GOODS[id].get("gift",false) and not Goods.GOODS[id].get("merchant",false))
	var order := range(ids.size())
	order.sort_custom(func(a, b):
		var left: int = Goods.GOODS[ids[a]].price
		var right: int = Goods.GOODS[ids[b]].price
		return a < b if left == right else left < right)
	var body := Control.new()
	body.custom_minimum_size = Vector2((W+GAP)*ids.size()-GAP, 80)
	sc.add_child(body)
	for i in ids.size():
		_card(body, ids[order[i]], i, order[i] if stored else -1)
	if houses:
		var all: Array = Home.all()
		body.custom_minimum_size.x = (W+GAP)*(all.size()-living)-GAP
		for n in range(living,all.size()): _house(body,all[n],n)
	show()
	CornerText.center(_strip)

## 집 카드: 지금 사는 집부터 더 큰 집까지
func _house(body: Control, info: Dictionary, n: int) -> void:
	var b: Button = _sim.decor.action_button(body,Rect2((W+GAP)*(n-living),UIArt.CARD_TOP,W,UIArt.CARD_TALL),"")
	b.name = info.id
	for state in STATES: b.add_theme_stylebox_override(state,UIArt.card_box())
	_sim.decor._marquee_name(b,info.name,Rect2(5,4,W-10,17),12)
	UIArt.fitted(b,"house:"+info.id,_sim.decor.preview_texture("house:"+info.id),UIArt.CARD_PIC)
	if n == living:
		_sim._catalog_caption(b,"사는 집",UIArt.CARD_COST,11).add_theme_color_override("font_color",UI.MUTED)
		b.accessibility_name = info.name+" 사는 집"
		return
	_sim._catalog_price(_sim._price_row(b,UIArt.CARD_COST,Home.PRICES[n],"coin","",12),UIArt.CARD_COIN)
	b.accessibility_name = info.name+" 동전 "+_sim._comma(Home.PRICES[n])
	b.disabled = _sim.money < Home.PRICES[n]
	if b.disabled: b.modulate.a = 0.55
	b.pressed.connect(func(): house_picked.emit(n))
	_sim.notice.watch(b,func(): return _sim.money < Home.PRICES[n])

func _tabs(band: Panel, titles: Array, index: int, box: Array) -> Button:
	var x := 22.0
	var font := band.get_theme_font("font", "Label")
	var px := 14
	var widths: Array[float] = []
	var padding := 0.0
	# 세로 화면에서는 배치 버튼 앞까지 글자 폭을 빼고 남은 여백을 나눈다.
	while true:
		widths.clear()
		var space := band.size.x - 97 - x - GAP*titles.size()
		for title in titles:
			var width := ceilf(font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
			widths.append(width)
			space -= width
		padding = minf(20, floorf(space / titles.size()))
		if padding >= 6 or px <= 9: break
		px -= 1
	var selected: Button
	for i in titles.size():
		var on := i == index
		var top := 8.0 if on else 12.0
		var area := Rect2(x, top, widths[i]+padding, TRAY_Y+(1.5 if on else 1.0)-top)
		var button: Button = _sim.decor.action_button(band, area, "")
		button.name = "Tab%d" % i
		button.accessibility_name = titles[i]
		var style := UIArt.tab(on)
		for state in STATES: button.add_theme_stylebox_override(state, style)
		var caption: Label = _sim._catalog_caption(button, titles[i], Rect2(Vector2.ZERO, area.size), px)
		caption.add_theme_color_override("font_color", UI.TEXT if on else Color("fff3d6"))
		button.pressed.connect(open.bind(i, box))
		if on: selected = button
		x += area.size.x + GAP
	return selected

func _card(body: Control, id: String, i: int, storage_index: int) -> void:
	var item: Dictionary = Goods.GOODS[id]
	# 같은 가구가 여러 개여도 버튼 이름을 그대로 유지한다.
	var slot := Control.new()
	slot.position = Vector2((W+GAP)*i, UIArt.CARD_TOP)
	slot.size = Vector2(W, UIArt.CARD_TALL)
	body.add_child(slot)
	var b: Button = _sim.decor.action_button(slot, Rect2(Vector2.ZERO, slot.size), "")
	b.name = id
	for state in STATES: b.add_theme_stylebox_override(state, UIArt.card_box())
	_sim.decor._marquee_name(b, item.name, Rect2(5, 4, W-10, 17), 12)
	UIArt.fitted(b, "home:"+id, _sim.decor.preview_texture("home:"+id), UIArt.CARD_PIC)
	var rect := UIArt.CARD_COST
	if storage_index >= 0:
		var state: Label = _sim._catalog_caption(b, "보관 중", rect, 11)
		state.add_theme_color_override("font_color", UI.MUTED)
		b.accessibility_name = item.name + " 보관함에서 꺼내기"
		b.pressed.connect(func():
			hide()
			stored_picked.emit(storage_index))
	else:
		_sim._catalog_price(_sim._price_row(b, rect, item.price, "coin", "", 12), UIArt.CARD_COIN)
		b.accessibility_name = item.name + " 동전 " + _sim._comma(item.price)
		b.disabled = _sim.money < item.price
		if b.disabled: b.modulate.a = 0.55
		_sim.notice.watch(b,func(): return _sim.money < item.price)
		b.pressed.connect(func():
			if _sim.money < item.price: return
			hide()
			picked.emit(id))
