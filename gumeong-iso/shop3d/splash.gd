extends Control

# art/jh_games_logo.png의 불투명 영역과 각 조각의 원본 좌상단 좌표
const BOUNDS := Rect2(120, 70, 853, 260)
const POSITIONS := [
	Vector2(120, 70), Vector2(464, 147), Vector2(564, 149),
	Vector2(680, 148), Vector2(822, 149), Vector2(895, 147),
]
const TEXTURES := [
	preload("res://art/jh_logo/jh.png"),
	preload("res://art/jh_logo/g.png"),
	preload("res://art/jh_logo/a.png"),
	preload("res://art/jh_logo/m.png"),
	preload("res://art/jh_logo/e.png"),
	preload("res://art/jh_logo/s.png"),
]

@onready var logo: Control = $Logo
var parts: Array[TextureRect] = []
var elapsed := 0.0


func _ready() -> void:
	for texture in TEXTURES:
		var part := TextureRect.new()
		part.texture = texture
		part.size = texture.get_size()
		part.pivot_offset = part.size * 0.5
		part.use_parent_material = true
		logo.add_child(part)
		parts.append(part)
	_animate()


func _process(delta: float) -> void:
	elapsed += delta
	_animate()
	if elapsed >= 2.0 - 0.000001:
		get_tree().change_scene_to_file("res://shop3d/opening.tscn")


func _animate() -> void:
	var factor := size.x * 0.55 / BOUNDS.size.x
	logo.scale = Vector2.ONE * factor
	logo.position = size * 0.5 - BOUNDS.get_center() * factor
	logo.modulate.a = 1.0 - smoothstep(1.6, 2.0, elapsed)

	var jh := parts[0]
	var center := BOUNDS.get_center() - jh.pivot_offset
	jh.position = center.lerp(POSITIONS[0], smoothstep(0.18, 0.4, elapsed))
	jh.modulate.a = smoothstep(0.0, 0.4, elapsed)
	var pop := 0.6 + 0.46 * (1.0 - pow(1.0 - minf(elapsed / 0.24, 1.0), 3.0))
	jh.scale = Vector2.ONE * (pop - 0.06 * smoothstep(0.24, 0.4, elapsed))

	for i in range(1, parts.size()):
		var start := 0.3 + (i - 1) * 0.08
		var t := clampf((elapsed - start) / 0.28, 0.0, 1.0)
		parts[i].position = POSITIONS[i] + Vector2.RIGHT * (24.0 / factor) * pow(1.0 - t, 3.0)
		parts[i].modulate.a = smoothstep(0.0, 1.0, t)

	var sweep := lerpf(-0.64, 0.64, clampf((elapsed - 1.0) / 0.3, 0.0, 1.0))
	logo.material.set_shader_parameter("sweep", sweep)
