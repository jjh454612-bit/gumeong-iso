extends ColorRect
const UIArt = preload("res://shop3d/ui_art.gd")
const CornerText = preload("res://shop3d/corner_text.gd")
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
# 가격 조절 리뷰 (대표님 2026-12-21): +15% 넘으면 가끔 비싸요, -15% 이하면 착해요
const PRICEY := ["{item} 너무 비싸요", "가격이 좀 비싸요", "값이 좀 내려가면 좋겠어요"]
const CHEAP := ["{item} 값이 착해요!", "가격이 착해요", "싸게 잘 샀어요"]
# 테이블 쓰레기가 3개 이상 쌓였을 때 (대표님 2026-12-21)
const MESSY := ["자리가 지저분해요","테이블에 쓰레기가 있어요"]

var sim
var path := ""
var cur := {}
var months: Array = []
var scores: Array = []
var reviews: Array = []
var trash := {}   # 테이블 쓰레기: 가구 번호 → 종류
var board: Control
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
		trash = cfg.get_value("records","trash",{})
	_fresh_month()
	hide()
	theme = sim.mode_btn.theme
	color = sim.Storefront.DIM
	sim.center_overlay(self)
	mouse_filter = Control.MOUSE_FILTER_STOP

func _fresh_month() -> void:
	if cur.get("y",0) != sim.year or cur.get("m",0) != sim.month:
		cur = {"y":sim.year,"m":sim.month,"sales":0,"net":0,"guests":0,"sold":{},"gems":0,"order":0,"regulars":0}

func save() -> void:
	if path == "": return
	var cfg := ConfigFile.new()
	cfg.set_value("records","current",cur)
	cfg.set_value("records","months",months)
	cfg.set_value("records","scores",scores)
	cfg.set_value("records","reviews",reviews)
	var cleaner = sim.get_parent().delivery.stocker.cleaner
	if cleaner and cleaner.loaded: trash = cleaner.snapshot()
	cfg.set_value("records","trash",trash)
	cfg.save(path)

# ---------- 기록 남기기 ----------
func sale(id: String, amount: int, cost := 0) -> void:
	_fresh_month()
	cur.sales += amount
	if cur.has("net"): cur.net += amount-cost
	cur.sold[id] = cur.sold.get(id,0) + 1

## 카센터처럼 물건이 아닌 수입
func service(amount: int) -> void:
	_fresh_month()
	cur.sales += amount
	if cur.has("net"): cur.net += amount

func guest_left(fast: bool, cu := {}) -> void:
	_fresh_month()
	cur.guests += 1
	sim.goals.missions.guest()
	_score(FAST if fast else SLOW, cu)

func guest_pricey(cu := {}) -> void:
	_fresh_month()
	cur.guests += 1
	sim.goals.missions.guest()
	_score(SLOW, cu)

func guest_empty(cu := {}) -> void:
	_fresh_month()
	cur.guests += 1
	sim.goals.missions.guest()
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
		var pct: int = _price_pct(item)
		if pct > 15 and randf() < 0.5: pool = PRICEY
		elif pct <= -15 and value > EMPTY and randf() < 0.5: pool = CHEAP
		if sim.get_parent().delivery.stocker.cleaner.messy() and randf() < 0.4: pool = MESSY
		if item_name == "물건": pool = pool.filter(func(t): return not "{item}" in t)
		var line: String = pool[randi() % pool.size()]
		reviews.append({"a":cu.animal, "s":value, "t":line.replace("{item}", item_name), "y":sim.year, "m":sim.month})
		while reviews.size() > KEEP_REVIEWS: reviews.pop_front()

func close_month() -> void:
	if cur.is_empty(): return
	var month: Dictionary = cur.duplicate(true)
	month.top = top(cur.sold)
	month.order = month.get("order",0)
	month.regulars = month.get("regulars",0)
	month.wage = sim.staff.payroll()
	month.rating = rating()
	month.erase("sold")
	if month.has("net"): month.net -= sim.staff.payroll()   # 순이익: 판 값 - 원가 - 월급
	months.append(month)
	sim.goals.missions.add("month")
	while months.size() > KEEP_MONTHS: months.pop_front()
	cur = {}
	_fresh_month()
	save()

## 많이 팔린 물품 셋 [[이름표, 개수], …]
func top(sold: Dictionary) -> Array:
	var list: Array = sold.keys().map(func(id): return [id,sold[id]])
	list.sort_custom(func(a,b): return a[1] > b[1] or (a[1] == b[1] and str(a[0]) < str(b[0])))
	return list.slice(0,3)

## 발주에 쓴 돈 (돌려받으면 빼기)
func order(amount: int) -> void:
	if amount == 0: return
	_fresh_month()
	cur.order = cur.get("order",0) + amount

func regular() -> void:
	_fresh_month()
	cur.regulars = cur.get("regulars",0) + 1

## 0이면 아직 손님이 부족해서 매기지 않음
func rating() -> float:
	if scores.size() < 5: return 0.0
	var total := 0
	for s in scores: total += s
	return snappedf(float(total)/scores.size(), 0.1)

# ---------- 화면 ----------
## 창 판을 새로 만든다 (시안 2026-12-22: 발주창과 같은 틀). 다 채운 뒤 _finish()
func _sheet(name_text: String, inner: float) -> void:
	if board:
		board.hide()
		board.queue_free()
	board = Control.new()
	add_child(board)
	UIArt.place(board,sim.SH,inner)
	title = sim._sheet_header(board,name_text,hide)
	body = Control.new()
	body.position = Vector2(16,24)
	body.size = Vector2(352,inner)
	board.add_child(body)

func _finish() -> void:
	show()
	move_to_front()
	UIArt.dress(board,title)
	CornerText.center(board)

func _list(top: float) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(0,top)
	scroll.size = Vector2(352,body.size.y-top)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 352
	list.add_theme_constant_override("separation",4)
	scroll.add_child(list)
	return list

func _left(parent: Control, text: String, area: Rect2, px: int, color := "") -> Label:
	var l: Label = sim._catalog_caption(parent,text,area,px)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.add_theme_constant_override("outline_size",0)
	if color != "": l.add_theme_color_override("font_color",Color(color))
	return l

func open_rating() -> void:
	_sheet("평점",UIArt.ROW_STEP*5-4)
	var r := rating()
	# 맨 위: 평균 별점 한 줄
	var top := UIArt.list_row(body,0)
	_left(top,"평균 별점",Rect2(14,0,60,46),13,"8c7058")
	UIArt.rating(top,Vector2(80,12),23,25,r)
	_left(top,"—" if r == 0.0 else "%.1f" % r,Rect2(212,0,46,46),22)
	var tag := Panel.new()
	tag.position = Vector2(258,12)
	tag.size = Vector2(82,22)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.texture_filter = UIArt.FILTER
	tag.add_theme_stylebox_override("panel",UIArt.info_row())
	top.add_child(tag)
	sim._catalog_caption(tag,"최근 손님 %d명" % scores.size(),Rect2(0,0,82,22),11).add_theme_color_override("font_color",Color("8c7058"))
	var list := _list(UIArt.ROW_STEP)
	preload("res://shop3d/drag_scroll.gd").attach(list.get_parent(),null,UIArt.ROW_STEP)
	if reviews.is_empty():
		var empty := UIArt.list_row(list,0)
		empty.custom_minimum_size = Vector2(352,46)
		sim._catalog_caption(empty,"아직 리뷰가 없어요",Rect2(0,0,352,46),14)
	for i in range(reviews.size()-1, -1, -1):
		var rv: Dictionary = reviews[i]
		var row := UIArt.list_row(list,0)
		row.custom_minimum_size = Vector2(352,46)
		UIArt.picture(row,UIArt.CIRCLE,Rect2(8,5,36,36))
		var face_path := "res://art/regulars/%s.png" % rv.a
		if ResourceLoader.exists(face_path):
			var face := UIArt.picture(row,load(face_path),Rect2(10,6,32,32))
			face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var who := _left(row,sim.regulars.NAMES.get(rv.a,"손님"),Rect2(54,4,60,20),14)
		var w: float = who.get_theme_font("font").get_string_size(who.text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
		UIArt.rating(row,Vector2(roundf(54+w+7),7),13,14,rv.s)
		var when := _left(row,"%d년 %d월" % [rv.y,rv.m],Rect2(268,4,70,20),11,"8c7058")
		when.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		sim._speech(_left(row,rv.t,Rect2(54,24,284,18),13),15)
	_finish()

func _price_pct
(item) -> int:
	if not item is Dictionary: return 0
	return sim.price_pct.get(item.get("id",""),0)
