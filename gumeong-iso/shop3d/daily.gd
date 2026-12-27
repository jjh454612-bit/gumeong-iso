extends RefCounted
# 일일보상 (대표님 2026-12-24): 실제 날짜로 하루 한 번. 빠진 날이 있어도 처음으로 돌아가지 않고 이어진다.
# 1~6일은 다이아, 7일은 집 가구. 가구는 집 보관함으로 들어간다. 광고를 건너뛰는 보상은 두지 않는다 (광고는 수입, 대표님)
const UIArt = preload("res://shop3d/ui_art.gd")
const Goods = preload("res://shop3d/home/goods.gd")
const GEMS := [2,3,3,4,5,8]
const WEEK := 7
## 7일째 가구 순서. 한정 가구(goods.gd의 gift)가 있으면 그것부터 주고, 다 주면 이 순서로
const FURNITURE := ["bed_single","sofa2","tv","bed_double","sofa_corner","fireplace","bed_navy","sofa_navy","bed_king","aquarium"]

var sim
var path := ""
var count := 0     # 지금까지 받은 날 수
var last := 0      # 마지막으로 받은 날짜 번호
var given := []    # 받은 가구
var popped := false
var today_override := 0   # 시험용

func setup(game) -> void:
	sim = game
	path = str(sim.decor_path).replace(".cfg","_daily.cfg")
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK: return
	count = cfg.get_value("daily","count",0)
	last = cfg.get_value("daily","last",0)
	given = cfg.get_value("daily","given",[])

func save() -> bool:
	var cfg := ConfigFile.new()
	for key in ["count","last","given"]: cfg.set_value("daily",key,get(key))
	return cfg.save(path) == OK

func today() -> int:
	if today_override: return today_override
	var d := Time.get_date_dict_from_system()
	return int(Time.get_unix_time_from_datetime_dict({"year":d.year,"month":d.month,"day":d.day,"hour":0,"minute":0,"second":0})/86400)

func ready() -> bool: return sim != null and today() > last

## 창에 보여 줄 주. 7일째를 받은 날에는 다 받은 모습을 그대로 둔다
func week() -> int:
	return (count-1)/WEEK if count > 0 and count%WEEK == 0 and not ready() else count/WEEK

func got() -> int: return count-week()*WEEK

func next_gift(w: int) -> String:
	if w < count/WEEK and not given.is_empty(): return given.back()
	var list: Array = Goods.GOODS.keys().filter(func(id): return Goods.GOODS[id].get("gift",false) and not Goods.GOODS[id].has("from"))+FURNITURE
	for id in list: if not id in given: return id
	return list[w%list.size()]

func claim() -> void:
	if not ready(): return
	var day := count%WEEK
	var w := count/WEEK
	var before := [count,last,given.duplicate()]
	var gift := next_gift(w)
	count += 1
	last = today()
	if day == WEEK-1: given.append(gift)
	if not save():
		count = before[0]; last = before[1]; given = before[2]
		sim._hint("저장할 수 없어 보상을 받지 못했어요")
		return
	if day < WEEK-1:
		sim.decor.gems += GEMS[day]
		sim.records.gems(GEMS[day])
		sim.decor._refresh_gem_label()
		ShopAudio.play("gem")
	else:
		var town = sim.get_parent().town
		town.state.box.append(gift)
		town.state.gifts[gift] = town.state.gifts.get(gift,0)+1
		ShopAudio.play("gem")
	sim.decor.save()

# ---------- 창: 왼쪽에 여섯 날, 오른쪽에 7일째 ----------
func draw(body: Control, reopen: Callable) -> void:
	var w := week()
	var done := got()
	var open_day := done if ready() else -1
	for i in WEEK-1:
		var card := _day_card(body,Rect2((i%3)*76,(i/3)*99,72,95),i,done,open_day,reopen)
		UIArt.picture(card,preload("res://art/blender_ui/diamond.png"),Rect2(21,24,30,30))
		if i < done: continue
		if i != open_day: _word(card,str(GEMS[i]),Rect2(0,60,72,22),16)
	var big := _day_card(body,Rect2(228,0,124,194),WEEK-1,done,open_day,reopen)
	var id := next_gift(w)
	UIArt.fitted(big,"home:"+id,sim.decor.preview_texture("home:"+id),Rect2(16,34,92,70))
	_word(big,Goods.GOODS[id].name,Rect2(0,112,124,20),14)

func _word(parent: Control, text: String, area: Rect2, px: int) -> Label:
	var l: Label = sim._catalog_caption(parent,text,area,px)
	l.add_theme_constant_override("outline_size",0)
	l.add_theme_color_override("font_color",Color("6b4a33"))
	return l

func _day_card(body: Control, area: Rect2, i: int, done: int, open_day: int, reopen: Callable) -> Panel:
	var card := UIArt.list_row(body,0)
	card.position = area.position
	card.size = area.size
	_word(card,"%d일" % (i+1),Rect2(0,4,area.size.x,18),12)
	var foot := Rect2(6,area.size.y-35,area.size.x-12,28)
	if i < done:
		card.modulate = Color(1,1,1,0.55)
		_word(card,"받음",foot,13)
	elif i == open_day:
		var b := Button.new()
		b.name = "Daily"
		b.position = foot.position
		b.size = foot.size
		UIArt.button(b)
		card.add_child(b)
		if i < WEEK-1:
			var row: HBoxContainer = sim._price_row(b,Rect2(0,0,foot.size.x,24),GEMS[i],"diamond","",14)
			sim._catalog_price(row,16)
			UIArt.orange_text(row.get_node("Amount"))
			b.accessibility_name = "%d일 보상 받기 다이아 %d" % [i+1,GEMS[i]]
		else:
			UIArt.orange_text(sim._catalog_caption(b,"받기",Rect2(0,0,foot.size.x,24),14))
			b.accessibility_name = "7일 보상 받기"
		b.pressed.connect(func():
			claim()
			reopen.call())
	return card
