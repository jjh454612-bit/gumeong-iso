extends Node3D

@onready var left: Node3D = $"건물/왼문"
@onready var right: Node3D = $"건물/오른문"

func _ready() -> void:
	$"건물/형광등".hide()
	$"전경".look_at(to_global(Vector3(0, 2, 0)))
	$"입구".body_entered.connect(_update_door)
	$"입구".body_exited.connect(_update_door)

var slide: Tween

func _update_door(_body: Node3D) -> void:
	var gap := 1.62 if $"입구".has_overlapping_bodies() else 0.0
	if slide:
		slide.kill()
	slide = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	slide.tween_property(left, "position:x", -gap, 0.42)
	slide.tween_property(right, "position:x", gap, 0.42)
