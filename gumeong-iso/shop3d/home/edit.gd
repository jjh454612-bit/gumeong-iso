extends Control
# 집에 가구 놓기 (대표님 2026-12-24: 자율 배치). 손짓과 버튼은 가게 배치 화면과 같다
# 끌어서 옮기고, 돌리고, 체크로 끝낸다. 새 가구는 체크할 때 돈을 낸다. 놓인 가구는 보관·팔기 칸에 끌어다 놓는다
signal done
const Goods = preload("res://shop3d/home/goods.gd")
const UIArt = preload("res://shop3d/ui_art.gd")
var town
var sim
var layout
var home
var chosen = null      # 옮기는 가구
var before := []       # 옮기기 전 자리 [x,z,turn]. 새 가구면 빈 목록
var from_box := -1     # 보관함에서 꺼낸 번호
var error := ""
var pointer := -1
var origin := Vector2.ZERO
var offset := Vector2.ZERO
var dragged := false
var on_item := false
var panel := HBoxContainer.new()
var accept: Button
var leave := Button.new()
var stash: Panel
var sell: Panel
var hint := Label.new()
var price: HBoxContainer
var marker := MeshInstance3D.new()

func setup(owner_town) -> void:
	town = owner_town
	sim = town.sim
	layout = town.shop.layout
	home = town.home
	size = Vector2(sim.SW,sim.SH)
	theme = sim.mode_btn.theme
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = UIArt.FILTER
	add_child(panel)
	panel.add_theme_constant_override("separation",5)
	for title in ["배치 완료","회전","취소"]:
		var b := Button.new()
		b.custom_minimum_size = Vector2(33,32)
		b.accessibility_name = title
		if title == "배치 완료": UIArt.button(b)
		else: UIArt.segment(b,true)
		b.draw.connect(layout.draw_symbol.bind(b,title))
		panel.add_child(b)
		match title:
			"배치 완료":
				accept = b
				b.pressed.connect(confirm)
				sim.notice.explain(b,func(): return error)
			"회전": b.pressed.connect(rotate_item)
			"취소": b.pressed.connect(cancel)
	add_child(leave)
	leave.text = "나가기"
	leave.size = Vector2(94,40)
	leave.position = Vector2((size.x-94)*0.5,size.y-64)
	UIArt.segment(leave,true)
	leave.pressed.connect(finish)
	stash = layout._zone("보관")
	sell = layout._zone("팔기")
	for zone in [stash,sell]:
		zone.reparent(self,false)
		zone.show()
	stash.position = Vector2(12,size.y-68)
	sell.position = Vector2(size.x-108,size.y-68)
	add_child(hint)
	hint.position = Vector2((size.x-308)/2,sim._hud_top()+4)
	hint.size = Vector2(308,30)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size",14)
	hint.add_theme_color_override("font_outline_color",Color.BLACK)
	hint.add_theme_constant_override("outline_size",4)
	var plane := PlaneMesh.new()
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	plane.material = paint
	marker.mesh = plane
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	home.add_child(marker)
	home.editor = self
	home.hero.hide()
	home.set_process(false)
	_rest()

func _rest() -> void:
	chosen = null
	pointer = -1
	marker.hide()
	panel.hide()
	leave.show()
	say("가구를 끌어서 옮기세요")

func say(text: String) -> void:
	if price: price.queue_free()
	price = null
	hint.text = text

func bring(id: String, box_index := -1) -> bool:
	if box_index < 0 and sim.money < Goods.GOODS[id].price: return false
	var seat: Array = home.vacancy(id)
	if seat.is_empty():
		sim.notice.warn("놓을 자리가 없어요")
		return false
	chosen = home.add(id,seat[0],seat[1],seat[2])
	before = []
	from_box = box_index
	check()
	if box_index < 0:
		say("")
		price = sim._price_row(hint,Rect2(Vector2.ZERO,hint.size),Goods.GOODS[id].price,"coin","배치 완료 시 결제")
		for c in price.get_children():
			if c is Label:
				c.add_theme_color_override("font_color",Color.WHITE)
				c.add_theme_color_override("font_outline_color",Color.BLACK)
				c.add_theme_constant_override("outline_size",4)
	return true

func check() -> void:
	error = home.problem(chosen.id,chosen.x,chosen.z,chosen.turn,chosen)
	home.pose(chosen)
	home.place()
	chosen.node.visible = true
	chosen.node.position.y += 0.18
	var r: Rect2 = home.outline(chosen.id,chosen.x,chosen.z,chosen.turn)
	marker.show()
	marker.mesh.size = r.size
	marker.position = Vector3(r.get_center().x,0.07,r.get_center().y)
	marker.mesh.material.albedo_color = Color(0.12,0.82,0.46,0.8) if error == "" else Color(1,0.12,0.1,0.8)
	accept.disabled = error != ""
	accept.queue_redraw()
	if error != "": say("")
	elif price == null: say(Goods.GOODS[chosen.id].name+" · 배치 가능")

func _process(_dt: float) -> void:
	if chosen == null: return
	leave.hide()
	panel.show()
	var g: Dictionary = Goods.GOODS[chosen.id]
	var low: Vector2 = home.cam.unproject_position(chosen.node.position)
	var top: Vector2 = home.cam.unproject_position(chosen.node.position+Vector3.UP*g.size.y)
	var r: Rect2 = home.outline(chosen.id,chosen.x,chosen.z,chosen.turn)
	var reach: float = r.size.length()/2*sin(deg_to_rad(home.pitch))*size.y/home.zoom
	var y := top.y-reach-panel.size.y-7
	if y < sim._hud_top()+38: y = low.y+reach+7
	panel.position = Vector2(clampf(low.x-panel.size.x/2,5,size.x-panel.size.x-5),clampf(y,sim._hud_top()+38,size.y-panel.size.y-72)).round()

func pick(p: Vector2):
	var eye: Vector3 = home.cam.project_ray_origin(p)
	var ray: Vector3 = home.cam.project_ray_normal(p)
	var best = null
	var near := INF
	for it in home.items:
		if not it.node.visible: continue
		var g: Dictionary = Goods.GOODS[it.id]
		for r in home.boxes(it.id,it.x,it.z,it.turn):
			var hit = AABB(Vector3(r.position.x,g.get("low",it.node.position.y),r.position.y),Vector3(r.size.x,maxf(g.size.y,0.1),r.size.y)).intersects_ray(eye,ray)
			if hit == null: continue
			if is_same(it,chosen): return it
			if eye.distance_squared_to(hit) < near:
				near = eye.distance_squared_to(hit)
				best = it
	return best

## 손짓을 받는다. 빈 바닥을 끌거나 두 손가락이면 false: 집 화면이 시점을 움직인다
func take(e: InputEvent) -> bool:
	if e is InputEventScreenTouch and e.pressed:
		if pointer != -1 or not home.fingers.is_empty(): return false
		var it = pick(e.position)
		on_item = it != null and (chosen == null or is_same(it,chosen) or _settle())
		if not on_item: return false
		if not is_same(it,chosen):
			chosen = it
			before = [it.x,it.z,it.turn]
			from_box = -1
			check()
		pointer = e.index
		origin = e.position
		dragged = false
		offset = Vector2(it.x,it.z)-home.floor_hit(origin)
		return true
	if pointer == -1: return false
	if e is InputEventScreenDrag and e.index == pointer:
		if origin.distance_to(e.position) > 5: dragged = true
		if not dragged: return true
		var s: Array = home.fit(chosen.id,home.floor_hit(e.position)+offset,chosen.turn)
		if s != [chosen.x,chosen.z,chosen.turn]:
			chosen.x = s[0]
			chosen.z = s[1]
			chosen.turn = s[2]
			check()
		var over := _zone_at(e.position)
		for zone in [stash,sell]: layout._light(zone,zone == over)
		return true
	if e is InputEventScreenTouch and e.index == pointer:
		pointer = -1
		for zone in [stash,sell]: layout._light(zone,false)
		var over := _zone_at(e.position)
		if dragged and over and not e.canceled: drop(over == sell)
		elif error != "": sim.notice.warn(error)
		return true
	return e is InputEventMouseMotion and pointer != -1

func _zone_at(p: Vector2) -> Panel:
	for zone in [stash,sell]: if zone.get_global_rect().has_point(p): return zone
	return null

## 다른 가구를 고르기 전에 지금 것을 놓는다. 새 가구는 체크해야 하므로 바꿀 수 없다
func _settle() -> bool:
	if before.is_empty() or error != "": return false
	home.pose(chosen)
	town.save_home()
	return true

func rotate_item() -> void:
	if home.kind(chosen.id) == "wall": return
	var s: Array = home.fit(chosen.id,Vector2(chosen.x,chosen.z),posmod(chosen.turn+1,4))
	chosen.x = s[0]
	chosen.z = s[1]
	chosen.turn = s[2]
	check()
	if error != "": sim.notice.warn(error)

func confirm() -> void:
	if chosen == null or error != "": return
	if before.is_empty():
		if from_box >= 0: town.state.box.remove_at(from_box)
		else:
			var cost: int = Goods.GOODS[chosen.id].price
			if sim.money < cost:
				sim.notice.lack()
				return
			sim.money -= cost
			ShopAudio.play("coin")
	finish()

func cancel() -> void:
	if before.is_empty(): home.remove(chosen)
	else:
		chosen.x = before[0]
		chosen.z = before[1]
		chosen.turn = before[2]
		home.pose(chosen)
	chosen = null
	finish()

## 보관·팔기 칸에 놓았을 때
func drop(selling: bool) -> void:
	if before.is_empty():   # 아직 안 산 가구는 뺄 게 없으니 놓을 자리로 되돌린다
		var seat: Array = home.fit(chosen.id,Vector2.ZERO,chosen.turn)
		chosen.x = seat[0]
		chosen.z = seat[1]
		chosen.turn = seat[2]
		check()
		return
	var id: String = chosen.id
	home.remove(chosen)
	var limited: bool = selling and Goods.GOODS[id].get("gift",false)   # 한정 가구는 다시 못 구하니 버리지 않고 보관
	if limited: selling = false
	# 일일보상으로 받은 가구는 팔아도 돈이 되지 않는다 (대표님 2026-12-24)
	var gifted: int = town.state.gifts.get(id,0)
	if selling and gifted > 0: town.state.gifts[id] = gifted-1
	elif selling: sim.money += Goods.sale(id)
	else: town.state.box.append(id)
	ShopAudio.play("coin" if selling else "box")
	town.save_home()
	_rest()
	say(("선물이라 보관함에 넣었어요" if Goods.GOODS[id].has("from") else "한정 가구라 보관함에 넣었어요") if limited else "받은 가구라 돈 없이 치웠어요" if selling and gifted > 0 else "팔았어요" if selling else "보관함에 넣었어요")

func finish() -> void:
	if chosen != null: home.pose(chosen)
	chosen = null
	home.editor = null
	home.ways()
	home.set_process(true)
	marker.queue_free()
	town.save_home()
	done.emit()
	queue_free()
