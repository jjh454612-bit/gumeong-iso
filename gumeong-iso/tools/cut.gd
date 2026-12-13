extends SceneTree

var src: Image
var preview = Image.create(192, 176, false, Image.FORMAT_RGBA8)

func sample(x: float, y: float) -> Color:
	var c = src.get_pixel(floori(x), floori(y))
	return Color(c.r,c.g,c.b,1)

func save_tile(id: String, tile: Image, pos: Vector2i):
	var path = "art/" + id + ".png"
	if tile.save_png(path) != OK:
		push_error(path)
		quit(1)
		return
	var check = Image.load_from_file(path)
	assert(check.get_data() == tile.get_data())
	print(id, " ", check.get_size(), " bounds ", check.get_used_rect())
	preview.blend_rect(check, Rect2i(Vector2i.ZERO, check.get_size()), pos)

func floor_tile():
	var tile = Image.create(64,32,false,Image.FORMAT_RGBA8)
	var counts = {}
	for y in 32:
		for x in 64:
			var dx = x + 0.5 - 32
			var dy = y + 0.5 - 16
			if absf(dx) + 2 * absf(dy) < 32:
				tile.set_pixel(x,y,sample(103.7 + dx*2.32,148.7 + dy*2.29))
				# Coordinates modulo the two isometric lattice vectors.
				var key = Vector2i(x,(y + 16) % 32) if x < 32 else Vector2i(x-32,y)
				assert(not counts.has(key))
				counts[key] = true
	assert(counts.size() == 1024)
	save_tile("floor",tile,Vector2i(64,96))
	for p in [Vector2i(32,80),Vector2i(96,80),Vector2i(64,64)]:
		preview.blend_rect(tile,Rect2i(0,0,64,32),p)

# Source profiles run from the outer left edge to the outer right.
func wall(id: String, left: bool, xs: Array, tops: Array, bases: Array, offset: int):
	var tile = Image.create(32,96,false,Image.FORMAT_RGBA8)
	for x in 32:
		var u = (x + 0.5)/32.0
		var i = 0 if u < 0.08 else 1
		var t = u/0.08 if i == 0 else (u-0.08)/0.92
		var sx = lerpf(xs[i],xs[i+1],t)
		var top = lerpf(tops[i],tops[i+1],t)
		var bottom = lerpf(bases[i],bases[i+1],t)
		var end = 96 - x/2
		var start = end - 80 - (3 - x if i == 0 else 0)
		start = maxi(0,start)
		for y in range(start,end):
			var sy = lerpf(top,bottom,(y-start+0.5)/(end-start))
			tile.set_pixel(x if left else 31-x,y,sample(sx,sy))
	save_tile(id,tile,Vector2i(offset,0))

# The two floor axes advance 32 px horizontally and 16 px vertically.
func furniture(id: String, side: String, h: int, front: int, xs: Array, ys: Array, scale_y: float, pad: int):
	src = Image.load_from_file("art/raw/sheet3_" + side + ".png")
	assert(src.get_size() == Vector2i(624,832))
	var tile = Image.create((88 if id == "shelf" else 86)+2*pad,h,false,Image.FORMAT_RGBA8)
	for x in tile.get_width():
		var u = x + 0.5 - pad
		var i = 0 if u < front else 1
		var t = u/front if i == 0 else (u-front)/(tile.get_width()-2*pad-front)
		var sx = lerpf(xs[i],xs[i+1],t)
		var base = lerpf(ys[i],ys[i+1],t)
		var bottom = h - (2 if id == "shelf" else 3) - absf(u-front)*0.5
		for y in h:
			var sy = base + (y+0.5-bottom)*scale_y
			# The watermark lies below and to the right of this sample window.
			assert(sy < 650)
			var color = sample(sx,sy)
			var tint = mini(color.b8,color.r8) - color.g8
			if tint > 8 or (tint > 0 and near_background(int(sx),int(sy))):
				continue
			tile.set_pixel(x,y,color)
	var center = Vector2i(tile.get_width()/2,h-24)
	var delta = Vector2i(-64,0) if id == "shelf" else Vector2i(64,0)
	save_tile(id,tile,Vector2i(160,132)+delta-center)
	tile.flip_x()
	preview.blend_rect(tile,tile.get_used_rect(),Vector2i(480,132)-delta-center+tile.get_used_rect().position)

func near_background(x: int, y: int) -> bool:
	for dx in range(-4,5):
		for dy in range(-4,5):
			var p = src.get_pixel(x+dx,y+dy)
			if mini(p.r8,p.b8)-p.g8 > 120:
				return true
	return false

func _initialize():
	if "--structure" in OS.get_cmdline_user_args():
		src = Image.load_from_file("art/raw/sheet1.png")
		floor_tile()
		wall("wall_left",true,[235,241,313],[64,66,31],[148,151,114],64)
		wall("wall_right",false,[597,591,519],[64,66,31],[148,151,114],96)
		wall("wall_door",false,[181,175,103],[262,265,228],[346,349,312],144)
	preview = Image.create(640,228,false,Image.FORMAT_RGBA8)
	preview.fill(Color("445569"))
	var floor_img = Image.load_from_file("art/floor.png")
	for origin in [160,480]:
		for c in 5:
			for r in 5:
				preview.blend_rect(floor_img,Rect2i(0,0,64,32),Vector2i(origin-32+32*(c-r),52+16*(c+r)))
	furniture("shelf","left",114,24,[218,299,526],[583,621,511],3.55,0)
	furniture("counter","right",104,62,[110,303,375],[503,599,565],3.1,5)
	if "--preview" in OS.get_cmdline_user_args():
		preview.resize(1920,684,Image.INTERPOLATE_NEAREST)
		var err = preview.save_png("tools/preview.png")
		assert(err == OK)
	quit()
