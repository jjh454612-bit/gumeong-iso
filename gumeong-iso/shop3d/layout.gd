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
	for row in range(8+2*sim.merchant.EXTRA_ROWS):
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
	for z in range(-2*sim.merchant.EXTRA_ROWS,7):
		for col in range(7,7+2*sim.merchant.EXTRA_COLS):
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
		total+=sim.cost_of(sim.furniture[i].kind)
	return total

func add_fixture(kind: String) -> void:
	if selected!=null and not error.is_empty(): return
	if not sim.edit_mode or not sim.equipment(kind): return
	if not sim.decor.unlocked(kind): return
	if sim.money<total_cost()+sim.cost_of(kind):
		sim._hint("돈이 부족해요")
		return
	reset_selection()
	var f: Dictionary=sim.make_fixture(kind)
	sim.furniture.append(f)
	var cells := [Vector2i(2,2),Vector2i(4,2),Vector2i(4,4)]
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
		sim._price_hint("배치 완료 시 결제",total_cost())
		return
	sim.furniture.pop_back()
	sim._rebuild_nav()
	sim._hint("중앙에 빈자리를 만들어 주세요")

func begin() -> void:
	sim.hud_root.hide()
	initial=sim.snapshot()
	saved_cam=cam.transform
	edit_pan=Vector3(0,0,sim.first_row*shop.CELL*.5)
	fit_shop()
	apply_edit_cam()
	shop.get_node("HUD/Controls").hide()
	show()
	reset_selection()

func fit_shop() -> void:
	var screen := get_viewport().get_visible_rect().size
	# 세로 화면은 아래 배치 창 자리(186)를 비우고, 가로 화면은 위아래 버튼 자리만 비운다 (대표님 2026-12-17: 너무 멀리서 봄)
	var usable := maxf(1,screen.y-(70.0 if screen.x > screen.y else sim.SAFE+186))
	fit_size=maxf(32.0*screen.y/(screen.x-12),27.0*screen.y/usable)
	cam.size=fit_size
	back_button.position=Vector2((screen.x-94)*0.5,screen.y-64)

func apply_edit_cam() -> void:
	edit_pan.x=clampf(edit_pan.x,-14,14)
	edit_pan.z=clampf(edit_pan.z,-14,14)
	cam.rotation_degrees=Vector3(-EDIT_PITCH,EDIT_YAW,0)
	cam.position=edit_pan+cam.basis.z*52.0

func zoom_edit(d: float) -> void:
	cam.size=clampf(cam.size+d,16.0,fit_size*1.2)

func finish() -> void:
	back_button.hide()
	sim.hud_root.show()
	hide()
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
	if not sim.decor.save() or not sim.save_layout():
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
	for m in grid: m.visible = sim.in_room(m.get_meta("cell"))
	show_spaces()
	sim._hint("가구를 끌거나 선택한 뒤 빈칸을 누르세요")

func show_spaces(blocked:=Vector2i(-99,-99)) -> void:
	var cells := {}
	for f in sim.furniture:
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

func pick(p: Vector2):
	var eye := cam.project_ray_origin(p)
	var ray := cam.project_ray_normal(p)
	var nearest := INF
	var result = null
	for f in sim.furniture:
		var size: Vector3 = SIZES.get(f.kind,Vector3(2.8,3,1.9))
		if f.kind=="shelf": size=Vector3(shop.CELL,2.94,1.94)
		var facing: int = turn if is_same(f,selected) else f.turn
		if facing%2: size=Vector3(size.z,size.y,size.x)
		var hit = AABB(f.model.position-Vector3(size.x,0,size.z)*0.5,size).intersects_ray(eye,ray)
		if hit!=null and is_same(f,selected): return f
		if hit!=null and eye.distance_squared_to(hit)<nearest:
			nearest=eye.distance_squared_to(hit)
			result=f
	return result

func start(event: InputEventScreenTouch) -> void:
	if pointer!=-1: return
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
		elif dragged or floor_tap or origin.distance_to(event.position)>5:
			point(event.position)
			if error.is_empty(): commit()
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
	error=sim.validate()
	show_spaces(sim.blocked_cell)
	sim.apply_layout(before)
	var ok := error.is_empty()
	accept_button.disabled=not ok
	marker.visible=true
	marker.position=shop.cell_position(c)+Vector3.UP*0.085
	if selected.kind=="freezer" and c.y==7: marker.position.z-=0.48
	marker.mesh.material.albedo_color=Color(0.12,0.82,0.46,0.88) if ok else Color(1,0.12,0.1,0.88)
	arrow.visible=not sim.two_sided(selected)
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
	var size: Vector3 = SIZES.get(selected.kind,Vector3(2.8,3,1.9))
	var depth := size.z if turn%2==0 else size.x
	var top := cam.unproject_position(selected.model.position+Vector3(0,size.y,-depth*0.5)).y
	var y := top-panel.size.y-7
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
