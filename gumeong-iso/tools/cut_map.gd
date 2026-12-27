extends SceneTree
# 제미나이 지도 건물 그림에서 분홍 배경을 지우고 하나씩 잘라 shop3d/ui_art/map 에 넣는다
const JOBS := [
	["map_buildings_1223","small",Rect2i(10,95,445,245)],["map_buildings_1223","cvs",Rect2i(452,85,440,252)],["map_buildings_1223","mart",Rect2i(887,80,440,258)],
	["map_bigmart_dept_1223","big1",Rect2i(25,75,620,303)],["map_bigmart_dept_1223","big2",Rect2i(696,45,620,333)],["map_bigmart_dept_1223","big3",Rect2i(25,390,620,366)],["map_bigmart_dept_1223","dept",Rect2i(735,385,520,365)],
	["지도_자물쇠_아이콘","lock",Rect2i(790,130,410,490)],["지도_자물쇠_아이콘","menu_map",Rect2i(130,150,510,450)],
	["도전과제_아이콘","menu_goal",Rect2i(100,130,824,800)]]
# 넓은 화면용으로 양옆 220점을 숲으로 이어 붙인다. 뒤집어 붙인 뒤, 똑같이 비친 집·빈터·길은 다른 숲으로 덮는다
const SIDE := 220
func wide(bg: Image) -> Image:
	bg.convert(Image.FORMAT_RGBA8)
	var w := bg.get_width()
	var h := bg.get_height()
	var out := Image.create_empty(w+SIDE*2,h,false,Image.FORMAT_RGBA8)
	for y in h: for x in SIDE:
		out.set_pixel(SIDE-1-x,y,bg.get_pixel(x,y))
		out.set_pixel(SIDE+w+x,y,bg.get_pixel(w-1-x,y))
	out.blit_rect(bg,Rect2i(0,0,w,h),Vector2i(SIDE,0))
	var clean := bg.duplicate()
	for p in PATCHES:
		var r: Rect2i = p[0]
		for y in r.size.y: for x in r.size.x:
			var to: Vector2i = p[1]+Vector2i(x,y)
			if to.x < 0 or to.y < 0 or to.x >= out.get_width() or to.y >= h: continue
			var edge := 99.0   # 그림 끝에 닿은 쪽은 흐리지 않는다
			if p[1].x > 0: edge = minf(edge,x)
			if p[1].x+r.size.x < out.get_width(): edge = minf(edge,r.size.x-1-x)
			if p[1].y+r.size.y < h: edge = minf(edge,r.size.y-1-y)
			edge = minf(edge,y)
			out.set_pixelv(to,out.get_pixelv(to).lerp(clean.get_pixelv(r.position+Vector2i(x,y)),smoothstep(0.0,18.0,edge)))
	return out
const PATCHES := [
	[Rect2i(500,440,215,150),Vector2i(-10,425)],[Rect2i(500,440,215,150),Vector2i(-90,470)],[Rect2i(655,640,150,116),Vector2i(45,400)],[Rect2i(500,440,215,150),Vector2i(15,530)],[Rect2i(655,640,230,116),Vector2i(0,640)],
	[Rect2i(1120,190,224,120),Vector2i(1575,395)],[Rect2i(500,440,215,150),Vector2i(1582,490)],[Rect2i(500,440,215,150),Vector2i(1570,590)],[Rect2i(655,640,230,116),Vector2i(1568,640)]]
func pink(c: Color) -> float: return minf(c.r,c.b)-c.g
func _initialize():
	DirAccess.make_dir_recursive_absolute("res://shop3d/ui_art/map")
	var only := OS.get_cmdline_user_args()   # 이름을 주면 그것만 자른다
	for job in JOBS:
		if not only.is_empty() and not job[1] in only: continue
		var sheet := Image.load_from_file(ProjectSettings.globalize_path("res://art/gemini_raw/%s.png" % job[0]))
		sheet.convert(Image.FORMAT_RGBA8)
		var im := sheet.get_region(job[2])
		var w := im.get_width()
		var h := im.get_height()
		# 가장자리에 섞인 분홍만큼 투명하게 하고 색에서 분홍을 뺀다
		for y in h: for x in w:
			var c := im.get_pixel(x,y)
			var p := pink(c)
			if p <= 0.12: continue
			var a := clampf(1.0-p/0.9,0.0,1.0)
			if a < 0.12: im.set_pixel(x,y,Color(0,0,0,0)); continue
			im.set_pixel(x,y,Color(clampf((c.r-(1-a))/a,0,1),clampf(c.g/a,0,1),clampf((c.b-(1-a))/a,0,1),a))
		# 가장 큰 덩어리만 남긴다 (반짝이 표시 지우기)
		var mark := PackedInt32Array(); mark.resize(w*h)
		var best := 0; var most := 0; var id := 0
		for s in w*h:
			if mark[s] != 0 or im.get_pixel(s%w,s/w).a < 0.1: continue
			id += 1
			var stack := [s]; mark[s] = id; var n := 0
			while not stack.is_empty():
				var q: int = stack.pop_back(); n += 1
				for d in [[1,0],[-1,0],[0,1],[0,-1]]:
					var x: int = q%w+d[0]; var y: int = q/w+d[1]
					if x < 0 or y < 0 or x >= w or y >= h: continue
					var t := y*w+x
					if mark[t] == 0 and im.get_pixel(x,y).a >= 0.1: mark[t] = id; stack.append(t)
			if n > most: most = n; best = id
		for s in w*h: if mark[s] != best: im.set_pixel(s%w,s/w,Color(0,0,0,0))
		im = im.get_region(im.get_used_rect())
		im.fix_alpha_edges()
		if job[1].begins_with("menu_"):   # 메뉴 그림은 네모 칸 가운데에
			var side := maxi(im.get_width(),im.get_height())+8
			var square := Image.create_empty(side,side,false,Image.FORMAT_RGBA8)
			square.blit_rect(im,Rect2i(Vector2i.ZERO,im.get_size()),(Vector2i(side,side)-im.get_size())/2)
			square.resize(256,256,Image.INTERPOLATE_LANCZOS)
			square.save_png("res://art/blender_ui/%s.png" % job[1])
			continue
		im.save_png("res://shop3d/ui_art/map/%s.png" % job[1])
		print(job[1],im.get_size())
	if not only.is_empty():
		quit()
		return
	var bg := Image.load_from_file(ProjectSettings.globalize_path("res://art/gemini_raw/map_1223.png"))
	wide(bg).save_png("res://shop3d/ui_art/map/ground.png")
	quit()
