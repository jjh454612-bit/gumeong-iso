extends RefCounted

var bulbs: Array[OmniLight3D] = []
var halos: Array[Sprite3D] = []
var glass := StandardMaterial3D.new()
var cream := StandardMaterial3D.new()
var wood := StandardMaterial3D.new()
var lantern := StandardMaterial3D.new()
var glow := GradientTexture2D.new()

func setup(store: Node3D, yard: Node3D) -> void:
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5,0.5)
	glow.fill_to = Vector2(1.0,0.5)
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0,0.25,0.6,1])
	glow.gradient.colors = PackedColorArray([Color("fff5c7"),Color("ffbf6099"),Color("ff95332a"),Color("ff832000")])
	wood.albedo_color = Color("934923")
	cream.albedo_color = Color("fff0bf")
	for mat in [glass,cream,lantern]:
		mat.emission_enabled = true
		mat.emission = Color("ffda84")
	lantern.albedo_color = Color("ffe39a")
	for lamp in yard.get_children():
		if not lamp.name.begins_with("Streetlamp"): continue
		for i in lamp.mesh.get_surface_count():
			if lamp.mesh.surface_get_material(i).resource_name == "FFE39A":
				lamp.set_surface_override_material(i,lantern)
		var center := Vector3(-1.88,5.9,0)
		add_light(lamp,center,10.5,Color("ffba62"))
		halo(lamp,center,6.5)
	# 창문은 대표님 지시로 뺌. 벽 위 형광등(나무 받침 + 크림색 등)과 불빛만 남김
	for side in 2:
		var wall := Node3D.new()
		store.add_child(wall)
		wall.rotation.y = side*PI/2
		for x in [-5.4,5.4]:
			var frame := Node3D.new()
			wall.add_child(frame)
			frame.position = Vector3(x,3.32,-10.79)
			box(frame,Vector3(0,2.1,0.17),Vector3(3.95,0.26,0.34),wood)
			box(frame,Vector3(0,2.03,0.32),Vector3(3.62,0.18,0.22),cream)
			halo(frame,Vector3(0,1.35,0.44),6.0)
			add_light(frame,Vector3(0,1.5,2.0),7.5,Color("ffc073"))
	for x in [-5.0,5.0]:
		for z in [-5.0,5.0]:
			add_light(store,Vector3(x,7,z),12.0,Color("ffdfad"))

func box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> void:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	part.mesh = mesh
	part.material_override = mat
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	part.position = pos

func halo(parent: Node3D, pos: Vector3, diameter: float) -> void:
	var sprite := Sprite3D.new()
	sprite.texture = glow
	sprite.pixel_size = diameter/glow.width
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(sprite)
	sprite.position = pos
	halos.append(sprite)

func add_light(parent: Node3D, pos: Vector3, radius: float, tint: Color) -> void:
	var light := OmniLight3D.new()
	parent.add_child(light)
	light.position = pos
	light.omni_range = radius
	light.omni_attenuation = 0.65
	light.light_color = tint
	bulbs.append(light)

func update(sky_color: Color, dusk: float, night: float) -> void:
	glass.albedo_color = sky_color.lerp(Color("fff1cc"),0.22)
	glass.emission_energy_multiplier = maxf(dusk*0.32,night*0.92)
	cream.emission_energy_multiplier = night*1.15
	lantern.emission_energy_multiplier = night*1.7
	for light in bulbs:
		light.visible = night>0
		light.light_energy = night*0.85
	for sprite in halos:
		sprite.visible = night>0
		sprite.modulate.a = night*0.64
