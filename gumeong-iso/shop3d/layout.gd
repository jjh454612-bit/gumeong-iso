extends Node3D

const SIZES := {"shelf":Vector3(2.88,2.94,1.38),"counter":Vector3(3,2.5,1.85),"freezer":Vector3(3.05,1.94,2),"fridge":Vector3(2.69,4.26,2.2),
	"cvs_counter":Vector3(3,2.5,2.02),"cvs_shelf":Vector3(2.86,2.94,1.42),"cvs_fridge":Vector3(2.14,4.26,1.88)}
var shop
var sim
var cam: Camera3D
var selected = null
var candidate: Vector2i
var turn := 0
var error := ""
var initial: Array
var pointer := -1
var origin: Vector2
var offset: Vector3
var dragged := false
var floor_tap := false
var panel := HBoxContainer.new()
var back_button := Button.new()
var rotate_button: Button
var accept_button: Button
var marker: MeshInstance3D
var arrow: MeshInstance3D
var grid: Array = []
var spaces: Array = []
var saved_cam: Transform3D
# 배치 중 화면 이동: 빈 바닥을 끌면 화면이 밀리고, 두 손가락(또는 마우스 휠)으로 확대·축소
const EDIT_PITCH := 42.0
const EDIT_YAW := 45.0  # 배치 화면도 대각선에서 (대표님 2026-12-17)
var fit_size := 42.0
var edit_pan := Vector3.ZERO
var panning := false
var touches := {}
var pinch_d := 0.0
var pinched := false
var upgrade := preload("res://shop3d/upgrade_window.gd").new()
# 배치 화면 왼쪽 아래 보관 칸, 오른쪽 아래 팔기 칸: 가구를 끌어다 놓는다 (대표님 2026-12-19)
var stash_zone: Panel
var sell_zone: Panel
var taken := []  # 이번 배치에서 보관함에서 꺼낸 가구 (취소하면 보관함으로 돌아감)

func tile(size: float, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	plane.material = mat
	m.mesh = plane
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m

func setup(game) -> void:
	shop = game
	sim = shop.sim
	cam = shop.camera
	hide()
	var extra_rows: int = sim.merchant.MAX_STAGE * sim.merchant.EXTRA_ROWS
	var extra_cols: int = sim.merchant.MAX_STAGE * sim.merchant.EXTRA_COLS
	for row in range(8+extra_rows):
		var z: int = row if row<8 else 7-row
		for col in 7:
			var c := Vector2i(col,z)
			var m := tile(shop.CELL-0.15,Color(0.9,1,0.94,0.54))
			m.position = shop.cell_position(c)+Vector3.UP*0.05
			if row==7: m.position.z-=0.48
			if col==3 and z>=6: m.mesh.material.albedo_color=Color(0.22,0.3,0.39,0.6)
			elif (row+col)%2: m.mesh.material.albedo_color=Color(0.61,0.86,0.80,0.42)
			m.set_meta("cell",Vector2i(col,z))
			grid.append(m)
	# 오른쪽 확장 칸은 기존 격자와 뒤쪽 확장 줄 다음에 추가한다.
	for z in range(-extra_rows,7):
		for col in range(7,7+extra_cols):
			var m := tile(shop.CELL-0.15,Color(0.9,1,0.94,0.54))
			m.position = shop.cell_position(Vector2i(col,z))+Vector3.UP*0.05
			if (z+col)%2: m.mesh.material.albedo_color=Color(0.61,0.86,0.80,0.42)
			m.set_meta("cell",Vector2i(col,z))
			grid.append(m)
	marker=tile(shop.CELL,Color.WHITE)
	arrow=tile(0.62,Color.WHITE)
	arrow.rotation.y=PI/4
	for i in grid.size()+1:
		spaces.append(tile(shop.CELL-0.21,Color.WHITE))
	shop.get_node("HUD").add_child(panel)
	panel.add_theme_constant_override("separation",5)
	for title in ["배치 완료","회전","취소"]:
		var button := Button.new()
		button.tooltip_text=title
		button.custom_minimum_size=Vector2(33,32)
		button.theme=sim.mode_btn.theme
		button.accessibility_name = title
		if title=="배치 완료": sim.Storefront.button(button,"ffd066","e9ae2e")
		else: sim.Storefront.button(button)
		button.draw.connect(draw_symbol.bind(button,title))
		panel.add_child(button)
		match title:
			"회전":
				rotate_button=button
				button.pressed.connect(rotate_item)
			"취소": button.pressed.connect(cancel)
			_:
				accept_button=button
				button.pressed.connect(confirm)
	panel.hide()
	back_button.theme=sim.mode_btn.theme
	sim.Storefront.button(back_button)
	back_button.text="나가기"
	back_button.size=Vector2(94,40)
	back_button.pressed.connect(cancel)
	shop.get_node("HUD").add_child(back_button)
	back_button.hide()
	sim.hud_root.get_parent().add_child(upgrade)
	upgrade.setup(self)
	stash_zone = _zone("보관")
	sell_zone = _zone("팔기")

func _zone(title: String) -> Panel:
	var zone := Panel.new()
	zone.size = Vector2(96,48)
	zone.mouse_filter = Control.MOUSE_FILTER_IGNORE  # 눌러도 아무 일 없음: 가구를 끌어다 놓을 때만 (대표님 2026-12-19)
	zone.theme = sim.mode_btn.theme
	zone.accessibility_name = title + " 칸, 가구를 끌어다 놓으세요"
	shop.get_node("HUD").add_child(zone)
	var row := HBoxContainer.new()
	row.size = zone.size
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation",5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zone.add_child(row)
	var icon_id := "zone_stash" if title == "보관" else "zone_sell"
	if ResourceLoader.exists(sim._icon_path(icon_id)):
		var icon := TextureRect.new()
		icon.texture = load(sim._icon_path(icon_id))
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(28,28)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
	var label := Label.new()
	label.text = title
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_vertical = Control.SIZE_FILL
	label.add_theme_font_size_override("font_size",15)
	label.add_theme_color_override("font_color",Color.WHITE)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)
	_light(zone,false)
	zone.hide()
	return zone

# 어두운 반투명, 가구가 위에 오면 조금 밝아지고 테두리가 노랗게 (대표님 2026-12-19)
func _light(zone: Panel, on: bool) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0,0,0,0.62 if on else 0.42)
	box.border_color = Color("ffd066") if on else Color(1,1,1,0.25)
	box.set_border_width_all(2)
	box.set_corner_radius_all(12)
	zone.add_theme_stylebox_override("panel",box)

func _zone_at(p: Vector2) -> Panel:
	for zone in [stash_zone,sell_zone]:
		if zone.visible and zone.get_global_rect().has_point(p): return zone
	return null

func draw_symbol(btn: Button,title: String) -> void:
	var ink: Color = sim.Storefront.TEXT
	if btn.disabled: ink=Color("a99c88")
	var c := btn.size*0.5
	btn.draw_set_transform(c,0,Vector2.ONE*0.72)
	c=Vector2.ZERO
	if title=="회전":
		btn.draw_arc(c,10,-PI*0.95,PI*0.68,28,ink,4,true)
		btn.draw_colored_polygon(PackedVector2Array([c+Vector2(-16,-4),c+Vector2(-4,-4),c+Vector2(-10,5)]),ink)
	elif title=="취소":
		for sign_x in [-1,1]:
			var v := Vector2(9*sign_x,9)
			btn.draw_line(c-v,c+v,ink,4,true)
	else:
		btn.draw_polyline(PackedVector2Array([c+Vector2(-11,0),c+Vector2(-3,8),c+Vector2(12,-9)]),ink,5,true)

func total_cost() -> int:
	var total := 0
	for i in range(initial.size(),sim.furniture.size()):
		if sim.furniture[i].get("from_storage",false): continue  # 보관함에서 꺼낸 가구는 공짜
		total+=sim.cost_of(sim.furniture[i].kind)
	return total

func add_stored(n: int) -> void:
	if n < 0 or n >= sim.decor.storage.size(): return
	var pack: Dictionary = sim.decor.storage[n]
	if add_fixture(pack.kind,pack):
		sim.decor.storage.remove_at(n)
		taken.append(pack)

func add_fixture(kind: String, pack := {}) -> bool:
	if selected!=null and not error.is_empty(): return false
	if not sim.edit_mode or not sim.equipment(kind): return false
	if pack.is_empty() and not sim.decor.unlocked(kind): return false
	if kind in sim.CORNERS and sim.installed(kind): return false
	if pack.is_empty() and sim.money<total_cost()+sim.cost_of(kind):
		sim._hint("돈이 부족해요")
		return false
	reset_selection()
	var f: Dictionary=sim.make_fixture(kind)
	if not pack.is_empty():
		sim.Upgrade.restore(f,pack)
		f.from_storage = true
	sim.furniture.append(f)
	var cells := [Vector2i(2,2),Vector2i(4,2),Vector2i(4,4)]
	if kind in sim.CORNERS: cells.clear()  # 뒤쪽부터 채워 다음 코너의 자리도 남긴다.
	for y in range(sim.first_row,sim.ROWS):
		for x in sim.COLS: cells.append(Vector2i(x,y))
	for cell in cells:
		f.cell=cell
		if sim.validate()!="": continue
		shop.build_fixture(f)
		selected=f
		turn=f.turn
		rotate_button.disabled=false
		for j in range(49,56): grid[j].visible=kind=="freezer"
		check(cell)
		if total_cost()>0: sim._price_hint("배치 완료 시 결제",total_cost())
		return true
	sim.furniture.pop_back()
	sim._rebuild_nav()
	sim._hint("4×4칸을 비워 주세요" if kind in sim.CORNERS else "중앙에 빈자리를 만들어 주세요")
	return false

func begin() -> void:
	sim.hud_root.hide()
	initial=sim.snapshot()
	saved_cam=cam.transform
	edit_pan=Vector3(0,0,sim.first_row*shop.CELL*.5)
	if sim.merchant.large_mart: edit_pan.x = shop.extension_x*.5
	fit_shop()
	apply_edit_cam()
	shop.get_node("HUD/Controls").hide()
	show()
	taken.clear()
	stash_zone.show()
	sell_zone.show()
	reset_selection()

func fit_shop() -> void:
	var screen := get_viewport().get_visible_rect().size
	# 세로 화면은 아래 배치 창 자리(186)를 비우고, 가로 화면은 위아래 버튼 자리만 비운다 (대표님 2026-12-17: 너무 멀리서 봄)
	var usable := maxf(1,screen.y-(70.0 if screen.x > screen.y else sim.SAFE+186))
	fit_size=maxf(32.0*screen.y/(screen.x-12),27.0*screen.y/usable)
	if sim.merchant.large_mart:
		var span: float = (sim.COLS + sim.ROWS - sim.first_row)*shop.CELL/sqrt(2.0)
		fit_size=maxf((span+2)*screen.y/(screen.x-12),(span*sin(deg_to_rad(EDIT_PITCH))+6)*screen.y/usable)
	cam.size=fit_size
	back_button.position=Vector2((screen.x-94)*0.5,screen.y-64)
	stash_zone.position=Vector2(12,screen.y-68)
	sell_zone.position=Vector2(screen.x-108,screen.y-68)

func apply_edit_cam() -> void:
	edit_pan.x=clampf(edit_pan.x,-14,14)
	edit_pan.z=clampf(edit_pan.z,-14,14)
	cam.rotation_degrees=Vector3(-EDIT_PITCH,EDIT_YAW,0)
	cam.position=edit_pan+cam.basis.z*52.0

func zoom_edit(d: float) -> void:
	cam.size=clampf(cam.size+d,16.0,fit_size*1.2)

func finish() -> void:
	upgrade.hide()
	back_button.hide()
	stash_zone.hide()
	sell_zone.hide()
	sim.hud_root.show()
	hide()
	panel.hide()
	selected=null
	pointer=-1
	cam.transform=saved_cam
	shop.frame_shop()
	sim._hint("발주에서 불량식품을 주문해 주세요" if sim.installed("shelf") and sim._stocked_shelves().is_empty() else "")

func cancel() -> void:
	sim.decor.storage.append_array(taken)  # 꺼낸 가구를 다시 보관함으로
	taken.clear()
	sim.trim_furniture(initial.size())
	sim.apply_layout(initial)
	sim._set_mode("")

func confirm() -> void:
	if selected!=null and error!="":
		sim._hint(error)
		return
	var issue: String=sim.validate()
	if issue!="":
		show_spaces(sim.blocked_cell)
		sim._hint(issue)
		return
	var cost := total_cost()
	if cost>0 and sim.money<cost:
		sim._hint("돈이 부족해요")
		return
	sim.money-=cost
	var kept := taken
	taken = []
	if not sim.decor.save() or not sim.save_layout():
		taken = kept
		sim.money+=cost
		sim.decor.save()
		sim._hint("배치를 저장하지 못했어요")
		return
	sim._set_mode("")
	sim._refresh_ui()

func reset_selection() -> void:
	panel.hide()
	back_button.show()
	pointer=-1
	selected=null
	error=""
	accept_button.disabled=false
	marker.hide()
	arrow.hide()
	rotate_button.disabled=true
	refresh_grid()
	show_spaces()
	sim._hint("가구를 끌거나 선택한 뒤 빈칸을 누르세요")

func refresh_grid() -> void:
	for m in grid:
		var cell: Vector2i = m.get_meta("cell")
		m.visible = sim.in_room(cell) or (cell.y == sim.ROWS and selected != null and selected.kind == "freezer")

func show_spaces(blocked:=Vector2i(-99,-99)) -> void:
	var cells := {}
	for f in sim.furniture:
		if f.kind in sim.CORNERS: continue
		for cell in sim.shelf_sides(f) if sim.two_sided(f) else [f.cell+sim._ffront(f)]:
			cells[cell]=Color("449fee")
	for desk in sim.staff.desks():
		cells[desk.cell-sim._ffront(desk)]=Color("ffce4c")
	if blocked!=Vector2i(-99,-99): cells[blocked]=Color("ff3939")
	var positions := cells.keys()
	for i in spaces.size():
		if i>=positions.size():
			spaces[i].hide()
			continue
		var cell: Vector2i = positions[i]
		var tile_node: MeshInstance3D=spaces[i]
		tile_node.show()
		tile_node.position=shop.cell_position(cell)+Vector3.UP*0.105
		var tint: Color = cells[cell]
		tint.a=0.84
		tile_node.mesh.material.albedo_color=tint

func fixture_size(kind: String) -> Vector3:
	if kind in sim.CORNERS:
		var side: float = shop.CELL * sim.CORNER_SIZE
		return Vector3(side,5.69,side)
	return SIZES.get(kind,Vector3(2.8,3,1.9))

func pick(p: Vector2):
	var eye := cam.project_ray_origin(p)
	var ray := cam.project_ray_normal(p)
	var nearest := INF
	var result = null
	for f in sim.furniture:
		var size := fixture_size(f.kind)
		if f.kind=="shelf": size=Vector3(shop.CELL,2.94,1.94)
		var facing: int = turn if is_same(f,selected) else f.turn
		if facing%2: size=Vector3(size.z,size.y,size.x)
		var hit = AABB(f.model.position-Vector3(size.x,0,size.z)*0.5,size).intersects_ray(eye,ray)
		if hit!=null and is_same(f,selected): return f
		if hit!=null and eye.distance_squared_to(hit)<nearest:
			nearest=eye.distance_squared_to(hit)
			result=f
	if result != null and not sim.edit_mode:
		# 가구 앞에 서 있는 손님을 누른 경우 뒤쪽 가구가 선택되지 않게 한다.
		for actor in shop.actors.values():
			if not actor.visible: continue
			var bounds := AABB(Vector3(-0.8,0,-0.8),Vector3(1.6,3,1.6))
			var body = (actor.global_transform * bounds).intersects_ray(eye,ray)
			if body != null and eye.distance_squared_to(body) < nearest: return null
	return result

var tap_started := -1

# shop의 카메라 입력보다 먼저 놓기 이벤트를 확인한다.
func _unhandled_input(event: InputEvent) -> void:
	if upgrade.visible:
		get_viewport().set_input_as_handled()
		return
	if sim.edit_mode or not event is InputEventScreenTouch: return
	if event.pressed:
		tap_started = Time.get_ticks_msec() if shop.touch_points.is_empty() else -1
		return
	if event.canceled or tap_started < 0 or Time.get_ticks_msec()-tap_started > 350: return
	if not shop.touch_points.has(event.index) or shop.moved or shop.press.distance_to(event.position)>6: return
	if shop.panning or shop.orbiting or shop.previous_view.z>0: return
	if upgrade.other_window_open(): return
	var f = pick(event.position)
	if f == null or not sim.Upgrade.eligible(f): return
	shop.touch_points.erase(event.index)
	get_viewport().set_input_as_handled()
	if sim.staff.hit(event.position) or sim.investor.hit(event.position) or sim.merchant.hit(event.position) or shop.post.hit(event.position): return
	upgrade.info(f)

func start(event: InputEventScreenTouch) -> void:
	if pointer!=-1 or upgrade.visible: return
	var f = pick(event.position)
	if selected!=null and not error.is_empty() and not is_same(f,selected): f=null
	floor_tap=f==null
	if f!=null and not is_same(f,selected):
		selected=f
		turn=f.turn
		rotate_button.disabled=false
		for j in range(49,56): grid[j].visible=f.kind=="freezer"
		check(f.cell)
	pointer=event.index      # 빈 바닥을 짚어도 손가락을 잡아 둔다 (끌면 화면 이동)
	origin=event.position
	dragged=false
	panning=false
	pinched=false
	if selected==null: return
	offset=Vector3.ZERO if floor_tap else shop.cell_position(candidate)-shop.floor_hit(origin)
	if floor_tap and selected.kind in sim.CORNERS:
		offset=shop.cell_position(candidate)-shop.furniture_position(selected.kind,candidate,turn)

func _input(event: InputEvent) -> void:
	if not sim.edit_mode or upgrade.visible:
		touches.clear(); return
	# 두 손가락: 확대·축소 (배치는 하지 않음)
	if event is InputEventScreenTouch:
		if event.pressed: touches[event.index]=event.position
		else: touches.erase(event.index)
		if touches.size()<2: pinch_d=0.0
	elif event is InputEventScreenDrag:
		touches[event.index]=event.position
		if touches.size()>=2:
			var ps: Array=touches.values()
			var d: float=ps[0].distance_to(ps[1])
			if pinch_d>0: zoom_edit(-(d-pinch_d)*0.06)
			pinch_d=d
			pinched=true
			get_viewport().set_input_as_handled()
			return
	if pointer==-1: return
	if event is InputEventScreenDrag and event.index==pointer:
		if origin.distance_to(event.position)>5: dragged=true
		if not dragged: return
		if floor_tap:   # 빈 바닥을 끌면 화면 이동
			panning=true
			var a: Vector3=shop.floor_hit(event.position-event.relative)
			var b: Vector3=shop.floor_hit(event.position)
			edit_pan+=Vector3(a.x-b.x,0,a.z-b.z)
			apply_edit_cam()
		else:
			point(event.position)
			var over := _zone_at(event.position)
			_light(stash_zone,over==stash_zone)
			_light(sell_zone,over==sell_zone)
	elif event is InputEventScreenTouch and not event.pressed and event.index==pointer:
		_light(stash_zone,false)
		_light(sell_zone,false)
		pointer=-1
		if panning or pinched:   # 화면만 움직였으면 놓지 않음
			panning=false
			pinched=false
			get_viewport().set_input_as_handled()
			return
		if selected==null:
			get_viewport().set_input_as_handled()
			return
		if event.canceled:
			if selected!=null:
				turn=selected.turn
				check(selected.cell)
		elif dragged and not floor_tap and _zone_at(event.position)!=null:
			drop(selected,_zone_at(event.position)==sell_zone)
		elif dragged or floor_tap or origin.distance_to(event.position)>5:
			point(event.position)
			if error.is_empty(): commit()
		elif installed_index(selected) >= 0 and sim.Upgrade.eligible(selected):
			upgrade.open(selected)
		get_viewport().set_input_as_handled()

func installed_index(f: Dictionary) -> int:
	var index: int = sim.furniture.find_custom(func(item): return is_same(item,f))
	return index if not sim.edit_mode or index < initial.size() else -1

func can_sell(f: Dictionary) -> bool:
	if installed_index(f)<0 or not sim.Upgrade.eligible(f): return false
	if not sim.is_counter(f): return true
	for i in (initial.size() if sim.edit_mode else sim.furniture.size()):
		var other: Dictionary = sim.furniture[i]
		if not is_same(other,f) and sim.is_counter(other): return true
	return false

# 보관·팔기 칸에 떨어뜨림. 못 빼는 가구면 원래 자리로 되돌린다.
func drop(f: Dictionary, selling: bool) -> void:
	var ok := false
	if installed_index(f) < 0: sim._hint("배치 완료 뒤에 뺄 수 있어요")
	elif sim.staff.interview_kind() == f.kind: sim._hint("면접을 마친 뒤에 보관할 수 있어요")
	elif not can_sell(f): sim._hint("계산대는 하나 남겨 두어야 해요" if sim.is_counter(f) else "이 가구는 뺄 수 없어요")
	elif selling:
		upgrade.fixture = f
		upgrade._request_sale()
		ok = true
	else:
		ok = sell(f,true)
		if ok: sim._hint("보관함에 넣었어요")
	if not ok:
		turn = f.turn
		check(f.cell)
		commit()

# 판매·보관은 즉시 확정한다. 아직 저장하지 않은 이동·회전·새 가구는 취소할 수 있다.
func sell(f: Dictionary, stash := false) -> bool:
	if not sim.edit_mode or not can_sell(f) or sim.staff.interview_kind() == f.kind: return false
	var index := installed_index(f)
	var corner_kept: bool = stash and sim.Corner.GOODS.has(f.kind)  # 보관하는 코너는 재고를 들고 가므로 환불 없음
	var proceeds: int = (0 if stash else sim.Upgrade.sale(f)) + (0 if corner_kept else sim.Upgrade.stock_refund(sim,f))
	var cell = initial.pop_at(index)
	sim.furniture.remove_at(index)
	sim.money += proceeds
	if stash:
		var pack: Dictionary = sim.Upgrade.pack(f)
		pack.erase("employee")  # 코너를 보관하면 근무 종료. 재고·배송·강화는 유지한다.
		sim.decor.storage.append(pack)
	if not sim.save_layout(initial) or not sim.decor.save():
		if stash: sim.decor.storage.pop_back()
		sim.money -= proceeds
		sim.furniture.insert(index,f)
		initial.insert(index,cell)
		sim.save_layout(initial)
		return false
	for cu in sim.customers:
		if not is_same(cu.get("shelf"),f): continue
		var shelves: Array = sim._stocked_shelves()
		cu.shelf = shelves.front() if not shelves.is_empty() else null
		if cu.shelf == null and cu.item == null and cu.state in ["enter","in","pick"]:
			cu.state = "exit"
	if f.has("star_label"): f.star_label.queue_free()
	if f.has("vacancy"): f.vacancy.queue_free()
	f.model.queue_free()
	sim.counter_cell = sim._counter().cell
	sim._rebuild_nav()
	upgrade.hide()
	reset_selection()
	sim.decor.refresh()
	sim._refresh_ui()
	return true

func point(p: Vector2) -> void:
	var v: Vector3 = (shop.floor_hit(p)+offset)/shop.CELL
	var c := Vector2i(roundi(v.x)+3,roundi(v.z)+3)
	if c!=candidate: check(c)

func check(c: Vector2i) -> void:
	candidate=c
	var before: Array = sim.snapshot()
	selected.cell=c
	selected.turn=turn
	error=sim.validate()
	show_spaces(sim.blocked_cell)
	sim.apply_layout(before)
	var ok := error.is_empty()
	accept_button.disabled=not ok
	marker.visible=true
	var corner: bool = selected.kind in sim.CORNERS
	marker.mesh.size=Vector2.ONE*shop.CELL*(sim.CORNER_SIZE if corner else 1)
	marker.position=shop.cell_position(c)+Vector3.UP*0.085
	if corner: marker.position=shop.furniture_position(selected.kind,c,turn)+Vector3.UP*0.085
	if selected.kind=="freezer" and c.y==7: marker.position.z-=0.48
	marker.mesh.material.albedo_color=Color(0.12,0.82,0.46,0.88) if ok else Color(1,0.12,0.1,0.88)
	arrow.visible=not corner and not sim.two_sided(selected)
	var front: Vector2i=sim.DIRS[turn]
	arrow.position=marker.position+Vector3(front.x*1.55,0.04,front.y*1.55)
	sim._hint(sim.label_of(selected.kind)+" · 배치 가능" if ok else error)

func preview() -> void:
	selected.model.visible=true
	selected.model.position=shop.furniture_position(selected.kind,candidate,turn)+Vector3.UP*0.18
	selected.model.rotation.y=shop.fixture_yaw(selected.kind,turn)
	back_button.hide()
	panel.show()
	var screen := get_viewport().get_visible_rect().size
	var anchor := cam.unproject_position(selected.model.position)
	var size := fixture_size(selected.kind)
	var depth := size.z if turn%2==0 else size.x
	var top := cam.unproject_position(selected.model.position+Vector3(0,size.y,-depth*0.5)).y
	var y := top-panel.size.y-(24 if selected.stars > 0 else 7)
	if y<sim.SAFE+54:
		y=cam.unproject_position(selected.model.position+Vector3.BACK*depth*0.5).y+7
	panel.position=Vector2(clampf(anchor.x-panel.size.x*0.5,5,screen.x-panel.size.x-5),
		clampf(y,sim.SAFE+54,screen.y-panel.size.y-72)).round()

func commit() -> void:
	selected.cell=candidate
	selected.turn=turn
	sim.counter_cell=sim._counter().cell
	sim._rebuild_nav()
	check(candidate)

func rotate_item() -> void:
	if selected==null: return
	turn=(turn+1)%4
	check(candidate)
	if error.is_empty(): commit()
