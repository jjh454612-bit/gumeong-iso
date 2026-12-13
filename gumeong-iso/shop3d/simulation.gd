extends "res://main.gd"

const GUESTS := ["rabbit", "bear", "penguin", "turtle", "chick", "dog", "gcat", "hamster", "wdog", "wcat", "sheep", "deer", "tiger", "lion", "elephant", "cheetah", "horse", "otter", "seaotter", "fennec", "arcticfox", "pig"]
const Decor = preload("res://shop3d/decor.gd")
var decor: Decor
var decor_path := "user://shop_decor_v1.cfg"
var next_guest := 0
var display_order := []
const FIXTURE_COST := {"shelf":500,"fridge":1000,"freezer":1500}
const PER_PRODUCT := 10 * 2

func _build_room() -> void:
	pass

func _unhandled_input(_event: InputEvent) -> void:
	pass

func _ready() -> void:
	super()
	decor = Decor.new()
	decor.save_path = decor_path
	add_child(decor)
	decor.setup(self,get_parent().get_node("Yard"))
	hide()
	cam.enabled = false
	restore_layout()
	var saved_order := display_order.duplicate()
	display_order.clear()
	for id in saved_order:
		if decor.unlocked(id) and not _item(id).is_empty(): assign_product(id)
	decor.refresh()
	_refill()
	_refresh_ui()
	if not pending.is_empty(): _send_truck.call_deferred()
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if furniture.size()==1: _hint("건설에서 진열대를 놓아 주세요")

func _initial_furniture() -> void:
	_add_furniture("counter",counter_cell).turn = 0

const EQUIPMENT := ["shelf","fridge","freezer"]
const STORAGE := {"drink":"fridge","icecream":"freezer"}

func installed(kind: String) -> bool:
	return furniture.any(func(f): return f.kind==kind)

func make_fixture(kind: String) -> Dictionary:
	var f := {"kind":kind,"cell":Vector2i.ZERO,"turn":0,"flip":false,"want":[],"slots":[]}
	# 두 개씩 연속된 낱개 인덱스가 화면의 한 칸이다.
	f.want.resize(PER_PRODUCT * (2 if kind=="shelf" else 1))
	f.want.fill("" if kind=="shelf" else ("drink" if kind=="fridge" else "icecream"))
	f.slots.resize(f.want.size())
	f.slots.fill("")
	return f

func free_section() -> Dictionary:
	for f in furniture:
		if f.kind=="shelf" and f.want.has(""): return f
	return {}

func assign_product(id: String) -> void:
	if STORAGE.has(id) or super._max_count(id)>0: return
	var f := free_section()
	if f.is_empty(): return
	var start: int = f.want.find("")
	display_order.append(id)
	for j in range(start,start+PER_PRODUCT): f.want[j]=id
	if f.has("model"): get_parent().fill_section(f,start)

func _refill() -> void:
	# 기존 저장 파일의 초과 품목은 창고에 남겨 뒀다가 증설 시 진열한다.
	assign_product("candy")
	for id in pending: assign_product(id)
	for it in ITEMS:
		if warehouse.get(it.id,0)>0: assign_product(it.id)
	super()

func _refresh_shelf(_f) -> void:
	# The 3D view updates individual products each frame.
	pass

func _max_count(id: String) -> int:
	if not decor or not decor.unlocked(id): return 0
	var capacity := super(id)
	if capacity==0 and not STORAGE.has(id) and not free_section().is_empty(): return PER_PRODUCT
	return capacity

func _spawn_customer() -> void:
	super()
	customers.back().animal = GUESTS[next_guest]
	next_guest = (next_guest + 1) % GUESTS.size()

func _update_customer(cu: Dictionary, dt: float) -> bool:
	if cu.path.is_empty():
		if cu.state in ["to_seat","rest"]:
			decor.rest_step(cu,dt)
			return true
		if cu.state=="return_walk": cu.state="away"
	var previous: String = cu.state
	if cu.get("taking",0.0)>0:
		cu.taking-=dt
		return true
	if not cu.path.is_empty():
		dt *= 0.30 if cu.animal == "turtle" else (0.46 if cu.animal in ["chick","hamster","penguin"] else 0.57)
	var alive := super(cu,dt)
	if previous=="exit" and cu.state=="away" and cu.item!=null:
		decor.reserve(cu)
	if previous=="pay" and cu.state=="exit":
		_save_stock()
	return alive

func _take_product(cu: Dictionary, slot: int) -> void:
	if cu.shelf.kind=="fridge":
		cu.taking = 0.54
		get_parent().take_drink(cu, slot)
	super(cu, slot)

func _float_text(t: String, at: Vector2, col: Color) -> void:
	get_parent().popup(t, pos_cell(at + Vector2(0, 36 if not t.ends_with("도착!") else 80)), col)

func _save_stock() -> void:
	if not decor.save(): _hint("재고를 저장하지 못했어요")

func _receive(id: String) -> void:
	super(id)
	_save_stock()

func _place_order(id: String, option: int) -> void:
	var before := money
	super(id, option)
	if money != before:
		_save_stock()
		_clear_order_hint()

func _send_truck() -> void:
	for id in pending: assign_product(id)
	get_parent().delivery.enqueue()

func needs_fixture(id: String) -> String:
	var kind: String = STORAGE.get(id,"shelf")
	if super._max_count(id)>0 or (kind=="shelf" and not free_section().is_empty()): return ""
	return NAMES[kind]+"를 설치하세요"

func _order(id: String) -> void:
	var missing := needs_fixture(id)
	if missing!="":
		_hint(missing)
		return
	if not decor.unlocked(id):
		decor.purchase(id)
		if pending.has(id):
			_hint("%s 첫 물량 %d개 무료 배송!" % [_item(id).name, FIRST_LOAD])
			_clear_order_hint()
		return
	if _max_count(id)==0: return
	super(id)

func _clear_order_hint() -> void:
	var message := hint_label.text
	await get_tree().create_timer(2.2).timeout
	if hint_label.text == message: _hint("")

func _tick_orders(_dt: float) -> void:
	# The driver commits each slot on arrival.
	pass

func _refresh_ui() -> void:
	super()
	if order_panel and order_panel.visible:
		for it in ITEMS:
			var row: Dictionary = order_rows[it.id]
			var btn: Button = row.btn
			var missing := needs_fixture(it.id)
			if missing!="" and not pending.has(it.id):
				btn.text = NAMES[STORAGE.get(it.id,"shelf")]+"\n필요"
				row.cnt.text = missing
				if warehouse.get(it.id,0)>0: row.cnt.text += " · 창고 %d개" % warehouse[it.id]
				btn.disabled=false
				row.hit.disabled=false
			elif not decor.unlocked(it.id):
				var price: int = Decor.PRICES[it.id]
				btn.icon = _hud("gem")
				btn.text = "%d\n해금" % price
				btn.disabled = decor.gems<price
				row.cnt.text = "첫 %d개 무료 배송" % FIRST_LOAD
		for id in pending:
			order_rows[id].tag.text = get_parent().delivery.status(id)

var layout_path := "user://shop_layout_v2.cfg"
const DIRS := [Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP,Vector2i.LEFT]

func _fcells(f, _at=null, _flip=null) -> Array:
	return [f.cell]

func _ffront(f) -> Vector2i:
	return DIRS[f.get("turn",0 if f.kind=="counter" else 1)]

func _owner_cell() -> Vector2i:
	var desk = _counter()
	return desk.cell - _ffront(desk) if desk else counter_cell-Vector2i.DOWN

func _stand_cell(f) -> Vector2i:
	if f.kind=="freezer" and f.cell.y==ROWS: return DOOR
	return f.cell + _ffront(f)

const NAMES := {"shelf":"진열대","fridge":"냉장고","counter":"계산대","freezer":"냉동고"}
var blocked_cell := Vector2i(-99,-99)

func validate(final_check := true) -> String:
	blocked_cell = Vector2i(-99,-99)
	var used := {}
	for f in furniture:
		var c: Vector2i = f.cell
		if not in_room(c) and not (f.kind=="freezer" and c.y==ROWS and c.x>=0 and c.x<COLS):
			return "격자 안에 놓아 주세요"
		if c==DOOR or c==DOOR-Vector2i.DOWN: return "입구는 비워 주세요"
		if used.has(c): return "다른 가구가 있어요"
		used[c] = true
	var clerk := _owner_cell()
	if not in_room(clerk) or used.has(clerk) or clerk==DOOR-Vector2i.DOWN:
		blocked_cell = clerk
		return "계산대 뒤에 점주 자리가 필요해요"
	for f in furniture:
		var front: Vector2i = f.cell + _ffront(f)
		if f.kind=="freezer" and f.cell.y==ROWS:
			if front.x<0 or front.x>=COLS or front.y>ROWS+1:
				blocked_cell=front
				return "냉동고 앞이 인도를 벗어나요 · 회전해 주세요"
		elif not in_room(front):
			blocked_cell=front
			return "%s 앞이 매장 밖이에요 · 회전해 주세요" % NAMES[f.kind]
		if used.has(front) or front==clerk or front==DOOR:
			blocked_cell=front
			return "%s 바로 앞 한 칸은 비워 주세요" % NAMES[f.kind]
	if not final_check: return ""
	_rebuild_nav()
	for f in furniture:
		if f.has("slots") or f.kind=="counter":
			if not _path(DOOR,_stand_cell(f)).is_empty(): continue
			blocked_cell=_stand_cell(f)
			return "입구에서 빨간 칸까지 갈 수 없어요"
	return ""

func snapshot() -> Array:
	var result := []
	for f in furniture: result.append([f.cell,f.turn])
	return result

func apply_layout(data: Array) -> void:
	for i in furniture.size():
		furniture[i].cell = data[i][0]
		furniture[i].turn = data[i][1]
	counter_cell = _counter().cell
	_rebuild_nav()

func trim_furniture(count: int) -> void:
	while furniture.size()>count:
		var f: Dictionary = furniture.pop_back()
		if f.has("model"): f.model.queue_free()

func restore_layout() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(layout_path)!=OK: return false
	var data = cfg.get_value("shop","cells",[])
	var kinds = cfg.get_value("shop","kinds",[])
	if not data is Array or not kinds is Array or data.size()!=kinds.size() or kinds.is_empty() or kinds[0]!="counter": return false
	for i in data.size():
		var v = data[i]
		if not v is Array or v.size()!=2 or not v[0] is Vector2i or not v[1] is int or v[1]<0 or v[1]>3: return false
		var kind = kinds[i]
		if (i>0 and kind not in EQUIPMENT) or not decor.unlocked(kind): return false
	var original := snapshot()
	for kind in kinds.slice(1): furniture.append(make_fixture(kind))
	for i in data.size():
		furniture[i].cell = data[i][0]
		furniture[i].turn = data[i][1]
	if validate()!="":
		trim_furniture(1)
		apply_layout(original)
		return false
	apply_layout(data)
	return true

func save_layout() -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("shop","cells",snapshot())
	cfg.set_value("shop","kinds",furniture.map(func(f): return f.kind))
	return cfg.save(layout_path)==OK

func _set_mode(m: String) -> void:
	if m=="edit":
		if get_parent().delivery.busy:
			_hint("배송이 끝나면 배치할 수 있어요")
			return
		if edit_mode: return
		edit_mode = true
		mode = "edit"
		set_process(false)
		get_parent().layout.begin()
	else:
		if not edit_mode: return
		_refill()
		get_parent().layout.finish()
		decor.refresh()
		mode = ""
		edit_mode = false
		for cu in customers:
			if cu.state in ["pass","away","enter","to_seat","rest","return_walk"]: continue
			if cu.state=="exit":
				cu.state="away"
				cu.pos=Vector2(DOOR)
				cu.path=[Vector2(DOOR.x,WALK_R),Vector2(cu.end,WALK_R)]
				continue
			if not in_room(cu.cell) or astar.is_point_solid(cu.cell) or _path(DOOR,cu.cell).is_empty():
				cu.cell=DOOR
			cu.pos=Vector2(cu.cell)
			cu.state="topay" if cu.item!=null else "in"
			_go(cu,_stand_cell(_counter() if cu.item!=null else cu.shelf))
		set_process(true)

func _bottom_pick(what: String) -> void:
	if edit_mode: return
	if what=="건설":
		if drop_open: _toggle_drop()
		if order_panel.visible: _toggle_order()
		_hint("")
		decor.open(false)
		return
	super(what)

func _toggle_drop() -> void:
	if not drop_open: _hint("")
	super()

func _menu_pick(what: String) -> void:
	if edit_mode:
		if drop_open: _toggle_drop()
		return
	if what=="상점":
		if drop_open: _toggle_drop()
		if order_panel.visible: _toggle_order()
		_hint("")
		decor.open(true)
		return
	super(what)
