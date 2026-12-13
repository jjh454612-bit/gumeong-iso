extends Node3D

const LABELS := {"shelf":"진열대","fridge":"냉장고","counter":"계산대","freezer":"냉동고"}
const SIZES := {"shelf":Vector3(2.88,2.94,1.38),"counter":Vector3(3,2.5,1.85),"freezer":Vector3(3.05,1.94,2),"fridge":Vector3(2.69,4.26,2.2)}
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
var catalog := HBoxContainer.new()
var panel := HBoxContainer.new()
var rotate_button: Button
var marker: MeshInstance3D
var arrow: MeshInstance3D
var grid: Array = []
var spaces: Array = []
var legend := Label.new()
var saved_cam: Transform3D
# 꾸미기 중 화면 이동: 빈 바닥을 끌면 화면이 밀리고, 두 손가락(또는 마우스 휠)으로 확대·축소
const EDIT_EYE := Vector3(24,43,25)
const EDIT_LOOK := Vector3(0,0,1)
var edit_pan := Vector3.ZERO
var panning := false
var touches := {}
var pinch_d := 0.0
var pinched := false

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
	for row in 8:
		for col in 7:
			var c := Vector2i(col,row)
			var m := tile(shop.CELL-0.15,Color(0.9,1,0.94,0.54))
			m.position = shop.cell_position(c)+Vector3.UP*0.05
			if row==7: m.position.z-=0.48
			if col==3 and row>=6: m.mesh.material.albedo_color=Color(0.22,0.3,0.39,0.6)
			elif (row+col)%2: m.mesh.material.albedo_color=Color(0.61,0.86,0.80,0.42)
			grid.append(m)
	marker=tile(shop.CELL,Color.WHITE)
	arrow=tile(0.62,Color.WHITE)
	arrow.rotation.y=PI/4
	for i in sim.COLS*(sim.ROWS+1)+1:
		spaces.append(tile(shop.CELL-0.21,Color.WHITE))
	shop.get_node("HUD").add_child(legend)
	legend.theme=sim.mode_btn.theme
	legend.text="파랑  손님 자리     ·     노랑  점주 자리"
	legend.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	legend.position=Vector2(70,sim.SAFE+80)
	legend.size=Vector2(290,24)
	legend.add_theme_font_size_override("font_size",14)
	legend.add_theme_color_override("font_outline_color",Color("34271c"))
	legend.add_theme_constant_override("outline_size",4)
	legend.hide()
	shop.get_node("HUD").add_child(panel)
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.offset_left=-169
	panel.offset_right=169
	panel.offset_top=-151
	panel.offset_bottom=-105
	panel.add_theme_constant_override("separation",8)
	for title in ["회전","취소","배치 완료"]:
		var button := Button.new()
		button.text=title
		button.custom_minimum_size=Vector2(107,46)
		button.theme=sim.mode_btn.theme
		sim._gold_btn(button)
		panel.add_child(button)
		match title:
			"회전":
				rotate_button=button
				button.pressed.connect(rotate_item)
			"취소": button.pressed.connect(cancel)
			_: button.pressed.connect(confirm)
	panel.hide()
	shop.get_node("HUD").add_child(catalog)
	catalog.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	catalog.offset_left=-169
	catalog.offset_right=169
	catalog.offset_top=-204
	catalog.offset_bottom=-158
	catalog.add_theme_constant_override("separation",8)
	for kind in sim.EQUIPMENT:
		var button := Button.new()
		button.theme=sim.mode_btn.theme
		sim._gold_btn(button)
		button.add_theme_font_size_override("font_size",13)
		button.add_theme_constant_override("icon_max_width",16)
		button.custom_minimum_size=Vector2(107,46)
		button.pressed.connect(add_fixture.bind(kind))
		catalog.add_child(button)
	catalog.hide()

func total_cost() -> int:
	var total := 0
	for i in range(initial.size(),sim.furniture.size()):
		total+=sim.FIXTURE_COST[sim.furniture[i].kind]
	return total

func refresh_catalog() -> void:
	for i in sim.EQUIPMENT.size():
		var kind: String = sim.EQUIPMENT[i]
		var btn: Button = catalog.get_child(i)
		btn.icon=null
		var price: int = sim.FIXTURE_COST[kind]
		btn.disabled=sim.money<total_cost()+price
		btn.text=LABELS[kind]+"\n"+sim._comma(price)+"원"
		btn.visible=sim.decor.unlocked(kind)

func add_fixture(kind: String) -> void:
	if not sim.edit_mode or kind not in sim.EQUIPMENT: return
	if not sim.decor.unlocked(kind): return
	if sim.money<total_cost()+sim.FIXTURE_COST[kind]:
		sim._hint("돈이 부족해요")
		return
	reset_selection()
	var f: Dictionary=sim.make_fixture(kind)
	sim.furniture.append(f)
	var cells := [Vector2i(2,2),Vector2i(4,2),Vector2i(4,4)]
	for y in sim.ROWS:
		for x in sim.COLS: cells.append(Vector2i(x,y))
	for cell in cells:
		f.cell=cell
		if sim.validate()!="": continue
		shop.build_fixture(f)
		refresh_catalog()
		selected=f
		turn=f.turn
		rotate_button.disabled=false
		for j in range(49,56): grid[j].visible=kind=="freezer"
		check(cell)
		sim._hint("배치 완료 시 %s원 결제" % sim._comma(total_cost()))
		return
	sim.furniture.pop_back()
	sim._rebuild_nav()
	sim._hint("중앙에 빈자리를 만들어 주세요")

func begin() -> void:
	initial=sim.snapshot()
	saved_cam=cam.transform
	edit_pan=Vector3.ZERO
	cam.size=34.7
	apply_edit_cam()
	shop.get_node("HUD/Controls").hide()
	show()
	legend.show()
	panel.show()
	refresh_catalog()
	catalog.show()
	reset_selection()

func apply_edit_cam() -> void:
	edit_pan.x=clampf(edit_pan.x,-14,14)
	edit_pan.z=clampf(edit_pan.z,-14,14)
	cam.position=EDIT_EYE+edit_pan
	cam.look_at(EDIT_LOOK+edit_pan)

func zoom_edit(d: float) -> void:
	cam.size=clampf(cam.size+d,16.0,48.0)

func finish() -> void:
	catalog.hide()
	hide()
	legend.hide()
	panel.hide()
	selected=null
	pointer=-1
	cam.transform=saved_cam
	shop.frame_shop()
	sim._hint("발주에서 불량식품을 주문해 주세요" if sim.installed("shelf") and sim._stocked_shelves().is_empty() else "")

func cancel() -> void:
	sim.trim_furniture(initial.size())
	sim.apply_layout(initial)
	sim._set_mode("")

func confirm() -> void:
	if selected!=null and error!="":
		reset_selection()
		sim._hint("놓을 수 없어 원래 자리로 돌렸어요")
		return
	var issue: String=sim.validate()
	if issue!="":
		show_spaces(sim.blocked_cell)
		sim._hint(issue)
		return
	var cost := total_cost()
	if sim.money<cost:
		sim._hint("돈이 부족해요")
		return
	sim.money-=cost
	if not sim.decor.save() or not sim.save_layout():
		sim.money+=cost
		sim.decor.save()
		sim._hint("배치를 저장하지 못했어요")
		return
	sim._set_mode("")
	sim._refresh_ui()

func reset_selection() -> void:
	pointer=-1
	selected=null
	error=""
	marker.hide()
	arrow.hide()
	rotate_button.disabled=true
	for j in grid.size(): grid[j].visible=j<49
	show_spaces()
	sim._hint("가구를 끌거나 선택한 뒤 빈칸을 누르세요")

func show_spaces(blocked:=Vector2i(-99,-99)) -> void:
	var seen := {}
	for i in spaces.size():
		if i>sim.furniture.size():
			spaces[i].hide()
			continue
		var clerk: bool = i==sim.furniture.size()
		var f = null if clerk else sim.furniture[i]
		var cell: Vector2i = sim._owner_cell() if clerk else f.cell+sim._ffront(f)
		var tile_node: MeshInstance3D=spaces[i]
		tile_node.visible=not seen.has(cell)
		seen[cell]=true
		tile_node.position=shop.cell_position(cell)+Vector3.UP*0.105
		var tint := Color("ffce4c") if clerk else Color("449fee")
		if blocked==cell: tint=Color("ff3939")
		tint.a=0.84
		tile_node.mesh.material.albedo_color=tint

func pick(p: Vector2):
	var eye := cam.project_ray_origin(p)
	var ray := cam.project_ray_normal(p)
	var nearest := INF
	var result = null
	for f in sim.furniture:
		var size: Vector3 = SIZES[f.kind]
		if f.kind=="shelf": size=Vector3(shop.CELL,2.94,1.94)
		if f.turn%2: size=Vector3(size.z,size.y,size.x)
		var hit = AABB(f.model.position-Vector3(size.x,0,size.z)*0.5,size).intersects_ray(eye,ray)
		if hit!=null and eye.distance_squared_to(hit)<nearest:
			nearest=eye.distance_squared_to(hit)
			result=f
	return result

func start(event: InputEventScreenTouch) -> void:
	if pointer!=-1: return
	var f = pick(event.position)
	floor_tap=f==null
	if f!=null:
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
	offset=Vector3.ZERO if floor_tap else shop.cell_position(selected.cell)-shop.floor_hit(origin)

func _input(event: InputEvent) -> void:
	if not sim.edit_mode:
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
	elif event is InputEventScreenTouch and not event.pressed and event.index==pointer:
		pointer=-1
		if panning or pinched:   # 화면만 움직였으면 놓지 않음
			panning=false
			if pinched and not floor_tap and selected!=null: reset_selection()
			pinched=false
			get_viewport().set_input_as_handled()
			return
		if selected==null:
			get_viewport().set_input_as_handled()
			return
		if event.canceled:
			reset_selection()
		elif dragged or floor_tap or origin.distance_to(event.position)>5:
			point(event.position)
			if error.is_empty(): commit()
			else:
				var reason := error
				reset_selection()
				sim._hint(reason)
		get_viewport().set_input_as_handled()

func point(p: Vector2) -> void:
	var v: Vector3 = (shop.floor_hit(p)+offset)/shop.CELL
	var c := Vector2i(roundi(v.x)+3,roundi(v.z)+3)
	if c!=candidate: check(c)

func check(c: Vector2i) -> void:
	candidate=c
	var before: Array = sim.snapshot()
	selected.cell=c
	selected.turn=turn
	error=sim.validate(false)
	show_spaces(sim.blocked_cell)
	sim.apply_layout(before)
	var ok := error.is_empty()
	marker.visible=true
	marker.position=shop.cell_position(c)+Vector3.UP*0.085
	if selected.kind=="freezer" and c.y==7: marker.position.z-=0.48
	marker.mesh.material.albedo_color=Color(0.12,0.82,0.46,0.88) if ok else Color(1,0.12,0.1,0.88)
	arrow.show()
	var front: Vector2i=sim.DIRS[turn]
	arrow.position=marker.position+Vector3(front.x*1.55,0.04,front.y*1.55)
	sim._hint(LABELS[selected.kind]+" · 배치 가능" if ok else error)

func preview() -> void:
	selected.model.position=shop.furniture_position(selected.kind,candidate,turn)+Vector3.UP*0.18
	selected.model.rotation.y=turn*PI/2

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
