extends SceneTree
## 흰 배경 부품 시트를 낱개로 오린다: 바깥 흰색을 투명으로, 경계 픽셀은 흰색이 섞인 만큼 빼서 흰 테가 안 남게 (2026-12-22)
## 인자: 시트 결과폴더 [그림자]. (그림자 = 부품 밑 회색 그림자도 지움) 부품마다 part_00.png …, 어두운 바탕에 얹은 dark.png
func _initialize():
	var a := OS.get_cmdline_user_args()
	var img := Image.load_from_file(a[0]); img.convert(Image.FORMAT_RGBA8)
	DirAccess.make_dir_recursive_absolute(a[1])
	var w := img.get_width(); var h := img.get_height()
	var bg := PackedByteArray(); bg.resize(w*h)
	var q: Array[int] = []
	for x in w: q.append(x); q.append((h-1)*w+x)
	for y in h: q.append(y*w); q.append(y*w+w-1)
	# 구멍=x,y,w,h: 그 네모 안의 막힌 흰 칸도 바깥으로 본다 (빗금 친 아이콘)
	for s in a:
		if not s.begins_with("구멍="): continue
		var r := s.trim_prefix("구멍=").split_floats(",")
		for y in range(int(r[1]),int(r[1]+r[3])):
			for x in range(int(r[0]),int(r[0]+r[2])): q.append(y*w+x)
	while not q.is_empty():
		var i: int = q.pop_back()
		if bg[i]: continue
		var c := img.get_pixel(i%w,i/w)
		var lo_c := minf(c.r,minf(c.g,c.b)); var sat := maxf(c.r,maxf(c.g,c.b))-lo_c
		if lo_c < 0.93 and not ("그림자" in a and sat < 0.035 and lo_c > 0.79): continue   # 회색 그림자도 바깥
		bg[i] = 1
		var x := i%w; var y := i/w
		if x>0: q.append(i-1)
		if x<w-1: q.append(i+1)
		if y>0: q.append(i-w)
		if y<h-1: q.append(i+w)
	# 부품 찾기
	var seen := bg.duplicate(); var boxes: Array[Rect2i] = []
	for s in w*h:
		if seen[s]: continue
		var lo := Vector2i(w,h); var hi := Vector2i(-1,-1); var st: Array[int] = [s]; var n := 0
		seen[s] = 1
		while not st.is_empty():
			var i: int = st.pop_back(); n += 1
			var x := i%w; var y := i/w
			lo = Vector2i(mini(lo.x,x),mini(lo.y,y)); hi = Vector2i(maxi(hi.x,x),maxi(hi.y,y))
			for j in [i-1 if x>0 else i,i+1 if x<w-1 else i,i-w if y>0 else i,i+w if y<h-1 else i]:
				if not seen[j]: seen[j] = 1; st.append(j)
		if n > 400: boxes.append(Rect2i(lo,hi-lo+Vector2i.ONE))
	# 경계 3칸: 안쪽 3칸 들어간 색을 진짜 색으로 보고 흰색 섞인 비율만큼 투명하게
	var out := img.duplicate()
	for y in h:
		for x in w:
			if bg[y*w+x]: out.set_pixel(x,y,Color(0,0,0,0)); continue
			var near := false; var dir := Vector2.ZERO
			for dy in range(-2,3):
				for dx in range(-2,3):
					var p := Vector2i(x+dx,y+dy)
					if p.x>=0 and p.y>=0 and p.x<w and p.y<h and bg[p.y*w+p.x]: near = true; dir -= Vector2(dx,dy)
			if not near or dir == Vector2.ZERO: continue
			var c := img.get_pixel(x,y); var solid := c; dir = dir.normalized()
			for k in range(1,4):
				var p := Vector2i((Vector2(x,y)+dir*k).round())
				if p.x<0 or p.y<0 or p.x>=w or p.y>=h or bg[p.y*w+p.x]: continue
				var t := img.get_pixelv(p)
				if t.get_luminance() < solid.get_luminance(): solid = t
			var room := 1.0-solid.get_luminance()
			var al := clampf((1.0-c.get_luminance())/maxf(room,0.05),0.0,1.0)
			out.set_pixel(x,y,Color(solid.r,solid.g,solid.b,al) if al < 0.98 else c)
	out.save_png(a[1].path_join("all.png"))
	var i := 0
	for b in boxes:
		out.get_region(b.grow(2)).save_png(a[1].path_join("part_%02d.png"%i)); print("부품 %02d "%i,b); i += 1
	var dark := Image.create_empty(w,h,false,Image.FORMAT_RGBA8); dark.fill(Color("3c4632")); dark.blend_rect(out,Rect2i(0,0,w,h),Vector2i.ZERO); dark.save_png(a[1].path_join("dark.png"))
	quit()
