extends Node

signal landed(point: Vector3, yaw: float, size: float)

var stride := 1.46
var phase := 0.0
var weight := 0.0
var species: String
var torso: Node3D
var feet: Array[Node3D] = []
var rest: Array[Vector3] = []
var arms: Array[Node3D] = []
var cane: Node3D
var grip: Node3D
var breath := 0.0
var morsel: MeshInstance3D

func bind(actor: Node3D, kind: String) -> void:
	name = "Walk"
	actor.add_child(self)
	species = kind
	breath = float(actor.get_instance_id()%100)*0.0628
	stride = {"turtle":1.14, "penguin":1.23, "chick":1.26, "duck":1.26, "hen":1.26, "raccoon":1.62}.get(kind,1.46)
	# 미리 불러오는 복제본에는 bind가 호출되지 않으므로 여기서만 생성한다.
	torso = Node3D.new()
	torso.name = "Torso"
	actor.add_child(torso)
	torso.position.y = 0.58
	for node in actor.get_children():
		if node == self or node == torso: continue
		match node.name:
			&"Left", &"Right":
				feet.append(node)
				rest.append(node.position)
			&"Cane": cane = node
			&"Grip": grip = node
			&"ArmL", &"ArmR":
				var shoulder := Node3D.new()
				torso.add_child(shoulder)
				shoulder.position = Vector3(node.position.x,0.44,0.03)
				node.reparent(shoulder,true)
				arms.append(shoulder)
			_: node.reparent(torso,true)

# A planted foot travels backwards in local space at the exact forward speed.
func step_at(t: float, stance: float) -> Vector2:
	var half := stride * stance * 0.5
	if t < stance: return Vector2(half - stride*t,0)
	var u := (t-stance)/(1.0-stance)
	return Vector2(lerpf(-half,half,smoothstep(0,1,u)),sin(PI*u)**2)

func advance(distance: float, dt: float, sit := 0.0, seconds := 0.0, eating := false) -> void:
	if morsel: morsel.visible = false
	var previous := phase
	if distance > 0.00001:
		# Each half stride starts a new stance. Interpolate across long frames.
		var actor: Node3D = get_parent()
		var end := previous + distance / stride
		if actor.is_visible_in_tree() and distance < 5.0:
			for k in range(floori(previous*2)+1, floori(end*2)+1):
				var j := k % 2
				if j >= feet.size(): continue
				var offset := rest[j]
				# The courier mesh has its boots baked relative to the body origin.
				if is_zero_approx(offset.x):
					offset.x = -0.29 if feet[j].name == &"Left" else 0.29
				offset.z += stride * (0.265 - (end - k*0.5))
				landed.emit(actor.to_global(offset), actor.rotation.y, actor.scale.x)
		phase = fposmod(phase+distance/stride,1.0)
		weight = move_toward(weight,1.0,dt*10)
	else:
		weight = move_toward(weight,0.0,dt*7)
	var sway := sin(TAU*phase)*weight
	var rise := sway*sway
	var waddling := species in ["penguin","chick","duck","hen"]
	torso.position.x = (-0.083 if waddling else -0.04)*sway
	breath = fmod(breath+dt*2.65,TAU)
	var idle := (1.0-weight)*(1.0-sit)
	torso.position.y = 0.58 + rise*(0.027 if cane else 0.051) + idle*0.019*sin(breath)
	torso.rotation.z = sway*(0.084 if waddling else 0.033)
	torso.rotation.y = cos(TAU*phase)*weight*0.047 + idle*0.045*sin(breath*0.5)
	torso.rotation.x = (0.044 if cane else 0.019)*weight
	for j in feet.size():
		var step := step_at(fposmod(phase+j*0.5,1),0.53)
		var lift := step.y*(0.105 if cane else 0.166)
		feet[j].position = rest[j]+Vector3(0,lift,step.x)*weight
		if species != "raccoon":
			feet[j].rotation.x = -step.y*step.x*weight*1.2
	for j in arms.size():
		var amount := 0.07 if j==1 and species in ["bear","penguin"] else 0.39
		arms[j].rotation.x = cos(TAU*phase)*weight*amount*(1 if j==0 else -1)
	if cane:
		var step := step_at(phase,0.61)
		var z := step.x*weight
		var pitch := -z*0.86
		var tip := Vector3(0.809,0.049,0.344)
		cane.rotation.x = pitch
		cane.position = tip + Vector3(0,0.145*step.y*weight,z) - cane.basis*tip
		grip.transform = cane.transform
	if sit>0:
		torso.rotation.x -= sit*(0.10+0.035*sin(seconds*2.5))
		torso.position.y += sit*0.018*sin(seconds*3.0)
		for j in feet.size():
			var swing := sin(seconds*4.2+PI*j)
			feet[j].position += Vector3(0,0.26+swing*0.055,0.49+swing*0.055)*sit
			feet[j].rotation.x -= (0.64+swing*0.12)*sit
		for arm in arms: arm.rotation.x -= 0.42*sit
		if eating: _eat(sit,seconds)

func _eat(sit: float, seconds: float) -> void:
	if not morsel:
		morsel = MeshInstance3D.new()
		var snack := SphereMesh.new()
		snack.radius = 0.15
		snack.height = 0.24
		var crust := StandardMaterial3D.new()
		crust.albedo_color = Color("ffb343")
		snack.material = crust
		morsel.mesh = snack
		torso.add_child(morsel)
	var bite := smoothstep(0.1,0.9,0.5+0.5*cos(TAU*seconds/1.32))
	torso.rotation.x += sit*(0.16+bite*(0.09+0.045*sin(seconds*19.0)))
	for i in arms.size():
		arms[i].rotation.x -= sit*(0.87 + bite*(0.88 if i==0 else 0.22))
	morsel.visible = sit > 0.8
	morsel.position = Vector3(-0.49,0.60,0.66).lerp(Vector3(-0.23,0.98,0.99),bite)
	morsel.scale = Vector3.ONE * smoothstep(0.8,1.0,sit)*(1.0-0.35*bite)
