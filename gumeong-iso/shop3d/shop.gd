extends Node3D

const GRID := 7
const CELL := 21.6 / GRID
const CENTER := Vector2i(3, 3)
@onready var courier: Node3D = $Courier
@onready var camera: Camera3D = $Camera
var sim := preload("res://shop3d/simulation.gd").new()
var weather_fx := preload("res://shop3d/weather.gd").new()
var delivery := preload("res://shop3d/delivery.gd").new()
var layout := preload("res://shop3d/layout.gd").new()
var clerk: Node3D
var actors := {}
var cache := {}
var pan := Vector3.ZERO
var press := Vector2.ZERO
var moved := false
var elapsed := 0.0
var close := false
var orbit_yaw := 45.0
var orbit_pitch := 38.0
var orbit_distance := 59.0
var touch_points := {}
var pinch_distance := 0.0
var orbiting := false
var previous_view := Vector3.ZERO
var orbit_start := Vector2.ZERO

func _ready() -> void:
	preload("res://shop3d/tail_motion.gd").new().attach(courier, "raccoon")
	get_viewport().msaa_3d = Viewport.MSAA_4X
	for part in $Store.find_children("*", "MeshInstance3D"):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for part in courier.find_children("*", "MeshInstance3D"):
		if part.name == "Head":
			var fur := ShaderMaterial.new()
			fur.shader = Shader.new()
			fur.shader.code = """
shader_type spatial;
void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? pow(COLOR.rgb, vec3(0.454545)) : COLOR.rgb;
	ROUGHNESS = 0.9;
}
"""
			part.material_override = fur
	preload("res://shop3d/walk.gd").new().bind(courier,"raccoon")
	# Keep the way to the chairs and the view of the platform clear.
	$Yard/Flowerpot_001.position = Vector3(13.85,0,11.75)
	$Yard/Streetlamp_001.position = Vector3(18.1,0,11.85)
	add_child(sim)
	$HUD.layer = 0
	$HUD/Hint.hide()
	$HUD/Controls.offset_top = -151
	$HUD/Controls.offset_bottom = -107
	for button in $HUD/Controls.get_children():
		button.theme = sim.mode_btn.theme
		sim._gold_btn(button)
	for f in sim.furniture:
		build_fixture(f)
	clerk = model("cat")
	add_child(layout)
	layout.setup(self)
	add_child(delivery)
	delivery.setup(self)
	add_child(weather_fx)
	weather_fx.setup(sim, $Yard, $Environment.environment, $Sun)
	courier.get_node("Walk").landed.connect(weather_fx.footfall)
	get_viewport().size_changed.connect(frame_shop)
	frame_shop()

func build_fixture(f: Dictionary) -> void:
	f.model = model(f.kind)
	if f.kind=="fridge":
		build_fridge(f)
	if f.kind == "shelf":
		f.model.scale=Vector3((CELL-0.015)/2.894,1,1.38)
		f.goods = []
		f.goods.resize(f.slots.size())
		for start in [0,sim.PER_PRODUCT]:
			if f.want[start]!="": fill_section(f,start)
	if f.kind=="freezer":
		f.goods=[]
		for j in f.slots.size():
			var item := model("icecream",f.model)
			item.position=Vector3((floori(j/2.0)%5-2)*0.51,1.94,-0.66+(j%2)*0.44+(0.88 if j>=10 else 0.0))
			item.scale*=0.72
			f.goods.append(item)

func fill_section(f: Dictionary,start: int) -> void:
	for j in range(start,start+sim.PER_PRODUCT):
		var cell := floori(j/2.0)
		var row := floori(cell/7.0)
		var n := 6 if row==2 else 7
		var item := model(f.want[j],f.model)
		item.position=Vector3((cell%7-(n-1)*0.5)*2.48/n,0.26+row*0.871,0.35-0.42*(j%2))
		item.visible=f.slots[j]!=""
		f.goods[j]=item

func model(id: String, parent: Node = self) -> Node3D:
	if not cache.has(id):
		cache[id] = load("res://shop3d/models/" + id + ".glb")
	var instance: Node3D = cache[id].instantiate()
	parent.add_child(instance)
	if instance.has_node("Tail"):
		preload("res://shop3d/tail_motion.gd").new().attach(instance, id)
	return instance

func block(parent: Node, pos: Vector3, size: Vector3, color: String) -> void:
	var part := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	cube.material = mat
	part.mesh = cube
	part.position = pos
	parent.add_child(part)

func build_fridge(f) -> void:
	f.goods=[]
	for j in 10:
		var bundle := Node3D.new()
		f.model.add_child(bundle)
		bundle.position=Vector3(-0.59 if j%2==0 else 0.59,0.572+floori(j/2.0)*0.63,0.70)
		for k in [-1,1]:
			var bottle := model("drink",bundle)
			bottle.position.x=k*0.24
			bottle.scale.y=0.91
			block(bottle,Vector3(0,0.21,0.144),Vector3(0.19,0.12,0.026),["ee6041","ffb924","5baa53","4ba8db","d96185"][floori(j/2.0)])
			f.goods.append(bottle)
	f.doors=[]
	f.openness=0.0
	for side in [-1,1]:
		var hinge := Node3D.new()
		f.model.add_child(hinge)
		f.doors.append(hinge)
		hinge.position=Vector3(side*1.19,2.09,1.12)
		for edge in [0.0,1.15]:
			block(hinge,Vector3(-side*edge,0,0),Vector3(0.074,3.14,0.089),"344950")
		for h in [-1.54,1.54]:
			block(hinge,Vector3(-side*0.575,h,0),Vector3(1.21,0.072,0.09),"344950")
		block(hinge,Vector3(-side*1.037,0,0.085),Vector3(0.086,0.86,0.111),"fff6cf")
		block(hinge,Vector3(-side*0.575,0,0),Vector3(1.10,3.02,0.018),"93dcf8")
		var glass: StandardMaterial3D=hinge.get_child(-1).mesh.material
		glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.albedo_color.a=0.22

func take_drink(cu: Dictionary,j: int) -> void:
	var bottle := model("drink")
	var start: Vector3=cu.shelf.goods[j].global_position
	var end := world_point(cu.pos)+Vector3.UP*0.83
	end+=(cu.shelf.model.position-world_point(cu.pos)).normalized()*0.72
	bottle.position=start
	var tween:=bottle.create_tween()
	tween.tween_property(bottle,"position",end,0.43).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(bottle.queue_free)

func furniture_position(kind:String,c:Vector2i,turn:int) -> Vector3:
	var p:=cell_position(c)
	if kind=="shelf" or kind=="fridge":
		var back:=0.67*1.38 if kind=="shelf" else 1.025
		var direction: Vector2i=sim.DIRS[turn]
		p-=Vector3(direction.x,0,direction.y)*(CELL*0.5-back-0.005)
	if kind=="freezer" and c.y==7: p.z-=0.48
	return p

func frame_shop() -> void:
	camera.size = orbit_distance

func toggle_zoom() -> void:
	close = not close
	pan = Vector3.ZERO
	orbit_distance = 22.0 if close else 59.0
	frame_shop()

func cell_position(cell: Vector2i) -> Vector3:
	return world_point(Vector2(cell))

func world_point(p: Vector2) -> Vector3:
	return Vector3(p.x - CENTER.x, 0, p.y - CENTER.y) * CELL

func floor_hit(point: Vector2) -> Vector3:
	return Plane(Vector3.UP, 0).intersects_ray(camera.project_ray_origin(point), camera.project_ray_normal(point))

func _unhandled_input(event: InputEvent) -> void:
	if sim.order_panel.visible or sim.decor.modal.visible: return
	if sim.edit_mode:
		if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			layout.zoom_edit(-2.0 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 2.0)
			return
		if event is InputEventScreenTouch and event.pressed: layout.start(event)
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			orbit_distance = clampf(orbit_distance-2.2,18.0,62.0)
			close = orbit_distance < 31.0
			camera.size = orbit_distance
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			orbit_distance = clampf(orbit_distance+2.2,18.0,62.0)
			close = orbit_distance < 31.0
			camera.size = orbit_distance
			return
		if event.button_index == MOUSE_BUTTON_MIDDLE:
			orbiting = event.pressed
			orbit_start = event.position
			return
	if event is InputEventMouseMotion and orbiting:
		orbit_camera(event.relative)
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			press = event.position
			moved = not touch_points.is_empty()
			touch_points[event.index] = event.position
			if touch_points.size()==2:
				var ps=touch_points.values()
				pinch_distance=ps[0].distance_to(ps[1])
			return
		touch_points.erase(event.index)
		if touch_points.is_empty() and not moved and press.distance_to(event.position)<7:
			focus_tap(event.position)
		return
	if event is InputEventScreenDrag:
		if press.distance_to(event.position)>6: moved = true
		touch_points[event.index]=event.position
		if touch_points.size()>=2:
			var ps=touch_points.values()
			var d:float=ps[0].distance_to(ps[1])
			if pinch_distance>0:
				orbit_distance=clampf(orbit_distance-(d-pinch_distance)*0.055,18.0,62.0)
				close=orbit_distance<31.0
				camera.size=orbit_distance
			pinch_distance=d
			return
		orbit_camera(event.relative)
		return

func focus_tap(point: Vector2) -> void:
	if previous_view.z>0:
		orbit_yaw = previous_view.x
		orbit_pitch = previous_view.y
		orbit_distance = previous_view.z
		previous_view = Vector3.ZERO
		close = orbit_distance<31
		pan = Vector3.ZERO
		frame_shop()
		return
	for id in ["Platform","ParasolSet"]:
		var prop: Node3D = $Yard.get_node(id)
		if not prop.visible: continue
		var center := prop.position+Vector3.UP*(3.0 if id=="ParasolSet" else 1.4)
		if camera.unproject_position(center).distance_to(point)<get_viewport().get_visible_rect().size.y*3.2/camera.size:
			close = true
			previous_view = Vector3(orbit_yaw,orbit_pitch,orbit_distance)
			var chair: bool = id=="ParasolSet"
			pan = prop.position + (Vector3(0,-0.55,0) if chair else Vector3(0.85,-0.8,0))
			orbit_distance = 13.6 if chair else 10.4
			orbit_yaw = -9 if chair else 102
			orbit_pitch = 18 if chair else 30
			frame_shop()
			return
	if close:
		var hit := floor_hit(point)
		var cell := Vector2i(roundi(hit.x/CELL)+3,roundi(hit.z/CELL)+3)
		if sim.in_room(cell): pan = cell_position(cell)

func popup(t: String, cell: Vector2i, color: Color) -> void:
	var label := Label.new()
	label.theme = sim.mode_btn.theme
	label.text = t
	label.modulate = color
	label.add_theme_color_override("font_outline_color",Color("33211a"))
	label.add_theme_constant_override("outline_size",4)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(150,22)
	label.position = camera.unproject_position(cell_position(cell)+Vector3.UP*3.3)-Vector2(75,16)
	$HUD.add_child(label)
	var tween := label.create_tween()
	tween.tween_property(label,"position:y",label.position.y-22,0.65)
	tween.tween_property(label,"modulate:a",0.0,0.38)
	tween.tween_callback(label.queue_free)

func _process(delta: float) -> void:
	elapsed += delta
	$HUD/Controls.visible = false
	clerk.position = cell_position(sim._owner_cell())
	clerk.rotation.y = sim._counter().turn*PI/2 + 0.22
	var board_x := -3.08
	var left_clear := true
	var right_clear := true
	for f in sim.furniture:
		f.model.position = furniture_position(f.kind,f.cell,f.turn)
		f.model.rotation.y = f.turn*PI/2
		if f==layout.selected: layout.preview()
		if f.kind == "freezer":
			var p: Vector3 = f.model.position
			if p.z>10:
				if absf(p.x+3.08)<3: board_x=3.08
				if absf(p.x+9.4)<=2.8: left_clear=false
				if absf(p.x-10.05)<=2.8: right_clear=false
		if f.has("goods"):
			for j in f.goods.size():
				if f.goods[j]!=null: f.goods[j].visible = f.slots[j] != ""
		if f.kind=="fridge":
			var opening: bool = f.get("restocking",false)
			for cu in sim.customers:
				if is_same(cu.shelf,f) and (cu.state=="pick" or cu.get("taking",0.0)>0): opening=true
			f.openness=move_toward(f.openness,1.0 if opening and not sim.edit_mode else 0.0,delta*2.25)
			f.doors[0].rotation.y=-1.44*smoothstep(0,1,f.openness)
			f.doors[1].rotation.y=-f.doors[0].rotation.y
	$Yard/SandwichBoard.position.x=board_x
	$Yard/Flowerpot.visible=sim.decor.built.has("Flowerpot") and left_clear
	$Yard/RightPot.visible=sim.decor.built.has("Flowerpot") and right_clear
	var active := {}
	for cu in sim.customers:
		var id: int = cu.node.get_instance_id()
		active[id] = true
		var pos := world_point(cu.pos)
		if not actors.has(id):
			actors[id] = model(cu.animal)
			actors[id].position = pos
			preload("res://shop3d/walk.gd").new().bind(actors[id],cu.animal)
			actors[id].get_node("Walk").landed.connect(weather_fx.footfall)
			actors[id].scale = Vector3.ONE * (0.67 if cu.animal in ["chick","hamster"] else 0.83)
		var actor: Node3D = actors[id]
		var heading := pos - actor.position
		heading.y = 0
		var travel := heading.length()
		var sit := 0.0
		if cu.state=="rest":
			sit = smoothstep(0.0,0.55,minf(cu.rest_time,6.0-cu.rest_time))
			var target_seat: Vector3 = cu.goal-Vector3.UP*0.36*actor.scale.x
			pos = pos.lerp(target_seat,sit)
			pos.y += sin(PI*sit)*0.41
			heading = cu.facing
			travel = 0
		var walking := travel > 0.00001
		if not walking:
			if cu.state == "pick": heading = cell_position(cu.shelf.cell) - pos
			if cu.state == "pay": heading = cell_position(sim.counter_cell) - pos
		if heading.length_squared() > 0.000001:
			actor.rotation.y = lerp_angle(actor.rotation.y,atan2(heading.x,heading.z),1.0-exp(-17*delta))
		actor.position = pos
		actor.visible = not sim.edit_mode and absf(pos.x)<37.0
		actor.get_node("Walk").advance(travel/actor.scale.x,delta,sit,cu.get("rest_time",0.0))
	for id in actors.keys():
		if not active.has(id):
			actors[id].queue_free()
			actors.erase(id)
	if sim.edit_mode: return
	var focus := Vector3(0,0.55,0)
	if close:
		focus = (delivery.focus() if pan.is_zero_approx() and not sim.edit_mode else pan) + Vector3.UP*1.5
	var yaw:=deg_to_rad(orbit_yaw)
	var pitch:=deg_to_rad(clampf(orbit_pitch,16 if previous_view.z>0 else 28,62))
	var target:=focus+Vector3.UP*1.2
	var desired:=target+Vector3(cos(pitch)*sin(yaw),sin(pitch),cos(pitch)*cos(yaw))*orbit_distance
	camera.position=camera.position.lerp(desired,1.0-exp(-7*delta))
	camera.look_at(target)

func orbit_camera(delta: Vector2) -> void:
	orbit_yaw=wrapf(orbit_yaw-delta.x*0.32,-180,180)
	orbit_pitch=clampf(orbit_pitch+delta.y*0.24,16 if previous_view.z>0 else 28,62)
