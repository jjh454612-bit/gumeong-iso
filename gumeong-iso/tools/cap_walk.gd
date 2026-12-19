extends SceneTree
# 오프닝을 실제 창으로 띄워 동물 걸음 프레임을 한 장으로 모은다.
var frame := 0
var shots: Array[Image] = []

func _initialize() -> void:
	Engine.max_fps = 60
	change_scene_to_file("res://shop3d/opening.tscn")

func _process(_delta: float) -> bool:
	frame += 1
	if frame >= 150 and frame < 150 + 16 * 3 and (frame - 150) % 3 == 0:
		var img := root.get_texture().get_image()
		var s := img.get_size()
		img = img.get_region(Rect2i(0, int(s.y * 0.45), s.x, int(s.y * 0.55)))
		shots.append(img)
	if frame == 150 + 16 * 3:
		var w := shots[0].get_width(); var h := shots[0].get_height()
		var sheet := Image.create(w * 2, h * 8, false, shots[0].get_format())
		for i in shots.size():
			sheet.blit_rect(shots[i], Rect2i(0, 0, w, h), Vector2i((i % 2) * w, (i / 2) * h))
		sheet.save_png(ProjectSettings.globalize_path("res://tools/cap_walk.png"))
		quit()
	return false
