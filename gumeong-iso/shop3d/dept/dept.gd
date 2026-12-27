extends Node3D
# 백화점 화면 (2호점, 대표님 2026-12-23·26). 한 번에 한 층만 불러온다. 매장 자리는 정해져 있고 무엇을 넣을지만 고른다
const Brands = preload("res://shop3d/dept/brands.gd")
const Walkers = preload("res://shop3d/dept/walkers.gd")
const UIArt = preload("res://shop3d/ui_art.gd")
const CornerText = preload("res://shop3d/corner_text.gd")
const Store = preload("res://shop3d/dept/store.gd")
const C := 21.6/7.0
const GUESTS := 16
const MODELS := "res://shop3d/models/shops/%s.glb"
static var glow: GradientTexture2D
var town
var shop
var sim
var books
var level := 1
var world: Node3D
var walkers: Node3D
var cam := Camera3D.new()
var yaw := 45.0
var pitch := 38.0
var zoom := 56.0
var pan := Vector3(1.6,0,1.6)
var fingers := {}
var pressed_at := Vector2.INF   # 끌지 않고 톡 누른 것만 고르기로 친다
var back: Array[Node3D] = []
var left: Array[Node3D] = []
var hud: Control
var money: Label
var gems: Label
var marks: Array = []    # 자리마다 더하기 단추
var aim := -1            # 더하기를 눌러 고르는 중인 자리
var placing := ""        # 자리를 고르는 중인 매장
var store: Control
var info: Control

func setup(owner_town) -> void:
	town = owner_town
	shop = town.shop
	sim = town.sim
	books = town.books
	_light()
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.far = 400
	store = Store.new()
	town.add_child(store)
	store.setup(sim,books)
	store.picked.connect(pick)
	store.closed.connect(func():
		aim = -1
		build_hud())
	show_level(clampi(level,1,int(books.data.floors)))
	place()

func _exit_tree() -> void:
	if is_instance_valid(hud): hud.queue_free()
	if is_instance_valid(store): store.queue_free()

func busy() -> bool: return store.visible or placing != "" or info != null

func _light() -> void:
	var sun: DirectionalLight3D = shop.get_node("Sun").duplicate()
	sun.show()
	sun.directional_shadow_max_distance = 260.0
	sun.rotation_degrees = Vector3(-77,20,0)
	sun.light_color = Color(1,0.93,0.82)
	sun.light_energy = 0.1175
	sun.shadow_opacity = 0.5
	sun.shadow_blur = 2.5
	add_child(sun)
	var air: Environment = shop.get_node("Environment").environment.duplicate()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color("4a3d38")
	air.ambient_light_color = Color(1,0.94,0.86)
	air.ambient_light_energy = 0.42
	air.fog_enabled = false
	cam.environment = air

# ---------- 층 짓기 ----------
func show_level(n: int) -> void:
	books.settle()
	level = n
	if world: world.free()
	back.clear()
	left.clear()
	world = Node3D.new()
	add_child(world)
	var hall := _prop("dept_hall",Vector3.ZERO,0)
	back.append(hall.get_node("Back"))
	left.append(hall.get_node("Left"))
	left.append(_prop("dept_lift",Vector3(-6.5*C,0,1.5*C),90))
	var list: Array = books.slots(level) if level < Brands.TOP else []
	if level == Brands.TOP:
		_shop("cinema_lobby",["영화관",8,0,"a83a44","hamster"],Vector3(0,0.02,0),false)
		var rooms := _prop("cinema_rooms",Vector3(-10.8,0.02,-13.8),0)
		if rooms.has_node("Wall"): back.append(rooms.get_node("Wall"))
		if rooms.has_node("WallLeft"): left.append(rooms.get_node("WallLeft"))
	else:
		var seen := {}
		for slot in 10:
			var id: String = list[slot]
			if id == "" or seen.has(id): continue
			seen[id] = true
			var at := Vector2(0,(Brands.WIDE[id][1]-9.0)*C) if Brands.WIDE.has(id) else Brands.center(slot)
			_shop(id,Brands.SHOPS[id],Vector3(at.x,0.02,at.y),slot >= 5 and not Brands.WIDE.has(id))
		for g in Walkers.panes(list): _glass(Vector3(g.x,0.02,g.y))
		if not seen.has("bookstore"):
			_prop("dept_fountain",Vector3(0,0.02,-4.5*C),0)
			_prop("dept_bench",Vector3(0,0.02,-7.4*C),180)
			_prop("dept_bench",Vector3(0,0.02,-1.6*C),0)
		if not seen.has("kidscafe"):
			_prop("dept_bench",Vector3(-1.1*C,0.02,6*C),90)
			_prop("dept_bench",Vector3(1.1*C,0.02,6*C),-90)
	walkers = Walkers.new()
	world.add_child(walkers)
	walkers.begin(shop,self,list,GUESTS,level == Brands.TOP)
	walkers.paid.connect(_paid)
	place()
	build_hud()

func refresh() -> void:
	if not store.visible and placing == "": build_hud()

func _prop(id: String, at: Vector3, turn: float) -> Node3D:
	var a: Node3D = load(MODELS % id).instantiate()
	world.add_child(a)
	a.position = at
	a.rotation.y = deg_to_rad(turn)
	return a

func put(game, id: String, at: Vector3, turn: float, parent: Node) -> Node3D:
	var a: Node3D = game.model(id,parent)
	a.scale = Vector3.ONE*preload("res://shop3d/guest_variants.gd").size_for(id)
	a.rotation.y = deg_to_rad(turn)
	a.position = at
	var low := INF
	for m in a.find_children("*","MeshInstance3D",true,false): low = minf(low,(m.global_transform*m.get_aabb()).position.y)
	if low < INF: a.position.y += at.y-low
	return a

func _shop(id: String, about: Array, at: Vector3, mirrored: bool) -> void:
	var a: Node3D = load(MODELS % id).instantiate()
	world.add_child(a)
	a.position = at
	if mirrored: a.scale.x = -1
	var side := -1.0 if mirrored else 1.0
	var ink := Color(about[3])
	var top: bool = about[2] == 2
	var big: bool = id in ["bookstore","kidscafe","cinema_lobby"]
	var wide := (2.0 if id == "cinema_lobby" else 1.9) if big else 1.38
	var tall := 0.54 if big else 0.42
	var spot: Node3D = a.find_child("Staff",true,false)
	var look := Vector3(side,0,0)
	var stand := at+Vector3(-3.75*side,0.05,-0.15)
	if spot:
		look = spot.global_basis.x
		stand = spot.global_position+Vector3(0,0.05,0)
	put(shop,about[4],stand,rad_to_deg(atan2(look.x,look.z)),world)
	var board: Node3D = a.find_child("SignBoard",true,false)
	var star: Node3D = a.find_child("Hero",true,false)
	if mirrored and star: star.scale.x = -1
	if mirrored and board: board.scale.x = -1
	var words: String = about[0].replace("美","미")
	var sign_at: Node3D = a.find_child("Sign",true,false)
	if sign_at: _title(sign_at,words,ink,1.5 if top else wide,0.44 if top else tall,top and ink.get_luminance() > 0.5,mirrored and board == null)
	var behind: Node3D = a.find_child("SignBack",true,false)
	if behind: _title(behind,words,ink,wide,tall,false,false)
	var wall: Node3D = a.find_child("Wall",true,false)
	if wall and not big:
		_shine(wall,Vector3(-2.35,3.35,-4.17),Vector2(5.6,3.9),Color(1,0.8,0.48,0.62))
		for lamp in a.find_children("Lamp*","Node3D",true,false): _shine(wall,lamp.position+Vector3(0,0,0.1),Vector2(2.3,3.6),Color(1,0.84,0.56,0.6))
		back.append(wall)
		if sign_at: back.append(sign_at)

func _title(at: Node3D, text: String, ink: Color, wide: float, tall: float, lit: bool, mirrored: bool) -> void:
	var letters := TextMesh.new()
	letters.text = text
	letters.font = load("res://fonts/Jua-Regular.ttf")
	letters.font_size = 48
	letters.depth = 0.02
	letters.pixel_size = 0.01
	var size: Vector3 = letters.get_aabb().size
	letters.pixel_size *= minf(wide/size.x,tall/size.y)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = ink
	if lit:
		mat.emission_enabled = true
		mat.emission = ink
		mat.emission_energy_multiplier = 0.9
	letters.material = mat
	var holder := Node3D.new()
	if mirrored: holder.scale.x = -1
	at.add_child(holder)
	var node := MeshInstance3D.new()
	node.mesh = letters
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(node)
	node.position = -letters.get_aabb().get_center()+Vector3(0,0,0.012)

func _shine(parent: Node3D, at: Vector3, size: Vector2, tint: Color) -> void:
	if glow == null:   # 불빛 번짐: 진짜 전등 대신 가벼운 그림 한 장
		glow = GradientTexture2D.new()
		glow.fill = GradientTexture2D.FILL_RADIAL
		glow.fill_from = Vector2(0.5,0.5)
		glow.fill_to = Vector2(1.0,0.5)
		glow.gradient = Gradient.new()
		glow.gradient.offsets = PackedFloat32Array([0,0.45,1])
		glow.gradient.colors = PackedColorArray([Color(1,1,1,0.75),Color(1,1,1,0.28),Color(1,1,1,0)])
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = glow
	mat.albedo_color = tint
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_quad(parent,at,size,mat)

func _quad(parent: Node3D, at: Vector3, size: Vector2, mat: Material) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = mat
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)

func _glass(at: Vector3) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shop3d/shop_glass.gdshader")
	_quad(_prop("dept_glass",at,0),Vector3(0,2.39,0),Vector2(8.8+C,4.3),mat)

# ---------- 돈 ----------
func _paid(n: int, at: Vector2) -> void:
	if n < 0 or n >= walkers.map.shops.size(): return
	var got: int = books.ring(walkers.map.shops[n].name)
	if got < 1 or hud == null: return
	var row := Control.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(row)
	hud.move_child(row,0)
	var price: HBoxContainer = sim._price_row(row,Rect2(0,0,0,25),got,"coin","",17)
	var label: Label = price.get_node("Amount")
	label.add_theme_color_override("font_color",Color("ffe27a"))
	label.add_theme_color_override("font_outline_color",Color("18354a"))
	label.add_theme_constant_override("outline_size",4)
	row.position = cam.unproject_position(Vector3(at.x,3.6,at.y))-Vector2(25+label.get_minimum_size().x,25)*0.5
	var t := row.create_tween()
	t.tween_property(row,"position:y",row.position.y-36,0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(row,"modulate:a",0.0,0.38).set_delay(0.52)
	t.tween_callback(row.queue_free)

# ---------- 화면 ----------
func build_hud() -> void:
	if hud: hud.queue_free()
	marks.clear()
	hud = Control.new()
	hud.theme = sim.mode_btn.theme
	hud.size = Vector2(sim.SW,sim.SH)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.texture_filter = UIArt.FILTER
	sim.hud_root.add_sibling(hud)   # 영수증이나 대화창은 이 위에 뜬다
	if level < Brands.TOP:
		var list: Array = books.slots(level)
		for slot in 10:
			if placing == "" and list[slot] != "": continue
			var b: Button = town._orange(hud,"+",Rect2(0,0,34,34),20)
			b.name = "Slot%d" % slot
			b.accessibility_name = "%d번 자리" % (slot+1)
			b.pressed.connect(_mark.bind(slot))
			marks.append([b,Brands.center(slot)])
	if placing != "":
		_orange("그만두기",Rect2((sim.SW-108)/2,sim.SH-48,108,36)).pressed.connect(func():
			placing = ""
			build_hud())
		_follow()
		CornerText.center(hud)
		return
	var text: String = books.title(level) if level != 1 else "백화점 1층"
	var w := roundf((hud.theme.default_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+30)/2)*2
	var pill := Panel.new()
	pill.position = Vector2(14,sim._hud_top())
	pill.size = Vector2(w,26)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel",sim.Storefront.hud_pill())
	hud.add_child(pill)
	sim._catalog_caption(pill,text,Rect2(0,0,w,26),15).add_theme_color_override("font_color",Color.WHITE)
	gems = _purse("diamond")
	money = _purse("coin")
	_refresh_money()
	sim._action(hud,"menu_map",Rect2(2,sim.SH-86,88,82),"지도",town.open)
	if level < Brands.TOP: sim._action(hud,"hud_build",Rect2(sim.SW-90,sim.SH-86,88,82),"매장",func(): open_store(-1))
	if books.data.raising > 0:
		_note("%s 공사 %d개월" % [books.title(int(books.data.raising)).trim_prefix("백화점 "),books.months_left()])
	elif books.can_start():
		var next: String = books.title(int(books.data.floors)+1).trim_prefix("백화점 ")
		_orange(next+" 짓기",Rect2((sim.SW-116)/2,sim.SH-48,116,36)).pressed.connect(town.offer_build)
	if books.data.floors > 1: _switch()
	_follow()
	CornerText.center(hud)

func _purse(kind: String) -> Label:
	var label: Label = sim._balance(hud,Rect2(sim.SW-148,sim._hud_top(),134,26),kind)
	var purse := label.get_parent().get_parent()
	purse.get_node("Charge").queue_free()
	purse.get_node("Icon").texture = load(sim._icon_path(kind))
	label.set_meta("live_text",true)
	return label

func _refresh_money() -> void:
	if money == null or not is_instance_valid(money): return
	sim._update_balance(money,sim.money,"동전")
	sim._update_balance(gems,sim.decor.gems,"다이아")
	var jewel := gems.get_parent().get_parent() as Control
	var coin := money.get_parent().get_parent() as Control
	jewel.position.x = sim.SW-22-jewel.size.x
	coin.position.x = jewel.position.x-20-coin.size.x

func _orange(text: String, area: Rect2) -> Button: return town._orange(hud,text,area)

func _note(text: String) -> void:
	var w := roundf((hud.theme.default_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+30)/2)*2
	var pill := Panel.new()
	pill.name = "Works"
	pill.position = Vector2(roundf((sim.SW-w)/2),sim.SH-40)
	pill.size = Vector2(w,26)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel",sim.Storefront.hud_pill())
	hud.add_child(pill)
	sim._catalog_caption(pill,text,Rect2(0,0,w,26),14).add_theme_color_override("font_color",Color.WHITE)

## 가게와 같은 층 버튼
func _switch() -> void:
	var panel := Control.new()
	panel.name = "Floors"
	panel.size = Vector2(50,136)
	panel.clip_contents = true
	hud.add_child(panel)
	var bg := Panel.new()
	bg.size = Vector2(64,136)
	bg.add_theme_stylebox_override("panel",UIArt.track())
	bg.modulate = Color(0,0,0,0.68)
	panel.add_child(bg)
	panel.position = Vector2(sim.SW-50,(sim.SH-136)*0.5).round()
	for way in [1,-1]:
		var b := UIArt.picture_button(panel,UIArt.UP if way == 1 else UIArt.DOWN,Rect2(11,11 if way == 1 else 97,28,28),"위층" if way == 1 else "아래층",11)
		b.disabled = level+way < 1 or level+way > books.data.floors
		b.modulate.a = 0.28 if b.disabled else 1.0
		b.pressed.connect(show_level.bind(level+way))
	var title: Label = sim._catalog_caption(panel,"%d층" % level,Rect2(0,50,50,36),19)
	title.add_theme_font_override("font",preload("res://fonts/jua_centered.tres"))
	title.add_theme_color_override("font_color",Color.WHITE)

var seen_months := 0
func _process(_dt: float) -> void:
	if hud == null: return
	hud.visible = not store.visible
	_refresh_money()
	if books.data.raising > 0 and books.months_left() != seen_months:
		seen_months = books.months_left()
		refresh()

func _follow() -> void:   # 더하기 단추는 자리를 따라다닌다
	for m in marks:
		if is_instance_valid(m[0]): m[0].position = cam.unproject_position(Vector3(m[1].x,0.4,m[1].y))-Vector2(17,17)

# ---------- 매장 고르기 ----------
func open_store(slot: int) -> void:
	_close_info()
	aim = slot
	store.open()

func _mark(slot: int) -> void:
	if placing == "": open_store(slot)
	else:
		var id := placing
		placing = ""
		_settle(id,slot)

func pick(id: String) -> void:
	if Brands.WIDE.has(id): _settle(id,0)
	elif aim >= 0: _settle(id,aim)
	else:
		placing = id
		build_hud()
	aim = -1

func _settle(id: String, slot: int) -> void:
	books.settle()
	books.put(id,level,slot)
	show_level(level)

func _tap(p: Vector2) -> void:
	if level == Brands.TOP or placing != "": return
	var hit = Plane(Vector3.UP,0.4).intersects_ray(cam.project_ray_origin(p),cam.project_ray_normal(p))
	if hit == null: return
	for slot in 10:
		var id: String = books.slots(level)[slot]
		if id == "": continue
		var mid := Brands.center(slot)
		if absf(hit.x-mid.x) < (4.6 if Brands.WIDE.has(id) else 2.0)*C and absf(hit.z-mid.y) < 1.5*C:
			_show_info(id)
			return

## 매장 정보: 이름, 등급, 한 달 수입
func _show_info(id: String) -> void:
	_close_info()
	info = ColorRect.new()
	info.color = sim.Storefront.DIM
	info.theme = sim.mode_btn.theme
	info.size = Vector2(sim.SW,sim.SH)
	info.mouse_filter = Control.MOUSE_FILTER_STOP
	town.add_child(info)
	var card := Control.new()
	card.size = Vector2(280,164)
	card.position = ((info.size-card.size)/2).round()
	info.add_child(card)
	var heading: Label = sim._sheet_header(card,Brands.name_of(id),_close_info)
	UIArt.fitted(card,"dept:"+id,sim.decor.preview_texture("dept:"+id),Rect2(70,44,140,62))
	var row := UIArt.list_row(card,116)
	row.position.x = 12
	row.size = Vector2(256,34)
	sim._catalog_caption(row,"한 달 수입",Rect2(12,0,90,row.size.y),14).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var pay: HBoxContainer = sim._price_row(row,Rect2(row.size.x-122,0,110,row.size.y),Brands.month(id),"coin","",14)
	pay.alignment = BoxContainer.ALIGNMENT_END
	sim._catalog_price(pay,16)
	UIArt.dress(card,heading)
	CornerText.center(card)

func _close_info() -> void:
	if info: info.queue_free()
	info = null

# ---------- 시점 ----------
func place() -> void:
	cam.size = zoom
	cam.rotation_degrees = Vector3(-pitch,yaw,0)
	cam.position = pan+cam.basis.z*120.0
	for w in back: w.visible = cam.basis.z.z > -0.02
	for w in left: w.visible = cam.basis.z.x > -0.02
	_follow()

func _slide(delta: Vector2) -> void:
	var k := zoom/get_viewport().get_visible_rect().size.y
	var forward := Vector3(cam.basis.z.x,0,cam.basis.z.z).normalized()
	pan -= cam.basis.x*delta.x*k+forward*delta.y*k/sin(deg_to_rad(pitch))
	pan = pan.clamp(Vector3(-20,0,-28),Vector3(20,0,28))

func _covered() -> bool:
	return town.view != null or town.ask_box != null or info != null or store.visible or get_tree().paused or sim.regular_talk.visible or sim.decor.modal.visible or sim.records.visible or sim.receipt.visible or town.manager.visible

func _unhandled_input(e: InputEvent) -> void:
	if _covered():
		fingers.clear()
		pressed_at = Vector2.INF
		return
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: zoom = maxf(14,zoom*0.9)
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom = minf(64,zoom*1.1)
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		yaw -= e.relative.x*0.3
		pitch = clampf(pitch+e.relative.y*0.2,18,70)
	elif e is InputEventScreenTouch:
		if e.pressed:
			fingers[e.index] = e.position
			pressed_at = e.position if fingers.size() == 1 else Vector2.INF
		else:
			fingers.erase(e.index)
			if pressed_at.distance_to(e.position) < 9.0: _tap(e.position)
			pressed_at = Vector2.INF
	elif e is InputEventScreenDrag:
		if fingers.size() < 2: _slide(e.relative)
		else:
			var other: Vector2 = fingers[fingers.keys()[1] if fingers.keys()[0] == e.index else fingers.keys()[0]]
			var old: Vector2 = fingers.get(e.index,e.position)
			zoom = clampf(zoom*old.distance_to(other)/maxf(1,e.position.distance_to(other)),14,64)
			yaw = wrapf(yaw+rad_to_deg(angle_difference((old-other).angle(),(e.position-other).angle())),-180,180)
		fingers[e.index] = e.position
	else: return
	place()
