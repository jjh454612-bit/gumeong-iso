extends Node2D
## 가게 앞 바깥(인도·도로·주차장)의 날씨.
## 비: 빗줄기, 점점 고이는 물웅덩이, 웅덩이에 떨어지면 퍼지는 파장, 바닥에 튀는 물방울.
## 눈: 흩날리는 눈송이, 조금씩 쌓이는 눈, 눈 위에 남는 발자국.
## 좌표는 전부 매장 그림 원본 픽셀(1칸 = 화면 2칸). 이 노드는 바닥(웅덩이·눈·발자국)을 그리고,
## 사람들 위에 그려야 하는 빗줄기·눈송이는 sky 노드에 그린다.

const RAIN_SPEED := 260.0     # 빗방울이 떨어지는 속도 (원본 픽셀/초)
const FALL := 60.0            # 빗방울이 떨어지기 시작하는 높이
const WIND := 0.22            # 빗줄기 기울기
const RIPPLE_T := 0.7
const STEP_T := 40.0          # 발자국이 사라지는 시간
const WET_UP := 1.0 / 35.0    # 비가 오면 35초 만에 웅덩이가 다 고인다
const WET_DOWN := 1.0 / 90.0
const SNOW_UP := 1.0 / 75.0   # 눈이 오면 75초 만에 다 쌓인다
const SNOW_BLOCK := 2         # 쌓인 눈은 2x2 원본 픽셀 덩어리로 (도트 느낌 + 가볍게)

var map_w := 180.0
var top := 206.0
var bottom := 276.0
var weather := "sunny"
var winter := false
var wet := 0.0
var cover := 0.0
var sky: Node2D

var puddles: Array = []      # {c: 가운데, blobs: [[중심 어긋남, 반폭, 반높이]...], ext: 반 크기, tex: {단계: 그림}}
var edge_noise := FastNoiseLite.new()
const PUDDLE_STAGES := 12
var drops: Array = []        # [떨어질 곳, 남은 시간]
var ripples: Array = []      # [가운데, 지난 시간, 최대 반지름]
var splashes: Array = []     # [곳, 지난 시간]
var flakes: Array = []       # [x, y, 떨어질 y, 속도, 흔들림 위상, 크기]
var steps: Array = []        # [곳, 지난 시간]
var rng := RandomNumberGenerator.new()
var rain_acc := 0.0
var snow_acc := 0.0
var t := 0.0

var noise_vals := PackedFloat32Array()
var snow_w := 0
var snow_h := 0
var snow_img: Image
var snow_tex: ImageTexture
var drawn_cover := -1.0


func setup(w: float, top_y: float, bottom_y: float, avoid: Array, seed_n: int) -> void:
	map_w = w
	top = top_y
	bottom = bottom_y
	rng.seed = seed_n
	# 물웅덩이 자리: 겹치지 않게, 출입문 앞 같은 곳은 피해서
	puddles.clear()
	var want := int(map_w * (bottom - top) / 1500.0) + 2
	var tries := 0
	edge_noise.seed = seed_n + 100
	edge_noise.frequency = 0.35
	while puddles.size() < want and tries < 400:
		tries += 1
		# 웅덩이 하나 = 크기가 다른 물덩이 2~4개가 겹친 모양 (+ 가장자리 울퉁불퉁)
		var hw := rng.randf_range(6.0, 12.0)
		var hh := maxf(2.6, hw * rng.randf_range(0.34, 0.46))
		var blobs: Array = [[Vector2.ZERO, hw, hh]]
		for b in rng.randi_range(1, 3):
			var bw := hw * rng.randf_range(0.4, 0.75)
			var bh := maxf(2.0, bw * rng.randf_range(0.38, 0.55))
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			blobs.append([Vector2(side * hw * rng.randf_range(0.45, 0.95), hh * rng.randf_range(-0.6, 0.6)), bw, bh])
		var ext := Vector2.ZERO
		for b in blobs:
			ext.x = maxf(ext.x, absf(b[0].x) + b[1])
			ext.y = maxf(ext.y, absf(b[0].y) + b[2])
		ext = ext.ceil() + Vector2(1, 1)
		var c := Vector2(roundf(rng.randf_range(ext.x + 2, map_w - ext.x - 2)), roundf(rng.randf_range(top + ext.y + 4, bottom - ext.y - 3)))
		var r := Rect2(c - ext - Vector2(4, 3), ext * 2 + Vector2(8, 6))
		var ok := true
		for a in avoid:
			if (a as Rect2).intersects(r):
				ok = false
		for pd in puddles:
			if Rect2(pd["c"] - pd["ext"] - Vector2(4, 3), pd["ext"] * 2 + Vector2(8, 6)).intersects(r):
				ok = false
		if ok:
			puddles.append({"c": c, "blobs": blobs, "ext": ext, "tex": {}, "seed": rng.randf() * 500.0})
	# 쌓인 눈 모양: 노이즈 값이 낮은 곳부터 먼저 덮인다
	var nz := FastNoiseLite.new()
	nz.seed = seed_n
	nz.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	nz.frequency = 0.06
	snow_w = int(ceil(map_w / SNOW_BLOCK))
	snow_h = int(ceil((bottom - top) / SNOW_BLOCK))
	noise_vals.resize(snow_w * snow_h)
	for y in snow_h:
		for x in snow_w:
			var v := nz.get_noise_2d(x, y) * 0.5 + 0.5
			v = v * 0.94 + rng.randf() * 0.06           # 가장자리가 너무 매끈하지 않게
			if y == 0:
				v += 0.15                              # 건물 바로 앞은 조금 늦게 덮인다
			noise_vals[y * snow_w + x] = v
	snow_img = Image.create(snow_w, snow_h, false, Image.FORMAT_RGBA8)
	snow_tex = ImageTexture.create_from_image(snow_img)
	drawn_cover = -1.0


## 하루 중간에 불러왔을 때 웅덩이·눈을 그만큼 채워 둔다
func warm_up(secs: float) -> void:
	if weather == "rain":
		wet = clampf(secs * WET_UP, 0.0, 1.0)
	elif weather == "snow":
		cover = clampf(secs * SNOW_UP, 0.0, 1.0)


func tick(delta: float) -> void:
	t += delta
	var raining := weather == "rain"
	var snowing := weather == "snow"
	wet = clampf(wet + delta * (WET_UP if raining else -WET_DOWN), 0.0, 1.0)
	var melt := 1.0 / 300.0 if winter else 1.0 / 120.0
	if raining:
		melt = 1.0 / 40.0
	cover = clampf(cover + delta * (SNOW_UP if snowing else -melt), 0.0, 1.0)

	# 빗방울
	if raining:
		rain_acc += delta * map_w * (bottom - top) / 100.0
		while rain_acc >= 1.0:
			rain_acc -= 1.0
			drops.append([Vector2(rng.randf_range(-8.0, map_w), rng.randf_range(top + 1.0, bottom)), FALL / RAIN_SPEED * rng.randf_range(0.6, 1.0)])
	var i := drops.size() - 1
	while i >= 0:
		drops[i][1] -= delta
		if drops[i][1] <= 0.0:
			_land(drops[i][0])
			drops.remove_at(i)
		i -= 1
	i = ripples.size() - 1
	while i >= 0:
		ripples[i][1] += delta
		if ripples[i][1] >= RIPPLE_T:
			ripples.remove_at(i)
		i -= 1
	i = splashes.size() - 1
	while i >= 0:
		splashes[i][1] += delta
		if splashes[i][1] >= 0.2:
			splashes.remove_at(i)
		i -= 1

	# 눈송이
	if snowing:
		snow_acc += delta * map_w * (bottom - top) / 700.0
		while snow_acc >= 1.0:
			snow_acc -= 1.0
			var land := rng.randf_range(top + 1.0, bottom)
			flakes.append([rng.randf_range(-4.0, map_w + 4.0), land - rng.randf_range(30.0, 70.0), land, rng.randf_range(14.0, 24.0), rng.randf() * TAU, 2 if rng.randf() < 0.3 else 1])
	i = flakes.size() - 1
	while i >= 0:
		var f: Array = flakes[i]
		f[1] += f[3] * delta
		f[0] += sin(t * 2.2 + f[4]) * 7.0 * delta
		if f[1] >= f[2]:
			flakes.remove_at(i)
		i -= 1

	# 발자국은 천천히 지워지고, 눈이 녹으면 같이 사라진다
	i = steps.size() - 1
	while i >= 0:
		steps[i][1] += delta * (1.0 if snowing else 2.0)
		if steps[i][1] >= STEP_T or cover < 0.15:
			steps.remove_at(i)
		i -= 1

	if absf(cover - drawn_cover) >= 0.025 or (cover == 0.0 and drawn_cover != 0.0) or (cover == 1.0 and drawn_cover != 1.0):
		_paint_snow()
	queue_redraw()
	if sky:
		sky.queue_redraw()


func _puddle_scale() -> float:
	return smoothstep(0.05, 0.75, wet)


## 웅덩이 모양 안인가 (local: 웅덩이 가운데 기준, s: 고인 정도 0~1)
func _puddle_has(pd: Dictionary, local: Vector2, s: float) -> bool:
	var wob := edge_noise.get_noise_2d(local.x + float(pd["seed"]), local.y * 1.8) * 0.22
	for b in pd["blobs"]:
		var o: Vector2 = b[0] * s
		var hw: float = b[1] * s
		var hh: float = b[2] * s
		if hw < 0.8 or hh < 0.6:
			continue
		var dx := (local.x - o.x) / hw
		var dy := (local.y - o.y) / hh
		if dx * dx + dy * dy <= 1.0 + wob:
			return true
	return false


func _in_puddle(p: Vector2) -> int:
	var s := _puddle_scale()
	if s <= 0.2:
		return -1
	for k in puddles.size():
		var pd: Dictionary = puddles[k]
		if _puddle_has(pd, p - pd["c"], s * 0.85):
			return k
	return -1


## 고인 정도마다 웅덩이 그림을 한 번만 만들어 둔다
func _puddle_tex(pd: Dictionary, stage: int) -> ImageTexture:
	if pd["tex"].has(stage):
		return pd["tex"][stage]
	var s := float(stage) / PUDDLE_STAGES
	var ext: Vector2 = pd["ext"]
	var w := int(ext.x * 2) + 2
	var h := int(ext.y * 2) + 3
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var half := Vector2(w / 2, (h - 1) / 2)
	var body := Color(0.32, 0.44, 0.62, 0.8)
	var inner := Color(0.45, 0.59, 0.79, 0.78)
	var shade := Color(0.12, 0.16, 0.26, 0.38)
	var rim := Color(0.86, 0.93, 1.0, 0.75)
	var glint := Color(0.72, 0.84, 0.97, 0.7)
	for y in h:
		for x in w:
			var l := Vector2(x + 0.5, y + 0.5) - half
			if _puddle_has(pd, l, s):
				var col := body
				if _puddle_has(pd, l, s * 0.7):
					col = inner
					if not _puddle_has(pd, l + Vector2(0, -2), s * 0.7) and l.x < ext.x * 0.2 * s:
						col = glint                      # 하늘이 비치는 곳
				if not _puddle_has(pd, l + Vector2(0, -1), s) and l.x < 0.0:
					col = rim                            # 윗가장자리 반짝임
				img.set_pixel(x, y, col)
			elif _puddle_has(pd, l + Vector2(0, -1), s):
				img.set_pixel(x, y, shade)               # 아래쪽 그늘
	var tx := ImageTexture.create_from_image(img)
	pd["tex"][stage] = tx
	return tx


func _land(p: Vector2) -> void:
	var k := _in_puddle(p)
	if k >= 0:
		var pd: Dictionary = puddles[k]
		ripples.append([p.round(), 0.0, clampf(float(pd["blobs"][0][1]) * _puddle_scale() * 0.4, 2.0, 4.5)])
	elif rng.randf() < 0.5:
		splashes.append([p.round(), 0.0])


## 걷는 사람이 한 걸음 디딜 때 (main 에서 부름). p 는 원본 좌표 발밑, dir 은 걷는 방향
func add_step(p: Vector2, dir: Vector2, left_foot: bool) -> void:
	if cover < 0.25 or p.y < top + 1.0 or p.y >= bottom - 1.0 or p.x < 0.0 or p.x >= map_w:
		return
	if not _snow_at(p):
		return
	var side := Vector2(-dir.y, dir.x).normalized() if dir.length() > 0.01 else Vector2.RIGHT
	var at := (p + side * (1.0 if left_foot else -1.0)).round()
	steps.append([at, 0.0, absf(dir.x) > absf(dir.y)])
	if steps.size() > 400:
		steps.pop_front()


func _snow_at(p: Vector2) -> bool:
	var bx := int(p.x / SNOW_BLOCK)
	var by := int((p.y - top) / SNOW_BLOCK)
	if bx < 0 or by < 0 or bx >= snow_w or by >= snow_h:
		return false
	return noise_vals[by * snow_w + bx] < _snow_threshold()


func _snow_threshold() -> float:
	return minf(cover * 0.95 - 0.08, 0.68)


func _paint_snow() -> void:
	drawn_cover = cover
	var thr := _snow_threshold()
	var deep := Color("#f4f8ff")
	var soft := Color("#e2ebf8")
	var edge := Color(0.78, 0.84, 0.94, 0.75)
	var clear := Color(0, 0, 0, 0)
	for y in snow_h:
		for x in snow_w:
			var v := noise_vals[y * snow_w + x]
			if v < thr:
				var depth := thr - v
				var col := deep
				if depth < 0.04:
					col = edge                                  # 가장자리는 얇게 비치는 눈
				elif depth < 0.1 or (x * 7 + y * 13) % 11 == 0:
					col = soft                                  # 살짝 그늘진 눈 (결이 보이게)
				snow_img.set_pixel(x, y, col)
			else:
				snow_img.set_pixel(x, y, clear)
	snow_tex.update(snow_img)


func _ring(cv: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var n := maxi(8, int(r * 5.0))
	for k in n:
		var a := TAU * k / n
		cv.draw_rect(Rect2(roundf(c.x + cos(a) * r), roundf(c.y + sin(a) * r * 0.45), 1.0, 1.0), col)


func _draw() -> void:
	var area := Rect2(0, top, map_w, bottom - top)
	if wet > 0.0:
		draw_rect(area, Color(0.06, 0.1, 0.24, 0.16 * wet))          # 젖은 바닥은 살짝 어둡게
	var s := _puddle_scale()
	var stage := int(ceil(s * PUDDLE_STAGES))
	if stage > 0:
		for pd in puddles:
			var tx := _puddle_tex(pd, stage)
			draw_texture(tx, (pd["c"] - Vector2(tx.get_width() / 2, (tx.get_height() - 1) / 2)).floor())
	for rp in ripples:
		var k: float = rp[1] / RIPPLE_T
		_ring(self, rp[0], 1.0 + k * float(rp[2]), Color(0.9, 0.96, 1.0, 0.9 * (1.0 - k)))
		if k > 0.35:
			_ring(self, rp[0], (k - 0.35) * float(rp[2]), Color(0.9, 0.96, 1.0, 0.5 * (1.0 - k)))
	for sp in splashes:
		var p: Vector2 = sp[0]
		var a: float = 1.0 - sp[1] / 0.2
		var col := Color(0.82, 0.9, 1.0, 0.8 * a)
		var w := 1.0 if sp[1] < 0.08 else 2.0
		draw_rect(Rect2(p.x - w, p.y - 1.0, 1, 1), col)
		draw_rect(Rect2(p.x + w, p.y - 1.0, 1, 1), col)
		if sp[1] < 0.08:
			draw_rect(Rect2(p.x, p.y - 2.0, 1, 1), col)
	if cover > 0.0:
		draw_rect(area, Color(0.94, 0.97, 1.0, 0.28 * minf(cover * 2.5, 1.0)))     # 먼저 얇게 하얘지고
	if drawn_cover > 0.0:
		draw_texture_rect(snow_tex, Rect2(0, top, snow_w * SNOW_BLOCK, snow_h * SNOW_BLOCK), false)
		for st in steps:
			var p: Vector2 = st[0]
			var a: float = clampf(1.0 - st[1] / STEP_T, 0.0, 1.0)
			var sz := Vector2(2, 1) if st[2] else Vector2(1, 2)
			draw_rect(Rect2(p, sz), Color(0.58, 0.66, 0.8, 0.85 * a))


## 사람들 위에 그리는 것: 빗줄기와 눈송이 (바깥 영역 안에서만)
func draw_sky(cv: CanvasItem) -> void:
	var rain_col := Color(0.86, 0.92, 1.0, 0.85)
	for d in drops:
		var p: Vector2 = d[0]
		var h: float = d[1] * RAIN_SPEED
		var head := p + Vector2(-WIND * h, -h)
		for k in 6:
			var y := roundf(head.y - k)
			if y < top - 2.0:
				break
			cv.draw_rect(Rect2(roundf(head.x - WIND * k), y, 1, 1), Color(rain_col, rain_col.a * (1.0 - k * 0.15)))
	for f in flakes:
		if f[1] < top - 3.0:
			continue
		var sz: float = f[5]
		cv.draw_rect(Rect2(roundf(f[0]), roundf(f[1]), sz, sz), Color(1, 1, 1, 0.95))
