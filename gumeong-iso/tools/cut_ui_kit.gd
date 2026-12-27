extends SceneTree
## 제미나이 UI 부품 그림에서 흰 배경을 지우고 부품별로 잘라 저장 (2026-12-21)
## 1) 바깥 흰색을 지우고 2) 흰 바탕 위 연회색 그림자는 반투명 진갈색 그림자로 바꾸고
## 3) 배경·그림자와 맞닿은 외곽 4칸은 "흰색 + 진짜 색"이 섞인 것으로 보고 흰색만큼 투명하게 뺀다

const BAND := 4

func _bg(c: Color) -> bool:
	var lo := minf(c.r,minf(c.g,c.b))
	var hi := maxf(c.r,maxf(c.g,c.b))
	return lo > 0.86 and hi-lo < 0.10

func _shadow(c: Color) -> bool:
	var gray := maxf(c.r,maxf(c.g,c.b))-minf(c.r,minf(c.g,c.b)) < 0.12
	return gray and c.get_luminance() > 0.55

func _dist(mask: PackedByteArray, w: int, h: int, limit: int) -> PackedByteArray:
	var dist := PackedByteArray(); dist.resize(w*h); dist.fill(255)
	var queue: Array[int] = []
	for i in w*h:
		if mask[i]: dist[i] = 0; queue.append(i)
	var head := 0
	while head < queue.size():
		var i: int = queue[head]; head += 1
		var d: int = dist[i]
		if d >= limit: continue
		var x := i%w
		for n in [i-1,i+1,i-w,i+w]:
			if n < 0 or n >= w*h: continue
			if (n == i-1 and x == 0) or (n == i+1 and x == w-1): continue
			if dist[n] > d+1: dist[n] = d+1; queue.append(n)
	return dist

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var img := Image.load_from_file(a[0])
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width(); var h := img.get_height()
	var bg := PackedByteArray(); bg.resize(w*h)
	var stack: Array[int] = []
	for x in w:
		stack.append(x); stack.append(x+(h-1)*w)
	for y in h:
		stack.append(y*w); stack.append(w-1+y*w)
	while not stack.is_empty():
		var i: int = stack.pop_back()
		if bg[i]: continue
		var x := i%w; var y := i/w
		if not _bg(img.get_pixel(x,y)): continue
		bg[i] = 1
		if x>0: stack.append(i-1)
		if x<w-1: stack.append(i+1)
		if y>0: stack.append(i-w)
		if y<h-1: stack.append(i+w)
	var near := _dist(bg,w,h,12)
	var shade := PackedByteArray(); shade.resize(w*h)
	var outside := bg.duplicate()
	for i in w*h:
		if not bg[i] and near[i] <= 12 and _shadow(img.get_pixel(i%w,i/w)):
			shade[i] = 1; outside[i] = 1
	var dist := _dist(outside,w,h,BAND+1)
	var out := Image.create(w,h,false,Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var i := x+y*w
			var c := img.get_pixel(x,y)
			if bg[i]: out.set_pixel(x,y,Color(0,0,0,0)); continue
			if shade[i]:
				out.set_pixel(x,y,Color(0.24,0.15,0.08,clampf((1.0-c.get_luminance())*1.4,0.0,0.45)))
				continue
			if dist[i] > BAND: out.set_pixel(x,y,c); continue
			# 안쪽으로 BAND칸 안에서 가장 진한 색 = 섞이기 전 외곽선 색
			var f := c
			for dy in range(-BAND,BAND+1):
				for dx in range(-BAND,BAND+1):
					var px := x+dx; var py := y+dy
					if px<0 or py<0 or px>=w or py>=h: continue
					var j := px+py*w
					if dist[j] <= dist[i]: continue
					var q := img.get_pixel(px,py)
					if q.get_luminance() < f.get_luminance(): f = q
			# c = al*f + (1-al)*흰색  →  al = (1-c)/(1-f)
			var al := 1.0
			var lf := 1.0-f.get_luminance()
			if lf > 0.03: al = clampf((1.0-c.get_luminance())/lf,0.0,1.0)
			var col := f
			if al > 0.05:
				col = Color(clampf((c.r-(1.0-al))/al,0,1),clampf((c.g-(1.0-al))/al,0,1),clampf((c.b-(1.0-al))/al,0,1))
			col.a = al
			out.set_pixel(x,y,col)
	out.save_png(a[1]+"/all.png")
	var seen := PackedByteArray(); seen.resize(w*h)
	var n := 0
	for y in h:
		for x in w:
			var i := x+y*w
			if seen[i] or out.get_pixel(x,y).a < 0.05: continue
			var box := Rect2i(x,y,1,1); var count := 0
			stack = [i]
			while not stack.is_empty():
				var j: int = stack.pop_back()
				if seen[j]: continue
				var jx := j%w; var jy := j/w
				if out.get_pixel(jx,jy).a < 0.05: continue
				seen[j] = 1; count += 1
				box = box.expand(Vector2i(jx,jy)).expand(Vector2i(jx+1,jy+1))
				if jx>0: stack.append(j-1)
				if jx<w-1: stack.append(j+1)
				if jy>0: stack.append(j-w)
				if jy<h-1: stack.append(j+w)
			if count < 400: continue
			out.get_region(box).save_png(a[1]+"/part_%02d.png" % n)
			print("part_%02d %s" % [n,box])
			n += 1
	quit()
