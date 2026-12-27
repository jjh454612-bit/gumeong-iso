extends Node

const CornerText = preload("res://shop3d/corner_text.gd")
const UI = preload("res://shop3d/storefront.gd")
const UIArt = preload("res://shop3d/ui_art.gd")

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
# 벽 장식이 걸린 자리: (벽 0 왼쪽·1 뒤쪽, 벽을 따라, 높이)
var wall_slots := {}
var outdoor := preload("res://shop3d/outdoor.gd").new()   # 바깥 물건 자유 배치
var wall_models := {}
var save_path: String
var new_favorites := false
const START_GEMS := 0  # 시작 다이아 0개 (대표님)
const PRICES := {"fridge":5,"freezer":6,"pen":1,"eraser":1,"note":3,"drink":4,"icecream":3}  # 물품 연구는 개당 매입가를 140으로 나눠 반올림, 최소 1
const THRESHOLDS := {"mechpencil":3,"snack":5,"top":8,"cardpack":12,"recorder":13,
	"soccerball":14,"boardgame":16,"xylophone":17,"melodica":18,"rccar":20}   # 단골이 20명쯤에서 멈춰서 낮춤 (대표님 2026-12-23)
const RESEARCH_COST := {"mechpencil":2,"snack":4,"top":5,"cardpack":9,"recorder":11,
	"soccerball":13,"boardgame":15,"xylophone":17,"melodica":21,"rccar":30}
var gems := START_GEMS
const PLATFORM_LIMIT := 4   # 예전 한 달 상한 (2026-12-16 대표님: 상한 없이 확률로 바꿈, 저장 호환용으로만 남김)
const PLATFORM_CHANCE := 0.15   # 평상과 파라솔 손님이 다이아를 줄 확률
var platform_gems := 0
const CVS_RESEARCH := {"cvs_counter":6,"cvs_shelf":5,"cvs_fridge":7}  # 편의점 가구 연구 다이아 (대표님 2026-12-22)
const GOOD_RESEARCH := {"shelf_wall":4,"shelf_double":6,"fridge_triple":6,"freezer_icecream":6}
## 코너 연구 다이아. 중형마트에서 두 곳, 대형마트에서 나머지가 연구 목록에 나온다 (대표님 2026-12-24)
const CORNER_RESEARCH := {"corner_meat":10,"corner_produce":10,"corner_fish":20,"corner_bakery":20,"corner_deli":20,"corner_dairy":20,"corner_snacks":20,"corner_home":20}
## 편의점 신상품 연구 다이아 (대표님 2026-12-17, 임시). 편의점으로 넓히면 연구 목록에 나옴
const CVS_GOODS := {"riceball":4,"cupramen":4,"ramen":4,"bananamilk":5,"jelly":4,"sandwich":9,"hotbar":7,
	"warm_coffee":4,"battery":11,"lunchbox":14,"tissue":14,"frozen":18,"shampoo":25}
var guide := {"at":"","done":{}}   # 편의점까지 이어지는 안내 (tutorial.gd)
var research_tickets := {}  # 장사꾼에게 사서 연구할 수 있게 된 가구
const LAB_SLOTS := 3  # 동시에 연구할 수 있는 개수 (대표님 2026-12-17)
var labs: Array = []  # 진행 중인 연구 [{id, left, total}] (연구는 실제 1분)
var research_tab := 0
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
	outdoor.sim = sim   # 평상·파라솔이 있는 가게인지 처음 그릴 때부터 묻는다
	var cfg := ConfigFile.new()
	sim.merchant.apply_size(sim)   # 저장이 없는 새 가게도 구멍가게 크기로
	if cfg.load(save_path) == OK or sim.cheat:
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
		sim.price_pct = cfg.get_value("sales", "price_pct", {})
		gems = maxi(0,cfg.get_value("wallet","gems",START_GEMS))
		sim.year = maxi(0,cfg.get_value("calendar","year",sim.year))
		sim.month = clampi(cfg.get_value("calendar","month",sim.month),1,12)
		sim.day_t = clampf(cfg.get_value("calendar","elapsed",0.0),0.0,sim.DAY_LEN)
		platform_gems = clampi(cfg.get_value("calendar","platform",0),0,PLATFORM_LIMIT)
		research_tickets = cfg.get_value("research","tickets",{})
		guide = cfg.get_value("guide","state",guide)
		sim.get_parent().town.restore(cfg.get_value("town","state",{}))
		labs = cfg.get_value("research","labs",[])
		for id in sim.STORE_FIXTURES.keys()+sim.merchant.SPECIAL+sim.merchant.FURNITURE.keys()+sim.merchant.ADS.keys()+PRICES.keys()+THRESHOLDS.keys()+CVS_GOODS.keys()+CORNER_RESEARCH.keys()+["car_center"]+ITEMS.map(func(item): return item[0]):
			if cfg.get_value("owned",id,false) == true: owned[id] = true
		for pack in storage:   # 연구가 생기기 전에 사서 보관해 둔 것
			if pack.kind in sim.merchant.GOOD or CORNER_RESEARCH.has(pack.kind): owned[pack.kind] = true
		for it in sim.ITEMS:
			# 기계 설치 여부는 배치 복원 뒤에야 알 수 있다.
			if not unlocked(it.id) and not sim.STORAGE.get(it.id,"") in sim.AUTO_STORAGE + ["coffee"]: continue
			stock[it.id] = maxi(0, cfg.get_value("stock", it.id, 0))
			var remaining: int = cfg.get_value("delivery", it.id, 0)
			if remaining > 0:
				sim.pending[it.id] = {"amount":remaining, "remaining":remaining,
					"time":sim.DELIVERY_TIME, "free":cfg.get_value("free", it.id, false)}
				var cell = cfg.get_value("box",it.id,false)   # 아직 상자가 안 온 발주는 자리가 없다
				if cell is Vector2i:
					sim.pending[it.id].box_cell = cell
					sim.pending[it.id].progress = cfg.get_value("fill",it.id,0.0)
		# 이전 버전에서는 야외 장식을 사면 바로 설치됐다.
		for item in ITEMS:
			var id: String = item[0]
			if id in WALL_SCALE:
				var slot = wall_spot(id,cfg.get_value("walls",id,Vector2i(-1,-1)))
				if owned.has(id) and slot != null:
					wall_slots[id] = slot
					built[id] = true
				continue
			if owned.has(id) and cfg.get_value("built",id,true): built[id] = true
		for id in outdoor.PROPS:
			if cfg.has_section_key("outside",id): outdoor.spots[id] = cfg.get_value("outside",id)
	if sim.favorites.is_empty():
		new_favorites = true
		var candidates: Array = sim.GUESTS.duplicate()
		candidates.shuffle()
		var products := THRESHOLDS.keys()
		products.shuffle()
		for i in 6: sim.favorites[candidates[i]] = products[i]
	yard.get_node("Platform").show()
	modal = ColorRect.new()
	modal.gui_input.connect(_modal_press)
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
## front: 정보창 사진틀용 정면 사진 (정사각형, 가구 밑면이 사진 아래쪽에 닿게, 대표님 2026-12-21)
func preview_texture(id: String, front := false) -> Texture2D:
	if id=="floor_work": return UIArt.NEXT
	if id in sim.merchant.ADS: return sim.merchant.ad_art(id,"icon")
	var cache_key := id+("#front" if front else "")
	if previews.has(cache_key): return previews[cache_key]
	var view := SubViewport.new()
	view.size = Vector2i(256,256) if front else Vector2i(336,174)
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(view)
	var shop = sim.get_parent()
	if id.begins_with("home:"):
		view.add_child(preload("res://shop3d/home/goods.gd").make(id.trim_prefix("home:")))
	elif id.begins_with("house:"):
		view.add_child(load("res://shop3d/models/homes/house_%s.glb" % id.trim_prefix("house:")).instantiate())
	elif id.begins_with("dept:"):
		view.add_child(load("res://shop3d/models/shops/%s.glb" % id.trim_prefix("dept:")).instantiate())
	elif id=="car_center":
		view.add_child(load("res://shop3d/models/transit/car_center.glb").instantiate())
	elif id in ["move","counter_deluxe"]:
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
	# 정보창 사진: 정면에서 살짝 비스듬히 (제미나이: 정면이면 납작한 그림 같아 곰 캐릭터와 따로 놂)
	cam.rotation_degrees = Vector3(-18,20,0) if front else Vector3(-29,32,0)
	var bounds := AABB()
	var first := true
	for part in view.find_children("*","MeshInstance3D",true,false):
		if not part.is_visible_in_tree(): continue
		var box: AABB = (cam.transform.inverse()*part.global_transform)*part.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	cam.size = maxf(bounds.size.y,bounds.size.x*view.size.y/view.size.x)*1.05
	var aim := bounds.get_center()
	if front:
		cam.size = maxf(bounds.size.x,bounds.size.y)*1.04
		aim.y = bounds.position.y + cam.size*0.5 - cam.size*0.01   # 밑면을 사진 아래쪽에
	cam.position = cam.basis*(aim+Vector3.BACK*(120 if id.begins_with("house:") else 20))
	cam.environment = Environment.new()
	cam.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color = Color.WHITE
	cam.environment.ambient_light_energy = 0.52 if front else 0.69
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-48,-26,0) if not front else Vector3(-40,-50,0)
	key.light_energy = 0.48 if not front else 0.78   # 옆에서 빛을 줘서 면마다 밝기가 달라 입체로 보이게
	view.add_child(key)
	previews[cache_key] = view.get_texture()
	return previews[cache_key]

var showing := ""   # 지금 창에 띄운 것 ("build" = 건설)

## 건설 창이 메뉴 버튼을 덮고 있어도 메뉴 버튼 자리를 누르면 건설을 닫고 메뉴를 연다 (대표님 2026-12-21)
func _modal_press(e: InputEvent) -> void:
	if showing != "build" or not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT): return
	var menu: Control = sim.menu_button
	if menu == null: return
	var at: Vector2 = menu.get_global_transform_with_canvas().affine_inverse() * (modal.get_global_transform_with_canvas() * e.position)
	if not Rect2(Vector2.ZERO,menu.size).has_point(at): return
	modal.accept_event()
	sim._toggle_drop()

func clear_card() -> void:
	showing = ""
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
	# 시안(2026-12-22): 발주창과 같은 틀에 줄마다 밝은 카드, 고르는 칸은 베이지 띠 위의 크림 버튼
	card = Control.new()
	modal.add_child(card)
	UIArt.place(card,sim.SH,UIArt.ROW_STEP*5-4)
	var heading: Label = sim._sheet_header(card,"설정",modal.hide)
	for i in 2:
		var is_music := i == 0
		var title := "배경음악" if is_music else "효과음"
		var row := _setting_row(i,title)
		var mute := UIArt.picture_button(row,UIArt.MUSIC,Rect2(120,12,22,22),title,7)
		var slider := HSlider.new()
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 1
		slider.position = Vector2(156,13)
		slider.size = Vector2(150,20)
		_style_slider(slider)
		row.add_child(slider)
		var number: Label = sim._catalog_caption(row,"",Rect2(308,0,30,46),14)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		number.set_meta("live_text",true)
		var refresh_row := func():
			var on: bool = ShopAudio.music_on if is_music else ShopAudio.effects_on
			mute.get_node("Pic").texture = (UIArt.MUSIC if on else UIArt.MUSIC_OFF) if is_music else (UIArt.SPEAKER if on else UIArt.SPEAKER_OFF)
			number.text = str(int(slider.value))
			number.add_theme_color_override("font_color",UI.TEXT if on else UI.MUTED)
			mute.accessibility_name = title + (" 음소거 해제" if not on else " 음소거")
		slider.set_value_no_signal(ShopAudio.music_volume if is_music else ShopAudio.effects_volume)
		slider.accessibility_name = title + " 크기"
		refresh_row.call()
		slider.value_changed.connect(func(v: float):
			ShopAudio.set_volume(is_music,int(v))
			refresh_row.call())
		mute.pressed.connect(func():
			ShopAudio.toggle(is_music)
			refresh_row.call())
	_segment_row(2,"화질",["낮음","중간","높음"],ShopAudio.quality,func(k: int):
		ShopAudio.quality = k
		ShopAudio.auto_quality = false
		ShopAudio.save_settings()
		sim.get_parent().apply_quality(k))
	_segment_row(3,"프레임",["30","60"],1 if ShopAudio.fps == 60 else 0,func(k: int):
		ShopAudio.fps = 30 if k == 0 else 60
		Engine.max_fps = ShopAudio.fps
		ShopAudio.save_settings())
	var speeds := [1.0,1.5,2.0]
	_segment_row(4,"게임 속도",["1×","1.5×","2×"],maxi(0,speeds.find(Engine.time_scale)),func(k: int):
		Engine.time_scale = speeds[k])
	modal.show()
	UIArt.dress(card,heading)
	UIArt.CornerText.center(card)

## 돈·다이아 밑 플러스 버튼을 누르면: 상점 내용이 정해지기 전까지는 준비 중 안내만
func open_charge(currency: String) -> void:
	clear_card()
	researching = false
	card = Control.new()
	modal.add_child(card)
	UIArt.place(card,sim.SH,46)
	var heading: Label = sim._sheet_header(card,"다이아 충전" if currency=="diamond" else "동전 충전",modal.hide)
	var row := UIArt.list_row(card,24)
	row.position.x = 16
	sim._catalog_caption(row,"상점을 준비하고 있어요",Rect2(0,0,352,46),14)
	modal.show()
	UIArt.dress(card,heading)
	UIArt.CornerText.center(card)

func _setting_row(i: int, title: String) -> Panel:
	var row := UIArt.list_row(card,24+UIArt.ROW_STEP*i)
	row.position.x = 16
	var l: Label = sim._catalog_caption(row,title,Rect2(14,0,96,46),15)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return row

## 설정 한 줄: 이름 + 고르는 버튼 여러 개
func _segment_row(i: int, title: String, options: Array, current: int, choose: Callable) -> void:
	var row := _setting_row(i,title)
	var strip := Panel.new()
	strip.position = Vector2(118,8)
	strip.size = Vector2(222,30)
	strip.texture_filter = UIArt.FILTER
	strip.add_theme_stylebox_override("panel",UIArt.info_row())
	row.add_child(strip)
	var labels: Array[Label] = []
	var picks: Array[Button] = []
	var width := 222.0/options.size()
	for k in options.size():
		var b := Button.new()
		b.position = Vector2(roundf(width*k),0)
		b.size = Vector2(roundf(width*(k+1))-roundf(width*k),30)
		b.accessibility_name = title+" "+options[k]
		strip.add_child(b)
		picks.append(b)
		var l: Label = sim._catalog_caption(b,options[k],Rect2(0,0,b.size.x,28),14)
		l.set_meta("live_text",true)
		labels.append(l)
	var paint := func(selected: int):
		for k in picks.size():
			var on: bool = k == selected
			if on: UIArt.segment(picks[k],true)
			else:
				for state in ["normal","hover","pressed","disabled","focus","hover_pressed"]:
					picks[k].add_theme_stylebox_override(state,StyleBoxEmpty.new())
			var ink := Color("4a3426") if on else Color("8c7058")
			if labels[k].has_meta("ink_color"): labels[k].set_meta("ink_color",ink)   # 이미 그림으로 그린 글씨: 색만 바꿔 다시 그린다
			else: labels[k].add_theme_color_override("font_color",ink)
			UIArt.CornerText.center(strip,[labels[k]])
	paint.call(current)
	for k in picks.size():
		picks[k].pressed.connect(func():
			paint.call(k)
			choose.call(k))

func _style_slider(slider: HSlider) -> void:
	var track := UIArt.pill(Color("e6d6c0"))
	var filled := UIArt.pill(Color("f7a035"))
	for box in [track,filled]:
		box.content_margin_top = 4
		box.content_margin_bottom = 4
	slider.add_theme_stylebox_override("slider",track)
	slider.add_theme_stylebox_override("grabber_area",filled)
	slider.add_theme_stylebox_override("grabber_area_highlight",filled)
	var image: Image = UIArt.KNOB.get_image()
	if image.is_compressed(): image.decompress()
	image.generate_mipmaps()
	var knob := ImageTexture.create_from_image(image)
	knob.set_size_override(Vector2i(20,20))
	for state in ["grabber","grabber_highlight","grabber_disabled"]: slider.add_theme_icon_override(state,knob)
	slider.texture_filter = UIArt.FILTER


## 연구 탭: 0 물품, 1 가구, 2 장식 (예전 호출의 true는 장식)
func open_research(tab = 0) -> void:
	if tab is bool: tab = 2 if tab else 0
	research_tab = tab
	clear_card()
	researching = true
	card = Control.new()
	modal.add_child(card)
	# 시안(2026-12-22): 발주창과 같은 틀, 위에 탭 세 개, 아래로 네 줄이 딱 맞게
	UIArt.place(card,sim.SH,UIArt.BOARD.end.y-24+4)
	var heading: Label = sim._sheet_header(card,"연구",modal.hide,sim.get_parent().tutorial.show_tip.bind("research"))
	folder_tabs(card,["물품","가구","장식"],["research_tab_goods","research_tab_fixture","research_tab_decor"],tab,open_research)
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
		for id in sim.merchant.GOOD:
			if research_tickets.has(id): ids.append(id)
		for id in CORNER_RESEARCH:
			if corner_open(id): ids.append(id)
		if sim.get_parent().front.underground: ids.append("car_center")   # 지하주차장이 생기면 (대표님 2026-12-24)
	else:
		ids = ITEMS.map(func(item): return item[0]).filter(func(id): return not outdoor.gone(id))
	# 연구가 끝난 것은 목록에 띄우지 않는다 (대표님 2026-12-21)
	ids = ids.filter(func(id): return not unlocked(id))
	# 싼 것부터 위에 (대표님 2026-12-17). 같은 값이면 원래 순서
	var first := ids.duplicate()
	ids.sort_custom(func(a, b): return price_of(a) < price_of(b) or (price_of(a) == price_of(b) and first.find(a) < first.find(b)))
	if tab == 0 and sim.research_unread:
		sim.research_unread = false
		sim.set_regular_alert(sim.regular_unread)
		sim._save_stock()
	var expand: bool = sim.merchant.permit or (sim.merchant.remaining>0 and not sim.merchant.adding_floor)
	if expand: ids.push_front("permit")   # 확장권을 사면 연구 창 맨 위에 편의점 확장 공사 (대표님 2026-12-18)
	var scroll := ScrollContainer.new()
	var wide := UIArt.BOARD.size.x-16
	scroll.position = UIArt.BOARD.position+Vector2(8,8)
	scroll.size = Vector2(wide,UIArt.ROW_STEP*4-4)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(scroll)
	preload("res://shop3d/drag_scroll.gd").attach(scroll,null,UIArt.ROW_STEP)
	var list := Control.new()
	var step := int(UIArt.ROW_STEP)
	list.custom_minimum_size = Vector2(wide,step*maxi(1,ids.size())-4)
	scroll.add_child(list)
	if ids.is_empty():
		var blank := UIArt.list_row(list,0)
		blank.size.x = wide
		sim._catalog_caption(blank,"장사꾼에게 가구를 사면 생겨요" if tab == 1 else "연구를 모두 끝냈어요",Rect2(0,0,wide,46),14)
	for i in ids.size():
		var id: String = ids[i]
		var y := step*i
		var row := UIArt.list_row(list,y)
		row.size.x = wide
		if id == "permit":
			_expand_row(row)
			continue
		var title: String
		var item_row: Array = ITEMS.filter(func(item): return item[0]==id)
		if not item_row.is_empty() or sim.equipment(id) or id=="car_center":
			title = item_row[0][1] if not item_row.is_empty() else sim.label_of(id)
			UIArt.badge(row,id,preview_texture(id))
		else:
			title = sim._item(id).name
			UIArt.badge(row,"art:"+id,load(sim._icon_path(id)))
		var name_label: Label = sim._catalog_caption(row,title,Rect2(54,0,200,46),15)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var b := action_button(row,Rect2(wide-72,9,64,28),"")
		UIArt.button(b)
		var fee: HBoxContainer = sim._price_row(b,Rect2(0,0,64,24),price_of(id),"diamond","",14)
		sim._catalog_price(fee,16)
		UIArt.orange_text(fee.get_node("Amount"))
		sim._catalog_caption(b,"완료",Rect2(0,0,64,28),14).name = "Done"
		var lab_bar: ProgressBar = sim.staff.view.meter(b,Rect2(4,20,56,7),1.0,"5dbfa6")
		lab_bar.hide()
		lab_bar.name = "Bar"
		b.set_meta("title",title)
		b.pressed.connect(purchase.bind(id))
		sim.notice.watch(b,_lab_short.bind(id),true)
		sim.notice.explain(b,func(): return "연구는 동시에 %d개까지 할 수 있어요" % LAB_SLOTS if labs.size() >= LAB_SLOTS and not unlocked(id) and _running(id).is_empty() else "","menu_research")
		buttons[id] = b
	refresh()
	modal.show()
	UIArt.dress(card,heading)
	UIArt.help_beside(card,heading)

func build_badges(parent: Control, id: String, title: String, width := 153.0, y := 5.0, heart := true) -> void:
	var points: int = sim.staff.charm_of(id)
	if points <= 0 or not heart: return
	var text: Label = sim._catalog_caption(parent,"♥ %d" % points,Rect2(width-49,y,44,19),12)
	text.add_theme_stylebox_override("normal",UI.surface("fdebf0","",8))
	text.add_theme_color_override("font_color",Color("e46a8a"))
	text.accessibility_name = "매력도 %d" % points

## 가로 건설 카드 매력도: 카드 안쪽 선을 넘지 않게 이름 바로 아래 오른쪽 (대표님 2026-12-24)
func charm_badge(card_button: Control, id: String, width: float) -> void:
	var points: int = sim.staff.charm_of(id)
	if points <= 0: return
	var badge := Panel.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.texture_filter = UIArt.FILTER
	badge.add_theme_stylebox_override("panel",UIArt.heart_badge())
	badge.accessibility_name = "매력도 %d" % points
	card_button.add_child(badge)
	var tag: Label = sim._catalog_caption(badge,str(points),Rect2(13,0,20,14),10)
	tag.add_theme_color_override("font_color",Color.WHITE)
	var w := ceilf(tag.get_theme_font("font").get_string_size(tag.text,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x)
	tag.size = Vector2(w,14)
	badge.size = Vector2(13+w+3,14)   # 하트 왼쪽과 숫자 오른쪽 공백이 같게
	badge.position = Vector2(width-6-UIArt.CARD_HEART+roundf((UIArt.CARD_HEART-badge.size.x)/2),UIArt.CARD_PIC.position.y+roundf((UIArt.CARD_PIC_ACT.size.y-badge.size.y)/2))

func price_button(row: Control, amount: int) -> Button:
	var b := action_button(row,Rect2(214,11,84,30),"")
	UI.button(b,"e3f4ee","bfe3d6")
	sim._catalog_price(sim._price_row(b,Rect2(0,0,84,30),amount,"diamond","",14),16)
	return b

## 건설 창과 같은 분류 탭: 작은 그림 탭이 아래 판에 이어진다. 그림이 없으면 글씨로 (대표님 2026-12-27)
func folder_tabs(window: Control, titles: Array, icons: Array, index: int, select: Callable) -> void:
	var board := Panel.new()
	board.position = UIArt.BOARD.position
	board.size = UIArt.BOARD.size
	board.texture_filter = UIArt.FILTER
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_theme_stylebox_override("panel",UIArt.tray())
	var line := UIArt.BOARD.position.y
	var x := UIArt.BOARD.position.x+12
	var picked: Button
	for i in titles.size():
		var on := i==index
		var top := line-39.0 if on else line-35.0
		var drawn := ResourceLoader.exists(sim._icon_path(icons[i]))
		var w := 44.0 if drawn else 72.0
		var b := action_button(window,Rect2(x,top,w,line+1.5-top if on else line+1-top),"")
		b.name = "Tab%d" % i
		b.accessibility_name = titles[i]
		b.tooltip_text = titles[i]
		b.texture_filter = UIArt.FILTER
		for state in ["normal","hover","pressed","focus","disabled","hover_pressed"]: b.add_theme_stylebox_override(state,UIArt.tab(on))
		if drawn: UIArt.fitted(b,"art:"+icons[i],load(sim._icon_path(icons[i])),Rect2(7,roundf((line-top-28)/2),30,28))
		else: sim._catalog_caption(b,titles[i],Rect2(0,0,w,line-top),14).add_theme_color_override("font_color",UI.TEXT if on else Color("fff3d6"))
		b.pressed.connect(select.bind(i))
		if on: picked = b
		x += w+6
	window.add_child(board)
	picked.move_to_front()   # 고른 탭이 판 윗선 위에 그려지게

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
	showing = "build"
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
	if sim.merchant.floors>1:
		for id in sim.LIFTS: fixtures.push_front([id,sim.label_of(id),""])
	if sim.merchant.floors<sim.merchant.floor_limit():
		fixtures.push_front(["floor_work","%d층 공사" % (sim.merchant.floors+1),""])
	var groups := [fixtures,[ITEMS[0],ITEMS[2],ITEMS[4]].filter(func(item): return not outdoor.gone(item[0])),[ITEMS[1],ITEMS[3],ITEMS[5]]]
	for item in ITEMS:
		if item[0] in WALL_SCALE: groups[2].append(item)
	for id in sim.merchant.ADS: groups[2].append([id,sim.merchant.ADS[id][0],""])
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
	preload("res://shop3d/drag_scroll.gd").attach(sc)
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
		if id=="floor_work":
			var rect := Rect2(0,89,153,18)
			var price: HBoxContainer = sim._price_row(b,rect,sim.merchant.floor_cost(),"coin","",12)
			price.name = "Price"
			sim._catalog_price(price)
			sim._catalog_caption(b,"공사 중",rect,12).name = "State"
			buttons[id] = b
			b.pressed.connect(func(): if not _too_poor("floor_work"): sim.merchant.start_floor())
			continue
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
	# 시안(2026-12-22): 나무판 위에 분류 탭, 아래 크림 판에 가구 카드가 한 줄로
	card.texture_filter = UIArt.FILTER
	var band := Panel.new()
	band.size = card.size
	band.texture_filter = UIArt.FILTER
	band.add_theme_stylebox_override("panel",UIArt.wood())
	card.add_child(band)
	const TRAY_Y := 47.0
	var x := 22.0  # 고른 탭이 아래 판의 둥근 모서리(8+12)를 피해 곧은 윗선에 붙게
	# 분류는 글씨 대신 작은 아이콘 (대표님 2026-12-19: 글씨 칸이 너무 큼직함). 그림이 없으면 글씨로
	const TAB_ICONS := {"가구":"build_tab_fixture","외부 가구":"build_tab_outdoor","장식":"build_tab_decor","코너":"build_tab_corner","보관함":"build_tab_storage"}
	var picked: Button = null
	for i in tabs:
		var icon_id: String = TAB_ICONS.get(tab_titles[i],"")
		var has_icon := icon_id != "" and ResourceLoader.exists(sim._icon_path(icon_id))
		var w := 44.0 if has_icon else minf(96.0,floorf((card.size.x-92)/tabs.size())-6)
		var on: bool = index==i
		# 고른 탭은 판의 바깥 테두리만 덮어 판과 한 장처럼 이어진다
		var top := 8.0 if on else 12.0
		var tab := action_button(band,Rect2(x,top,w,TRAY_Y+1.5-top if on else TRAY_Y+1-top),"" if has_icon else tab_titles[i])
		var box := UIArt.tab(on)
		tab.texture_filter = UIArt.FILTER
		for state in ["normal","hover","pressed","focus","disabled","hover_pressed"]: tab.add_theme_stylebox_override(state,box)
		for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
			tab.add_theme_color_override(state,UI.TEXT if on else Color("fff3d6"))
		if has_icon:
			tab.accessibility_name = tab_titles[i]
			tab.tooltip_text = tab_titles[i]
			sim._art(tab,icon_id,Rect2(9,roundf((TRAY_Y-top-26)/2),26,26))
		tab.pressed.connect(open_build_tab.bind(i))
		if on: picked = tab
		x += w + 6.0
	var close := UIArt.picture_button(band,UIArt.CLOSE,Rect2(card.size.x-52,9,34,34),"닫기",3)
	close.pressed.connect(modal.hide)
	# 닫기 옆 배치 버튼: 누르면 가게 가구를 다시 놓는 배치 화면으로 (대표님 2026-12-19, 메뉴의 배치를 옮김)
	var arrange := UIArt.picture_button(band,UIArt.MOVE,Rect2(card.size.x-94,9,34,34),"배치",3)
	arrange.pressed.connect(func():
		modal.hide()
		sim._set_mode("edit"))
	var band_note_x := x + 100.0
	var tray := Panel.new()
	tray.position = Vector2(10,TRAY_Y)
	tray.size = Vector2(card.size.x-20,92)
	tray.texture_filter = UIArt.FILTER
	tray.add_theme_stylebox_override("panel",UIArt.tray())
	card.add_child(tray)
	if picked: picked.reparent(card)  # 고른 탭이 판 윗선 위에 그려지게
	var sc := ScrollContainer.new()
	sc.position = Vector2(7,3)
	sc.size = Vector2(tray.size.x-14,82)
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	tray.add_child(sc)
	preload("res://shop3d/drag_scroll.gd").attach(sc)
	var body := Control.new()
	const W := 92
	const GAP := 6
	body.custom_minimum_size = Vector2((W+GAP)*items.size()-GAP+6,80)
	sc.add_child(body)
	for i in items.size():
		var item: Array = items[i]
		var id: String = item[0]
		var b := action_button(body,Rect2((W+GAP)*i,UIArt.CARD_TOP,W,UIArt.CARD_TALL),"")
		b.texture_filter = UIArt.FILTER
		for state in ["normal","hover","pressed","disabled","focus","hover_pressed"]: b.add_theme_stylebox_override(state,UIArt.card_box())
		_marquee_name(b,item[1],Rect2(5,4,W-10,17),12)
		var pic: String = storage[_stored(id)].kind if _stored(id)>=0 else id
		var button_card: bool = _stored(id)<0 and id!="floor_work" and not sim.equipment(id)
		var room: Rect2 = UIArt.CARD_PIC_ACT if button_card else UIArt.CARD_PIC
		if _stored(id)<0 and sim.staff.charm_of(id)>0: room = Rect2(7,room.position.y,W-14-UIArt.CARD_HEART,room.size.y)
		UIArt.fitted(b,pic,preview_texture(pic),room)
		if _stored(id)>=0:
			_stored_state(b,_stored(id),UIArt.CARD_COST,11)
			continue
		build_badges(b,id,item[1],W,-7.0,false)
		charm_badge(b,id,W)
		if id in WALL_SCALE: b.accessibility_name = item[1] + " 벽에 배치"
		if id=="floor_work":
			var rect := UIArt.CARD_COST
			var price: HBoxContainer = sim._price_row(b,rect,sim.merchant.floor_cost(),"coin","",12)
			price.name = "Price"
			sim._catalog_price(price,UIArt.CARD_COIN)
			sim._catalog_caption(b,"공사 중",rect,12).name = "State"
			buttons[id] = b
			b.pressed.connect(func(): if not _too_poor("floor_work"): sim.merchant.start_floor())
			continue
		if sim.equipment(id):
			sim._catalog_price(sim._price_row(b,UIArt.CARD_COST,sim.cost_of(id),"coin","",12),UIArt.CARD_COIN)
		if not sim.equipment(id) or id in sim.CORNERS:  # 코너는 값과 "설치됨"을 번갈아 보인다
			if id not in sim.CORNERS:
				var act := Panel.new()   # 바로 누를 수 있는 것은 주황 버튼 모양 (시안)
				act.name = "Act"
				act.position = UIArt.CARD_ACT.position
				act.size = UIArt.CARD_ACT.size
				act.mouse_filter = Control.MOUSE_FILTER_IGNORE
				act.texture_filter = UIArt.FILTER
				act.add_theme_stylebox_override("panel",UIArt.small_orange())
				b.add_child(act)
			var state: Label = sim._catalog_caption(b,"",UIArt.CARD_COST if id in sim.CORNERS else UIArt.CARD_ACT.grow_side(SIDE_BOTTOM,-1),11)
			state.name = "State"
			state.add_theme_color_override("font_color",UI.MUTED)
		buttons[id]=b
		b.pressed.connect(build.bind(id))
	note = sim._catalog_caption(band,"",Rect2(band_note_x,5,maxf(card.size.x-band_note_x-104,80),34),13)
	note.add_theme_stylebox_override("normal",UIArt.info_row())
	note.add_theme_color_override("font_color",UI.TEXT)
	note.hide()
	refresh()
	modal.show()

func build(id: String) -> void:
	if researching or (id!="move" and not unlocked(id)): return
	if id in sim.CORNERS and sim.installed(id): return
	if id!="move" and _too_poor(id): return
	if id in sim.merchant.ADS:
		if not sim.merchant.hang(id):
			note.show()
			note.text = "저장하지 못했어요"
		refresh()
	elif id in WALL_SCALE:
		modal.hide()
		if sim.current_floor!=1: sim.get_parent().floor_switch.go(1)   # 벽 장식은 1층 벽에 건다
		sim._set_mode("edit")
		sim.get_parent().layout.add_wall(id)
	elif id=="move" or sim.equipment(id):
		modal.hide()
		if id in sim.LIFTS and sim.current_floor>=sim.merchant.floors: sim.get_parent().floor_switch.go(sim.merchant.floors-1)   # 이동 시설은 아래층에서 놓는다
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
	if id in sim.merchant.GOOD: return GOOD_RESEARCH.get(id,2)
	if CORNER_RESEARCH.has(id): return CORNER_RESEARCH[id]
	if id=="car_center": return preload("res://shop3d/basement.gd").RESEARCH
	if CVS_GOODS.has(id): return CVS_GOODS[id]
	return RESEARCH_COST.get(id,PRICES.get(id,-1))

func _refresh_gem_label() -> void:
	sim._update_balance(sim.gem_label,maxi(0, gems - flying_gems),"다이아")

func refresh() -> void:
	_refresh_gem_label()
	sim.build_alert.visible = (unlocked("counter_deluxe") and not built.has("counter_deluxe")) or sim.EQUIPMENT.any(func(id):
		return unlocked(id) and not sim.installed(id)) or ITEMS.any(func(item):
		return unlocked(item[0]) and not built.has(item[0]) and not outdoor.gone(item[0]))
	for item in ITEMS:
		var id: String = item[0]
		for node in yard.get_children():
			if str(node.name).begins_with(id) or (id=="Flowerpot" and node.name==&"RightPot"):
				node.visible = built.has(id) and id!="Mailbox" and not outdoor.covered(str(node.name))   # 산 우편함은 예전 우편함 자리에 대신 선다
	sim.get_parent().post.dress(built.has("Mailbox"))
	yard.get_node("Platform").visible = not outdoor.gone("Platform")
	outdoor.apply()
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
			b.get_node("Done").size.y = 20 if running else 28
			b.get_node("Bar").visible = running
			b.modulate.a = 0.55 if b.disabled and not done and not running else 1.0
			if running: b.get_node("Bar").value = job.left / job.total
			b.accessibility_name = str(b.get_meta("title")) + (" 완료" if done else " 다이아 " + sim._comma(price_of(id)))
		return
	if not note: return
	note.hide()
	for id in buttons:
		var b: Button = buttons[id]
		if id=="floor_work":
			b.disabled = sim.merchant.remaining>0
			b.get_node("State").visible = sim.merchant.adding_floor
			b.get_node("Price").visible = not sim.merchant.adding_floor
			b.accessibility_name = "%d층 공사 동전 %s" % [sim.merchant.floors+1,sim._comma(sim.merchant.floor_cost())]
			continue
		if id=="permit":
			_refresh_expand(b)
			continue
		if id in sim.CORNERS:
			var done: bool = sim.installed(id)
			b.disabled = done
			b.get_node("State").text = "설치됨" if done else ""
			b.get_node("State").visible = done
			b.get_node("Price").visible = not done
			b.get_node("Price/Amount").text = sim._comma(sim.cost_of(id))
			b.get_node("Price").accessibility_name = "동전 " + sim._comma(sim.cost_of(id))
			b.accessibility_name = sim.label_of(id) + (" 설치됨" if done else " %s원" % sim._comma(sim.cost_of(id)))
		elif sim.equipment(id):
			b.accessibility_name = "%s %s원" % [sim.label_of(id),sim._comma(sim.cost_of(id))]
			b.get_node("Price/Amount").text=sim._comma(sim.cost_of(id))
			b.get_node("Price").accessibility_name = "동전 " + sim._comma(sim.cost_of(id))
		elif id=="move":
			b.get_node("State").text="이동 · 회전"
		elif id in sim.merchant.ADS:
			b.get_node("State").text="내리기" if sim.merchant.ad==id else "걸기"
		elif id in WALL_SCALE:
			b.get_node("State").text="이동 · 보관" if built.has(id) else "벽에 배치"
		else:
			b.disabled=built.has(id)
			b.get_node("State").text="설치됨" if b.disabled else "바로 설치"
		if b.has_node("Act"):
			b.get_node("Act").visible = not b.disabled
			if b.disabled:
				b.get_node("State").add_theme_color_override("font_color",UI.MUTED)
				b.get_node("State").add_theme_constant_override("outline_size",0)
			else: UIArt.orange_text(b.get_node("State"))
	show_poor()

func _lab_short(id: String) -> bool:
	return not unlocked(id) and _running(id).is_empty() and labs.size() < LAB_SLOTS and gems < price_of(id)

func _build_cost(id: String) -> int:
	if id=="floor_work": return 0 if sim.merchant.remaining>0 else sim.merchant.floor_cost()
	if not sim.equipment(id) or (id in sim.CORNERS and sim.installed(id)): return 0
	return sim.cost_of(id)

## 돈이 모자란 칸은 흐리게. 창이 열린 채 돈이 들어오면 바로 밝아진다 (대표님 2026-12-27: 건설에서 안 눌림)
func show_poor() -> void:
	if showing != "build" or not is_instance_valid(card): return
	for id in buttons:
		if is_instance_valid(buttons[id]) and id != "permit": buttons[id].modulate.a = 0.55 if sim.money<_build_cost(id) else 1.0

## 모자란데 누르면 까닭을 알려 준다
func _too_poor(id: String) -> bool:
	if sim.money>=_build_cost(id): return false
	sim.notice.lack()
	return true

func save(pending_reward := 0) -> bool:
	var cfg := ConfigFile.new()
	sim.merchant.write(cfg)
	sim.investor.write(cfg)
	sim.staff.write(cfg)
	cfg.set_value("guests", "satisfied", sim.purchases)
	cfg.set_value("guide","state",guide)
	cfg.set_value("town","state",sim.get_parent().town.state)
	cfg.set_value("guests","members",sim.members)
	cfg.set_value("guests","favorites",sim.favorites)
	cfg.set_value("guests","research_unread",sim.research_unread)
	cfg.set_value("built","counter_deluxe",built.has("counter_deluxe"))
	cfg.set_value("guests", "unread", sim.regular_unread)
	var fixtures: Array = sim.furniture
	var stored := storage
	if sim.edit_mode:
		var layout = sim.get_parent().layout
		if not layout.pending_drops.is_empty(): fixtures=layout.saved_fixtures()
		if not layout.taken.is_empty():
			stored=storage.duplicate()
			layout.restore_taken(stored)
	cfg.set_value("stock", "slots", fixtures.map(func(f): return f.get("slots", [])))
	cfg.set_value("stock","upgrades",fixtures.map(sim.Upgrade.pack))
	cfg.set_value("stock","storage",stored)
	cfg.set_value("wallet","gems",gems+pending_reward)
	cfg.set_value("calendar","year",sim.year)
	cfg.set_value("calendar","contest",sim.contest.data)
	cfg.set_value("calendar","weather",sim.weather)
	cfg.set_value("calendar","month",sim.month)
	cfg.set_value("calendar","elapsed",sim.day_t)
	cfg.set_value("calendar","platform",platform_gems)
	cfg.set_value("wallet", "money", sim.money)
	cfg.set_value("sales", "units", sim.units_sold)
	cfg.set_value("sales", "price_pct", sim.price_pct)
	for id in owned: cfg.set_value("owned",id,true)
	cfg.set_value("research","tickets",research_tickets)
	cfg.set_value("research","labs",labs)
	for id in wall_slots: cfg.set_value("walls",id,wall_slots[id])
	for id in outdoor.spots: cfg.set_value("outside",id,outdoor.spots[id])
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
	if id=="floor_work": return true
	if id=="car_center": return owned.has(id)
	if id.begins_with("home:"): return false   # 집 선물은 여러 번 살 수 있다
	if id in sim.LIFTS: return sim.merchant.floors>1
	if id==sim.BELT: return false   # 강화해서만 얻는다
	if id in sim.merchant.ADS: return owned.has(id)
	if sim.cheat and not id in ["permit","ticket"] and not sim.STORAGE.get(id,"") in sim.AUTO_STORAGE: return true  # 확인용 치트 (확장권·공고권은 살 수 있게)
	if id in sim.CORNERS: return owned.has(id)
	if id in sim.STORE_FIXTURES: return owned.has(id)  # 장사꾼에게 사고 → 연구해야 열림
	if id=="arcade": return true   # 문방구 앞 오락기는 구멍가게 때부터
	if id=="counter_deluxe": return sim.members.size()>=20
	if sim.STORAGE.get(id,"") in sim.AUTO_STORAGE: return false  # 발주 목록에 안 나옴 (저절로 채움)
	if sim.STORAGE.get(id,"") in ["coffee","slush"]:  # 기계 물품: 그 기계를 놓으면 열림
		return sim.furniture.any(func(f): return f.get("storage","")==sim.STORAGE[id])
	if sim.merchant.expanded and id in sim.merchant.FURNITURE and not id in sim.merchant.GOOD: return true
	return id in ["counter","shelf","candy","Platform"] or owned.has(id)

## 이 코너를 연구할 수 있는 가게 크기인지
func corner_open(id: String) -> bool:
	return sim.merchant.large_mart or (sim.merchant.mart and id in ["corner_meat","corner_produce"])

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
## 처음 몇 개는 금방 끝난다: 초반에 휘몰아치게 (대표님 2026-12-26)
const FIRST_LABS := [10.0,15.0,20.0,30.0,40.0]
func research_time(id: String) -> float:
	if sim.merchant.expanded or not (id in PRICES or id in RESEARCH_COST): return 60.0
	var n: int = labs.size()+owned.keys().filter(func(k): return k in PRICES or k in RESEARCH_COST).size()
	return FIRST_LABS[n] if n < FIRST_LABS.size() else 60.0

func _running(id: String) -> Dictionary:
	for job in labs:
		if job.id == id: return job
	return {}

func tick_research(dt: float) -> void:
	if labs.is_empty(): return
	var real: float = dt if sim.closed else dt / maxf(Engine.time_scale, 0.01)   # 퇴근한 밤은 밤 길이만큼 나아간다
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
	save()
	var title: String = sim._item(id).name if not sim._item(id).is_empty() else (sim.label_of(id) if sim.equipment(id) or id=="car_center" else ITEMS.filter(func(it): return it[0]==id).map(func(it): return it[1]).front())
	sim.notice.researched(id,title)
	# 연구 창이 열려 있으면 끝난 연구를 목록에서 바로 뺀다
	if card and researching and modal.visible: open_research(research_tab)
	refresh()
	sim._refresh_ui()

func give_gems(pos: Vector2, amount: int) -> void:
	gems += amount
	if sim.get("records"): sim.records.gems(amount)
	sim.goals.missions.add("gems",amount)
	flying_gems += amount
	sim.get_parent().fly_reward(pos,sim.gem_label,amount,Color("83eaff"),func():
		ShopAudio.play("gem")
		flying_gems -= amount
		_refresh_gem_label())
	refresh()
	sim._refresh_ui()


# Coordinates are in yard space. Approach via the gap beside the platform.
func reserve(cu: Dictionary) -> void:
	if outdoor.gone("Platform"): return
	var options := []
	if built.has("ParasolSet"): options.append_array([0,1])
	options.append_array([2,3])
	for other in sim.customers: options.erase(other.get("seat",-1))
	if options.is_empty(): return
	var i: int = options.pick_random()
	if outdoor.routed():
		_reserve_moved(cu,i)
		return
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

## 바깥 물건을 옮겨 놓았으면 그 사이로 길을 찾아 앉으러 간다. 막힌 의자에는 안 간다
func _reserve_moved(cu: Dictionary, i: int) -> void:
	var cell: float = sim.get_parent().CELL
	var spot: Node3D = yard.get_node("ParasolSet" if i<2 else "Platform")
	var side_x := -1.0 if i==0 else 1.0
	var goal: Vector3 = spot.to_global(Vector3(2.29*side_x,1.115,0)) if i<2 else spot.position+Vector3(1.58,1.34,1.32 if i==2 else -1.32)
	var way: Array = outdoor.route(Vector2(goal.x,maxf(goal.z,spot.position.z)+1.55) if i<2 else Vector2(spot.position.x+2.5,goal.z))
	if way.is_empty(): return
	cu.seat = i
	cu.goal = goal
	cu.facing = spot.basis*Vector3(-side_x,0,0.32) if i<2 else Vector3.RIGHT
	cu.state = "to_seat"
	cu.path = ([Vector2(2.4,15.7)]+way).map(func(v): return v/cell+Vector2(3,3))
	cu.backtrack = cu.path.slice(1,-1)
	cu.backtrack.reverse()
	var gate: Vector2 = way[0]
	cu.backtrack[-1] = Vector2(gate.x-(0.0 if cu.end>3 else 2.0),12.9 if cu.end<=3 else 15.7)/cell+Vector2(3,3)
	var street: Array = sim.street_route(cu,false)
	if cu.end>3: street[0] = Vector2(gate.x+1.0,15.7)/cell+Vector2(3,3)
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
	if platform and before == 0.0:
		sim.contest.add(sim,"bench")
		sim._save_stock()
	if before < 0.55 and cu.rest_time >= 0.55 and randf() < PLATFORM_CHANCE:
		if platform: platform_gems += 1
		give_gems(cu.pos,1)
		sim._save_stock()
	if cu.rest_time >= 6.0:
		cu.state = "return_walk"
		cu.path = cu.backtrack
		cu.erase("seat")

## 벽 장식 (대표님 2026-12-24: 번호 고르기 말고 벽에 직접). 자리는 (벽, 벽을 따라, 높이). 벽 0은 왼쪽, 1은 뒤쪽
const WALL_HANG := {"pendulum_clock":2.86,"wood_window":3.14}   # 처음 걸리는 높이. 나머지는 3.62
const WALL_BOX := {"wall_calendar":Rect2(-0.955,-1.155,1.91,2.627),"wall_clock":Rect2(-1.07,-1.07,2.14,2.14),
	"pendulum_clock":Rect2(-0.808,-1.938,1.615,3.944),"wood_window":Rect2(-1.124,-1.432,2.247,2.864)}
const WALL_TOP := 5.1   # 이 위로는 마트의 빨간 띠
const WALL_FOOT := 0.45   # 이 아래는 걸레받이

## 예전 저장은 (벽, 칸 번호)였다
func wall_spot(id: String, saved) -> Variant:
	if saved is Vector3: return saved
	if saved is Vector2i and saved.x in [0,1]: return Vector3(saved.x,(saved.y-3)*sim.get_parent().CELL,WALL_HANG.get(id,3.62))
	return null

func wall_rect(id: String, spot: Vector3) -> Rect2:
	var box: Rect2 = WALL_BOX[id]
	return Rect2(Vector2(spot.y,spot.z)+box.position*WALL_SCALE[id],box.size*WALL_SCALE[id])

## 벽 밖으로 나가지 않게 당긴 자리
func wall_fit(id: String, spot: Vector3) -> Vector3:
	var shop = sim.get_parent()
	var r := wall_rect(id,spot)
	var far: float = 10.5+(shop.extension if spot.x==0 else shop.extension_x)
	spot.y += maxf(-10.5-r.position.x,0)+minf(far-r.end.x,0)
	spot.z += maxf(WALL_FOOT-r.position.y,0)+minf(WALL_TOP-r.end.y,0)
	return spot

func wall_free(id: String, spot: Vector3) -> bool:
	var r := wall_rect(id,spot)
	for other in wall_slots:
		if other!=id and wall_slots[other].x==spot.x and r.intersects(wall_rect(other,wall_fit(other,wall_slots[other]))): return false
	return true

## 처음 걸 자리: 뒤쪽 벽 가운데부터 빈 곳을 찾는다
func wall_room(id: String) -> Variant:
	var shop = sim.get_parent()
	for side in [1,0]:
		var wide: float = shop.extension_x if side==1 else shop.extension
		for i in 80:
			var step := (i+1)/2*0.5*(1 if i%2 else -1)
			var spot := Vector3(side,wide*0.5+step,WALL_HANG.get(id,3.62))
			if wall_fit(id,spot)==spot and wall_free(id,spot): return spot
	return null

func pose_wall(id: String, spot: Vector3) -> void:
	var shop = sim.get_parent()
	var obj: Node3D = wall_models[id]
	# 편의점 벽만 안쪽으로 조금 들어가 있다
	var inset := -0.09 if sim.merchant.expanded and not sim.merchant.mart else 0.02
	obj.rotation.y = PI/2 if spot.x==0 else 0.0
	obj.position = Vector3(-10.8+inset,spot.z,-spot.y) if spot.x==0 else Vector3(spot.y,spot.z,-10.8-shop.extension+inset)

func sync_walls() -> void:
	var shop = sim.get_parent()
	for id in wall_models.keys():
		if not wall_slots.has(id):
			wall_models[id].queue_free()
			wall_models.erase(id)
	for id in wall_slots:
		if not wall_models.has(id):
			wall_models[id] = shop.model("furniture/"+id)
			wall_models[id].scale = Vector3.ONE * WALL_SCALE[id]
		pose_wall(id,wall_fit(id,wall_slots[id]))

## 가게를 줄여서 벽 장식끼리 겹치게 됐으면 빈 벽으로 옮긴다. 자리가 없으면 떼어 둔다 (산 것은 그대로)
func tidy_walls() -> void:
	for id in wall_slots.keys():
		var spot := wall_fit(id,wall_slots[id])
		if wall_free(id,spot): continue
		var other = wall_room(id)
		if other == null:
			wall_slots.erase(id)
			built.erase(id)
		else: wall_slots[id] = other
	sync_walls()

func hang_wall(id: String, spot: Vector3) -> bool:
	if id not in WALL_SCALE or not owned.has(id): return false
	spot = wall_fit(id,spot)
	if not wall_free(id,spot): return false
	wall_slots[id] = spot
	built[id] = true
	sync_walls()
	return true

func take_wall(id: String) -> void:
	wall_slots.erase(id)
	built.erase(id)
	sync_walls()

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
	var ticket: String = sim.merchant.permit_ticket()
	UIArt.badge(row,"art:"+ticket,load(sim._icon_path(ticket)),sim.merchant.TICKET)
	var name_label: Label = sim._catalog_caption(row,sim.merchant.next_store()+" 확장 공사",Rect2(54,0,190,46),15)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var b := action_button(row,Rect2(row.size.x-96,9,88,28),"")
	UIArt.button(b)
	UIArt.orange_text(b)
	var fees: HBoxContainer = sim._price_row(b,Rect2(0,0,88,24),sim.merchant.build_cost(),"coin","",11 if sim.merchant.large_mart else 13)
	fees.name = "Price"
	sim._catalog_price(fees)
	UIArt.orange_text(fees.get_node("Amount"))
	if sim.merchant.mart:
		expansion_font(name_label,0.10)
		expansion_font(fees.get_node("Amount"),0.04)
		b.add_theme_font_size_override("font_size",15)
		b.get_theme_stylebox("disabled").content_margin_left = 0.5
		fees.add_theme_constant_override("separation",3)
	b.pressed.connect(sim.merchant.start)
	sim.notice.explain(b,sim.merchant.why_not)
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
