extends Button

var face := TextureRect.new()
var motion: Tween

func _init(id: String, area: Rect2, folder := "res://art/gemini_ui/"):
	name = id
	flat = true
	focus_mode = FOCUS_NONE
	for state in ["normal","pressed","hover","hover_pressed","disabled"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	position = area.position
	size = area.size
	face.texture = load(folder+id+".png")
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.mouse_filter = MOUSE_FILTER_IGNORE
	face.size = size
	face.pivot_offset = size/2
	add_child(face)
	button_down.connect(animate.bind(true))
	button_up.connect(animate.bind(false))

# Animate only the illustration, keeping the touch target stable.
func animate(down: bool):
	if motion: motion.kill()
	motion = create_tween().set_parallel()
	if down:
		face.scale = Vector2.ONE*0.96
		face.modulate = Color("eaeaea")
		motion.tween_property(face,"scale",Vector2.ONE*0.91,0.07)
		motion.tween_property(face,"modulate",Color("cdcdcd"),0.07)
	else:
		motion.tween_property(face,"scale",Vector2.ONE,0.23).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		motion.tween_property(face,"modulate",Color.WHITE,0.11)
