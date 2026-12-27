extends SceneTree
# 제미나이 영수증 그림(art/gemini_raw/receipt.webp)을 똑바로 세워 상단 아이콘과 빈 영수증 종이를 만든다 (대표님 2026-12-25)
const ANGLE := deg_to_rad(8.2)
const CORNER := Vector2(225,233)   # 종이 왼쪽 위
const WIDE := 492.0
const TALL := 634.0
var raw: Image
func pick(u: float, v: float) -> Color:
	var p := CORNER+Vector2(cos(ANGLE),-sin(ANGLE))*u+Vector2(sin(ANGLE),cos(ANGLE))*v
	var x := clampi(floori(p.x),0,1022)
	var y := clampi(floori(p.y),0,1022)
	var f := p-p.floor()
	return raw.get_pixel(x,y).lerp(raw.get_pixel(x+1,y),f.x).lerp(raw.get_pixel(x,y+1).lerp(raw.get_pixel(x+1,y+1),f.x),f.y)
func _init() -> void:
	raw = Image.load_from_file("res://art/gemini_raw/receipt.webp")
	raw.convert(Image.FORMAT_RGBA8)
	# 종이: 위와 아래(바코드·뜯긴 끝)는 그림 그대로, 가운데는 줄을 지우고 같은 종이색으로 늘린다
	var out := Vector2i(618,936)
	var k := WIDE/out.x
	var sheet := Image.create_empty(out.x,out.y,false,Image.FORMAT_RGBA8)
	for x in out.x:
		var u := (x+0.5)*k
		var a := Color(0,0,0,0)
		var b := Color(0,0,0,0)
		for i in 15:
			a += pick(u,62+i*2)/15.0
			b += pick(u,446+i*2)/15.0
		for y in out.y:
			var top := (y+0.5)*k
			var low := TALL-(out.y-y-0.5)*k
			var c := a.lerp(b,clampf((top-75)/(out.y*k-75-180),0,1))
			if top < 75: c = pick(u,top).lerp(c,smoothstep(50,75,top))
			if low > 450: c = c.lerp(pick(u,low),smoothstep(450,475,low))
			# 종이는 노란 기가 있고 바깥 흰 테두리와 그림자는 무채색이다
			c.a = 1.0 if y < out.y-32 else smoothstep(0.03,0.075,c.r-c.b)
			sheet.set_pixel(x,y,c)
	sheet.fix_alpha_edges()
	sheet.save_png("res://shop3d/ui_art/n_receipt.png")
	# 아이콘: 흰 테두리째 똑바로 세우고 바깥을 오린다
	var n := 760
	var icon := Image.create_empty(n,n,false,Image.FORMAT_RGBA8)
	for y in n: for x in n: icon.set_pixel(x,y,pick(x-(n-WIDE)/2,y-(n-TALL)/2))
	var stack: Array[Vector2i] = [Vector2i.ZERO]
	while not stack.is_empty():
		var p: Vector2i = stack.pop_back()
		if p.x<0 or p.y<0 or p.x>=n or p.y>=n: continue
		var c := icon.get_pixelv(p)
		if c.a==0 or c.v<0.95: continue
		icon.set_pixelv(p,Color(1,1,1,0))
		for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]: stack.append(p+d)
	icon = icon.get_region(icon.get_used_rect())
	icon.fix_alpha_edges()
	icon.resize(roundi(icon.get_width()*200.0/icon.get_height()),200,Image.INTERPOLATE_LANCZOS)
	icon.save_png("res://art/blender_ui/receipt.png")
	print("종이 ",out," 아이콘 ",icon.get_size())
	quit()
