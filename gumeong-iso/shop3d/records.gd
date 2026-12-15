extends ColorRect
# 기록·평점 (대표님 2026-12-16)
# 기록: 달(=영업일)마다 매출·손님·가장 많이 팔린 물품·번 다이아를 남긴다 (최근 24달)
# 평점: 최근 손님 100명의 점수 평균. 빨리 계산하고 나감 5점, 오래 기다림 3점, 빈손으로 나감 1점

const KEEP_MONTHS := 24
const KEEP_SCORES := 100
const FAST := 5
const SLOW := 3
const EMPTY := 1
const KEEP_REVIEWS := 40
const REVIEW_CHANCE := 0.35   # 손님 셋 중 하나쯤 리뷰를 남긴다
const LINES := {
	5: ["{item} 잘 샀어요!", "계산이 정말 빨라요", "또 올게요~", "친절한 가게예요", "{item} 최고!", "동네에 이런 가게가 있어 좋아요"],
	3: ["줄이 좀 길었어요", "계산이 느렸어요", "기다리다 지쳤어요", "{item}은 좋은데 오래 걸려요"],
	1: ["텅 비었어요…", "살 게 없어요", "빈손으로 나왔어요", "물건 좀 채워 주세요"],
}

var sim
var path := ""
var cur := {}
var months: Array = []
var scores: Array = []
var reviews: Array = []
var board: TextureRect
var body: Control
var title: Label

func setup(game) -> void:
	sim = game
	path = str(sim.decor_path).replace(".cfg","_records.cfg")
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		cur = cfg.get_value("records","current",{})
		months = cfg.get_value("records","months",[])
		scores = cfg.get_value("records","scores",[])
		reviews = cfg.get_value("records","reviews",[])
	_fresh_month()
	hide()
	theme = sim.mode_btn.theme
	color = Color("31203580")
	size = Vector2(360, sim.SH)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var height := minf(462, sim.SH - sim.SAFE - 24)
	board = sim._art(self, "menu_panel", Rect2(13, maxf(sim.SAFE, (sim.SH-height)/2), 334, height))
	title = sim._caption(board, "", Rect2(0, 18, 334, 36), 19)
	var close := Button.new()
	close.flat = true
	close.position = Vector2(278, 18)
	close.size = Vector2(38, 38)
	sim._icon(close, "close", 4, 4, 30)
	close.pressed.connect(hide)
	board.add_child(close)
	body = Control.new()
	body.position = Vector2(20, 60)
	body.size = Vector2(294, height - 84)
	body.clip_contents = true
	board.add_child(body)

func _fresh_month() -> void:
	if cur.get("y",0) != sim.year or cur.get("m",0) != sim.month:
		cur = {"y":sim.year,"m":sim.month,"sales":0,"guests":0,"sold":{},"gems":0}

func save() -> void:
	if path == "": return
	var cfg := ConfigFile.new()
	cfg.set_value("records","current",cur)
	cfg.set_value("records","months",months)
	cfg.set_value("records","scores",scores)
	cfg.set_value("records","reviews",reviews)
	cfg.save(path)

# ---------- 기록 남기기 ----------
func sale(id: String, amount: int) -> void:
	_fresh_month()
	cur.sales += amount
	cur.sold[id] = cur.sold.get(id,0) + 1

func guest_left(fast: bool, cu := {}) -> void:
	_fresh_month()
	cur.guests += 1
	_score(FAST if fast else SLOW, cu)

func guest_empty(cu := {}) -> void:
	_fresh_month()
	cur.guests += 1
	_score(EMPTY, cu)

func gems(amount: int) -> void:
	_fresh_month()
	cur.gems += amount

func _score(value: int, cu := {}) -> void:
	scores.append(value)
	while scores.size() > KEEP_SCORES: scores.pop_front()
	if cu.has("animal") and randf() < REVIEW_CHANCE:
		var item = cu.get("item")
		var item_name: String = item.name if item is Dictionary else "물건"
		var pool: Array = LINES[value]
		if item_name == "물건": pool = pool.filter(func(t): return not "{item}" in t)
		var line: String = pool[randi() % pool.size()]
		reviews.append({"a":cu.animal, "s":value, "t":line.replace("{item}", item_name), "y":sim.year, "m":sim.month})
		while reviews.size() > KEEP_REVIEWS: reviews.pop_front()

func close_month() -> void:
	if cur.is_empty(): return
	var month: Dictionary = cur.duplicate(true)
	month.best = _best(cur.sold)
	month.rating = rating()
	month.erase("sold")
	months.append(month)
	while months.size() > KEEP_MONTHS: months.pop_front()
	cur = {}
	_fresh_month()
	save()

func _best(sold: Dictionary) -> String:
	var best := ""
	for id in sold:
		if best == "" or sold[id] > sold[best]: best = id
	return best

## 0이면 아직 손님이 부족해서 매기지 않음
func rating() -> float:
	if scores.size() < 5: return 0.0
	var total := 0
	for s in scores: total += s
	return snappedf(float(total)/scores.size(), 0.1)

# ---------- 화면 ----------
func _clear() -> void:
	for child in body.get_children(): child.queue_free()

func _label(text: String, area: Rect2, px := 14, color := "") -> Label:
	var l: Label = sim._caption(body, text, area, px)
	l.add_theme_constant_override("outline_size",0)
	if color != "": l.add_theme_color_override("font_color", Color(color))
	return l

func _stars(value: float, area: Rect2, px: int) -> void:
	var row := HBoxContainer.new()
	row.position = area.position
	row.size = area.size
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(row)
	for i in 5:
		var star := Label.new()
		star.text = "★"
		star.add_theme_font_size_override("font_size", px)
		var fill := clampf(value - i, 0.0, 1.0)
		star.add_theme_color_override("font_color", Color("ffc21a") if fill >= 0.5 else Color("e3d3b6"))
		row.add_child(star)

func open_rating() -> void:
	_clear()
	title.text = "평점"
	var r := rating()
	_stars(r, Rect2(0,0,294,40), 30)
	_label("—" if r == 0.0 else "%.1f" % r, Rect2(0,38,294,34), 26)
	_label("최근 손님 %d명" % scores.size(), Rect2(0,70,294,20), 12, "89603b")
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(0,96)
	scroll.size = Vector2(294, body.size.y-96)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 284
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	if reviews.is_empty():
		var none: Label = sim._caption(list, "아직 리뷰가 없어요", Rect2(), 14)
		none.custom_minimum_size = Vector2(284,60)
	for i in range(reviews.size()-1, -1, -1):
		var rv: Dictionary = reviews[i]
		var card := Panel.new()
		card.custom_minimum_size = Vector2(284, 62)
		card.add_theme_stylebox_override("panel", sim._soft("fffaf0", "edc991", 10))
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		list.add_child(card)
		var face := TextureRect.new()
		var face_path := "res://art/regulars/%s.png" % rv.a
		if ResourceLoader.exists(face_path): face.texture = load(face_path)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.position = Vector2(6,6)
		face.size = Vector2(50,50)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(face)
		var who: Label = sim._caption(card, sim.regulars.NAMES.get(rv.a, "손님"), Rect2(62,4,90,22), 14)
		who.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var stars := Label.new()
		stars.text = "★".repeat(rv.s) + "☆".repeat(5-rv.s)
		stars.position = Vector2(140,4)
		stars.size = Vector2(80,22)
		stars.add_theme_font_size_override("font_size", 13)
		stars.add_theme_color_override("font_color", Color("ffb300"))
		stars.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		card.add_child(stars)
		var when: Label = sim._caption(card, "%d년 %d월" % [rv.y, rv.m], Rect2(212,4,64,22), 11)
		when.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		when.add_theme_constant_override("outline_size",0)
		when.add_theme_color_override("font_color", Color("a98a6a"))
		var said: Label = sim._caption(card, rv.t, Rect2(62,28,214,28), 13)
		said.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		said.add_theme_constant_override("outline_size",0)
		said.add_theme_color_override("font_color", Color("5b3a22"))
	show()
	move_to_front()

func open_records() -> void:
	_clear()
	title.text = "기록"
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	var scroll := ScrollContainer.new()
	scroll.size = body.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	list.custom_minimum_size.x = 284
	scroll.add_child(list)
	var all: Array = [cur.duplicate(true)]
	all[0].best = _best(cur.get("sold",{}))
	all[0].rating = rating()
	all[0].now = true
	for i in range(months.size()-1, -1, -1): all.append(months[i])
	for m in all:
		var card := Panel.new()
		card.custom_minimum_size = Vector2(284, 74)
		card.add_theme_stylebox_override("panel", sim._soft("fff6e2" if m.get("now",false) else "fffaf0", "edc991", 10))
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		list.add_child(card)
		var head: Label = sim._caption(card, "%d년 %d월%s" % [m.y, m.m, "  ·  영업 중" if m.get("now",false) else ""], Rect2(12,4,200,24), 14)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		sim._price_row(card, Rect2(150,4,124,24), m.sales, "coin", "", 13)
		var best: String = m.get("best","")
		var best_name: String = sim._item(best).name if best != "" else "—"
		var info: Label = sim._caption(card, "손님 %d명  ·  인기 %s" % [m.guests, best_name], Rect2(12,28,270,20), 12)
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		info.add_theme_constant_override("outline_size",0)
		info.add_theme_color_override("font_color", Color("89603b"))
		var rated: float = m.get("rating",0.0)
		var extra: Label = sim._caption(card, "평점 %s" % ("—" if rated == 0.0 else "%.1f" % rated), Rect2(12,48,120,20), 12)
		extra.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		extra.add_theme_constant_override("outline_size",0)
		extra.add_theme_color_override("font_color", Color("89603b"))
		sim._price_row(card, Rect2(150,48,124,20), m.gems, "diamond", "", 12)
	show()
	move_to_front()
