extends SceneTree
# 제미나이 그림 두 장(hud_set_1225, menu_set_1225)에서 바탕색을 빼고 아이콘 일곱 개로 자른다
const SETS := {
	"hud_set_1225":[["gift",Rect2i(160,60,335,350)],["face_owl",Rect2i(630,70,390,330)],["face_eagle",Rect2i(135,460,385,345)]],
	"menu_set_1225":[["menu_shop",Rect2i(150,70,345,355)],["menu_upgrade",Rect2i(640,62,320,366)],["menu_guest",Rect2i(165,485,320,345)],["menu_staff",Rect2i(645,485,365,315)]]}
func _init() -> void:
	for sheet in SETS:
		var src := Image.load_from_file("res://art/gemini_raw/%s.png" % sheet)
		src.convert(Image.FORMAT_RGBAF)
		var green: bool = sheet.begins_with("hud")
		var back := src.get_pixel(5,5)
		for one in SETS[sheet]:
			var im := src.get_region(one[1])
			for y in im.get_height(): for x in im.get_width():
				var c := im.get_pixel(x,y)
				var key := (c.g-maxf(c.r,c.b)) if green else (minf(c.r,c.b)-c.g)
				var a := 1.0-clampf((key-0.03)/0.85,0,1)
				if a < 0.04: im.set_pixel(x,y,Color(0.98,0.93,0.84,0)); continue
				if a < 1.0: c = Color((c.r-back.r*(1-a))/a,(c.g-back.g*(1-a))/a,(c.b-back.b*(1-a))/a,a).clamp()
				im.set_pixel(x,y,c)
			im.convert(Image.FORMAT_RGBA8)
			im = im.get_region(im.get_used_rect())
			var k := 256.0/maxi(im.get_width(),im.get_height())
			im.resize(roundi(im.get_width()*k),roundi(im.get_height()*k),Image.INTERPOLATE_LANCZOS)
			im.save_png("res://art/blender_ui/%s.png" % one[0])
			print(one[0]," ",im.get_size())
	quit()
