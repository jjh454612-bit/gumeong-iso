extends Node

const ITEMS := [
	["ParasolSet","파라솔 세트","의자 두 자리",30],
	["SandwichBoard","입간판","가게 앞 안내판",10],
	["Streetlamp","가로등","두 곳에 설치",15],
	["Flowerpot","꽃화분","세 곳에 설치",8],
	["Mailbox","우편함","빨간 우편함",7],
	["Doormat","발매트","출입구 장식",5],
]
var save_path: String
const START_GEMS := 10
const PRICES := {"fridge":20,"freezer":25,"pen":5,"eraser":5,"note":5,"snack":5,"ramen":5,"drink":5,"icecream":5}
var gems := START_GEMS
var owned := {}
var built := {}
var shopping := false
var card: Panel
const FIXTURES := [
	["shelf","진열대","과자 · 문구 진열"],
	["fridge","냉장고","음료 보관"],
	["freezer","냉동고","아이스크림 보관"]
]
var sim
var yard: Node3D
var modal: ColorRect
var buttons := {}
var note: Label

func setup(game, outside: Node3D) -> void:
	sim = game
	yard = outside
	var cfg := ConfigFile.new()
	if cfg.load(save_path) == OK:
		sim.display_order = cfg.get_value("stock","display_order",[])
		sim.money = maxi(0, cfg.get_value("wallet", "money", sim.money))
		gems = maxi(0,cfg.get_value("wallet","gems",START_GEMS))
		for id in PRICES.keys()+ITEMS.map(func(item): return item[0]):
			if cfg.get_value("owned",id,false) == true: owned[id] = true
		for it in sim.ITEMS:
			if not unlocked(it.id): continue
			sim.warehouse[it.id] = maxi(0, cfg.get_value("stock", it.id, 0))
			var remaining: int = cfg.get_value("delivery", it.id, 0)
			if remaining > 0:
				sim.pending[it.id] = {"amount":remaining, "remaining":remaining,
					"time":sim.DELIVERY_TIME, "free":cfg.get_value("free", it.id, false)}
		# 이전 버전에서는 야외 장식을 사면 바로 설치됐다.
		for item in ITEMS:
			var id: String = item[0]
			if owned.has(id) and cfg.get_value("built",id,true): built[id] = true
	yard.get_node("Platform").show()
	modal = ColorRect.new()
	modal.theme = sim.mode_btn.theme
	modal.color = Color("31203580")
	modal.size = Vector2(360,sim.SH)
	modal.hide()
	sim.mode_btn.get_parent().add_child(modal)
	refresh()

func action_button(parent: Control, area: Rect2, title: String) -> Button:
	var b := Button.new()
	sim._gold_btn(b)
	b.add_theme_font_size_override("font_size",14)
	b.position = area.position
	b.size = area.size
	b.text = title
	parent.add_child(b)
	return b

func open(store: bool) -> void:
	shopping = store
	if card:
		modal.remove_child(card)
		card.queue_free()
	buttons.clear()
	var rows := []
	for item in FIXTURES + ITEMS:
		if (store and item[0]!="shelf") or (not store and unlocked(item[0])):
			rows.append(item)
	var height := 143 + 46*rows.size()
	card = sim._plate(modal,Rect2(16,(sim.SH-height)/2,328,height),"fff1d6","c97e4d")
	sim._caption(card,"다이아 상점" if store else "건설",Rect2(0,9,328,31),20)
	note = sim._caption(card,"",Rect2(0,41,328,23),13)
	var tip := "구매하면 건설 목록에 영구 추가돼요" if store else "상점에서 사면 건설 목록에 추가돼요"
	if store: sim._caption(card,tip,Rect2(0,64,328,20),12)
	else:
		action_button(card,Rect2(83,63,162,26),"기존 설비 이동").pressed.connect(build.bind("move"))
	var y := 90
	for item in rows:
		var id: String = item[0]
		var row: Panel = sim._plate(card,Rect2(12,y,304,43),"fffdf5","f3d9b3")
		sim._caption(row,item[1],Rect2(0,0,100,41),14)
		var info: Label = sim._caption(row,item[2],Rect2(96,0,112,41),12)
		info.modulate = Color("ffffffbf")
		var b := action_button(row,Rect2(211,3,87,35),"")
		if store:
			b.add_theme_constant_override("icon_max_width",20)
			b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			b.pressed.connect(purchase.bind(id))
		else:
			b.pressed.connect(build.bind(id))
		buttons[id] = b
		y += 46
	action_button(card,Rect2(35,y+2,124,37),"건설로" if store else "상점으로").pressed.connect(open.bind(not store))
	action_button(card,Rect2(169,y+2,124,37),"닫기").pressed.connect(modal.hide)
	refresh()
	modal.show()

func build(id: String) -> void:
	if shopping or (id!="move" and not unlocked(id)): return
	if id=="move" or id in sim.EQUIPMENT:
		if sim.get_parent().delivery.busy:
			note.text = "배송이 끝나면 배치할 수 있어요"
			return
		modal.hide()
		sim._set_mode("edit")
		if id!="move": sim.get_parent().layout.add_fixture(id)
	elif not built.has(id):
		built[id] = true
		if not save():
			built.erase(id)
			note.text = "설치를 저장하지 못했어요"
			return
		refresh()

func price_of(id: String) -> int:
	for item in ITEMS:
		if item[0]==id: return item[3]
	return PRICES.get(id,-1)

func refresh() -> void:
	sim.gem_label.text = sim._money_short(gems)
	sim.order_alert.visible = sim.ITEMS.any(func(it):
		return not unlocked(it.id) and gems >= price_of(it.id))
	sim.build_alert.visible = sim.EQUIPMENT.any(func(id):
		return unlocked(id) and not sim.installed(id)) or ITEMS.any(func(item):
		return unlocked(item[0]) and not built.has(item[0]))
	for item in ITEMS:
		var id: String = item[0]
		for node in yard.get_children():
			if str(node.name).begins_with(id) or (id=="Flowerpot" and node.name==&"RightPot"):
				node.visible = built.has(id)
	if not card: return
	note.text = "보유 %d 다이아   ·   손님이 앉으면 +1" % gems if shopping else "매장 설비는 배치 완료를 눌러 저장하세요"
	for id in buttons:
		var b: Button = buttons[id]
		if shopping:
			var price := price_of(id)
			b.disabled = unlocked(id) or gems<price
			b.icon = null if unlocked(id) else sim._hud("gem")
			b.text = "구매 완료" if unlocked(id) else str(price)
		elif id in sim.EQUIPMENT:
			b.text = sim._comma(sim.FIXTURE_COST[id])+"원"
			b.disabled = sim.money<sim.FIXTURE_COST[id]
		else:
			b.disabled = built.has(id)
			b.text = "설치됨" if b.disabled else "설치"
func save() -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("stock","display_order",sim.display_order)
	cfg.set_value("wallet","gems",gems)
	cfg.set_value("wallet", "money", sim.money)
	for id in owned: cfg.set_value("owned",id,true)
	for item in ITEMS: cfg.set_value("built",item[0],built.has(item[0]))
	for it in sim.ITEMS:
		var count: int = sim._stock_count(it.id) + sim.warehouse.get(it.id, 0)
		# 재시작하면 계산 전 손님이 사라지므로 집어 든 물건을 재고에 포함한다.
		for cu in sim.customers:
			if cu.state in ["topay", "pay"] and cu.item != null and cu.item.get("id") == it.id:
				count += 1
		if count > 0: cfg.set_value("stock", it.id, count)
	for id in sim.pending:
		cfg.set_value("delivery", id, sim.pending[id].remaining)
		cfg.set_value("free", id, sim.pending[id].free)
	return cfg.save(save_path)==OK

func unlocked(id: String) -> bool:
	return id in ["counter","shelf","candy","Platform"] or owned.has(id)

func purchase(id: String) -> void:
	if unlocked(id): return
	if not sim._item(id).is_empty() and sim.needs_fixture(id)!="":
		sim._hint(sim.needs_fixture(id))
		return
	var price := price_of(id)
	if price<0 or gems<price: return
	gems -= price
	owned[id] = true
	var product: bool = not sim._item(id).is_empty()
	if product:
		sim.pending[id] = {"amount":sim.FIRST_LOAD, "remaining":sim.FIRST_LOAD,
			"time":sim.DELIVERY_TIME, "free":true}
	if not save():
		if product: sim.pending.erase(id)
		gems += price
		owned.erase(id)
		if note: note.text = "저장할 수 없어 구매를 취소했어요"
		sim._hint("저장할 수 없어 구매를 취소했어요")
		return
	if product: sim._send_truck()
	refresh()
	sim._refresh_ui()

func reward() -> void:
	gems += 1
	refresh()
	sim._refresh_ui()
	if not save(): sim._hint("다이아 저장 실패")

# Coordinates are in yard space. Approach via the gap beside the platform.
func reserve(cu: Dictionary) -> void:
	var options := []
	if built.has("ParasolSet"): options.append_array([0,1])
	options.append_array([2,3])
	for other in sim.customers: options.erase(other.get("seat",-1))
	if options.is_empty(): return
	var i: int = options.pick_random()
	var route := [Vector2(0,(sim.WALK_R-3)*sim.get_parent().CELL)]
	var goal: Vector3
	var facing: Vector3
	if i<2:
		var side := -1.0 if i==0 else 1.0
		var parasol: Node3D = yard.get_node("ParasolSet")
		goal = parasol.to_global(Vector3(2.29*side,1.115,0))
		facing = parasol.basis * Vector3(-side,0,0.32)
		route.append_array([Vector2(15.85,14.2),Vector2(15.85,3.6),Vector2(goal.x,goal.z+1.55)])
	else:
		goal = yard.get_node("Platform").position+Vector3(1.58,1.34,1.32 if i==2 else -1.32)
		facing = Vector3.RIGHT
		route.append_array([Vector2(15.85,14.2),Vector2(15.85,goal.z)])
	cu.seat = i
	cu.goal = goal
	cu.facing = facing
	cu.state = "to_seat"
	cu.path = route.map(func(v): return v/sim.get_parent().CELL+Vector2(3,3))
	cu.backtrack = cu.path.duplicate()
	cu.backtrack.reverse()
	cu.backtrack.pop_front()
	cu.backtrack.append(Vector2(cu.end,sim.WALK_R))

func rest_step(cu: Dictionary, dt: float) -> void:
	if cu.state=="to_seat":
		cu.state = "rest"
		cu.rest_time = 0.0
	var before: float = cu.rest_time
	cu.rest_time += dt
	if before < 0.55 and cu.rest_time >= 0.55:
		reward()
		sim.get_parent().popup("다이아 +1",Vector2i(cu.pos),Color("83eaff"))
	if cu.rest_time >= 6.0:
		cu.state = "return_walk"
		cu.path = cu.backtrack
		cu.erase("seat")
