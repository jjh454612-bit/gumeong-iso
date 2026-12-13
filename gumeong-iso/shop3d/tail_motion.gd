extends Node3D

var phase := 0.0
var rate := 2.0
var amplitude := 0.36
var tilt_scale := 1.0

func attach(actor: Node3D, species: String) -> void:
	name = "TailPivot"
	actor.add_child(self)
	position = Vector3(0, 0.595, -0.325)
	phase = fmod(float(actor.get_instance_id() % 113) * 0.71, TAU)
	if species == "raccoon":
		position = Vector3(0, 0.437, -0.296)
		rate = 1.7
		amplitude = 0.21
	elif species == "rabbit":
		position = Vector3(0, 0.60, -0.30)
		rate = 2.7
		amplitude = 0.24
	elif species.ends_with("dog"):
		rate = 3.3
		amplitude = 0.44
	elif species in ["sheep", "deer", "pig"]:
		position = Vector3(0, 0.54, -0.37)
		rate = 2.6
		amplitude = 0.31
	elif species in ["tiger", "lion", "cheetah", "elephant"]:
		position = Vector3(0, 0.534, -0.37)
		amplitude = 0.24 if species != "elephant" else 0.33
	elif species == "horse":
		position = Vector3(0, 0.61, -0.40)
		amplitude = 0.28
		tilt_scale = 0.5
	elif species in ["otter", "seaotter", "fennec", "arcticfox"]:
		# Avoid pushing low tails further into the floor.
		position = Vector3(0, 0.55, -0.38)
		rate = 1.65
		amplitude = 0.22
		tilt_scale = 0.0
	for piece in ["Tail", "TailTip"]:
		var mesh := actor.get_node_or_null(piece)
		if mesh:
			mesh.reparent(self, true)

func _process(delta: float) -> void:
	phase = fmod(phase + delta * rate, TAU)
	rotation.y = amplitude * sin(phase)
	rotation.x = 0.07 * tilt_scale * sin(phase * 2.0 + 0.6)
	rotation.z = 0.055 * tilt_scale * cos(phase)
