extends Node3D
const UIArt = preload("res://shop3d/ui_art.gd")

const SIZES := {"belt_counter":Vector3(5.3,2.5,2.3),"shelf":Vector3(2.88,2.94,1.38),"counter":Vector3(3,2.5,1.85),"freezer":Vector3(3.05,1.94,2),"fridge":Vector3(2.69,4.26,2.2),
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
var reason := ""   # 지금 못 놓는 까닭 (알림으로 띄운다)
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
var wall := ""          # 잡고 있는 벽 장식
var wall_start := {}    # 배치를 시작할 때 벽 장식 자리 (취소하면 되돌림)
var wall_grab := Vector2.ZERO
var wall_marker: MeshInstance3D
var belt_wish := {}   # 자리를 비우면 레일로 바꿀 계산대
var taken := []  # 이번 배치에서 보관함에서 꺼낸 가구 (취소하면 보관함으로 돌아감)
var pending_drops := []
var proceeds_due := 0

# 보관·판매 대기 중에도 다른 저장은 확정된 가구 순서로 쓴다.
func saved_fixtures() -> Array:
	var fixtures: Array = sim.furniture.slice(0,initial.size())
	for i in range(pending_drops.size()-1,-1,-1):
		var d: Dictionary = pending_drops[i]
		fixtures.insert(d.index,d.fixture)
	return fixtures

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
	wall_marker=tile(1,Color.WHITE)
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
		if title=="배치 완료": UIArt.button(button)
		else: UIArt.segment(button,true)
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
				sim.notice.explain(button,func(): return error if button.disabled else "")
	panel.hide()
	back_button.theme=sim.mode_btn.theme
	UIArt.segment(back_button,true)
	back_button.text="나가기"
	back_button.size=Vector2(94,40)
	back_button.pressed.connect(cancel)
	shop.get_node("HUD").add_child(back_button)
	back_button.hide()
	sim.hud_root.get_parent().add_child(upgrade)
	upgrade.setup(self)
	stash_zone = _zone("보관")
	sell_zone = _zone("팔기")

## 끄는 동안에는 바닥 색으로만 알리고, 손을 떼거나 눌렀을 때 알림을 띄운다
func _hint(text: String, icon := "") -> void:
	reason = text
	if text.is_empty() or (pointer!=-1 and dragged): return
	sim.notice.warn(text,icon if icon else "coin" if "돈" in text else str(selected.kind) if selected!=null else "")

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
	btn.draw_set_transform(c-Vector2(0,2),0,Vector2.ONE*0.72)   # 그림 버튼 아래 턱만큼 올려 면 가운데에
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
		taken.append([n,pack])

func restore_taken(storage: Array) -> void:
	for i in range(taken.size()-1,-1,-1):
		storage.insert(taken[i][0],taken[i][1])

func _installed_desks() -> Array:
	return sim.furniture.slice(0,initial.size()).filter(func(f): return sim.is_counter(f) and f.get("floor",1)==1)

func add_fixture(kind: String, pack := {}) -> bool:
	if selected!=null and not error.is_empty(): return false
	if not sim.edit_mode or not sim.equipment(kind): return false
	if kind in sim.LIFTS and sim.current_floor>=sim.merchant.floors:
		_hint(sim.label_of(kind)+" 설치는 아래층에서 해 주세요")
		return false
	if pack.is_empty() and not sim.decor.unlocked(kind): return false
	if kind in sim.CORNERS and sim.installed(kind):
		_hint("이미 설치한 코너예요")
		return false
	if pack.is_empty() and sim.money+proceeds_due<total_cost()+sim.cost_of(kind):
		_hint("돈이 부족해요")
		return false
	reset_selection()
	var f: Dictionary=sim.make_fixture(kind)
	f.floor=sim.current_floor
	if not pack.is_empty():
		sim.Upgrade.restore(f,pack)
		f.from_storage = true
	sim.Upgrade.join(sim,f)   # 새로 사도 이미 강화한 만큼
	sim.furniture.append(f)
	var cells := [Vector2i(2,2),Vector2i(4,2),Vector2i(4,4)]
	if kind in sim.CORNERS: cells.clear()  # 뒤쪽부터 채워 다음 코너의 자리도 남긴다.
	for y in range(sim.first_row,sim.ROWS):
		for x in sim.COLS: cells.append(Vector2i(x,y))
	if kind=="freezer" and f.floor==1:
		for x in sim.COLS: cells.append(Vector2i(x,sim.ROWS))
	selected=f
	var first: int = f.turn
	for step in 4:
		f.turn=(first+step)%4
		for cell in cells:
			f.cell=cell
			if issue()!="": continue
			return _place_new(f)
	if sim.is_counter(f) and f.floor==1:
		var desks := _installed_desks()
		var tiers := ["counter","cvs_counter",sim.BELT]
		for old in desks:
			if desks.size()>1 and tiers.find(old.kind)>=tiers.find(kind): continue
			if sim.staff.interview_kind()==old.kind: continue
			var index := installed_index(old)
			sim.furniture.remove_at(index)
			f.cell=old.cell
			var fits := false
			for step in 4:
				f.turn=(old.turn+step)%4
				if issue().is_empty():
					fits=true
					break
			sim.furniture.insert(index,old)
			if fits:
				_defer_drop(old,true,0)
				return _place_new(f)
	selected=null
	sim.furniture.pop_back()
	sim._rebuild_nav()
	_hint(sim.label_of(kind)+" 놓을 자리가 없어요")
	return false

func _place_new(f: Dictionary) -> bool:
	shop.build_fixture(f)
	selected=f
	turn=f.turn
	rotate_button.disabled=false
	refresh_grid()
	check(f.cell)
	if total_cost()>0: sim._price_hint("배치 완료 시 결제",total_cost())
	return true

func begin() -> void:
	sim.hud_root.hide()
	initial=sim.snapshot()
	tight=sim.corner_troubles()
	wall_start=sim.decor.wall_slots.duplicate()
	prop_start=sim.decor.outdoor.spots.duplicate()
	prop_home={}
	for id in out.PROPS: prop_home[id]=out.node(id).global_position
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
	cam.position=Vector3.UP*shop.floor_height()+edit_pan+cam.basis.z*52.0

func zoom_edit(d: float) -> void:
	cam.size=clampf(cam.size+d,16.0,fit_size*1.5)   # 바깥까지 보이게

func finish() -> void:
	reason=""
	upgrade.hide()
	back_button.hide()
	stash_zone.hide()
	sell_zone.hide()
	sim.hud_root.show()
	hide()
	panel.hide()
	selected=null
	wall=""
	prop=""
	out.show_zones("")
	rotate_button.show()
	pointer=-1
	cam.transform=saved_cam
	shop.frame_shop()
	sim._hint("발주에서 불량식품을 주문해 주세요" if sim.installed("shelf") and sim._stocked_shelves().is_empty() else "")

func cancel() -> void:
	while not pending_drops.is_empty():
		var d: Dictionary = pending_drops.pop_back()
		initial.insert(d.index,d.cell)
		sim.furniture.insert(d.index,d.fixture)
		d.fixture.model.visible=sim.occupies(d.fixture,sim.current_floor)
	proceeds_due=0
	restore_taken(sim.decor.storage)
	taken.clear()
	if sim.decor.wall_slots!=wall_start:
		for id in sim.decor.wall_slots: sim.decor.built.erase(id)
		for id in wall_start: sim.decor.built[id]=true
		sim.decor.wall_slots=wall_start.duplicate()
		sim.decor.save()   # 배치 중에 다른 가구를 보관했다면 옮긴 자리가 이미 저장돼 있다
	sim.decor.sync_walls()
	if out.spots!=prop_start:
		out.spots=prop_start.duplicate()
		for id in prop_home: out.node(id).global_position=prop_home[id]
		out.apply()
		sim.decor.save()
	sim.trim_furniture(initial.size())
	sim.apply_layout(initial)
	belt_wish = {}
	sim._set_mode("")

## 놓을 수 없는 까닭. 예전부터 붙어 있던 코너는 그 코너를 옮길 때만 따진다
var tight := {}
func issue() -> String:
	var problem: String=sim.validate()
	if problem!="": return problem
	var found: Dictionary=sim.corner_troubles()
	for key in found:
		if tight.has(key) and not _shifted(key): continue
		sim.blocked_cell=found[key][1]
		return found[key][0]
	return ""

func _shifted(key: String) -> bool:
	if selected==null or not selected.kind in key.split("|"): return false
	var index: int = sim.furniture.find_custom(func(f): return is_same(f,selected))
	return index>=initial.size() or initial[index]!=[selected.cell,selected.turn]

func confirm() -> void:
	if sim._counter()==null:
		_hint("계산대가 필요해요","counter")
		return
	if selected!=null and error!="":
		_hint(error)
		return
	var problem := issue()
	if problem!="":
		show_spaces(sim.blocked_cell)
		_hint(problem)
		return
	# 다른 가구를 고른 채 ✓를 누르면 새 가구까지 말없이 사지 않는다. 새 가구로 돌아가 한 번 더 누르게 한다
	var bought = _unpaid()
	if selected!=null and bought!=null and not is_same(selected,bought) and installed_index(selected)<initial.size():
		selected=bought
		turn=bought.turn
		check(bought.cell)
		_hint(sim.label_of(bought.kind)+" 자리도 확인해 주세요",bought.kind)
		return
	var cost := total_cost()-proceeds_due
	if cost>0 and sim.money<cost:
		_hint("돈이 부족해요")
		return
	sim.money-=cost
	var kept := taken
	taken = []
	var drops := pending_drops
	pending_drops=[]
	var count: int = sim.decor.storage.size()
	for d in drops:
		if d.stash: _store(d.fixture)
	if not sim.decor.save() or not sim.save_layout():
		sim.decor.storage.resize(count)
		pending_drops=drops
		taken = kept
		sim.money+=cost
		sim.decor.save()
		_hint("배치를 저장하지 못했어요")
		return
	proceeds_due=0
	for d in drops: _release(d.fixture)
	sim.counter_cell=sim._counter().cell
	if out.spots!=prop_start: out.release()
	sim._set_mode("")
	sim._refresh_ui()
	_grant_belt()

## 옆자리가 막힌 계산대: 배치 화면을 열고, 비울 칸을 빨갛게 보여 준다. 완료하면 저절로 바뀐다
func ask_belt(f: Dictionary) -> void:
	var blocked: Vector2i = sim.blocked_cell
	if f.get("floor",1)!=sim.current_floor: shop.floor_switch.go(f.floor)
	sim._set_mode("edit")
	belt_wish = f
	show_spaces(blocked)
	shop.popup("빨간 칸을 비워 주세요",f.cell,Color.WHITE)

func _grant_belt() -> void:
	var f := belt_wish
	belt_wish = {}
	if f.is_empty() or installed_index(f)<0: return
	if sim.make_belt(f): shop.popup("레일 계산대가 됐어요!",f.cell,Color("ffd447"))
	else: shop.popup("자리가 모자라요",f.cell,Color.WHITE)

func reset_selection() -> void:
	reason=""
	panel.hide()
	back_button.show()
	pointer=-1
	selected=null
	wall=""
	wall_marker.hide()
	prop=""
	out.show_zones("")
	rotate_button.show()
	error=""
	accept_button.disabled=false
	marker.hide()
	arrow.hide()
	rotate_button.disabled=true
	if not pending_drops.is_empty():
		panel.reset_size()
		panel.position=(back_button.position+(back_button.size-panel.size)*0.5).round()
		panel.show()
		back_button.hide()
	refresh_grid()
	show_spaces()
	sim._hint("가구를 끌거나 선택한 뒤 빈칸을 누르세요")

func refresh_grid() -> void:
	for m in grid:
		var cell: Vector2i = m.get_meta("cell")
		m.position.y=shop.floor_height()+0.05
		m.visible = sim.in_room(cell) or (cell.y == sim.ROWS and cell.x < sim.COLS and sim.current_floor == 1 and selected != null and selected.kind == "freezer")

func show_spaces(blocked:=Vector2i(-99,-99)) -> void:
	var cells := {}
	for f in sim.furniture:
		if not sim.occupies(f,sim.current_floor): continue
		if f.kind in sim.LIFTS:
			cells[sim.landing(f,sim.current_floor)]=Color("449fee")
			continue
		if f.kind in sim.CORNERS: continue
		for cell in sim.shelf_sides(f) if sim.two_sided(f) else [f.cell+sim._ffront(f)]:
			cells[cell]=Color("449fee")
	for desk in sim.staff.desks():
		if not sim.occupies(desk,sim.current_floor): continue
		cells[desk.cell-sim._ffront(desk)]=Color("ffce4c")
		if desk.kind==sim.BELT: cells[sim.belt_cell(desk)-sim._ffront(desk)]=Color("ffce4c")
	if blocked!=Vector2i(-99,-99): cells[blocked]=Color("ff3939")
	var positions := cells.keys()
	for i in spaces.size():
		if i>=positions.size():
			spaces[i].hide()
			continue
		var cell: Vector2i = positions[i]
		var tile_node: MeshInstance3D=spaces[i]
		tile_node.show()
		tile_node.position=shop.cell_position(cell)+Vector3.UP*(shop.floor_height()+0.105)
		var tint: Color = cells[cell]
		tint.a=0.84
		tile_node.mesh.material.albedo_color=tint

func fixture_size(kind: String) -> Vector3:
	if kind in sim.LIFTS: return Vector3(2*shop.CELL,6.81,shop.CELL*(4 if kind=="escalator" else 2))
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
		if f.get("floor",1)!=sim.current_floor: continue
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

## 위층에서 아래층 이동 시설을 누르면 어디서 옮기는지 알린다
func _lift_below(p: Vector2) -> void:
	var eye := cam.project_ray_origin(p)
	var ray := cam.project_ray_normal(p)
	for f in sim.furniture:
		if f.kind not in sim.LIFTS or f.floor==sim.current_floor or not sim.occupies(f,sim.current_floor): continue
		var size := fixture_size(f.kind)
		if f.turn%2: size=Vector3(size.z,size.y,size.x)
		var at := Vector3(f.model.global_position.x,shop.floor_height(),f.model.global_position.z)
		if AABB(at-Vector3(size.x,0,size.z)*0.5,size).intersects_ray(eye,ray)!=null:
			_hint("%d층에서 옮길 수 있어요" % f.floor,f.kind)
			return

## 새로 사서 아직 값을 안 낸 가구
func _unpaid():
	for i in range(sim.furniture.size()-1,initial.size()-1,-1):
		if not sim.furniture[i].get("from_storage",false): return sim.furniture[i]
	return null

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
	if start_prop(event,f): return
	if start_wall(event,f): return
	floor_tap=f==null
	if f!=null and not is_same(f,selected):
		selected=f
		turn=f.turn
		rotate_button.disabled=false
		refresh_grid()
		check(f.cell)
	pointer=event.index      # 빈 바닥을 짚어도 손가락을 잡아 둔다 (끌면 화면 이동)
	origin=event.position
	dragged=false
	panning=false
	pinched=false
	if selected==null: return
	offset=Vector3.ZERO if floor_tap else shop.cell_position(candidate)-shop.floor_hit(origin)
	if floor_tap and (selected.kind in sim.CORNERS or selected.kind in sim.LIFTS or selected.kind==sim.BELT):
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
			if wall!="": wall_panel()
			if prop!="": prop_panel()
		elif prop!="":
			drag_prop(event.position)
			_light(stash_zone,_zone_at(event.position)==stash_zone)
		elif wall!="":
			drag_wall(event.position)
			_light(stash_zone,_zone_at(event.position)==stash_zone)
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
		if prop!="":
			drop_prop(event)
			get_viewport().set_input_as_handled()
			return
		if wall!="":
			drop_wall(event)
			get_viewport().set_input_as_handled()
			return
		if selected==null:
			if not event.canceled: _lift_below(event.position)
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

# ── 바깥 물건: 가게 둘레 몇 칸 안에서 끌어 옮긴다 (대표님 2026-12-26)
var prop := ""
var prop_start := {}
var prop_home := {}
var prop_grab := Vector2.ZERO
var out:
	get: return sim.decor.outdoor

func _ground(p: Vector2) -> Vector2:
	var h: Vector3 = shop.floor_hit(p)
	return Vector2(h.x,h.z)

func start_prop(event: InputEventScreenTouch, f) -> bool:
	var id: String = "" if selected!=null and not error.is_empty() else out.pick(cam,event.position)
	if id!="" and (f==null or id==prop):
		if id!=prop: select_prop(id)
		prop_grab=out.at(id)-_ground(event.position)
		floor_tap=false
	elif prop!="" and f==null and pick_wall(event.position)=="":
		floor_tap=true
	else:
		if prop!="": reset_selection()
		return false
	pointer=event.index
	origin=event.position
	dragged=false
	panning=false
	pinched=false
	return true

func select_prop(id: String) -> void:
	reset_selection()
	prop=id
	rotate_button.hide()
	back_button.hide()
	out.show_zones(id)
	out.mark(id,out.at(id),true)
	panel.show()
	prop_panel()
	sim._hint("가게 둘레에서 끌어 옮겨 주세요")

func prop_panel() -> void:
	panel.reset_size()
	var screen := get_viewport().get_visible_rect().size
	var foot := Vector3(out.at(prop).x,0,out.at(prop).y)
	var top := cam.unproject_position(foot+Vector3.UP*out.PROPS[prop][1])
	var y := top.y-panel.size.y-10
	if y<sim.SAFE+54: y=cam.unproject_position(foot+Vector3.BACK*out.PROPS[prop][0].y).y+14
	panel.position=Vector2(clampf(top.x-panel.size.x*0.5,5,screen.x-panel.size.x-5),clampf(y,sim.SAFE+54,screen.y-panel.size.y-72)).round()

func drag_prop(p: Vector2) -> void:
	var spot: Vector3 = out.fit(prop,_ground(p)+prop_grab)
	var place := Vector2(spot.y,spot.z)
	error=out.trouble(prop,place)
	out.put(prop,spot)
	out.mark(prop,place,error.is_empty())
	accept_button.disabled=not error.is_empty()
	prop_panel()
	_hint(error)

func drop_prop(event: InputEventScreenTouch) -> void:
	var id := prop
	var zone := _zone_at(event.position) if dragged else null
	if zone!=null and not event.canceled:
		if zone==stash_zone and id!="Platform":
			var kind: String = out.family(id)
			sim.decor.built.erase(kind)
			for other in out.PROPS:
				if out.family(other)!=kind: continue
				out.spots.erase(other)
				prop_start.erase(other)
				out.node(other).global_position=prop_home[other]
			if sim.decor.save():
				reset_selection()
				sim.decor.refresh()
				sim._hint("치워 두었어요. 건설에서 다시 놓을 수 있어요")
				return
			sim.decor.built[kind]=true
			_hint("저장하지 못했어요")
		else: _hint("평상은 늘 가게 옆에 둬요" if zone==stash_zone else "바깥 장식은 팔 수 없어요")
	elif not event.canceled and (dragged or floor_tap):
		if floor_tap: prop_grab=Vector2.ZERO
		var spot: Vector3 = out.fit(id,_ground(event.position)+prop_grab)
		var problem: String = out.trouble(id,Vector2(spot.y,spot.z))
		if problem.is_empty():
			out.keep(id,spot)
			reason=""
		else: _hint(problem)
	# 놓을 수 없는 자리면 마지막으로 놓인 자리로 돌아간다
	if out.spots.has(id): out.apply()
	else: out.node(id).global_position=prop_home[id]
	error=""
	accept_button.disabled=false
	out.mark(id,out.at(id),true)
	prop_panel()

# ── 벽 장식: 손가락으로 끌어 벽 아무 데나 건다 (대표님 2026-12-24)
func pick_wall(p: Vector2) -> String:
	if sim.current_floor!=1: return ""
	var eye := cam.project_ray_origin(p)
	var ray := cam.project_ray_normal(p)
	var nearest := INF
	var found := ""
	for id in sim.decor.wall_models:
		var r: Rect2 = sim.decor.wall_rect(id,Vector3.ZERO).grow(0.25)   # 손가락으로 잡기 쉽게 조금 넉넉히
		var hit = (sim.decor.wall_models[id].transform.orthonormalized()*AABB(Vector3(r.position.x,r.position.y,-0.1),Vector3(r.size.x,r.size.y,0.7))).intersects_ray(eye,ray)
		if hit!=null and eye.distance_squared_to(hit)<nearest:
			nearest=eye.distance_squared_to(hit)
			found=id
	return found

## 손가락이 가리키는 벽 자리 (벽, 벽을 따라, 높이)
func wall_hit(p: Vector2) -> Vector3:
	var eye := cam.project_ray_origin(p)
	var ray := cam.project_ray_normal(p)
	var left := (-10.8-eye.x)/ray.x
	var back: float = (-10.8-shop.extension-eye.z)/ray.z
	var at := eye+ray*minf(left,back)
	return Vector3(0,-at.z,at.y) if left<back else Vector3(1,at.x,at.y)

func add_wall(id: String) -> void:
	var decor = sim.decor
	if not decor.wall_slots.has(id):
		var spot = decor.wall_room(id)
		if spot==null or not decor.hang_wall(id,spot):
			_hint("벽에 빈자리를 만들어 주세요")
			return
	select_wall(id)

func select_wall(id: String) -> void:
	reset_selection()
	wall=id
	rotate_button.hide()
	back_button.hide()
	panel.show()
	show_wall(sim.decor.wall_slots[id])
	sim._hint("벽을 따라 끌어서 원하는 곳에 걸어 주세요")

func show_wall(spot: Vector3) -> void:
	spot=sim.decor.wall_fit(wall,spot)
	error="" if sim.decor.wall_free(wall,spot) else "다른 벽 장식과 겹쳐요"
	sim.decor.pose_wall(wall,spot)
	var r: Rect2 = sim.decor.wall_rect(wall,spot).grow(0.18)
	wall_marker.mesh.size=r.size
	var c := r.get_center()
	wall_marker.basis=Basis(Vector3.UP,PI/2 if spot.x==0 else 0.0)*Basis(Vector3.RIGHT,PI/2)
	wall_marker.position=Vector3(-10.77,c.y,-c.x) if spot.x==0 else Vector3(c.x,c.y,-10.77-shop.extension)
	wall_marker.mesh.material.albedo_color=Color(0.12,0.82,0.46,0.75) if error.is_empty() else Color(1,0.12,0.1,0.8)
	wall_marker.show()
	accept_button.disabled=not error.is_empty()
	wall_panel()

func wall_panel() -> void:
	panel.reset_size()
	var screen := get_viewport().get_visible_rect().size
	var half: float = wall_marker.mesh.size.y*0.5
	var top := cam.unproject_position(wall_marker.position+Vector3.UP*half)
	var y := top.y-panel.size.y-14
	if y<sim.SAFE+54: y=cam.unproject_position(wall_marker.position-Vector3.UP*half).y+14
	panel.position=Vector2(clampf(top.x-panel.size.x*0.5,5,screen.x-panel.size.x-5),clampf(y,sim.SAFE+54,screen.y-panel.size.y-72)).round()

## 벽 장식을 잡았거나, 잡은 채로 빈 곳을 짚었으면 참
func start_wall(event: InputEventScreenTouch, f) -> bool:
	var id := "" if selected!=null and not error.is_empty() else pick_wall(event.position)
	if id!="" and (f==null or id==wall):
		if id!=wall: select_wall(id)
		var hit := wall_hit(event.position)
		var spot: Vector3 = sim.decor.wall_fit(id,sim.decor.wall_slots[id])
		wall_grab=Vector2(spot.y-hit.y,spot.z-hit.z) if hit.x==spot.x else Vector2.ZERO
		floor_tap=false
	elif wall!="" and f==null:
		floor_tap=true
	else:
		if wall!="": reset_selection()
		return false
	pointer=event.index
	origin=event.position
	dragged=false
	panning=false
	pinched=false
	return true

func drag_wall(p: Vector2) -> void:
	var hit := wall_hit(p)
	show_wall(Vector3(hit.x,hit.y+wall_grab.x,hit.z+wall_grab.y))
	_hint(error)

func drop_wall(event: InputEventScreenTouch) -> void:
	var decor = sim.decor
	var zone := _zone_at(event.position) if dragged else null
	if zone==stash_zone and not event.canceled:   # 가구 보관처럼 바로 확정
		var id := wall
		var spot: Vector3 = decor.wall_slots[id]
		decor.take_wall(id)
		if decor.save():
			wall_start.erase(id)
			reset_selection()
			sim._hint("떼어 두었어요. 건설에서 다시 걸 수 있어요")
			return
		decor.hang_wall(id,spot)
		_hint("저장하지 못했어요")
	elif zone==sell_zone and zone!=null: _hint("벽 장식은 팔 수 없어요")
	elif not event.canceled and (dragged or floor_tap):
		var hit := wall_hit(event.position)
		if floor_tap: wall_grab=Vector2.ZERO
		if not floor_tap or hit.z>0:   # 바닥을 짚은 것은 무시
			if decor.hang_wall(wall,Vector3(hit.x,hit.y+wall_grab.x,hit.z+wall_grab.y)): reason=""
			else: _hint("다른 벽 장식과 겹쳐요")
	show_wall(decor.wall_slots[wall])   # 겹친 자리에 놓으면 마지막으로 걸린 자리로 돌아간다

func installed_index(f: Dictionary) -> int:
	var index: int = sim.furniture.find_custom(func(item): return is_same(item,f))
	return index if not sim.edit_mode or index < initial.size() else -1

func can_sell(f: Dictionary) -> bool:
	return installed_index(f)>=0

# 보관·팔기 칸에 떨어뜨림. 못 빼는 가구면 원래 자리로 되돌린다.
func drop(f: Dictionary, selling: bool) -> void:
	var ok := false
	var reason := "보관하지 못했어요"
	if installed_index(f) < 0: reason = "배치 완료 뒤에 뺄 수 있어요"
	elif sim.staff.interview_kind() == f.kind: reason = "면접을 먼저 마쳐 주세요"
	elif selling:
		upgrade.fixture = f
		upgrade._request_sale()
		ok = true
	else:
		ok = sell(f,true)
		if ok and pending_drops.is_empty(): sim._hint("보관함에 넣었어요")
	if not ok:
		turn = f.turn
		check(f.cell)
		commit()
		_hint(reason)

func _defer_drop(f: Dictionary, stash: bool, proceeds: int) -> void:
	var index := installed_index(f)
	pending_drops.append({"index":index,"cell":initial.pop_at(index),"fixture":f,"stash":stash})
	proceeds_due+=proceeds
	sim.furniture.remove_at(index)
	f.model.hide()
	if f.has("star_label"): f.star_label.hide()
	sim._rebuild_nav()

func _store(f: Dictionary) -> void:
	var pack: Dictionary = sim.Upgrade.pack(f)
	pack.erase("employee")
	sim.decor.storage.append(pack)

# 마지막 계산대를 뺀 뒤에는 이어서 뺀 가구도 완료할 때 함께 확정한다.
func sell(f: Dictionary, stash := false) -> bool:
	if not sim.edit_mode or not can_sell(f) or sim.staff.interview_kind() == f.kind: return false
	var index := installed_index(f)
	var corner_kept: bool = stash and sim.Corner.GOODS.has(f.kind)  # 보관하는 코너는 재고를 들고 가므로 환불 없음
	var proceeds: int = (0 if stash else sim.Upgrade.sale(f)) + (0 if corner_kept else sim.Upgrade.stock_refund(sim,f))
	if not pending_drops.is_empty() or (sim.is_counter(f) and f.get("floor",1)==1 and _installed_desks().size()==1):
		_defer_drop(f,stash,proceeds)
		upgrade.hide()
		reset_selection()
		return true
	var cell = initial.pop_at(index)
	sim.furniture.remove_at(index)
	sim.money += proceeds
	if stash: _store(f)
	if not sim.save_layout(initial) or not sim.decor.save():
		if stash: sim.decor.storage.pop_back()
		sim.money -= proceeds
		sim.furniture.insert(index,f)
		initial.insert(index,cell)
		sim.save_layout(initial)
		_hint("저장하지 못했어요")
		return false
	_release(f)
	upgrade.hide()
	reset_selection()
	sim.decor.refresh()
	sim._refresh_ui()
	return true

func _release(f: Dictionary) -> void:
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
	for cu in sim.customers:   # 그 가구를 쓰러 가거나 쓰던 손님은 나간다
		if not is_same(cu.get("use"),f): continue
		cu.erase("use")
		cu.erase("chair")
		cu.state = "exit"
		cu.path = sim._path(cu.cell,sim.DOOR)
		if not cu.path.is_empty(): cu.path.remove_at(0)

func point(p: Vector2) -> void:
	var v: Vector3 = (shop.floor_hit(p)+offset)/shop.CELL
	var c := Vector2i(roundi(v.x)+3,roundi(v.z)+3)
	if c!=candidate: check(c,4)

func check(c: Vector2i, directions := 1) -> void:
	candidate=c
	var before: Array = sim.snapshot()
	selected.cell=c
	var first := turn
	for step in directions:
		selected.turn=(first+step)%4
		error=issue()
		if error.is_empty():
			turn=selected.turn
			break
	if directions>1 and not error.is_empty():
		selected.turn=first
		error=issue()
	if error=="다른 가구가 있어요":
		var cells: Array = sim._fcells(selected)
		for f in sim.furniture:
			if is_same(f,selected) or not sim.occupies(f,sim.current_floor): continue
			if sim._fcells(f).any(func(cell): return cell in cells):
				error=sim.label_of(f.kind)+" 자리예요"
				break
	elif error=="입구에서 빨간 칸까지 갈 수 없어요":
		for f in sim.furniture:
			if sim.occupies(f,sim.current_floor) and f.cell+sim._ffront(f)==sim.blocked_cell:
				error=sim.label_of(f.kind)+" 앞까지 갈 수 없어요"
				break
	error=error.trim_suffix(" · 회전해 주세요").replace(" 바로 앞 한 칸은"," 앞은")
	show_spaces(sim.blocked_cell)
	sim.apply_layout(before)
	var ok := error.is_empty()
	accept_button.disabled=not ok
	marker.visible=true
	var corner: bool = selected.kind in sim.CORNERS
	marker.mesh.size=Vector2.ONE*shop.CELL*(sim.CORNER_SIZE if corner else 1)
	marker.position=shop.cell_position(c)+Vector3.UP*0.085
	if corner: marker.position=shop.furniture_position(selected.kind,c,turn)+Vector3.UP*0.085
	if selected.kind in sim.LIFTS:
		marker.mesh.size=Vector2(sim.footprint(selected.kind,turn))*shop.CELL
		marker.position=shop.furniture_position(selected.kind,c,turn)+Vector3.UP*0.085
	if selected.kind==sim.BELT:
		marker.mesh.size=Vector2(2,1)*shop.CELL if turn%2==0 else Vector2(1,2)*shop.CELL
		marker.position=shop.furniture_position(selected.kind,c,turn)+Vector3.UP*0.085
	marker.position.y+=shop.floor_height()
	if selected.kind=="freezer" and c.y==7: marker.position.z-=0.48
	marker.mesh.material.albedo_color=Color(0.12,0.82,0.46,0.88) if ok else Color(1,0.12,0.1,0.88)
	arrow.visible=not corner and not sim.two_sided(selected)
	var front: Vector2i=sim.DIRS[turn]
	arrow.position=marker.position+Vector3(front.x*1.55,0.04,front.y*1.55)
	_hint(error)

func preview() -> void:
	selected.model.visible=true
	selected.model.position=shop.furniture_position(selected.kind,candidate,turn)+Vector3.UP*(shop.floor_height()+0.18)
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
	if sim._counter()!=null: sim.counter_cell=sim._counter().cell
	sim._rebuild_nav()
	check(candidate)

func rotate_item() -> void:
	if selected==null: return
	turn=(turn+1)%4
	check(candidate,3)
	if error.is_empty(): commit()
