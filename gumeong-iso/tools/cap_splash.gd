extends SceneTree
# 회사 로고 화면을 실제 창으로 띄워 시간대별로 한 장에 모은다.
var t := 0.0
var marks := [0.15, 0.35, 0.6, 0.9, 1.15, 1.25, 1.5, 1.85]
var shots: Array[Image] = []

func _initialize() -> void:
	change_scene_to_file("res://shop3d/splash.tscn")

func _process(delta: float) -> bool:
	t += delta
	if shots.size() < marks.size() and t >= marks[shots.size()]:
		var img := root.get_texture().get_image()
		img.resize(img.get_width() / 2, img.get_height() / 2)
		shots.append(img)
		if shots.size() == marks.size():
			var w := shots[0].get_width(); var h := shots[0].get_height()
			var sheet := Image.create(w * 2, h * 4, false, shots[0].get_format())
			for i in shots.size():
				sheet.blit_rect(shots[i], Rect2i(0, 0, w, h), Vector2i((i % 2) * w, (i / 2) * h))
			sheet.save_png(ProjectSettings.globalize_path("res://tools/cap_splash.png"))
			quit()
	return false
