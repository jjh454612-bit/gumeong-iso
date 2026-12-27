extends Control
# 매장 고르는 띠. 집 가구 띠(shop3d/home/shop.gd)와 같은 틀·카드·글씨
signal picked(id: String)
signal closed
const Brands = preload("res://shop3d/dept/brands.gd")
const UI = preload("res://shop3d/storefront.gd")
const UIArt = preload("res://shop3d/ui_art.gd")
const CornerText = preload("res://shop3d/corner_text.gd")
const LOCK = preload("res://shop3d/ui_art/map/lock.png")
const STATES := ["normal","hover","pressed","disabled","focus","hover_pressed"]
const TRAY_Y := 47.0
const W := 112
const GAP := 6
var _sim
var books
var strip: Control
var tab := 0

func setup(sim, book) -> void:
	_sim = sim
	books = book
	theme = sim.mode_btn.theme
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()

func open(index := tab) -> void:
	tab = index
	size = Vector2(_sim.SW,_sim.SH)
	if strip:
		remove_child(strip)
		strip.queue_free()
	strip = Control.new()
	strip.position = Vector2(8,size.y-154)
	strip.size = Vector2(size.x-16,148)
	strip.texture_filter = UIArt.FILTER
	add_child(strip)
	var band := Panel.new()
	band.size = strip.size
	band.add_theme_stylebox_override("panel",UIArt.wood())
	strip.add_child(band)
	var chosen := _tabs(band)
	UIArt.picture_button(band,UIArt.CLOSE,Rect2(band.size.x-52,9,34,34),"닫기",3).pressed.connect(func():
		hide()
		closed.emit())
	var tray := Panel.new()
	tray.position = Vector2(10,TRAY_Y)
	tray.size = Vector2(band.size.x-20,92)
	tray.add_theme_stylebox_override("panel",UIArt.tray())
	strip.add_child(tray)
	chosen.reparent(strip)
	var sc := ScrollContainer.new()
	sc.position = Vector2(7,3)
	sc.size = Vector2(tray.size.x-14,82)
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	tray.add_child(sc)
	preload("res://shop3d/drag_scroll.gd").attach(sc)
	var ids: Array = Brands.SHOPS.keys().filter(func(id): return Brands.SHOPS[id][1] == tab)
	var body := Control.new()
	body.custom_minimum_size = Vector2((W+GAP)*ids.size()-GAP,80)
	sc.add_child(body)
	for i in ids.size(): _card(body,ids[i],i)
	show()
	CornerText.center(strip)

func _tabs(band: Panel) -> Button:
	var font := band.get_theme_font("font","Label")
	var px := 14
	var widths: Array[float] = []
	var padding := 0.0
	while true:   # 좁은 화면에서는 글씨를 줄여 닫기 앞까지 맞춘다
		widths.clear()
		var space := band.size.x-55-22-GAP*Brands.TABS.size()
		for title in Brands.TABS:
			widths.append(ceilf(font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x))
			space -= widths[-1]
		padding = minf(20,floorf(space/Brands.TABS.size()))
		if padding >= 6 or px <= 9: break
		px -= 1
	var x := 22.0
	var chosen: Button
	for i in Brands.TABS.size():
		var on := i == tab
		var top := 8.0 if on else 12.0
		var area := Rect2(x,top,widths[i]+padding,TRAY_Y+(1.5 if on else 1.0)-top)
		var button: Button = _sim.decor.action_button(band,area,"")
		button.name = "Tab%d" % i
		button.accessibility_name = Brands.TABS[i]
		var style := UIArt.tab(on)
		for state in STATES: button.add_theme_stylebox_override(state,style)
		_sim._catalog_caption(button,Brands.TABS[i],Rect2(Vector2.ZERO,area.size),px).add_theme_color_override("font_color",UI.TEXT if on else Color("fff3d6"))
		button.pressed.connect(open.bind(i))
		if on: chosen = button
		x += area.size.x+GAP
	return chosen

func _card(body: Control, id: String, i: int) -> void:
	var title: String = Brands.name_of(id)
	var slot := Control.new()
	slot.position = Vector2((W+GAP)*i,UIArt.CARD_TOP)
	slot.size = Vector2(W,UIArt.CARD_TALL)
	body.add_child(slot)
	var b: Button = _sim.decor.action_button(slot,Rect2(Vector2.ZERO,slot.size),"")
	b.name = id
	for state in STATES: b.add_theme_stylebox_override(state,UIArt.card_box())
	_sim.decor._marquee_name(b,title,Rect2(5,4,W-10,17),12)
	var pic := UIArt.CARD_PIC
	pic.position.x += (W-92)/2
	var art := UIArt.fitted(b,"dept:"+id,_sim.decor.preview_texture("dept:"+id),pic)
	var rect := Rect2(0,UIArt.CARD_COST.position.y,W,UIArt.CARD_COST.size.y)
	var level: int = books.where(id)
	if id in books.data.owned:
		_sim._catalog_caption(b,"%d층" % level if level else "보관 중",rect,11).add_theme_color_override("font_color",UI.MUTED)
		b.accessibility_name = title+(" %d층" % level if level else " 보관 중")
	elif not books.open_to(id):
		art.modulate = Color(0.45,0.45,0.5,0.55)
		var lock := UIArt.picture(b,LOCK,Rect2((W-22)/2.0,24,22,28))
		lock.name = "Lock"
		_sim._catalog_caption(b,Brands.GRADES[2],rect,11).add_theme_color_override("font_color",UI.MUTED)
		b.accessibility_name = title+" 잠김"
		b.disabled = true
		_sim.notice.explain(b,func(): return "매장을 더 들이면 관계자가 찾아와요","hud_build")
		return
	else:
		var gem: int = Brands.gem(id)
		var both := Control.new()
		both.name = "Cost"
		both.mouse_filter = Control.MOUSE_FILTER_IGNORE
		both.position = rect.position
		both.size = rect.size
		b.add_child(both)
		var px := 12
		var font := band_font()
		var coin_w := UIArt.CARD_COIN+4+ceilf(font.get_string_size(_sim._comma(Brands.coin(id)),HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)
		var gem_w := 0.0 if gem == 0 else UIArt.CARD_COIN+4+ceilf(font.get_string_size(str(gem),HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)
		var left := (W-coin_w-gem_w-(7 if gem else 0))/2.0
		_sim._catalog_price(_sim._price_row(both,Rect2(left,0,coin_w,16),Brands.coin(id),"coin","",px),UIArt.CARD_COIN)
		if gem: _sim._catalog_price(_sim._price_row(both,Rect2(left+coin_w+7,0,gem_w,16),gem,"diamond","",px),UIArt.CARD_COIN)
		b.accessibility_name = "%s 동전 %s%s" % [title,_sim._comma(Brands.coin(id))," 다이아 %d" % gem if gem else ""]
		b.disabled = not books.can_buy(id)
		if b.disabled: b.modulate.a = 0.55
		var broke: bool = _sim.money < Brands.coin(id)
		_sim.notice.explain(b,func(): return "" if books.can_buy(id) else "돈이 부족해요" if broke else "다이아가 부족해요","coin" if broke else "diamond")
	b.pressed.connect(func():
		if not books.can_buy(id): return
		hide()
		picked.emit(id))

func band_font() -> Font: return get_theme_font("font","Label")
