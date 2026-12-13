extends SceneTree
# Godot texture preparation. Keep the original WebPs untouched.
func _initialize():
	DirAccess.make_dir_recursive_absolute("res://art/gemini_ui")
	for file in DirAccess.get_files_at("res://art/gemini_raw"):
		if not file.ends_with(".webp") or file == "opening_bg.webp": continue
		var source := Image.load_from_file("res://art/gemini_raw/"+file)
		source.convert(Image.FORMAT_RGBA8)
		if file == "logo_button.webp":
			prepare(source.get_region(Rect2i(0,0,864,720)), "logo")
			prepare(source.get_region(Rect2i(0,720,864,432)), "start")
		else:
			prepare(source,file.get_basename())
	quit()

func prepare(src: Image, id: String):
	# Flood from outside so cream panels and white lettering stay opaque.
	var w := src.get_width()
	var h := src.get_height()
	var pixels := src.get_data()
	var queue := PackedInt32Array([0])
	var seen := PackedByteArray()
	seen.resize(w*h)
	seen[0] = 1
	var i := 0
	while i < queue.size():
		var p := queue[i]
		i += 1
		var offset := p*4
		var light := mini(pixels[offset],mini(pixels[offset+1],pixels[offset+2]))
		if light < 212: continue
		var alpha := clampf((248-light)/36.0,0,1)
		pixels[offset+3] = roundi(255*alpha)
		if alpha > 0:
			for c in 3:
				pixels[offset+c] = clampi(roundi(255-(255-pixels[offset+c])/alpha),0,255)
		for n in [p-1,p+1,p-w,p+w]:
			if n>=0 and n<w*h and not seen[n]:
				seen[n] = 1
				queue.append(n)
	src.set_data(w,h,false,Image.FORMAT_RGBA8,pixels)
	var tile := src.get_region(src.get_used_rect())
	print(id, " ",src.get_used_rect())
	tile.fix_alpha_edges()
	var width := mini(tile.get_width(), 900 if id=="logo" else 600)
	tile.resize(width,roundi(float(width)*tile.get_height()/tile.get_width()),Image.INTERPOLATE_LANCZOS)
	if tile.save_png("res://art/gemini_ui/"+id+".png") != OK:
		quit(1)
