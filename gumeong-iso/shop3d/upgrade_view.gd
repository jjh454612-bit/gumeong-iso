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
	if kind in sim.CORNERS:
		return world_point(Vector2(c) + Vector2.ONE * (sim.CORNER_SIZE-1) * 0.5)
	return super(kind,c,turn)

func _build_fixture_model(f: Dictionary, parent: Node = self) -> void:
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

func _process(delta: float) -> void:
	super(delta)
	for f in sim.furniture:
		if not f.has("goods") or f.base_slots == f.slots.size() or f.storage in sim.AUTO_STORAGE: continue
		sync_goods(f)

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
