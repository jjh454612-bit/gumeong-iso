extends CanvasLayer
# 동네 지도 (대표님 2026-12-23): 가게와 집, 백화점(2호점)을 오간다. 백화점은 대형마트부터 지을 수 있다 (대표님 2026-12-26)
# 저녁 7시부터 "퇴근하기"를 눌러 퇴근하고, 집에서 "출근하기"를 누르면 다음 날 아침이 된다 (대표님 2026-12-24)
# 집에 있는 동안 가게는 멈춰 있다. 퇴근한 밤은 출근할 때 빨리 돌려 공사·연구·배달이 밤만큼 나아간다
const UIArt = preload("res://shop3d/ui_art.gd")
const CornerText = preload("res://shop3d/corner_text.gd")
const Home = preload("res://shop3d/home/home.gd")
const LOCK = preload("res://shop3d/ui_art/map/lock.png")
const GROUND = preload("res://shop3d/ui_art/map/ground.png")
const Shop = preload("res://shop3d/home/shop.gd")
const Edit = preload("res://shop3d/home/edit.gd")
const Dept = preload("res://shop3d/dept/dept.gd")
var books := preload("res://shop3d/dept/books.gd").new()      # 백화점 장부
var manager := preload("res://shop3d/dept/manager.gd").new()   # 최고급 매장 관계자의 말
var dept: Node3D       # 백화점에 가 있으면 그 화면
const CLOSING := 19.0   # 퇴근할 수 있는 시각
const Commute = preload("res://shop3d/commute.gd")
var commute: Commute
# 지도 그림(1344×756) 위의 자리: 건물 아래 가운데와 폭
const SIDE := 220.0   # 그림 양옆에 이어 붙인 숲
const SHOP_AT := Vector2(1200,736)
const DEPT_AT := Vector2(684,122)
const HOME_AT := Rect2(66,586,150,112)

var shop
var sim
var state := {"home":0,"rooms":{},"box":[],"gifts":{},"thanks":{},"first_home":"","fresh":false,"off":false,"dept":{}}   # 사는 집 번호, 집마다 놓은 가구, 보관한 가구, 퇴근했는지
var home: Node3D
var hidden: Array = []
var view: Control      # 지도 화면
var owed := 0   # 예전 방식으로 가게에 쌓여 있던 돈. 켤 때 그대로 준다
var home_hud: Control
var off_button: Button   # 가게 화면의 "퇴근하기"
var ask_box: Control
var store: Control       # 가구 사는 띠
var edit: Control
var home_money: Label
var night_clock: Label
var shade: ColorRect
var moving := false
var guide := preload("res://shop3d/home/guide.gd").new()   # 첫 퇴근 안내

func setup(game) -> void:
	shop = game
	sim = shop.sim
	books.sim = sim
	books.town = self
	state.dept = books.data
	manager.setup(sim,books)
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	shade = ColorRect.new()
	shade.color = Color("1e140f")
	shade.modulate.a = 0
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	night_clock = Label.new()
	night_clock.theme = sim.mode_btn.theme
	night_clock.set_anchors_preset(Control.PRESET_FULL_RECT)
	night_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	night_clock.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	night_clock.add_theme_font_size_override("font_size",30)
	night_clock.add_theme_color_override("font_color",Color("fff3d6"))
	night_clock.hide()
	shade.add_child(night_clock)
	_off_button()
	guide.begin(self)
	ShopAudio.set_place("shop")
	sim.money += owed
	owed = 0
	get_viewport().size_changed.connect(_resized)

func _resized() -> void:
	if view: open()
	if edit: edit.cancel() if edit.chosen != null else edit.finish()
	if home_hud:
		_home_hud()
		if commute: home_hud.hide()
	if dept:
		dept.store.hide()
		dept.build_hud()
	_off_button()

func at_home() -> bool: return home != null

## 저장에서 되살린다
func restore(saved: Dictionary) -> void:
	owed = int(saved.get("pot",0))
	for key in state: if saved.has(key): state[key] = saved[key]
	state.off = false
	books.restore(state.dept)
	state.dept = books.data
	# 없어진 가구(사진 액자, 2026-12-26)는 예전 저장에서도 뺀다
	state.box = state.box.filter(func(id): return Home.Goods.GOODS.has(id))
	for key in state.rooms: state.rooms[key] = state.rooms[key].filter(func(it): return Home.Goods.GOODS.has(it[0]))

## 첫 단골만 이불을 준다. 기존 단골과 예전 선물 기록은 소급하지 않는다.
func thank(animal: String) -> String:
	if not sim.members.is_empty() or not state.thanks.is_empty() or guide.finished(): return ""
	state.thanks[animal] = true
	state.box.append("bedding")
	state.gifts.bedding = state.gifts.get("bedding",0)+1
	state.first_home = "box"
	state.fresh = true
	return "bedding"

func first_home_pending() -> bool:
	return state.first_home != "" and shop.tutorial.enabled

func waiting_home() -> bool:
	return first_home_pending() and is_night()

func save_home() -> void:
	state.rooms[str(int(state.home))] = home.pack()
	sim._save_stock()
	_refresh_money()

func is_night() -> bool: return sim.hour() >= CLOSING

func _process(_dt: float) -> void:
	if off_button == null: return
	var ready_to_go: bool = is_night() and not at_home() and not moving and (sim.installed("shelf") or waiting_home()) and not sim.drop_open
	if not shop.tutorial.only.is_empty() or waiting_home() and (shop.tutorial.rush_step != "" or not sim.regular_talk.queue.is_empty()): ready_to_go = false   # 시키는 것만 눌리는 동안에는 안 보인다
	if ready_to_go != off_button.visible:
		off_button.visible = ready_to_go
		shop.floor_switch.refresh()
		if ready_to_go: CornerText.center(off_button)

func _notification(what: int) -> void:
	if at_home() and what in [NOTIFICATION_WM_CLOSE_REQUEST,NOTIFICATION_APPLICATION_PAUSED]: sim._save_stock()

# ---------- 지도 ----------
func open() -> void:
	close()
	view = Control.new()
	view.name = "Map"
	view.theme = sim.mode_btn.theme
	view.size = Vector2(sim.SW,sim.SH)
	view.mouse_filter = Control.MOUSE_FILTER_STOP
	view.texture_filter = UIArt.FILTER
	view.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR   # 넓은 화면의 양옆은 숲이 이어지게
	add_child(view)
	move_child(shade,-1)
	var board := view
	board.draw.connect(func(): board.draw_texture_rect_region(GROUND,Rect2(Vector2.ZERO,board.size),Rect2(SIDE-_left()/_scale(),0,board.size.x/_scale(),board.size.y/_scale())))
	_building(["small","cvs","mart"][sim.merchant.stage()] if sim.merchant.stage() < 3 else "big%d" % clampi(sim.merchant.floors,1,3),SHOP_AT,280,"가게",go_shop)
	_dept_place()
	if books.here(): _pot("shop_pot",Vector2(_spot(Rect2(SHOP_AT,Vector2.ZERO)).position.x,view.get_node("가게").position.y-62))
	var house := UIArt.picture_button(view,null,_spot(HOME_AT),"우리 집",4)
	house.pressed.connect(func():
		if is_night() and not at_home(): close()
		go_home())
	var middle := _spot(HOME_AT).get_center().x
	_sign("우리 집","지금 여기" if at_home() else "",Vector2(middle,_spot(HOME_AT).position.y-2),true)
	var roof := _spot(Rect2(SHOP_AT,Vector2.ZERO)).position
	roof.y = view.get_node("가게").position.y
	_sign(["구멍가게","편의점","중형마트","대형마트","백화점"][sim.merchant.stage()],"" if at_home() or books.here() else "지금 여기",roof+Vector2(0,2),true)
	var x := UIArt.picture_button(view,UIArt.CLOSE,Rect2(sim.SW-50,sim._hud_top()-4,36,36),"닫기",6)
	x.pressed.connect(close)
	CornerText.center(view)

## 백화점 자리: 잠김 → 지을 수 있음 → 공사 중 → 완성
func _dept_place() -> void:
	var spot := _building("dept",DEPT_AT,172,"백화점",_dept_pressed)
	var note := "대형마트부터"
	if books.built(): note = "지금 여기" if books.here() else ""
	elif books.data.raising > 0: note = "공사 %d개월" % books.months_left()
	elif books.can_start(): note = "지을 수 있어요"
	_sign("백화점",note,_spot(Rect2(DEPT_AT,Vector2.ZERO)).position,false)
	if books.built():
		if not books.here(): _pot("pot",_spot(Rect2(DEPT_AT,Vector2.ZERO)).position+Vector2(0,54))
		return
	spot.get_node("Pic").modulate = Color(0.74,0.78,0.86)
	if books.can_start() or books.data.raising > 0: return
	var lock := TextureRect.new()
	lock.name = "Lock"
	lock.texture = LOCK
	lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock.size = Vector2(34,44)
	lock.position = (spot.size-lock.size)/2
	spot.get_node("Pic").add_sibling(lock)

func _dept_pressed() -> void:
	if books.here(): close()
	elif books.built(): go_dept()
	elif books.can_start(): offer_build()
	else: _locked()

## 비운 동안 쌓인 돈. 누르면 받는다
func _pot(key: String, at: Vector2) -> void:
	var amount := floori(books.data[key])
	if amount < 1: return
	var w := roundf((view.theme.default_font.get_string_size(sim._comma(amount),HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+48)/2)*2
	var b := _orange(view,"",Rect2(roundf(at.x-w/2),roundf(at.y),w,30))
	b.name = key
	b.accessibility_name = "쌓인 동전 %s 받기" % sim._comma(amount)
	sim._price_row(b,Rect2(0,0,w,27),amount,"coin","",15).name = "Price"
	b.pressed.connect(func():
		books.collect(key)
		ShopAudio.play("coin")
		open())

func close() -> void:
	if view: view.queue_free()
	view = null

func _scale() -> float: return sim.SH/756.0
func _left() -> float: return (sim.SW-1344*_scale())/2.0
func _spot(r: Rect2) -> Rect2: return Rect2(r.position*_scale()+Vector2(_left(),0),r.size*_scale())

func _building(id: String, foot: Vector2, wide: float, name_text: String, action: Callable) -> Button:
	var art: Texture2D = load("res://shop3d/ui_art/map/%s.png" % id)
	var size := Vector2(wide,wide*art.get_height()/art.get_width())
	var b := UIArt.picture_button(view,art,_spot(Rect2(foot-Vector2(size.x/2,size.y),size)),name_text)
	b.name = name_text
	b.pressed.connect(action)
	return b

## 나무 간판과 그 아래 작은 꼬리표. up이면 자리 위로, 아니면 아래로
func _sign(text: String, note: String, at: Vector2, up: bool) -> void:
	var font: Font = view.theme.default_font
	var w := roundf((font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+44)/2)*2
	var tall := 30.0+(20.0 if note else 0.0)
	var plate := Panel.new()
	plate.position = Vector2(at.x-w/2,at.y-(tall if up else 0.0)).round()
	plate.size = Vector2(w,30)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel",UIArt.ArtBox.make(UIArt.TITLE,Vector4(100,60,100,60),0.19))
	view.add_child(plate)
	var label: Label = sim._catalog_caption(plate,text,Rect2(0,0,w,30),15)
	label.add_theme_color_override("font_color",Color("fff3d6"))
	label.add_theme_color_override("font_outline_color",Color("7a4319"))
	label.add_theme_constant_override("outline_size",5)
	if note == "": return
	var wide := roundf((font.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x+20)/2)*2
	var tag := Panel.new()
	tag.position = Vector2(plate.position.x+(w-wide)/2,plate.position.y+30)
	tag.size = Vector2(wide,20)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_theme_stylebox_override("panel",sim.Storefront.hud_pill())
	view.add_child(tag)
	sim._catalog_caption(tag,note,Rect2(0,0,wide,20),12).add_theme_color_override("font_color",Color.WHITE)

func _locked() -> void:
	if view.has_node("Locked"): return
	var tag := Panel.new()
	tag.name = "Locked"
	tag.size = Vector2(190,28)
	tag.position = Vector2(_spot(Rect2(DEPT_AT,Vector2.ZERO)).position.x+58,30).round()
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_theme_stylebox_override("panel",UIArt.card_box())
	view.add_child(tag)
	CornerText.center(tag,[sim._catalog_caption(tag,"대형마트부터 지을 수 있어요",Rect2(0,0,190,28),14)])
	var t := tag.create_tween()
	t.tween_interval(1.8)
	t.tween_property(tag,"modulate:a",0.0,0.3)
	t.tween_callback(tag.queue_free)

# ---------- 오가기 ----------
func go_home() -> void:
	if at_home(): close()
	elif is_night(): ask()
	else: _travel(_enter_home)

## 건설 단추 바로 위 "퇴근하기" (저녁 7시부터)
func _off_button() -> void:
	if off_button: off_button.queue_free()
	off_button = _above(sim.build_button,"hud_home","퇴근하기",ask)
	off_button.hide()

func _above(lower: Control, icon: String, title: String, action: Callable) -> Button:
	var area := lower.get_rect()
	area.position.y -= area.size.y+4
	var button: Button = sim._action(lower.get_parent(),icon,area,title,action)
	button.name = title
	return button

func _orange(parent: Control, text: String, area: Rect2, px := 16) -> Button:
	var b: Button = sim.decor.action_button(parent,area,text)
	if text != "": b.name = text
	b.add_theme_font_size_override("font_size",px)
	UIArt.button(b)
	UIArt.orange_text(b)
	var words := CornerText.caption(b)
	UIArt.orange_text(words)
	return b

func ask() -> void:
	if ask_box: return
	ask_box = ColorRect.new()
	ask_box.color = sim.Storefront.DIM
	ask_box.theme = sim.mode_btn.theme
	ask_box.size = Vector2(sim.SW,sim.SH)
	ask_box.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(ask_box)
	var card := Control.new()
	card.size = Vector2(280,108)
	card.position = ((ask_box.size-card.size)/2).round()
	ask_box.add_child(card)
	var heading: Label = sim._sheet_header(card,"퇴근",_ask_done)
	_line(card,"퇴근하시겠습니까?",Rect2(12,30,256,24),17)
	var no: Button = sim.decor.action_button(card,Rect2(28,64,108,32),"계속 장사")
	UIArt.segment(no,true)
	no.pressed.connect(_ask_done)
	CornerText.caption(no)
	var yes := _orange(card,"퇴근하기",Rect2(144,64,108,32),14)
	yes.pressed.connect(func():
		_ask_done()
		_travel(_enter_home))
	UIArt.dress(card,heading)
	CornerText.center(card)

func _line(parent: Control, text: String, area: Rect2, px: int) -> Label: return sim._catalog_caption(parent,text,area,px)

func _ask_done() -> void:
	if ask_box: ask_box.queue_free()
	ask_box = null

func go_shop() -> void:
	if dept: _travel(_leave_dept)
	elif at_home():
		if waiting_home() and state.first_home == "box": return
		_travel(_enter_shop,state.off)
	else: close()

# ---------- 백화점 ----------
func go_dept() -> void:
	if dept: close()
	else: _travel(_enter_dept,state.off)

## 가게 시계는 그대로 돌고 새 손님만 안 받는다. 영수증이나 대회 창도 평소처럼 뜬다
func _enter_dept() -> void:
	if at_home(): _enter_shop()
	if sim.drop_open: sim._toggle_drop()
	if sim.current_floor == 0: shop.floor_switch.go(1)
	books.shop_rate()
	sim._save_stock()
	shop.touch_points.clear()
	sim.hud_root.hide()
	shop.hide()
	dept = Dept.new()
	dept.level = 1
	add_child(dept)
	dept.setup(self)
	dept.cam.make_current()
	shop.floor_switch.refresh()

func _leave_dept() -> void:
	books.settle()
	remove_child(dept)
	dept.queue_free()
	dept = null
	shop.show()
	sim.hud_root.show()
	shop.camera.make_current()
	shop.floor_switch.refresh()
	sim._refresh_money_label()
	sim._refresh_ui()
	sim._save_stock()

func busy() -> bool: return ask_box != null or dept != null and dept.busy()

## 백화점이나 다음 층을 짓기 전에 묻는 창
func offer_build() -> void:
	if ask_box or not books.can_start(): return
	var price: Array = books.cost()
	_deal(books.title(int(books.data.floors)+1)+" 짓기",[["공사비",price[0],"coin",price[1]],["공사 기간",price[2],""]],"짓기",books.affordable(),func():
		if not books.start(): return
		_ask_done()
		if view: open()
		if dept: dept.refresh())

## 더 큰 집으로 (대표님 2026-12-26). 놓았던 가구는 모두 보관함으로 옮겨진다
func offer_move(n: int) -> void:
	if ask_box or moving or n <= int(state.home): return
	var price: int = Home.PRICES[n]
	_deal("이사",[["새집",Home.all()[n].name,"name"],["집값",price,"coin",0]],"이사하기",sim.money >= price,func():
		if sim.money < price or moving: return
		_ask_done()
		sim.money -= price
		for it in home.pack(): state.box.append(it[0])
		state.rooms.erase(str(int(state.home)))
		state.home = n
		state.fresh = not state.box.is_empty()
		sim._save_stock()
		_travel(_move_in))

func _move_in() -> void:
	if store: store.queue_free()
	store = null
	home.queue_free()
	_open_home()

func _open_home() -> void:
	home = Home.new()
	add_child(home)
	home.setup(shop,int(state.home),state.rooms.get(str(int(state.home)),[]))
	home.cam.make_current()
	_home_hud()

## 값을 보여 주고 묻는 작은 창. 줄: [이름, 값, 종류, 다이아]
func _deal(title: String, lines: Array, verb: String, ok: bool, action: Callable) -> void:
	ask_box = ColorRect.new()
	ask_box.color = sim.Storefront.DIM
	ask_box.theme = sim.mode_btn.theme
	ask_box.size = Vector2(sim.SW,sim.SH)
	ask_box.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(ask_box)
	var tall := 146
	var card := Control.new()
	card.size = Vector2(280,tall)
	card.position = ((ask_box.size-card.size)/2).round()
	ask_box.add_child(card)
	var heading: Label = sim._sheet_header(card,title,_ask_done)
	var y := 30
	for line in lines:
		var row := UIArt.list_row(card,y)
		row.position.x = 12
		row.size = Vector2(256,31)
		sim._catalog_caption(row,line[0],Rect2(12,0,90,row.size.y),14).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		if line[2] == "coin":
			var right := row.size.x-12
			for cost in [[line[3],"diamond"],[line[1],"coin"]]:
				if cost[0] == 0: continue
				var wide: float = 20+ceilf(ask_box.theme.default_font.get_string_size(sim._comma(cost[0]),HORIZONTAL_ALIGNMENT_LEFT,-1,14).x)
				right -= wide
				sim._catalog_price(sim._price_row(row,Rect2(right,0,wide,row.size.y),cost[0],cost[1],"",14),16)
				right -= 10
		else: sim._catalog_caption(row,line[1] if line[2] == "name" else "%d개월" % line[1],Rect2(row.size.x-92,0,80,row.size.y),14).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		y += 34
	var yes := _orange(card,verb,Rect2(86,tall-42,108,32),14)
	yes.disabled = not ok
	if not ok: sim.notice.watch(yes,func(): return true,sim.money >= int(lines[0][1]) if lines[0][1] is int else false)
	if yes.disabled: yes.modulate.a = 0.55
	yes.pressed.connect(action)
	UIArt.dress(card,heading)
	CornerText.center(card)

func _travel(arrive: Callable, night := false) -> void:
	if moving: return
	moving = true
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	var work := night and arrive == _enter_shop
	if night:
		commute = Commute.new(self)
		if work:
			close()
			guide._quiet_down()
			await commute.sleep_at_home()
	await _fade(1.0,0.2)
	arrive.call()
	close()
	ShopAudio.set_place("home" if at_home() else "shop")
	if night:
		await commute.pass_night(work)
		commute = null
	else:
		await get_tree().process_frame
		await get_tree().process_frame
		await _fade(0.0,0.3)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	moving = false

func _enter_home() -> void:
	if dept: _leave_dept()
	if sim.drop_open: sim._toggle_drop()
	state.off = is_night()
	sim.goals.missions.add("home")
	sim._save_stock()
	hidden = shop.find_children("*","CanvasLayer",true,false).filter(func(l): return l != self and l.visible)
	for l in hidden: l.hide()
	if sim.current_floor == 0: shop.floor_switch.go(1)   # 지하를 보다가 퇴근해도 다시 1층부터
	shop.hide()
	shop.process_mode = Node.PROCESS_MODE_DISABLED
	shop.touch_points.clear()
	_open_home()

func _enter_shop() -> void:
	guide.left_home()
	if edit: edit.queue_free()
	if store: store.queue_free()
	edit = null
	store = null
	home.queue_free()
	home = null
	home_hud.queue_free()
	home_hud = null
	for l in hidden: if is_instance_valid(l): l.show()
	hidden.clear()
	shop.show()
	shop.process_mode = Node.PROCESS_MODE_INHERIT
	shop.camera.make_current()
	sim._refresh_money_label()
	sim._refresh_ui()
	sim._save_stock()

func _fade(alpha: float, duration: float) -> void:
	var t := create_tween().set_ignore_time_scale(true)
	t.tween_property(shade,"modulate:a",alpha,duration)
	await t.finished

## 집 화면: 왼쪽 위 집 이름, 오른쪽 위 돈, 아래에 지도 · 출근하기 · 가구
func _home_hud() -> void:
	if home_hud: home_hud.queue_free()
	home_hud = Control.new()
	home_hud.theme = sim.mode_btn.theme
	home_hud.size = Vector2(sim.SW,sim.SH)
	home_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_hud.texture_filter = UIArt.FILTER
	add_child(home_hud)
	move_child(home_hud,0)
	var text: String = home.info.name
	var w := roundf((home_hud.theme.default_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+30)/2)*2
	var pill := Panel.new()
	pill.position = Vector2(14,sim._hud_top())
	pill.size = Vector2(w,26)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel",sim.Storefront.hud_pill())
	home_hud.add_child(pill)
	sim._catalog_caption(pill,text,Rect2(0,0,w,26),15).add_theme_color_override("font_color",Color.WHITE)
	home_money = sim._balance(home_hud,Rect2(sim.SW-148,sim._hud_top(),134,26),"coin")
	var purse := home_money.get_parent().get_parent()
	purse.get_node("Charge").queue_free()   # 집에서는 보여 주기만 하니 더하기 없는 동전으로
	purse.get_node("Icon").texture = load(sim._icon_path("coin"))
	home_money.set_meta("live_text",true)   # 돈은 계속 바뀌는 글씨
	_refresh_money()
	sim._action(home_hud,"menu_map",Rect2(2,sim.SH-86,88,82),"지도",open)
	var furniture: Button = sim._action(home_hud,"hud_build",Rect2(sim.SW-90,sim.SH-86,88,82),"가구",func(): open_store(Home.Goods.TABS.size() if state.fresh or state.first_home == "box" else 0))
	if state.fresh: sim._art(home_hud,"09_alert",Rect2(sim.SW-29,sim.SH-81,14,14)).name = "Fresh"   # 아직 안 본 선물
	_above(furniture,"hud_work","출근하기",go_shop)
	CornerText.center(home_hud)

func _refresh_money() -> void:
	if home_hud == null: return
	sim._update_balance(home_money,sim.money,"동전")
	var pill := home_money.get_parent().get_parent() as Control
	pill.position.x = sim.SW-22-pill.size.x

# ---------- 집 꾸미기 ----------
func open_store(tab := 0) -> void:
	if store: store.queue_free()
	if tab == Home.Goods.TABS.size(): state.fresh = false
	store = Shop.new()
	add_child(store)
	store.theme = sim.mode_btn.theme
	store.setup(sim)
	store.living = int(state.home)
	store.house_picked.connect(offer_move)
	store.picked.connect(func(id): _start_edit(id,-1))
	store.stored_picked.connect(func(n): _start_edit(state.box[n],n))
	store.arrange.connect(func(): _start_edit("",-1))
	store.closed.connect(_home_hud)
	home_hud.hide()
	store.open(tab,state.box)
	move_child(shade,-1)

func _start_edit(id: String, box_index: int) -> void:
	if store: store.hide()
	home_hud.hide()
	edit = Edit.new()
	add_child(edit)
	var bedding := int(state.box.count("bedding"))
	edit.done.connect(func():
		if state.first_home == "box" and state.box.count("bedding") < bedding:
			state.first_home = "placed"
			sim._save_stock()
		edit = null
		_refresh_money()
		home_hud.show())
	edit.setup(self)
	if id != "": edit.bring(id,box_index)
	move_child(shade,-1)
