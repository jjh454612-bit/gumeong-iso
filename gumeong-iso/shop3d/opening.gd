extends Control

const Storefront = preload("res://shop3d/storefront.gd")
const ArtButton = preload("res://shop3d/art_button.gd")
var start := ArtButton.new("start",Rect2(74,0,212,62))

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
	start.face.texture = null
	Storefront.skin(start.face,Storefront.SUN,18,4)
	start.accessibility_name = "가게 열기"
	var title := Label.new()
	title.text = "가게 열기"
	title.add_theme_font_override("font",preload("res://fonts/NanumGothicBold.ttf"))
	title.add_theme_font_size_override("font_size",22)
	title.add_theme_color_override("font_color",Storefront.INK)
	title.add_theme_color_override("font_outline_color",Storefront.INK)
	title.add_theme_constant_override("outline_size",1)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.size = Vector2(212,57)
	title.mouse_filter = MOUSE_FILTER_IGNORE
	start.face.add_child(title)
	Storefront.awning(start.face)
	add_child(start)
	logo.pivot_offset = logo.size/2
	logo.scale = Vector2.ONE*0.75
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(logo,"scale",Vector2.ONE,0.48)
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
