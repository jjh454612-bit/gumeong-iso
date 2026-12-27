extends SceneTree
# 금색 별 그림의 색만 하늘색으로 돌린다 (모양·명암은 그대로)
func _initialize():
	var im := Image.load_from_file("res://shop3d/ui_art/star_on.png")
	im.convert(Image.FORMAT_RGBA8)
	for y in im.get_height():
		for x in im.get_width():
			var c := im.get_pixel(x,y)
			if c.a > 0: im.set_pixel(x,y,Color.from_hsv(fposmod(c.h+0.42,1.0),c.s*0.75,c.v,c.a))
	im.save_png("res://shop3d/ui_art/star_sky.png")
	quit()
