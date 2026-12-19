extends Node

const UI = preload("res://shop3d/storefront.gd")

const ITEMS := [
	["ParasolSet","파라솔 세트","의자 두 자리",30],
	["SandwichBoard","입간판","가게 앞 안내판",10],
	["Streetlamp","가로등","두 곳에 설치",15],
	["Flowerpot","꽃화분","세 곳에 설치",8],
	["Mailbox","우편함","빨간 우편함",7],
	["Doormat","발매트","출입구 장식",5],
	["wall_calendar","벽걸이 달력","벽 장식",5],
	["wall_clock","벽시계","벽 장식",8],
	["pendulum_clock","괘종시계","벽 장식",15],
	["wood_window","나무 창문","벽 장식",10],
]
const WALL_SCALE := {"wall_calendar":0.85,"wall_clock":0.87,"pendulum_clock":0.90,"wood_window":1.0}
# x는 벽(0 왼쪽, 1 뒤쪽), y는 입구 쪽 또는 왼쪽에서부터 센 칸.
var wall_slots := {}
var wall_models := {}
var save_path: String
var new_favorites := false
const START_GEMS := 0  # 시작 다이아 0개 (대표님)
const PRICES := {"fridge":10,"freezer":12,"pen":1,"eraser":1,"note":2,"drink":3,"icecream":3}  # 연구 다이아 (대표님 2026-12-14)
const THRESHOLDS := {"mechpencil":3,"snack":5,"top":8,"cardpack":12,"recorder":16,
	"soccerball":20,"boardgame":25,"xylophone":30,"melodica":35,"rccar":40}
const RESEARCH_COST := {"mechpencil":1,"snack":2,"top":2,"cardpack":3,"recorder":4,
	"soccerball":5,"boardgame":7,"xylophone":8,"melodica":10,"rccar":15}
var gems := START_GEMS
const PLATFORM_LIMIT := 4   # 예전 한 달 상한 (2026-12-16 대표님: 상한 없이 확률로 바꿈, 저장 호환용으로만 남김)
const PLATFORM_CHANCE := 0.15   # 평상 손님이 다이아를 줄 확률 (임시)
var platform_gems := 0
const CVS_RESEARCH := {"cvs_counter":10,"cvs_shelf":8,"cvs_fridge":10}  # 편의점 가구 연구 다이아 (임시)
## 편의점 신상품 연구 다이아 (대표님 2026-12-17, 임시). 편의점으로 넓히면 연구 목록에 나옴
const CVS_GOODS := {"riceball":3,"cupramen":3,"ramen":3,"bananamilk":4,"jelly":3,"sandwich":5,"hotbar":5,
	"warm_coffee":4,"battery":5,"lunchbox":7,"tissue":6,"frozen":8,"shampoo":9}
var research_tickets := {}  # 장사꾼에게 산 연구권
const LAB_SLOTS := 3  # 동시에 연구할 수 있는 개수 (대표님 2026-12-17)
var labs: Array = []  # 진행 중인 연구 [{id, left, total}] (연구는 실제 1분)
var flying_gems := 0
var owned := {}
var built := {}
var storage := []  # 보관함: 배치 화면에서 보관 칸에 넣은 가구 (강화 별 그대로, 대표님 2026-12-19)
const RESEARCH := ["pen","eraser","note","drink","icecream","fridge","freezer"]
var researching := false
var card: Control
const FIXTURES := [
	["counter","나무 계산대","직원 필요"],
	["shelf","나무 진열대","과자 · 문구 진열"],
	["fridge","낡은 냉장고","음료 보관"],
	["freezer","작은 냉동고","아이스크림 보관"]
]
var sim
var yard: Node3D
var modal: ColorRect
var buttons := {}
var note: Label

func setup(game, outside: Node3D) -> Dictionary:
	var stock := {}
	sim = game
	yard = outside
	var cfg := ConfigFile.new()
	if cfg.load(save_path) == OK:
		sim.merchant.restore(cfg)
		sim.investor.restore(cfg)
		sim.contest.data = cfg.get_value("calendar","contest",{})
		sim.weather = cfg.get_value("calendar","weather",sim.weather)
		sim.staff.restore(cfg)
		sim.merchant.apply_size(sim)
		sim.purchases = cfg.get_value("guests", "satisfied", {})
		sim.members = cfg.get_value("guests","members",{})
		if not cfg.has_section_key("guests","members"):
			var old: Dictionary = cfg.get_value("guests","purchases",{})
			for id in old:
				if id in sim.GUESTS and old[id]>=5: sim.members[id]=true
		sim.favorites = cfg.get_value("guests","favorites",{})
		sim.research_unread = cfg.get_value("guests","research_unread",sim.members.size()>=3)
		if sim.members.size()>=20 and cfg.get_value("built","counter_deluxe",false):
			built.counter_deluxe = true
		sim.set_regular_alert(cfg.get_value("guests", "unread", false))
		sim.saved_slots = cfg.get_value("stock", "slots", [])
		sim.saved_upgrades = cfg.get_value("stock","upgrades",[])
		storage = cfg.get_value("stock","storage",[])
		sim.display_order = cfg.get_value("stock","display_order",[])
		sim.money = cfg.get_value("wallet", "money", sim.money)
		sim.units_sold = cfg.get_value("sales", "units", {})
		gems = maxi(0,cfg.get_value("wallet","gems",START_GEMS))
		sim.year = maxi(0,cfg.get_value("calendar","year",sim.year))
		sim.month = clampi(cfg.get_value("calendar","month",sim.month),1,12)
		sim.day_t = clampf(cfg.get_value("calendar","elapsed",0.0),0.0,sim.DAY_LEN)
		platform_gems = clampi(cfg.get_value("calendar","platform",0),0,PLATFORM_LIMIT)
		research_tickets = cfg.get_value("research","tickets",{})
		labs = cfg.get_value("research","labs",[])
		for id in sim.STORE_FIXTURES.keys()+sim.merchant.SPECIAL+sim.merchant.FURNITURE.keys()+PRICES.keys()+THRESHOLDS.keys()+CVS_GOODS.keys()+ITEMS.map(func(item): return item[0]):
			if cfg.get_value("owned",id,false) == true: owned[id] = true
		for it in sim.ITEMS:
			# 기계 설치 여부는 배치 복원 뒤에야 알 수 있다.
			if not unlocked(it.id) and not sim.STORAGE.get(it.id,"") in sim.AUTO_STORAGE + ["coffee"]: continue
			stock[it.id] = maxi(0, cfg.get_value("stock", it.id, 0))
			var remaining: int = cfg.get_value("delivery", it.id, 0)
			if remaining > 0:
				sim.pending[it.id] = {"amount":remaining, "remaining":remaining,
					"time":sim.DELIVERY_TIME, "free":cfg.get_value("free", it.id, false)}
				var cell = cfg.get_value("box",it.id,null)
				if cell is Vector2i:
					sim.pending[it.id].box_cell = cell
					sim.pending[it.id].progress = cfg.get_value("fill",it.id,0.0)
		# 이전 버전에서는 야외 장식을 사면 바로 설치됐다.
		for item in ITEMS:
			var id: String = item[0]
			if id in WALL_SCALE:
				var slot = cfg.get_value("walls",id,Vector2i(-1,-1))
				if owned.has(id) and slot is Vector2i and valid_slot(slot):
					wall_slots[id] = slot
					built[id] = true
				continue
			if owned.has(id) and cfg.get_value("built",id,true): built[id] = true
	if sim.favorites.is_empty():
		new_favorites = true
		var candidates: Array = sim.GUESTS.duplicate()
		candidates.shuffle()
		var products := THRESHOLDS.keys()
		products.shuffle()
		for i in 6: sim.favorites[candidates[i]] = products[i]
	yard.get_node("Platform").show()
	modal = ColorRect.new()
	modal.theme = sim.mode_btn.theme
	modal.color = UI.DIM
	sim.center_overlay(modal)
	modal.hide()
	sim.mode_btn.get_parent().add_child(modal)
	refresh()
	return stock

func action_button(parent: Control, area: Rect2, title: String) -> Button:
	var b := Button.new()
	sim._gold_btn(b)
	b.add_theme_font_size_override("font_size",14)
	b.position = area.position
	b.size = area.size
	b.text = title
	parent.add_child(b)
	return b

var previews := {}

# Render each catalog model once, isolated from the shop's weather and lighting.
func preview_texture(id: String) -> Texture2D:
	if previews.has(id): return previews[id]
	var view := SubViewport.new()
	view.size = Vector2i(336,174)
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(view)
	var shop = sim.get_parent()
	if id in ["move","counter_deluxe"]:
		shop.model("counter" if id=="move" else "furniture/counter_deluxe",view)
	elif id in WALL_SCALE:
		shop.model("furniture/"+id,view)
	elif sim.equipment(id):
		var fixture: Dictionary = sim.make_fixture(id)
		shop.build_fixture(fixture,view)
		for product in fixture.get("goods",[]):
			if product: product.hide()
	else:
		var original: MeshInstance3D = yard.get_node(id)
		var prop := MeshInstance3D.new()
		prop.mesh = original.mesh
		prop.basis = original.basis
		view.add_child(prop)
	var cam := Camera3D.new()
	view.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.rotation_degrees = Vector3(-29,32,0)
	var bounds := AABB()
	var first := true
	for part in view.find_children("*","MeshInstance3D",true,false):
		if not part.is_visible_in_tree(): continue
		var box: AABB = (cam.transform.inverse()*part.global_transform)*part.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	cam.size = maxf(bounds.size.y,bounds.size.x*view.size.y/view.size.x)*1.05
	cam.position = cam.basis*(bounds.get_center()+Vector3.BACK*20)
	cam.environment = Environment.new()
	cam.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color = Color.WHITE
	cam.environment.ambient_light_energy = 0.69
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-48,-26,0)
	key.light_energy = 0.48
	view.add_child(key)
	previews[id] = view.get_texture()
	return previews[id]

func clear_card() -> void:
	modal.color = UI.DIM
	if is_instance_valid(card) and card.get_parent()==modal:
		modal.remove_child(card)
		card.queue_free()
	buttons.clear()
	note = null

## 설정: 소리(슬라이더·음소거)·화질·게임 속도 (대표님 2026-12-17)
func open_audio() -> void:
	clear_card()
	researching = false
	card = sim._dialog(modal,Vector2(320,57+5*52+9))
	sim._sheet_header(card,"설정",modal.hide)
	for i in 2:
		var is_music := i == 0
		var y := 57 + i*52
		var name_label: Label = sim._catalog_caption(card,"배경음악" if is_music else "효과음",Rect2(17,y,70,44),14)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var mute := Button.new()
		mute.flat = true
		mute.position = Vector2(86,y+4)
		mute.size = Vector2(36,36)
		card.add_child(mute)
		var icon := TextureRect.new()
		icon.texture = load("res://audio/music.svg" if is_music else "res://audio/speaker.svg")
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(6,6)
		icon.size = Vector2(24,24)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mute.add_child(icon)
		var slash := TextureRect.new()
		slash.texture = preload("res://audio/off.svg")
		slash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		slash.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		slash.position = icon.position
		slash.size = icon.size
		slash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mute.add_child(slash)
		var slider := HSlider.new()
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 1
		slider.position = Vector2(128,y+12)
		slider.size = Vector2(138,20)
		_style_slider(slider)
		card.add_child(slider)
		var number: Label = sim._catalog_caption(card,"",Rect2(268,y,38,44),14)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var refresh_row := func():
			var on: bool = ShopAudio.music_on if is_music else ShopAudio.effects_on
			slash.visible = not on
			icon.modulate.a = 1.0 if on else 0.45
			number.text = str(int(slider.value))
			number.add_theme_color_override("font_color",UI.TEXT if on else UI.MUTED)
			mute.accessibility_name = ("배경음악" if is_music else "효과음") + (" 음소거 해제" if not on else " 음소거")
		slider.set_value_no_signal(ShopAudio.music_volume if is_music else ShopAudio.effects_volume)
		slider.accessibility_name = ("배경음악" if is_music else "효과음") + " 크기"
		refresh_row.call()
		slider.value_changed.connect(func(v: float):
			ShopAudio.set_volume(is_music,int(v))
			refresh_row.call())
		mute.pressed.connect(func():
			ShopAudio.toggle(is_music)
			refresh_row.call())
	_segment_row(57+2*52,"화질",["낮음","중간","높음"],ShopAudio.quality,func(k: int):
		ShopAudio.quality = k
		ShopAudio.save_settings()
		sim.get_parent().apply_quality(k))
	_segment_row(57+3*52,"프레임",["30","60"],1 if ShopAudio.fps == 60 else 0,func(k: int):
		ShopAudio.fps = 30 if k == 0 else 60
		Engine.max_fps = ShopAudio.fps
		ShopAudio.save_settings())
	var speeds := [1.0,1.5,2.0]
	_segment_row(57+4*52,"게임 속도",["1×","1.5×","2×"],maxi(0,speeds.find(Engine.time_scale)),func(k: int):
		Engine.time_scale = speeds[k])
	modal.show()

## 설정 한 줄: 이름 + 고르는 버튼 여러 개 (고른 건 흰 바탕)
func _segment_row(y: int, title: String, options: Array, current: int, choose: Callable) -> void:
	var name_label: Label = sim._catalog_caption(card,title,Rect2(17,y,70,44),14)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var strip := Panel.new()
	strip.position = Vector2(92,y+2)
	strip.size = Vector2(214,40)
	strip.add_theme_stylebox_override("panel",UI.surface("f3e8d6","",12))
	card.add_child(strip)
	var buttons_in_row: Array[Button] = []
	var width := (214.0-8)/options.size()
	for k in options.size():
		var b := Button.new()
		b.text = options[k]
		b.position = Vector2(4+width*k,4)
		b.size = Vector2(width-2,32)
		b.add_theme_font_size_override("font_size",13)
		strip.add_child(b)
		buttons_in_row.append(b)
	var paint := func(selected: int):
		for k in buttons_in_row.size():
			if k == selected: UI.button(buttons_in_row[k],"fffdf8","dcc8a8",UI.TEXT,10)
			else: UI.button(buttons_in_row[k],"00000000","00000000",UI.MUTED,10)
	paint.call(current)
	for k in buttons_in_row.size():
		buttons_in_row[k].pressed.connect(func():
			paint.call(k)
			choose.call(k))

func _style_slider(slider: HSlider) -> void:
	var track := UI.surface("eadcc5","",3)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	var filled := UI.surface("5dbfa6","",3)
	filled.content_margin_top = 3
	filled.content_margin_bottom = 3
	slider.add_theme_stylebox_override("slider",track)
	slider.add_theme_stylebox_override("grabber_area",filled)
	slider.add_theme_stylebox_override("grabber_area_highlight",filled)
	var knob := _circle_texture(18,Color("fffdf8"),Color("5dbfa6"))
	slider.add_theme_icon_override("grabber",knob)
	slider.add_theme_icon_override("grabber_highlight",knob)

func _circle_texture(size_px: int, fill: Color, edge: Color) -> ImageTexture:
	var img := Image.create(size_px,size_px,false,Image.FORMAT_RGBA8)
	var c := (size_px-1)/2.0
	for x in size_px:
		for y in size_px:
			var d := Vector2(x-c,y-c).length()
			var col := edge if d > c-2.0 else fill
			col.a = clampf(c+0.5-d,0.0,1.0)
			img.set_pixel(x,y,col)
	return ImageTexture.create_from_image(img)

## 연구 탭: 0 물품, 1 가구, 2 장식 (예전 호출의 true는 장식)
func open_research(tab = 0) -> void:
	if tab is bool: tab = 2 if tab else 0
	clear_card()
	researching = true
	card = Control.new()
	modal.add_child(card)
	sim._catalog_sheet(card,"연구",modal.hide,sim.get_parent().tutorial.show_tip.bind("research"))
	_tabs([0,1,2],tab,["물품","가구","장식"],open_research)
	var ids: Array = []
	if tab == 0:
		for id in RESEARCH: if not id in sim.EQUIPMENT: ids.append(id)
		for id in THRESHOLDS:
			if sim.members.size() >= THRESHOLDS[id] or unlocked(id): ids.append(id)
		for id in CVS_GOODS:
			if sim.merchant.expanded or unlocked(id): ids.append(id)
	elif tab == 1:
		for id in RESEARCH: if id in sim.EQUIPMENT: ids.append(id)
		for id in sim.STORE_FIXTURES:
			if research_tickets.has(id) or owned.has(id): ids.append(id)
	else:
		ids = ITEMS.map(func(item): return item[0])
	# 싼 것부터 위에 (대표님 2026-12-17). 같은 값이면 원래 순서
	var first := ids.duplicate()
	ids.sort_custom(func(a, b): return price_of(a) < price_of(b) or (price_of(a) == price_of(b) and first.find(a) < first.find(b)))
	if tab == 0 and sim.research_unread:
		sim.research_unread = false
		sim.set_regular_alert(sim.regular_unread)
		sim._save_stock()
	var expand: bool = sim.merchant.permit or sim.merchant.remaining>0
	if expand: ids.push_front("permit")   # 확장권을 사면 연구 창 맨 위에 편의점 확장 공사 (대표님 2026-12-18)
	var scroll: ScrollContainer = sim._catalog_scroll(card,99)
	var list := Control.new()
	var step := UI.ROW_STEP
	list.custom_minimum_size = Vector2(310,step*maxi(1,ids.size())-UI.GAP)
	scroll.add_child(list)
	if ids.is_empty():
		sim._catalog_caption(list,"장사꾼에게 연구권을 사면 생겨요",Rect2(0,0,310,step),14)
	for i in ids.size():
		var id: String = ids[i]
		var y := step*i
		var row := UI.item_row(list,y)
		if id == "permit":
			_expand_row(row)
			continue
		var title: String
		var item_row: Array = ITEMS.filter(func(item): return item[0]==id)
		if not item_row.is_empty() or sim.equipment(id):
			title = item_row[0][1] if not item_row.is_empty() else sim.label_of(id)
			var icon := TextureRect.new()
			icon.texture = preview_texture(id)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			var icon_width := 56 if id == "Doormat" else 68
			icon.position = Vector2(36-icon_width/2,5)
			icon.size = Vector2(icon_width,42)
			row.add_child(icon)
		else:
			title = sim._item(id).name
			sim._art(row,id,Rect2(17,7,38,38))
		var name_label: Label = sim._catalog_caption(row,title,Rect2(70,0,132,UI.ROW_HEIGHT),14)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.size.x = 132
		var b := price_button(row,price_of(id))
		sim._catalog_caption(b,"완료",Rect2(0,0,90,34),14).name = "Done"
		var lab_bar := lab_progress(b,Rect2(10,22,70,5))
		lab_bar.name = "Bar"
		b.set_meta("title",title)
		b.pressed.connect(purchase.bind(id))
		buttons[id] = b
	refresh()
	modal.show()

func build_badges(parent: Control, id: String, title: String, width := 153.0, y := 5.0, heart := true) -> void:
	var points: int = sim.staff.charm_of(id)
	if points <= 0 or not heart: return
	var text: Label = sim._catalog_caption(parent,"♥ %d" % points,Rect2(width-49,y,44,19),12)
	text.add_theme_stylebox_override("normal",UI.surface("fdebf0","",8))
	text.add_theme_color_override("font_color",Color("e46a8a"))
	text.accessibility_name = "매력도 %d" % points

## 가로 건설 카드 매력도: 카드 오른쪽 위 모서리에 걸친 작은 분홍 알약 (♥ 숫자)
func charm_badge(card_button: Control, id: String, width: float) -> void:
	var points: int = sim.staff.charm_of(id)
	if points <= 0: return
	var tag: Label = sim._catalog_caption(card_button,"♥%d" % points,Rect2(width-30,-7,30,14),9)
	tag.add_theme_stylebox_override("normal",UI.surface("ff7d9c","ffffff",9))
	tag.add_theme_color_override("font_color",Color.WHITE)
	tag.accessibility_name = "매력도 %d" % points
	tag.size.x = maxf(tag.get_minimum_size().x + 8.0, 22.0)
	tag.position.x = width - tag.size.x + 4.0

func price_button(row: Control, amount: int) -> Button:
	var b := action_button(row,Rect2(208,9,90,34),"")
	UI.button(b,"e3f4ee","bfe3d6")
	sim._catalog_price(sim._price_row(b,Rect2(0,0,90,34),amount,"diamond","",14),16)
	return b

func _tabs(tabs: Array, index: int, titles: Array, select: Callable, area := Rect2(13,57,310,38)) -> void:
	var strip := Panel.new()
	strip.position = area.position
	strip.size = area.size
	strip.add_theme_stylebox_override("panel",UI.surface("f3e8d6","",14))
	card.add_child(strip)
	strip.visible = tabs.size() > 1
	var step := (area.size.x-2)/tabs.size()
	for pos in tabs.size():
		var i: int = tabs[pos]
		var tab := action_button(strip,Rect2(4+step*pos,3,step-6,32),titles[i])
		if index==i: UI.button(tab,"fffdf8","dcc8a8")
		else: UI.button(tab,"00000000","",UI.MUTED)
		tab.pressed.connect(select.bind(i))

func open_build_tab(index: int) -> void:
	clear_card()
	researching = false
	modal.color = UI.DIM
	card = Control.new()
	modal.add_child(card)
	if sim.SW <= sim.SH: sim._catalog_sheet(card,"건설",modal.hide,sim.get_parent().tutorial.show_tip.bind("build"))
	# 구멍가게 가구 → 편의점 가구 순서로, 묶음 안에서는 싼 것부터 (대표님 2026-12-17)
	var shop_set := FIXTURES.duplicate()
	if unlocked("counter_deluxe"): shop_set.append(["counter_deluxe","고급 나무 계산대",""])
	var cvs_set := []
	for id in sim.STORE_FIXTURES:
		if unlocked(id): cvs_set.append([id,sim.label_of(id),""])
	for kind in sim.merchant.FURNITURE:
		if unlocked(kind): cvs_set.append([kind,sim.label_of(kind),""])
	var cheap_first := func(group: Array) -> Array:
		var first := group.duplicate()
		var cost := func(id: String) -> int: return sim.cost_of(id) if sim.equipment(id) else 0
		group.sort_custom(func(a, b): return cost.call(a[0]) < cost.call(b[0]) or (cost.call(a[0]) == cost.call(b[0]) and first.find(a) < first.find(b)))
		return group
	var fixtures: Array = cheap_first.call(shop_set) + cheap_first.call(cvs_set)
	var groups := [fixtures,[ITEMS[0],ITEMS[2],ITEMS[4]],[ITEMS[1],ITEMS[3],ITEMS[5]]]
	for item in ITEMS:
		if item[0] in WALL_SCALE: groups[2].append(item)
	var corners := []
	for kind in sim.CORNERS:
		if unlocked(kind): corners.append([kind,sim.label_of(kind),""])
	tab_titles = BUILD_TABS.slice(0,3)
	if not corners.is_empty():
		groups.append(corners)
		tab_titles.append("코너")
	for i in groups.size():
		groups[i] = groups[i].filter(func(item): return unlocked(item[0]))
	# 보관함: 배치 화면에서 보관 칸에 넣은 가구, 다시 놓을 때 공짜 (대표님 2026-12-19)
	if not storage.is_empty():
		groups.append(range(storage.size()).map(func(n): return ["stored:%d"%n,sim.label_of(storage[n].kind),""]))
		tab_titles.append("보관함")
	var tabs := range(groups.size())
	if index not in tabs: index = tabs[0]
	var items: Array = groups[index]
	if sim.SW > sim.SH:
		_build_strip(tabs,index,items)
		return
	var extra := 0
	_tabs(tabs,index,tab_titles,open_build_tab)
	var top := 99 if tabs.size() > 1 else 57
	var sc := ScrollContainer.new()
	sc.position = Vector2(13,top+extra)
	sc.size = Vector2(310,card.size.y-sc.position.y-13)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	card.add_child(sc)
	var body := Control.new()
	const TILE_SIZE := Vector2i(153,112)
	const TILE_STEP := TILE_SIZE + Vector2i.ONE * UI.GAP
	body.custom_minimum_size = Vector2(310,TILE_STEP.y*ceili(items.size()/2.0)-UI.GAP)
	sc.add_child(body)
	for i in items.size():
		var item: Array = items[i]
		var id: String = item[0]
		var b := action_button(body,Rect2(TILE_STEP.x*(i%2),TILE_STEP.y*floori(i/2.0),TILE_SIZE.x,TILE_SIZE.y),"")
		UI.button(b,"fffdf8","ebddc6",UI.TEXT,16)
		var icon := TextureRect.new()
		icon.texture = preview_texture(storage[_stored(id)].kind if _stored(id)>=0 else id)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position=Vector2(18,15)
		icon.size=Vector2(117,54)
		icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
		b.add_child(icon)
		var title: Label = sim._catalog_caption(b,item[1],Rect2(4,69,145,20),14)
		if title.get_minimum_size().x > 145:
			title.add_theme_font_size_override("font_size",12)
			title.size.x = 145
		if _stored(id)>=0:
			_stored_state(b,_stored(id),Rect2(0,89,153,18),12)
			continue
		build_badges(b,id,item[1])
		if id in WALL_SCALE: b.accessibility_name = item[1] + " 벽에 배치"
		if sim.equipment(id):
			sim._catalog_price(sim._price_row(b,Rect2(0,89,153,18),sim.cost_of(id),"coin","",13))
		if not sim.equipment(id) or id in sim.CORNERS:  # 코너는 값과 "설치됨"을 번갈아 보인다
			var state: Label = sim._catalog_caption(b,"",Rect2(0,89,153,18),12)
			state.name = "State"
			state.add_theme_color_override("font_color",UI.MUTED)
		buttons[id]=b
		b.pressed.connect(build.bind(id))
	note = sim._catalog_caption(card,"",Rect2(13,card.size.y-49,310,36),13)
	note.add_theme_stylebox_override("normal",UI.surface())
	note.add_theme_color_override("font_color",UI.TEXT)
	note.hide()
	refresh()
	modal.show()

## 가로 화면 건설: 화면 아래에 한 줄로 쭉 (대표님 2026-12-17). 가게가 가려지지 않게 뒤는 거의 안 어둡게
func _build_strip(tabs: Array, index: int, items: Array) -> void:
	modal.color = Color(0,0,0,0.10)
	modal.queue_redraw()
	var off := floorf((sim.SW-360.0)*0.5)
	card.position = Vector2(-off+8, sim.SH-154)
	card.size = Vector2(sim.SW-16, 148)
	UI.decorate(card,UI.surface("f7e9cc","d9a45a",18))
	# 위 띠: 분류 아이콘 버튼 · 착공 · 닫기
	var band := Panel.new()
	band.position = Vector2(0,0)
	band.size = Vector2(card.size.x,44)
	var band_style := UI.surface("f4b942","d9a45a",18)
	band_style.corner_radius_bottom_left = 0
	band_style.corner_radius_bottom_right = 0
	band.add_theme_stylebox_override("panel",band_style)
	card.add_child(band)
	# 위 띠: 분류를 글씨 목록으로 (가구 · 외부 가구 · 장식, 대표님 2026-12-18)
	var x := 22.0  # 고른 탭이 아래 판의 둥근 모서리(8+12)를 피해 곧은 윗선에 붙게
	# 분류는 글씨 대신 작은 아이콘 (대표님 2026-12-19: 글씨 칸이 너무 큼직함). 그림이 없으면 글씨로
	const TAB_ICONS := {"가구":"build_tab_fixture","외부 가구":"build_tab_outdoor","장식":"build_tab_decor","코너":"build_tab_corner","보관함":"build_tab_storage"}
	# 서류철 탭: 위 두 모서리만 둥글고 아랫변이 없음. 고른 탭은 아래 목록 판과 같은 색으로 이어 붙임 (대표님 2026-12-19)
	var picked: Button = null
	for i in tabs:
		var icon_id: String = TAB_ICONS.get(tab_titles[i],"")
		var has_icon := icon_id != "" and ResourceLoader.exists(sim._icon_path(icon_id))
		var w := 44.0 if has_icon else minf(96.0,floorf((card.size.x-92)/tabs.size())-6)
		var on: bool = index==i
		var h := 48.0 if on else 39.0   # 고른 탭은 판(50)에 3칸 겹쳐 판 윗선을 덮고, 나머지는 띠 아래 끝(44)까지
		var tab := action_button(band,Rect2(x,5,w,h),"" if has_icon else tab_titles[i])
		var box := StyleBoxFlat.new()
		box.bg_color = Color("b98552") if on else Color("eaa52f")
		box.border_color = Color("9a6a3a") if on else Color("c98a26")
		box.border_width_left = 2; box.border_width_right = 2; box.border_width_top = 2; box.border_width_bottom = 0
		box.corner_radius_top_left = 12; box.corner_radius_top_right = 12
		box.content_margin_bottom = 9.0 if on else 5.0   # 글씨 분류일 때도 보이는 칸(띠 위 34칸) 가운데에 오게
		for state in ["normal","hover","pressed","focus","disabled"]: tab.add_theme_stylebox_override(state,box)
		for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
			tab.add_theme_color_override(state,Color.WHITE if on else Color("5a3a22"))
		if has_icon:
			tab.accessibility_name = tab_titles[i]
			tab.tooltip_text = tab_titles[i]
			sim._art(tab,icon_id,Rect2(9,4,26,26))   # 띠 위로 보이는 34칸 안에서 위아래 4칸씩
		tab.pressed.connect(open_build_tab.bind(i))
		if on: picked = tab
		x += w + 6.0
	var close := action_button(band,Rect2(card.size.x-42,5,34,34),"")
	UI.button(close,"8a5a3c","6e4630")
	close.accessibility_name = "닫기"
	close.draw.connect(func():
		close.draw_line(Vector2(11,11),Vector2(23,23),Color.WHITE,3.0,true)
		close.draw_line(Vector2(23,11),Vector2(11,23),Color.WHITE,3.0,true))
	close.pressed.connect(modal.hide)
	# 닫기 옆 배치 버튼: 누르면 가게 가구를 다시 놓는 배치 화면으로 (대표님 2026-12-19, 메뉴의 배치를 옮김)
	var arrange := action_button(band,Rect2(card.size.x-82,5,34,34),"")
	UI.button(arrange,"fff3c4","9a6a3a")
	arrange.accessibility_name = "배치"
	sim._art(arrange,"menu_decor",Rect2(4,4,26,26)).mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrange.pressed.connect(func():
		modal.hide()
		sim._set_mode("edit"))
	var band_note_x := x + 100.0
	# 아래 받침: 진한 나무색 판 위에 카드가 가로로 쭉
	var tray := Panel.new()
	tray.position = Vector2(8,50)
	tray.size = Vector2(card.size.x-16,90)
	tray.add_theme_stylebox_override("panel",UI.surface("b98552","9a6a3a",12))
	card.add_child(tray)
	if picked: picked.reparent(card)  # 고른 탭이 판 윗선 위에 그려지게
	var sc := ScrollContainer.new()
	sc.position = Vector2(6,5)
	sc.size = Vector2(tray.size.x-12,80)
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	tray.add_child(sc)
	var body := Control.new()
	const W := 92
	const GAP := 6
	body.custom_minimum_size = Vector2((W+GAP)*items.size()-GAP+6,80)  # 끝 카드의 매력도 배지(오른쪽으로 4칸 삐져나옴)가 안 잘리게 (대표님 2026-12-18)
	sc.add_child(body)
	for i in items.size():
		var item: Array = items[i]
		var id: String = item[0]
		var b := action_button(body,Rect2((W+GAP)*i,7,W,73),"")  # 위 7칸은 매력도 배지가 걸칠 자리
		UI.button(b,"fff8ea","e2c79c",UI.TEXT,12)
		_marquee_name(b,item[1],Rect2(5,4,W-10,17),12)
		var icon := TextureRect.new()
		icon.texture = preview_texture(storage[_stored(id)].kind if _stored(id)>=0 else id)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position=Vector2(10,19)
		icon.size=Vector2(W-20,35)
		icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
		b.add_child(icon)
		if _stored(id)>=0:
			_stored_state(b,_stored(id),Rect2(0,55,W,16),11)
			continue
		build_badges(b,id,item[1],W,-7.0,false)  # 중급·신형은 왼쪽 위 모서리, 매력도는 오른쪽 위 모서리
		charm_badge(b,id,W)
		if id in WALL_SCALE: b.accessibility_name = item[1] + " 벽에 배치"
		if sim.equipment(id):
			sim._catalog_price(sim._price_row(b,Rect2(0,55,W,16),sim.cost_of(id),"coin","",12))
		if not sim.equipment(id) or id in sim.CORNERS:  # 코너는 값과 "설치됨"을 번갈아 보인다
			var state: Label = sim._catalog_caption(b,"",Rect2(0,55,W,16),11)
			state.name = "State"
			state.add_theme_color_override("font_color",UI.MUTED)
		buttons[id]=b
		b.pressed.connect(build.bind(id))
	note = sim._catalog_caption(band,"",Rect2(band_note_x,5,maxf(card.size.x-band_note_x-50,80),34),13)
	note.add_theme_stylebox_override("normal",UI.surface())
	note.add_theme_color_override("font_color",UI.TEXT)
	note.hide()
	refresh()
	modal.show()

func build(id: String) -> void:
	if researching or (id!="move" and not unlocked(id)): return
	if id in sim.CORNERS and sim.installed(id): return
	if id in WALL_SCALE:
		open_wall(id)
	elif id=="move" or sim.equipment(id):
		modal.hide()
		sim._set_mode("edit")
		if id!="move": sim.get_parent().layout.add_fixture(id)
	elif not built.has(id):
		built[id] = true
		if not save():
			built.erase(id)
			note.show()
			note.text = "설치를 저장하지 못했어요"
			return
		if id=="counter_deluxe":
			var counter: Dictionary = sim._counter()
			counter.model.queue_free()
			sim.get_parent().build_fixture(counter)
		refresh()

func price_of(id: String) -> int:
	for item in ITEMS:
		if item[0]==id: return item[3]
	if CVS_RESEARCH.has(id): return CVS_RESEARCH[id]
	if CVS_GOODS.has(id): return CVS_GOODS[id]
	return RESEARCH_COST.get(id,PRICES.get(id,-1))

func _refresh_gem_label() -> void:
	sim._update_balance(sim.gem_label,maxi(0, gems - flying_gems),"다이아")

func refresh() -> void:
	_refresh_gem_label()
	sim.build_alert.visible = (unlocked("counter_deluxe") and not built.has("counter_deluxe")) or sim.EQUIPMENT.any(func(id):
		return unlocked(id) and not sim.installed(id)) or ITEMS.any(func(item):
		return unlocked(item[0]) and not built.has(item[0]))
	for item in ITEMS:
		var id: String = item[0]
		for node in yard.get_children():
			if str(node.name).begins_with(id) or (id=="Flowerpot" and node.name==&"RightPot"):
				node.visible = built.has(id)
	if not card: return
	if researching:
		for id in buttons:
			var b: Button = buttons[id]
			if id == "permit":
				_refresh_expand(b)
				continue
			var done := unlocked(id)
			var job := _running(id)
			var running := not job.is_empty()
			b.disabled = done or running or labs.size() >= LAB_SLOTS or gems < price_of(id)
			if done or running: b.add_theme_stylebox_override("disabled",StyleBoxEmpty.new())
			b.get_node("Price").visible = not done and not running
			b.get_node("Done").visible = done or running
			b.get_node("Done").text = _secs(job.left) if running else "완료"
			b.get_node("Done").size.y = 24 if running else 34
			b.get_node("Bar").visible = running
			if running: b.get_node("Bar").value = job.left / job.total
			b.accessibility_name = str(b.get_meta("title")) + (" 완료" if done else " 다이아 " + sim._comma(price_of(id)))
		return
	if not note: return
	note.hide()
	for id in buttons:
		var b: Button = buttons[id]
		if id=="permit":
			_refresh_expand(b)
			continue
		if id in sim.CORNERS:
			var done: bool = sim.installed(id)
			b.disabled = done or sim.money<sim.cost_of(id)
			b.get_node("State").text = "설치됨" if done else ""
			b.get_node("State").visible = done
			b.get_node("Price").visible = not done
			b.get_node("Price/Amount").text = sim._comma(sim.cost_of(id))
			b.get_node("Price").accessibility_name = "동전 " + sim._comma(sim.cost_of(id))
			b.accessibility_name = sim.label_of(id) + (" 설치됨" if done else " %s원" % sim._comma(sim.cost_of(id)))
		elif sim.equipment(id):
			b.accessibility_name = "%s %s원" % [sim.label_of(id),sim._comma(sim.cost_of(id))]
			b.disabled=sim.money<sim.cost_of(id)
			b.get_node("Price/Amount").text=sim._comma(sim.cost_of(id))
			b.get_node("Price").accessibility_name = "동전 " + sim._comma(sim.cost_of(id))
		elif id=="move":
			b.get_node("State").text="이동 · 회전"
		elif id in WALL_SCALE:
			b.get_node("State").text="이동 · 보관" if built.has(id) else "벽에 배치"
		else:
			b.disabled=built.has(id)
			b.get_node("State").text="설치됨" if b.disabled else "바로 설치"

func save(pending_reward := 0) -> bool:
	var cfg := ConfigFile.new()
	sim.merchant.write(cfg)
	sim.investor.write(cfg)
	sim.staff.write(cfg)
	cfg.set_value("guests", "satisfied", sim.purchases)
	cfg.set_value("guests","members",sim.members)
	cfg.set_value("guests","favorites",sim.favorites)
	cfg.set_value("guests","research_unread",sim.research_unread)
	cfg.set_value("built","counter_deluxe",built.has("counter_deluxe"))
	cfg.set_value("guests", "unread", sim.regular_unread)
	cfg.set_value("stock", "slots", sim.furniture.map(func(f): return f.get("slots", [])))
	cfg.set_value("stock","upgrades",sim.furniture.map(sim.Upgrade.pack))
	cfg.set_value("stock","storage",storage)
	cfg.set_value("wallet","gems",gems+pending_reward)
	cfg.set_value("calendar","year",sim.year)
	cfg.set_value("calendar","contest",sim.contest.data)
	cfg.set_value("calendar","weather",sim.weather)
	cfg.set_value("calendar","month",sim.month)
	cfg.set_value("calendar","elapsed",sim.day_t)
	cfg.set_value("calendar","platform",platform_gems)
	cfg.set_value("wallet", "money", sim.money)
	cfg.set_value("sales", "units", sim.units_sold)
	for id in owned: cfg.set_value("owned",id,true)
	cfg.set_value("research","tickets",research_tickets)
	cfg.set_value("research","labs",labs)
	for id in wall_slots: cfg.set_value("walls",id,wall_slots[id])
	for item in ITEMS: cfg.set_value("built",item[0],built.has(item[0]))
	for it in sim.ITEMS:
		var count: int = sim._stock_count(it.id)
		# 재시작하면 계산 전 손님이 사라지므로 집어 든 물건을 재고에 포함한다.
		for cu in sim.customers:
			if cu.state in ["topay", "pay"] and cu.item != null and cu.item.get("id") == it.id:
				count += 1
		if count > 0: cfg.set_value("stock", it.id, count)
	for id in sim.pending:
		cfg.set_value("delivery", id, sim.pending[id].remaining)
		cfg.set_value("free", id, sim.pending[id].free)
		if sim.pending[id].has("box_cell"):
			cfg.set_value("box",id,sim.pending[id].box_cell)
			cfg.set_value("fill",id,sim.pending[id].get("progress",0.0))
	return cfg.save(save_path)==OK

func unlocked(id: String) -> bool:
	if sim.cheat and not id in ["permit","ticket"] and not sim.STORAGE.get(id,"") in sim.AUTO_STORAGE: return true  # 확인용 치트 (확장권·공고권은 살 수 있게)
	if id in sim.CORNERS:
		return sim.merchant.large_mart or (sim.merchant.mart and id in ["corner_meat","corner_produce"])
	if id in sim.STORE_FIXTURES: return owned.has(id)  # 장사꾼 연구권 → 연구해야 열림
	if id=="counter_deluxe": return sim.members.size()>=20
	if sim.STORAGE.get(id,"") in sim.AUTO_STORAGE: return false  # 발주 목록에 안 나옴 (저절로 채움)
	if sim.STORAGE.get(id,"") in ["coffee","slush"]:  # 기계 물품: 그 기계를 놓으면 열림
		return sim.furniture.any(func(f): return f.get("storage","")==sim.STORAGE[id])
	if sim.merchant.expanded and id in sim.merchant.FURNITURE: return true
	return id in ["counter","shelf","candy","Platform"] or owned.has(id)

func purchase(id: String) -> void:
	if unlocked(id) or not buttons.has(id): return
	if not researching: return
	var price := price_of(id)
	if price<0 or gems<price: return
	if _running(id): return
	if labs.size() >= LAB_SLOTS:
		sim._hint("연구는 동시에 %d개까지 할 수 있어요" % LAB_SLOTS)
		return
	gems -= price
	var total := research_time(id)
	labs.append({"id":id, "left":total, "total":total})
	if not save():
		gems += price
		labs.pop_back()
		sim._hint("저장할 수 없어 연구를 취소했어요")
		return
	ShopAudio.play("click")
	refresh()
	sim._refresh_ui()

## 연구 시간: 실제 시간 약 1분 (대표님 2026-12-17). 배속과 상관없이 실제 초로 센다
func research_time(_id: String) -> float:
	return 60.0

func _running(id: String) -> Dictionary:
	for job in labs:
		if job.id == id: return job
	return {}

func tick_research(dt: float) -> void:
	if labs.is_empty(): return
	var real := dt / maxf(Engine.time_scale, 0.01)
	for job in labs.duplicate():
		job.left -= real
		if job.left > 0:
			if card and researching and buttons.has(job.id):
				buttons[job.id].get_node("Done").text = _secs(job.left)
				buttons[job.id].get_node("Bar").value = job.left / job.total
		else:
			_finish_research(job.id)

func _secs(seconds: float) -> String:
	return "%d초" % ceili(seconds)

## 남은 시간만큼 줄어드는 바 (값 1 → 0)
func lab_progress(parent: Control, area: Rect2) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.0
	bar.value = 1.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for key in ["background","fill"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("ebddc6" if key=="background" else "5dbfa6")
		style.set_corner_radius_all(3)
		bar.add_theme_stylebox_override(key,style)
	parent.add_child(bar)
	bar.position = area.position
	bar.size = area.size
	bar.hide()
	return bar

## 연구 대상 그림: 물품은 물품 그림, 가구·장식은 3D 미리보기
func job_icon(parent: Control, id: String, area: Rect2) -> void:
	if not sim._item(id).is_empty():
		sim._art(parent,id,area)
		return
	var icon := TextureRect.new()
	icon.texture = preview_texture(id)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.position = area.position
	icon.size = area.size
	parent.add_child(icon)

func job_title(id: String) -> String:
	if not sim._item(id).is_empty(): return sim._item(id).name
	var row: Array = ITEMS.filter(func(it): return it[0]==id)
	return row[0][1] if not row.is_empty() else sim.label_of(id)

func _clock(seconds: float) -> String:
	var s := ceili(seconds)
	return "%d:%02d" % [s/60, s%60]

func _finish_research(id: String) -> void:
	labs = labs.filter(func(job): return job.id != id)
	owned[id] = true
	var product: bool = not THRESHOLDS.has(id) and not sim._item(id).is_empty()
	var n: int = sim._order_amount(id, sim.FIRST_LOAD) if product else 0
	if n > 0:
		sim.pending[id] = {"amount":n, "remaining":n, "time":sim.DELIVERY_TIME, "free":true}
	save()
	ShopAudio.play("unlock")
	var title: String = sim._item(id).name if not sim._item(id).is_empty() else (sim.label_of(id) if sim.equipment(id) else ITEMS.filter(func(it): return it[0]==id).map(func(it): return it[1]).front())
	sim._hint("%s 연구 완료!" % title)
	if n > 0: sim._send_truck()
	refresh()
	sim._refresh_ui()

func give_gems(pos: Vector2, amount: int, platform := false) -> void:
	gems += amount
	if sim.get("records"): sim.records.gems(amount)
	flying_gems += amount
	sim.get_parent().fly_reward(pos,sim.gem_label,amount,Color("83eaff"),func():
		ShopAudio.play("platform" if platform else "gem")
		flying_gems -= amount
		_refresh_gem_label())
	refresh()
	sim._refresh_ui()


# Coordinates are in yard space. Approach via the gap beside the platform.
func reserve(cu: Dictionary) -> void:
	var options := []
	if built.has("ParasolSet"): options.append_array([0,1])
	options.append_array([2,3])
	for other in sim.customers: options.erase(other.get("seat",-1))
	if options.is_empty(): return
	var i: int = options.pick_random()
	# Keep the two directions apart at the turn beside the platform.
	var shift: float = sim.get_parent().yard_shift
	var route := [Vector2(2.4,15.7),Vector2(16.85 + shift,15.7)]
	var goal: Vector3
	var facing: Vector3
	if i<2:
		var side := -1.0 if i==0 else 1.0
		var parasol: Node3D = yard.get_node("ParasolSet")
		goal = parasol.to_global(Vector3(2.29*side,1.115,0))
		facing = parasol.basis * Vector3(-side,0,0.32)
		route.append_array([Vector2(15.85 + shift,3.6 + sim.get_parent().yard_z),Vector2(goal.x,goal.z+1.55)])
	else:
		goal = yard.get_node("Platform").position+Vector3(1.58,1.34,1.32 if i==2 else -1.32)
		facing = Vector3.RIGHT
		route.append(Vector2(15.85 + shift,goal.z))
	cu.seat = i
	cu.goal = goal
	cu.facing = facing
	cu.state = "to_seat"
	cu.path = route.map(func(v): return v/sim.get_parent().CELL+Vector2(3,3))
	cu.backtrack = cu.path.duplicate()
	cu.backtrack.reverse()
	cu.backtrack.pop_front()
	cu.backtrack.pop_back()
	var street: Array = sim.street_route(cu,false)
	cu.backtrack[-1] = Vector2(14.85 + shift,12.9)/sim.get_parent().CELL+Vector2(3,3)
	if cu.end > 3:
		street[0] = Vector2(17.0 + shift,15.7)/sim.get_parent().CELL+Vector2(3,3)
	cu.backtrack.append_array(street)
	cu.street_count = street.size()

# 착공 순간 이미 야외 좌석을 이용 중인 손님의 목적지와 남은 경로도 옮긴다.
func move_seats(shift: float, dz: float) -> void:
	var cells: float = shift / sim.get_parent().CELL
	var rows: float = dz / sim.get_parent().CELL
	for cu in sim.customers:
		if cu.state not in ["to_seat", "rest", "return_walk"]: continue
		cu.goal += Vector3(shift,0,dz)
		if cu.pos.x > 6.5: cu.pos.x += cells
		if cu.pos.y < 6.5: cu.pos.y += rows
		if cu.state == "to_seat":
			for i in cu.path.size():
				if cu.path[i].x > 6.5: cu.path[i].x += cells
				if cu.path[i].y < 6.5: cu.path[i].y += rows
		# 귀가 중에는 남은 경로와 복귀 경로가 같은 배열이다.
		var count: int = cu.backtrack.size() - cu.street_count
		if cu.end > 3: count += 1
		for i in count:
			cu.backtrack[i].x += cells
			if cu.backtrack[i].y < 6.5: cu.backtrack[i].y += rows

func rest_step(cu: Dictionary, dt: float) -> void:
	if cu.state=="to_seat":
		cu.state = "rest"
		cu.rest_time = 0.0
	var before: float = cu.rest_time
	cu.rest_time += dt
	var platform: bool = cu.seat >= 2
	if platform and before == 0.0 and sim.contest.tracking("평상 손님"):
		sim.contest.add("평상 손님")
		sim._save_stock()
	if before < 0.55 and cu.rest_time >= 0.55 and (not platform or randf() < PLATFORM_CHANCE):
		if platform: platform_gems += 1
		give_gems(cu.pos,1,platform)
		sim._save_stock()
	if cu.rest_time >= 6.0:
		cu.state = "return_walk"
		cu.path = cu.backtrack
		cu.erase("seat")

func wall_count(side: int) -> int:
	return sim.ROWS - sim.first_row if side == 0 else sim.COLS

func valid_slot(slot: Vector2i) -> bool:
	return slot.x in [0,1] and slot.y >= 0 and slot.y < wall_count(slot.x) and not wall_slots.values().has(slot)

func sync_walls() -> void:
	var shop = sim.get_parent()
	for id in wall_models.keys():
		if not wall_slots.has(id):
			wall_models[id].queue_free()
			wall_models.erase(id)
	for id in wall_slots:
		var slot: Vector2i = wall_slots[id]
		if not wall_models.has(id):
			wall_models[id] = shop.model("furniture/"+id)
		var obj: Node3D = wall_models[id]
		obj.scale = Vector3.ONE * WALL_SCALE[id]
		# 확장 매장의 벽은 낮고 중앙 기둥이 돌출되어 있다.
		var height := 2.86 if id == "pendulum_clock" else (3.14 if id == "wood_window" else 3.62)
		var inset := 0.02
		if sim.merchant.expanded and slot.y == wall_count(slot.x) / 2:
			inset = 0.31
		var along: float = (slot.y - 3) * shop.CELL
		if slot.x == 0:
			obj.rotation.y = PI/2
			obj.position = Vector3(-10.8+inset,height,-along)
		else:
			obj.rotation.y = 0
			obj.position = Vector3(along,height,-10.8-shop.extension+inset)

func open_wall(id: String) -> void:
	clear_card()
	var step := 110 if wall_count(0)>7 else 70
	var bottom := 66 + 2*step
	var height := bottom + 72
	card = sim._dialog(modal,Vector2(328,height))
	var title: String = ITEMS.filter(func(item): return item[0]==id)[0][1]
	sim._catalog_caption(card,title+" 배치",Rect2(0,9,328,32),19)
	sim._catalog_caption(card,"걸고 싶은 칸을 누르세요",Rect2(0,41,328,22),14)
	for side in 2:
		var y := 67 + side*step
		var label := "왼쪽 벽   ·   입구에서 안쪽으로" if side==0 else "뒤쪽 벽   ·   왼쪽에서 오른쪽으로"
		sim._catalog_caption(card,label,Rect2(0,y,328,25),14)
		for i in wall_count(side):
			var slot := Vector2i(side,i)
			var current = wall_slots.find_key(slot)
			var b := action_button(card,Rect2(12+44*(i%7),y+27+40*(i/7),40,36),str(i+1))
			UI.button(b)
			b.accessibility_name = label+" %d번"%(i+1)
			if current:
				b.text = ""
				b.disabled = true
				b.icon = preview_texture(current)
				b.expand_icon = true
				b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
				b.accessibility_name += " " + ITEMS.filter(func(item): return item[0]==current)[0][1]
				if current == id:
					b.add_theme_stylebox_override("disabled",UI.surface("e3f4ee","bfe3d6"))
			else:
				b.pressed.connect(place_wall.bind(id,slot))
	sim._catalog_caption(card,"키가 큰 가구 뒤에 걸면 가려질 수 있어요",Rect2(0,bottom,328,22),12)
	var store := action_button(card,Rect2(13,bottom+25,149,36),"보관")
	UI.button(store)
	store.disabled = not wall_slots.has(id)
	store.pressed.connect(place_wall.bind(id,Vector2i(-1,-1)))
	var back := action_button(card,Rect2(166,bottom+25,149,36),"뒤로")
	UI.button(back,"ffd066","e9ae2e")
	back.pressed.connect(open_build_tab.bind(2))

func place_wall(id: String, slot: Vector2i) -> void:
	if id not in WALL_SCALE or not owned.has(id): return
	var previous := wall_slots.duplicate()
	if slot == Vector2i(-1,-1):
		wall_slots.erase(id)
		built.erase(id)
	elif valid_slot(slot):
		wall_slots[id] = slot
		built[id] = true
	else:
		return
	if not save():
		wall_slots = previous
		if wall_slots.has(id): built[id] = true
		else: built.erase(id)
		sim._hint("배치를 저장하지 못했어요")
		return
	sync_walls()
	clear_card()
	modal.hide()
	refresh()

## 착공 버튼을 누르고 있는 동안만 뜨는 체크리스트 (손 떼면 사라짐, 대표님 2026-12-18)
func _hold_checklist(button: Button) -> void:
	var list := PanelContainer.new()
	list.top_level = true
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pill := UI.hud_pill()   # 돈 표시 칸처럼 어두운 반투명 (대표님 2026-12-18)
	pill.content_margin_left = 12; pill.content_margin_right = 14; pill.content_margin_top = 8; pill.content_margin_bottom = 8
	list.add_theme_stylebox_override("panel", pill)
	list.hide()
	button.add_child(list)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 4)
	list.add_child(rows)
	button.button_down.connect(func():
		for child in rows.get_children(): child.queue_free()
		for id in sim.STORE_FIXTURES:
			rows.add_child(_check_row(sim.STORE_FIXTURES[id].title + " 설치하기", sim.installed(id)))
		list.reset_size()
		list.show()
		await get_tree().process_frame
		list.reset_size()
		var at := button.global_position + Vector2((button.size.x - list.size.x) / 2.0, -list.size.y - 6.0)
		list.global_position = Vector2(maxf(4.0, at.x), maxf(4.0, at.y)))
	button.button_up.connect(list.hide)

func _check_row(text: String, done: bool) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	var box := Control.new()
	box.custom_minimum_size = Vector2(18,18)
	box.draw.connect(func():
		if done:   # 해낸 줄: 초록 체크
			box.draw_polyline(PackedVector2Array([Vector2(2,9),Vector2(7,14),Vector2(16,3)]), Color("4fe08a"), 3.0, true)
		else:
			box.draw_rect(Rect2(2,2,14,14), Color(1,1,1,0.85), false, 2.0))
	row.add_child(box)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(1,1,1,0.6) if done else Color.WHITE)
	if done:   # 초록 줄을 쫙 긋는다
		label.draw.connect(func():
			var y := label.size.y * 0.55
			label.draw_line(Vector2(-2,y), Vector2(label.size.x+2,y), Color("4fe08a"), 2.5, true))
	row.add_child(label)
	return row

const BUILD_TABS := ["가구","외부 가구","장식","코너"]
var tab_titles: Array = []

func _stored(id: String) -> int:
	return int(id.substr(7)) if id.begins_with("stored:") else -1

## 보관함 칸: 이름·그림 아래 강화 단계, 누르면 배치 화면에서 공짜로 다시 놓기
func _stored_state(b: Button, n: int, area: Rect2, px: int) -> void:
	var stars: int = storage[n].get("stars",0)
	var state: Label = sim._catalog_caption(b,("+%d"%stars) if stars>0 else "보관 중",area,px)
	state.add_theme_color_override("font_color",UI.MUTED)
	b.accessibility_name = sim.label_of(storage[n].kind)+" 보관함에서 꺼내기"
	b.pressed.connect(func():
		modal.hide()
		sim._set_mode("edit")
		sim.get_parent().layout.add_stored(n))

# 주아체의 글자별 기준선 보정. 공용 폰트는 바꾸지 않는다.
func expansion_font(label: Label, baseline: float) -> void:
	var font: FontVariation = preload("res://fonts/jua_centered.tres").duplicate()
	font.baseline_offset = baseline
	label.add_theme_font_override("font",font)

## 첫 확장에만 설치 체크리스트가 있다.
func _expand_row(row: Control) -> void:
	var ticket := Panel.new()
	ticket.position = Vector2(14,10)
	ticket.size = Vector2(44,32)
	ticket.add_theme_stylebox_override("panel",UI.surface("ffe7a8","",8))
	row.add_child(ticket)
	sim._catalog_caption(ticket,"+",Rect2(1 if sim.merchant.mart else 0,0,44,32),19)
	var name_label: Label = sim._catalog_caption(row,sim.merchant.next_store()+" 확장 공사",Rect2(70,0,132,UI.ROW_HEIGHT),14)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var b := action_button(row,Rect2(208,9,90,34),"")
	UI.button(b,"ffd066","e9ae2e")
	var fees: HBoxContainer = sim._price_row(b,Rect2(0,0,90,34),sim.merchant.build_cost(),"coin","",13)
	fees.name = "Price"
	sim._catalog_price(fees)
	if sim.merchant.mart:
		expansion_font(name_label,0.10)
		expansion_font(fees.get_node("Amount"),0.04)
		b.add_theme_font_size_override("font_size",15)
		b.get_theme_stylebox("disabled").content_margin_left = 0.5
		fees.add_theme_constant_override("separation",3)
	b.pressed.connect(sim.merchant.start)
	if not sim.merchant.expanded: _hold_checklist(b)
	buttons.permit = b

func _refresh_expand(b: Button) -> void:
	var busy: bool = sim.merchant.remaining>0
	b.get_node("Price").visible = not busy
	b.text = "공사 중" if busy else ""
	var enough: bool = sim.money >= sim.merchant.build_cost()
	b.disabled = busy or not sim.merchant.permit or (sim.merchant.expanded and not enough)
	b.modulate.a = 1.0 if busy or (enough and (sim.merchant.expanded or sim.merchant.fixtures_ready())) else 0.6
	b.accessibility_name = "공사 중" if busy else b.get_node("Price").accessibility_name

## 카드 이름: 글씨 크기·높이는 모두 같게, 칸을 넘는 이름은 칸 안에서 옆으로 흘러가며 보여 준다 (대표님 2026-12-18)
func _marquee_name(parent: Control, text: String, area: Rect2, px: int) -> void:
	var box := Control.new()
	box.position = area.position
	box.size = area.size
	box.clip_contents = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)
	var label: Label = sim._catalog_caption(box,text,Rect2(Vector2.ZERO,area.size),px)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var full := label.get_theme_font("font").get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x + 2.0
	if full <= area.size.x:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		return
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.size.x = full
	var travel := full - area.size.x
	var tween := label.create_tween().set_loops().set_ignore_time_scale(true)
	tween.tween_interval(1.0)
	tween.tween_property(label,"position:x",-travel,travel/22.0)
	tween.tween_interval(1.0)
	tween.tween_property(label,"position:x",0.0,travel/22.0)
