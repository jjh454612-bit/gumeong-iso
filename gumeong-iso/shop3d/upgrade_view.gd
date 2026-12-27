extends "res://shop3d/shop.gd"

# 상품별 반올림 오차를 없애기 위해 전체 누적 수의 차이를 사용한다.
func _counts(f: Dictionary) -> Array[int]:
	var counts: Array[int] = []
	var stock := 0
	var shown := 0
	for section in f.sections:
		var start: int = section*f.width
		for i in range(start,start+f.width):
			if f.slots[i] != "": stock += 1
		var target: int = sim.Upgrade.visible_count(stock,f.base_slots,f.slots.size())
		counts.append(target-shown)
		shown = target
	return counts

# 강화 후에도 모델에는 처음과 같은 수의 자리와 상품만 넘긴다.
func _display(f: Dictionary) -> Dictionary:
	var view := f.duplicate()
	view.slots = []
	view.want = []
	var counts := _counts(f)
	var width := mini(f.base_slots,sim.PER_PRODUCT)
	for section in f.sections:
		var start: int = section*f.width
		for j in width:
			view.want.append(f.want[start])
			view.slots.append(f.want[start] if j < counts[section] else "")
	return view

func furniture_position(kind: String, c: Vector2i, turn: int) -> Vector3:
	if kind in sim.LIFTS:
		return world_point(Vector2(c)+(Vector2(sim.footprint(kind,turn))-Vector2.ONE)*0.5)
	if kind in sim.CORNERS:
		return world_point(Vector2(c) + Vector2.ONE * (sim.CORNER_SIZE-1) * 0.5)
	return super(kind,c,turn)

func _build_fixture_model(f: Dictionary, parent: Node = self) -> void:
	if f.kind in sim.LIFTS:
		sim.transit.build(self,f,parent)
		return
	if f.kind in sim.CORNERS:
		f.model = model("corners/"+sim.CORNERS[f.kind],parent)
		return
	if not f.has("slots") or f.slots.size() == f.base_slots:
		super(f,parent)
		return
	var view := _display(f)
	super(view,parent)
	view.erase("slots")
	view.erase("want")
	f.merge(view,true)

func fill_section(f: Dictionary, start: int) -> void:
	if f.slots.size() == f.base_slots:
		super(f,start)
	else:
		super(_display(f),(start / f.width)*sim.PER_PRODUCT)

var floor_switch := preload("res://shop3d/floor_switch.gd").new()
var camera_lift := 0.0

func _ready() -> void:
	super()
	floor_switch.setup(self)

func floor_height() -> float:
	return 6.81*(sim.current_floor-1) if sim.current_floor>0 else front.underground.basement.DEEP

func floor_hit(point: Vector2) -> Vector3:
	return Plane(Vector3.UP,floor_height()).intersects_ray(camera.project_ray_origin(point),camera.project_ray_normal(point))

func _process(delta: float) -> void:
	floor_switch.refresh()
	if sim.merchant.floors==1 and sim.current_floor==1:
		super(delta)
	else:
		_render_level(delta)
	for f in sim.furniture:
		if not f.model.visible or not f.has("goods") or f.base_slots == f.slots.size() or f.storage in sim.AUTO_STORAGE: continue
		sync_goods(f)

# 기본 장면의 렌더 루프에 현재 층의 가구와 손님만 넘긴다.
func _render_level(delta: float) -> void:
	var fixtures := sim.furniture
	var guests := sim.customers
	var shown := []
	var visible_guests := []
	var parked := {}
	for f in fixtures:
		f.model.visible=sim.occupies(f,sim.current_floor)
		if f.model.visible: shown.append(f)
	for cu in guests:
		var id: int=cu.node.get_instance_id()
		if actors.has(id) and cu.has("ride_pos"): actors[id].position=world_point(cu.pos)
		if cu.get("floor",1)==sim.current_floor:
			visible_guests.append(cu)
		elif cu.has("ride_pos") and sim.occupies(cu.lift,sim.current_floor):
			visible_guests.append(cu)
		elif actors.has(id):
			actors[id].hide()
			actors[id].process_mode=Node.PROCESS_MODE_DISABLED
			parked[id]=actors[id]
			actors.erase(id)
	# 주인 위치를 계산할 때는 항상 1층 계산대가 필요하다.
	var desk=sim._counter()
	if sim.current_floor!=1 and desk!=null: shown.push_front(desk)
	sim.furniture=shown
	sim.customers=visible_guests
	free_pan.y+=camera_lift
	super._process(delta)
	free_pan.y-=camera_lift
	# 실내 등은 보고 있는 층 위에, 겉모습일 때는 맨 위층에 둔다 (대표님 2026-12-22: 위층이 밤에 어둡지 않게)
	weather_fx.lighting.interior.position.y=6.81*(sim.merchant.floors-1) if front.shown_up else camera_lift
	sim.furniture=fixtures
	sim.customers=guests
	actors.merge(parked)
	clerk.visible=desk!=null and sim.current_floor==(delivery.stocker.person.get("work_floor",1) if delivery.stocker.owner_away() else 1)
	for f in shown:
		if f.kind in sim.LIFTS: sim.transit.animate(self,f)
		if not is_same(f,layout.selected): f.model.position.y+=6.81*(f.get("floor",1)-1)
	for cu in visible_guests:
		var actor: Node3D=actors[cu.node.get_instance_id()]
		actor.process_mode=Node.PROCESS_MODE_INHERIT
		if cu.has("ride_pos"):
			actor.position=cu.ride_pos
			actor.rotation.y=cu.lift.turn*PI/2+(PI if cu.up or cu.lift.kind=="elevator" else 0.0)
		else: actor.position.y+=floor_height()

func _stars(f: Dictionary) -> void:
	if not f.has("star_label"):
		var label := sim._hud_label("",12)
		label.theme = sim.mode_btn.theme
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_color_override("font_color",Color("ffd447"))
		label.add_theme_color_override("font_outline_color",Color("4a3426"))
		label.add_theme_constant_override("outline_size",3)
		$HUD.add_child(label)
		f.star_label = label
	var stars: Label = f.star_label
	if stars.text.length() != f.stars:
		stars.text = "★".repeat(f.stars)
		stars.accessibility_name = "%s %d성" % [sim.label_of(f.kind),f.stars]
		stars.reset_size()
	var height: float = layout.SIZES.get(f.kind,Vector3(2.8,3,1.9)).y
	stars.position = (camera.unproject_position(f.model.position+Vector3.UP*height)-Vector2(stars.size.x/2,stars.size.y+3)).round()

func sync_goods(f: Dictionary) -> void:
	var counts := _counts(f)
	for section in f.sections:
		var first: int = section*sim.PER_PRODUCT
		for j in range(first,mini(f.base_slots,first+sim.PER_PRODUCT)):
			var filled: bool = j-first < counts[section]
			if filled and f.goods[j] == null: ensure_cold_item(f,j)
			if f.goods[j] != null: f.goods[j].visible = filled

func product_index(f: Dictionary, slot: int) -> int:
	if f.slots.size() == f.base_slots: return slot
	var section: int = slot / f.width
	var first: int = section * sim.PER_PRODUCT
	var width := mini(f.base_slots,sim.PER_PRODUCT)
	var shown := _counts(f)[section]
	return first + clampi(shown - (1 if f.slots[slot]!="" else 0),0,width-1)

func take_drink(cu: Dictionary, j: int) -> void:
	var index := product_index(cu.shelf,j)
	if cu.shelf.goods[index] == null: ensure_cold_item(cu.shelf,index)
	super(cu,index)

# 배치 중에는 HUD가 숨겨져 있어 보상 연출만 같은 캔버스로 옮긴다.
func fly_reward(cell: Vector2, counter: Label, amount: int, color: Color, arrived := Callable(), level_up := false) -> void:
	var hud: Control = sim.hud_root
	var start := hud.get_child_count()
	super(cell,counter,amount,color,arrived,level_up)
	if sim.edit_mode:
		for child in hud.get_children().slice(start):
			child.reparent(hud.get_parent(),false)
