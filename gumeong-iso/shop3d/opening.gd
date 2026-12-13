extends Control

const ArtButton = preload("res://shop3d/art_button.gd")
var start := ArtButton.new("start",Rect2(88,0,184,65))

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var bg := TextureRect.new()
	bg.texture = preload("res://art/gemini_raw/opening_bg.webp")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var logo := TextureRect.new()
	logo.texture = preload("res://art/gemini_ui/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.size = Vector2(258,161)
	add_child(logo)
	add_child(start)
	start.pressed.connect(begin)
	var arrange := func():
		logo.position = Vector2(51,maxf(4,size.y*0.35-161))
		start.position.y = minf(size.y*0.80,size.y-72)
	resized.connect(arrange)
	arrange.call()

func begin():
	start.disabled = true
	await get_tree().create_timer(0.22).timeout
	get_tree().change_scene_to_file("res://shop3d/shop.tscn")
