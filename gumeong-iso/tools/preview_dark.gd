extends SceneTree
func _initialize():
	var a := OS.get_cmdline_user_args()
	var img := Image.load_from_file(a[0])
	var bg := Image.create(img.get_width(),img.get_height(),false,Image.FORMAT_RGBA8)
	bg.fill(Color("3b4a3a"))
	bg.blend_rect(img,Rect2i(Vector2i.ZERO,img.get_size()),Vector2i.ZERO)
	if a.size() > 2: bg = bg.get_region(Rect2i(int(a[2]),int(a[3]),int(a[4]),int(a[5]))); bg.resize(bg.get_width()*int(a[6]),bg.get_height()*int(a[6]),Image.INTERPOLATE_NEAREST)
	bg.save_png(a[1])
	quit()
