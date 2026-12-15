extends Node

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
var flying_gems := 0
var owned := {}
var built := {}
const RESEARCH := ["pen","eraser","note","drink","icecream","fridge","freezer"]
var researching := false
var card: Control
const FIXTURES := [
	["counter","직원 계산대","직원 필요"],
	["shelf","진열대","과자 · 문구 진열"],
	["fridge","냉장고","음료 보관"],
	["freezer","냉동고","아이스크림 보관"]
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
		sim.contest.data = cfg.get_value("calendar","contest",{})
		sim.weather = cfg.get_value("calendar","weather",sim.weather)
		sim.staff.restore(cfg)
		if sim.merchant.expanded:
			sim.first_row = -sim.merchant.EXTRA_ROWS
			sim.COLS = 7 + sim.merchant.EXTRA_COLS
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
		sim.display_order = cfg.get_value("stock","display_order",[])
		sim.money = cfg.get_value("wallet", "money", sim.money)
		sim.units_sold = cfg.get_value("sales", "units", {})
		gems = maxi(0,cfg.get_value("wallet","gems",START_GEMS))
		sim.year = maxi(1,cfg.get_value("calendar","year",sim.year))
		sim.month = clampi(cfg.get_value("calendar","month",sim.month),1,12)
		sim.day_t = clampf(cfg.get_value("calendar","elapsed",0.0),0.0,sim.DAY_LEN)
		platform_gems = clampi(cfg.get_value("calendar","platform",0),0,PLATFORM_LIMIT)
		for id in sim.merchant.SPECIAL+sim.merchant.FURNITURE.keys()+PRICES.keys()+THRESHOLDS.keys()+ITEMS.map(func(item): return item[0]):
			if cfg.get_value("owned",id,false) == true: owned[id] = true
		for it in sim.ITEMS:
			if not unlocked(it.id): continue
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
	modal.color = Color("31203580")
	modal.size = Vector2(360,sim.SH)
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
	if is_instance_valid(card) and card.get_parent()==modal:
		modal.remove_child(card)
		card.queue_free()
	buttons.clear()
	note = null

func open_audio() -> void:
	clear_card()
	researching = false
	card = sim._art(modal,"menu_panel",Rect2(63,(sim.SH-148)/2,234,148))
	var close := Button.new()
	close.flat = true
	close.position = Vector2(180,10)
	close.size = Vector2(40,40)
	sim._icon(close,"close",5,5,30)
	close.pressed.connect(modal.hide)
	card.add_child(close)
	for i in 2:
		var b := action_button(card,Rect2(35+i*90,52,74,66),"")
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.icon = load("res://audio/music.svg" if i == 0 else "res://audio/speaker.svg")
		var slash := TextureRect.new()
		slash.texture = preload("res://audio/off.svg")
		slash.position = Vector2(17,13)
		slash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(slash)
		slash.visible = not (ShopAudio.music_on if i == 0 else ShopAudio.effects_on)
		b.pressed.connect(func():
			ShopAudio.toggle(i == 0)
			slash.visible = not slash.visible)
	modal.show()

func open_research(outdoor := false) -> void:
	clear_card()
	researching = true
	var height := minf(534, sim.SH - sim.SAFE - 16)
	card = sim._art(modal,"menu_panel",Rect2(13,maxf(sim.SAFE,(sim.SH-height)/2),334,height))
	sim._caption(card,"물품 연구",Rect2(0,15,334,36),20)
	var close := Button.new()
	close.flat = true
	close.position = Vector2(278,15)
	close.size = Vector2(38,38)
	sim._icon(close,"close",4,4,30)
	close.pressed.connect(modal.hide)
	card.add_child(close)
	for i in 2:
		var tab := action_button(card,Rect2(20+i*149,54,145,36),["물품 · 가구","장식"][i])
		if outdoor == (i == 1):
			for state in ["normal","hover","pressed"]:
				tab.add_theme_stylebox_override(state,sim._soft("8ddfc5","368377"))
		tab.pressed.connect(open_research.bind(i == 1))
	var available := RESEARCH.duplicate()
	for id in THRESHOLDS:
		if sim.members.size() >= THRESHOLDS[id] or unlocked(id): available.append(id)
	if not outdoor and sim.research_unread:
		sim.research_unread = false
		sim.set_regular_alert(sim.regular_unread)
		sim._save_stock()
	var count: int = ITEMS.size() if outdoor else available.size()
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(22,96)  # 목록을 오른쪽으로 (대표님)
	scroll.size = Vector2(304,height-118)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(scroll)
	var list := Control.new()
	var step := 59
	list.custom_minimum_size = Vector2(290,step*count)
	scroll.add_child(list)
	for i in count:
		var id: String = ITEMS[i][0] if outdoor else available[i]
		var y := step*i
		var row: Panel = sim._plate(list,Rect2(0,y,290,step-4),"fffaf0","edc991")
		var title: String
		if outdoor or id in sim.EQUIPMENT:
			title = ITEMS[i][1] if outdoor else sim.NAMES[id]
			var icon := TextureRect.new()
			icon.texture = preview_texture(id)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			var icon_width := 56 if id == "Doormat" else 84
			icon.position = Vector2(34-icon_width/2,3)
			icon.size = Vector2(icon_width,step-10)
			row.add_child(icon)
		else:
			title = sim._item(id).name
			sim._art(row,id,Rect2(12,(step-48)/2,44,44))
		sim._caption(row,title,Rect2(65,0,120,step-4),15).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var b: Button = sim._menu_row()
		b.position = Vector2(191,(step-42)/2)
		b.size = Vector2(95,38)
		row.add_child(b)
		sim._price_row(b,Rect2(0,0,95,38),price_of(id),"diamond","",15)
		sim._caption(b,"완료",Rect2(0,0,95,38),15).name = "Done"
		b.set_meta("title",title)
		b.pressed.connect(purchase.bind(id))
		buttons[id] = b
	refresh()
	modal.show()

func open_build_tab(index: int) -> void:
	clear_card()
	researching = false
	var extra := 54 if index==0 and (sim.merchant.permit or sim.merchant.remaining>0) else 0
	card = sim._plate(modal,Rect2(16,(sim.SH-386-extra)/2,328,386+extra),"fff1d6","b87042")
	sim._caption(card,"건설",Rect2(0,6,328,30),20)
	for i in 3:
		var tab := action_button(card,Rect2(12+i*102,40,100,38),["매장 설비","야외 시설","장식"][i])
		if index==i:
			for state in ["normal","hover","pressed"]:
				tab.add_theme_stylebox_override(state,sim._soft("8ddfc5","368377"))
		tab.pressed.connect(open_build_tab.bind(i))
	var fixtures := FIXTURES.duplicate()
	if unlocked("counter_deluxe"): fixtures.insert(1,["counter_deluxe","좋은 계산대",""])
	fixtures.insert(1,["move","기존 설비",""])
	for id in sim.STORE_FIXTURES:
		fixtures.append([id,sim.label_of(id),""])
	for kind in sim.merchant.FURNITURE:
		if unlocked(kind):
			var at := 1 if owned.has(kind) or kind=="shelf_metal" else fixtures.size()
			fixtures.insert(at,[kind,sim.label_of(kind),""])
	var groups := [fixtures,[ITEMS[0],ITEMS[2],ITEMS[4]],[ITEMS[1],ITEMS[3],ITEMS[5]]]
	for item in ITEMS:
		if item[0] in WALL_SCALE: groups[2].append(item)
	var items: Array = []
	for item in groups[index]:
		var key: String = item[0]
		if key != "move" and not unlocked(key):
			continue
		items.append(item)
	if items.is_empty():
		sim._caption(card,"아직 해금한 가구가 없어요",Rect2(0,155,328,28),16)
		sim._caption(card,"물품 연구에서 해금해 보세요",Rect2(0,185,328,24),13)
	if extra:
		var permit := action_button(card,Rect2(12,84,304,46),"")
		buttons.permit = permit
		permit.pressed.connect(sim.merchant.start)
		var fees: HBoxContainer = sim._price_row(permit,Rect2(0,0,304,46),sim.merchant.BUILD_COST,"coin","",14)
		sim._caption(fees,"  ·  착공",Rect2(),14)
	var sc := ScrollContainer.new()
	sc.position = Vector2(10,85+extra)
	sc.size = Vector2(310,218)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	card.add_child(sc)
	var body := Control.new()
	body.custom_minimum_size = Vector2(296,110*ceili(items.size()/2.0))
	sc.add_child(body)
	for i in items.size():
		var item: Array = items[i]
		var id: String = item[0]
		var b := action_button(body,Rect2(1+148*(i%2),110*floori(i/2.0),145,106),"")
		for state in ["normal","hover","pressed","disabled"]:
			var bg: String = {"normal":"fffdf6","hover":"fff5ca","pressed":"ffdf88","disabled":"e8dfd1"}[state]
			b.add_theme_stylebox_override(state,sim._soft(bg,"deb584",10))
		var icon := TextureRect.new()
		icon.texture = preview_texture(id)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position=Vector2(19,4)
		icon.size=Vector2(112,58)
		icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
		b.add_child(icon)
		sim._caption(b,item[1],Rect2(0,63,150,20),14)
		if id in WALL_SCALE: b.accessibility_name = item[1] + " 벽에 배치"
		if sim.equipment(id):
			sim._price_row(b,Rect2(0,82,145,20),sim.cost_of(id),"coin","",12)
		else:
			sim._caption(b,"",Rect2(0,82,145,20),12).name = "State"
		buttons[id]=b
		b.pressed.connect(build.bind(id))
	note=sim._caption(card,"",Rect2(0,302+extra,328,26),13)
	sim._price_row(note,Rect2(0,0,328,26),sim.money,"coin","보유 금액",13)
	action_button(card,Rect2(12,334+extra,150,40),"물품 연구").pressed.connect(open_research.bind(index != 0))
	action_button(card,Rect2(166,334+extra,150,40),"닫기").pressed.connect(modal.hide)
	refresh()
	modal.show()

func build(id: String) -> void:
	if researching or (id!="move" and not unlocked(id)): return
	if id in WALL_SCALE:
		open_wall(id)
	elif id=="move" or sim.equipment(id):
		if sim.get_parent().delivery.busy:
			note.get_node("Price").hide()
			note.text = "배송이 끝나면 배치할 수 있어요"
			return
		modal.hide()
		sim._set_mode("edit")
		if id!="move": sim.get_parent().layout.add_fixture(id)
	elif not built.has(id):
		built[id] = true
		if not save():
			built.erase(id)
			note.get_node("Price").hide()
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
	return RESEARCH_COST.get(id,PRICES.get(id,-1))

func _refresh_gem_label() -> void:
	sim.gem_label.text = sim._money_short(maxi(0, gems - flying_gems))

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
			var done := unlocked(id)
			b.disabled = done or gems < price_of(id)
			b.get_node("Price").visible = not done
			b.get_node("Done").visible = done
			b.accessibility_name = str(b.get_meta("title")) + (" 완료" if done else " 다이아 " + sim._comma(price_of(id)))
		return
	if not note: return
	note.text = ""
	note.get_node("Price").show()
	note.get_node("Price/Amount").text = sim._comma(sim.money)
	for id in buttons:
		var b: Button = buttons[id]
		if id=="permit":
			var busy: bool = sim.merchant.remaining>0
			b.get_node("Price").visible = not busy
			b.disabled = busy or not sim.merchant.permit or sim.money<sim.merchant.BUILD_COST
			b.text = "확장 공사 중" if busy else ""
			continue
		if sim.equipment(id):
			b.accessibility_name = "%s %s원" % [sim.label_of(id),sim._comma(sim.cost_of(id))]
			b.disabled=sim.money<sim.cost_of(id)
			b.get_node("Price/Amount").text=sim._comma(sim.cost_of(id)) + (" · 부족" if b.disabled else "")
		elif id=="move":
			b.get_node("State").text="이동 · 회전"
		elif id in WALL_SCALE:
			b.get_node("State").text="이동 · 보관" if built.has(id) else "벽에 배치"
		else:
			b.disabled=built.has(id)
			b.get_node("State").text="설치됨" if b.disabled else "바로 설치"

func save() -> bool:
	var cfg := ConfigFile.new()
	sim.merchant.write(cfg)
	sim.staff.write(cfg)
	cfg.set_value("guests", "satisfied", sim.purchases)
	cfg.set_value("guests","members",sim.members)
	cfg.set_value("guests","favorites",sim.favorites)
	cfg.set_value("guests","research_unread",sim.research_unread)
	cfg.set_value("built","counter_deluxe",built.has("counter_deluxe"))
	cfg.set_value("guests", "unread", sim.regular_unread)
	cfg.set_value("stock", "slots", sim.furniture.map(func(f): return f.get("slots", [])))
	cfg.set_value("wallet","gems",gems)
	cfg.set_value("calendar","year",sim.year)
	cfg.set_value("calendar","contest",sim.contest.data)
	cfg.set_value("calendar","weather",sim.weather)
	cfg.set_value("calendar","month",sim.month)
	cfg.set_value("calendar","elapsed",sim.day_t)
	cfg.set_value("calendar","platform",platform_gems)
	cfg.set_value("wallet", "money", sim.money)
	cfg.set_value("sales", "units", sim.units_sold)
	for id in owned: cfg.set_value("owned",id,true)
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
	if id in sim.STORE_FIXTURES: return true
	if id=="counter_deluxe": return sim.members.size()>=20
	if id=="ramen": return false
	if sim.merchant.expanded and id in sim.merchant.FURNITURE: return true
	return id in ["counter","shelf","candy","Platform"] or owned.has(id)

func purchase(id: String) -> void:
	if unlocked(id) or not buttons.has(id): return
	if not researching: return
	var price := price_of(id)
	if price<0 or gems<price: return
	var product: bool = not THRESHOLDS.has(id) and not sim._item(id).is_empty()
	if product and sim.needs_fixture(id):
		sim.show_fixture_notice(id)
		return
	gems -= price
	owned[id] = true
	if product:
		var n: int = sim._order_amount(id, sim.FIRST_LOAD)
		sim.pending[id] = {"amount":n, "remaining":n, "time":sim.DELIVERY_TIME, "free":true}
	if not save():
		if product: sim.pending.erase(id)
		gems += price
		owned.erase(id)
		if note: note.text = "저장할 수 없어 구매를 취소했어요"
		sim._hint("저장할 수 없어 구매를 취소했어요")
		return
	ShopAudio.play("unlock")
	if product: sim._send_truck()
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
		route.append_array([Vector2(15.85 + shift,3.6),Vector2(goal.x,goal.z+1.55)])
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
func move_seats(shift: float) -> void:
	var cells: float = shift / sim.get_parent().CELL
	for cu in sim.customers:
		if cu.state not in ["to_seat", "rest", "return_walk"]: continue
		cu.goal.x += shift
		if cu.pos.x > 6.5: cu.pos.x += cells
		if cu.state == "to_seat":
			for i in cu.path.size():
				if cu.path[i].x > 6.5: cu.path[i].x += cells
		# 귀가 중에는 남은 경로와 복귀 경로가 같은 배열이다.
		var count: int = cu.backtrack.size() - cu.street_count
		if cu.end > 3: count += 1
		for i in count:
			cu.backtrack[i].x += cells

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
	var step := 125 if wall_count(0)>7 else 78
	var bottom := 66 + 2*step
	var height := bottom + 76
	card = sim._plate(modal,Rect2(16,(sim.SH-height)/2,328,height),"fff1d6","b87042")
	var title: String = ITEMS.filter(func(item): return item[0]==id)[0][1]
	sim._caption(card,title+" 배치",Rect2(0,9,328,32),19)
	sim._caption(card,"걸고 싶은 칸을 누르세요",Rect2(0,41,328,22),14)
	for side in 2:
		var y := 67 + side*step
		var label := "왼쪽 벽   ·   입구에서 안쪽으로" if side==0 else "뒤쪽 벽   ·   왼쪽에서 오른쪽으로"
		sim._caption(card,label,Rect2(0,y,328,25),14)
		for i in wall_count(side):
			var slot := Vector2i(side,i)
			var current = wall_slots.find_key(slot)
			var b := action_button(card,Rect2(12+44*(i%7),y+28+47*(i/7),40,42),str(i+1))
			b.accessibility_name = label+" %d번"%(i+1)
			if current:
				b.text = ""
				b.disabled = true
				b.icon = preview_texture(current)
				b.expand_icon = true
				b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
				b.accessibility_name += " " + ITEMS.filter(func(item): return item[0]==current)[0][1]
				if current == id:
					b.add_theme_stylebox_override("disabled",sim._soft("8ddfc5","368377"))
			else:
				b.pressed.connect(place_wall.bind(id,slot))
	sim._caption(card,"키가 큰 가구 뒤에 걸면 가려질 수 있어요",Rect2(0,bottom,328,22),12)
	var store := action_button(card,Rect2(13,bottom+25,148,40),"보관")
	store.disabled = not wall_slots.has(id)
	store.pressed.connect(place_wall.bind(id,Vector2i(-1,-1)))
	action_button(card,Rect2(167,bottom+25,148,40),"뒤로").pressed.connect(open_build_tab.bind(2))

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
