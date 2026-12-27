extends SceneTree
# 부품 가운데 가로줄·세로줄을 따라 색이 바뀌는 곳을 찍는다
func _initialize():
	var a := OS.get_cmdline_user_args()
	for path in a:
		var img := Image.load_from_file(path)
		var w := img.get_width(); var h := img.get_height()
		print(path.get_file()," ",w,"x",h)
		for mode in ["가로","세로"]:
			var last := ""; var s := ""
			var n := w if mode=="가로" else h
			for i in n:
				var c := img.get_pixel(i,h/2) if mode=="가로" else img.get_pixel(w/2,i)
				var k := "투명" if c.a < 0.5 else c.to_html(false).substr(0,6)
				var code := k if k=="투명" else ("%d" % int(c.get_luminance()*9.99))
				if code != last: s += " %d:%s" % [i,code]; last = code
			print("  ",mode,s)
	quit()
