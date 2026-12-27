extends RefCounted
# 일일 미션 (대표님 2026-12-26): 실제 날짜로 하루 세 개. 하나는 늘 광고 보기, 둘은 바뀐다. 셋 다 끝내면 다이아 5.
# 창은 도전과제 창의 둘째 탭. 하던 만큼은 저장되고, 밤 12시가 지나면 새 미션이 나온다.
const UIArt = preload("res://shop3d/ui_art.gd")
const REWARD := 5
const DRINKS := ["drink","cupcoffee","slush_cup","bananamilk","warm_coffee"]
const FOOD := ["riceball","sandwich","lunchbox","cupramen","hotbar","frozen","ramen"]
const SIZE_BY_STAGE := [1.0,1.5,2.0,2.5]

var sim
var path := ""
var day := 0
var list := []       # [{"kind","title","goal","have","item"}]
var taken := false   # 다이아를 받았는지
var before := []     # 어제 나온 것은 오늘 빼고 뽑는다
var told := 0        # 끝냈다고 알린 것 (칸 번호를 비트로)
var dirty := false

func setup(game) -> void:
	sim = game
	path = str(sim.decor_path).replace(".cfg","_missions.cfg")
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		for key in ["day","list","taken","before","told"]: set(key,cfg.get_value("missions",key,get(key)))
	roll()

func save() -> void:
	if sim == null: return
	var cfg := ConfigFile.new()
	for key in ["day","list","taken","before","told"]: cfg.set_value("missions",key,get(key))
	if cfg.save(path) == OK: dirty = false

func complete(m: Dictionary) -> bool: return m.have >= m.goal
func finished() -> int: return list.filter(complete).size()
func claimable() -> bool: return not taken and not list.is_empty() and finished() == list.size()

## 날짜가 바뀌었으면 새로 뽑는다. 다 끝내고 안 받은 것은 넣어 주고 넘어간다
func roll() -> void:
	var today: int = sim.goals.daily.today()
	if day == today and not list.is_empty(): return
	if claimable(): claim()
	before = list.map(func(m): return m.kind)
	day = today
	taken = false
	told = 0
	var pool := choices().filter(func(m): return not m.kind in before)
	pool.shuffle()
	list = [{"kind":"ad","title":"광고 1개 보기","goal":1,"have":0,"item":""}]+pool.slice(0,2)
	save()

static func neat(n: float) -> int:
	var step := pow(10,maxi(0,str(int(n)).length()-1))/2.0
	return int(maxf(roundf(n/step),1.0)*step)

## 지금 가게에서 할 수 있는 것만. 손님 수와 매출 목표는 지난달을 보고 정해 가게가 커지면 같이 커진다
func choices() -> Array:
	var size: float = SIZE_BY_STAGE[clampi(sim.merchant.stage(),0,3)]
	var last: Dictionary = sim.records.months.back() if not sim.records.months.is_empty() else {}
	var out := []
	var add := func(kind: String, title: String, goal: int, item := ""):
		out.append({"kind":kind,"title":title % sim._comma(goal) if "%s" in title else title,"goal":goal,"have":0,"item":item})
	add.call("guests","손님 %s명 받기",clampi(neat(last.get("guests",0)*2.0),20,300))
	add.call("sales","매출 %s 올리기",maxi(5000,neat(last.get("sales",0)*2.0)))
	add.call("sell","물건 %s개 팔기",roundi(40*size))
	add.call("night","저녁 손님 %s명 받기",roundi(10*size))
	add.call("order","발주 %s번 하기",5)
	add.call("month","%s달 장사하기",3)
	add.call("receipt","영수증 보기",1)
	var open: Array = sim.ITEMS.filter(func(it): return sim.decor.unlocked(it.id) and sim._max_count(it.id) > 0)
	if not open.is_empty():
		var it: Dictionary = open.pick_random()
		add.call("item",it.name+" %s개 팔기",roundi(10*size),it.id)
	if open.any(func(it): return it.id in DRINKS): add.call("drink","음료 %s개 팔기",roundi(10*size))
	if open.any(func(it): return it.id in FOOD): add.call("food","먹을거리 %s개 팔기",roundi(10*size))
	if sim.installed("snack_table"): add.call("trash","쓰레기 %s개 치우기",5)
	if sim.furniture.any(func(f): return sim.Corner.GOODS.has(f.kind) and not f.employee.is_empty()): add.call("corner","코너 물건 %s개 팔기",roundi(10*size))
	if not sim.goals.done.is_empty():
		add.call("gems","손님에게 다이아 %s개 받기",3)
		add.call("merchant","장사꾼 만나기",1)
		add.call("home","집에 다녀오기",1)
	return out

func add(kind: String, amount := 1, item := "") -> void:
	if sim == null or amount <= 0: return
	for i in list.size():
		var m: Dictionary = list[i]
		if m.kind != kind or m.item != item or complete(m): continue
		m.have = mini(m.goal,m.have+amount)
		dirty = true
		if not complete(m) or told & (1 << i): continue
		told |= 1 << i
		sim.notice.tell("%s 미션을 끝냈습니다" % m.title,func(card,area): sim._art(card,"menu_goal",area))
		save()
		if sim.goals.alert: sim.goals.refresh_alert()

func sold(it: Dictionary, price: int) -> void:
	add("sell")
	add("sales",price)
	add("item",1,it.id)
	if it.has("corner_price"): add("corner")
	elif it.id in DRINKS: add("drink")
	elif it.id in FOOD: add("food")

func guest() -> void:
	if sim == null: return
	add("guests")
	if sim.hour() >= 19.0: add("night")

func claim() -> void:
	if not claimable(): return
	taken = true
	sim.decor.gems += REWARD
	sim.records.gems(REWARD)
	sim.decor._refresh_gem_label()
	ShopAudio.play("gem")
	sim.decor.save()
	save()

# ---------- 창: 미션 세 줄과 맨 아래 보상 한 줄 ----------
func draw(body: Control, reopen: Callable) -> void:
	for i in list.size():
		var m: Dictionary = list[i]
		var row := UIArt.list_row(body,UIArt.ROW_STEP*i)
		_line(row,m.title,float(m.have)/m.goal)
		if m.kind == "ad" and not complete(m):
			var b := _button(row,"Ad")
			UIArt.button(b)
			UIArt.orange_text(sim._catalog_caption(b,"▶ 보기",Rect2(Vector2.ZERO,b.size),14))
			b.accessibility_name = "광고 보기"
			b.pressed.connect(func():
				add("ad")   # 진짜 광고를 붙이면 다 본 뒤에 부른다
				reopen.call())
		else: _count(row,"완료" if complete(m) else "%s / %s" % [sim._comma(m.have),sim._comma(m.goal)])
	var foot := UIArt.list_row(body,UIArt.ROW_STEP*3)
	_line(foot,"미션 모두 끝내기",float(finished())/maxi(1,list.size()))
	if taken:
		_count(foot,"받음")
		return
	var get := _button(foot,"Claim")
	get.disabled = not claimable()
	UIArt.button(get,get.disabled)
	var price: HBoxContainer = sim._price_row(get,Rect2(Vector2.ZERO,get.size),REWARD,"diamond","",15)
	sim._catalog_price(price,18)
	if not get.disabled: UIArt.orange_text(price.get_node("Amount"))
	get.accessibility_name = "미션 보상 다이아 %d%s" % [REWARD,"" if claimable() else " (아직)"]
	get.pressed.connect(func():
		claim()
		reopen.call())

func _line(row: Control, text: String, part: float) -> void:
	var title: Label = sim._catalog_caption(row,text,Rect2(14,5,218,20),15)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	sim.staff.view.meter(row,Rect2(14,28,218,10),part,"5dbfa6")

func _count(row: Control, text: String) -> void:
	var l: Label = sim._catalog_caption(row,text,Rect2(240,0,102,46),13)
	l.add_theme_constant_override("outline_size",0)
	l.add_theme_color_override("font_color",Color("8c7058"))

func _button(row: Control, id: String) -> Button:
	var b := Button.new()
	b.name = id
	b.position = Vector2(244,7)
	b.size = Vector2(94,32)
	row.add_child(b)
	return b
