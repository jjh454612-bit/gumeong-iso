extends ColorRect
const UIArt = preload("res://shop3d/ui_art.gd")
# 도전과제 (대표님 2026-12-24)
# 지금 가게에서 할 일을 한 번에 세 개씩 보여 준다. 끝내고 "받기"를 누르면 다음 것이 새로 뜬다.
# 다음 가게로 업그레이드하는 일로 이어진다. 보상은 살림에 조금 보태는 만큼만.

const SHOWN := 3
const TABS := 42.0   # 탭 줄 36 + 사이 6
const STEP := 66.0   # 한 줄 62 + 사이 4
## [아이디, 제목, 종류, 목표, 보상, 통화, 대상]. 가게 단계마다 한 묶음
const LIST := [
	[   # 구멍가게
		["shelf","진열대 놓기","put",1,1,"diamond","shelf"],
		["candy5","사탕 5개 팔기","sell",5,500,"coin","candy"],
		["lab1","물품 하나 연구하기","research",1,1000,"coin",""],
		["shelf2","진열대 2개 놓기","put",2,1,"diamond","shelf"],
		["candy","사탕 20개 팔기","sell",20,1000,"coin","candy"],
		["kinds3","물품 3가지 팔아 보기","kinds",3,1,"diamond",""],
		["member1","첫 단골 만들기","members",1,1,"diamond",""],
		["month5k","한 달에 5,000 팔기","month",5000,2000,"coin",""],
		["nest1","집 가구 하나 놓기","nest",1,1000,"coin",""],
		["arcade","옛날 오락기 놓기","put",1,1500,"coin","arcade"],
		["star1","가구 하나 1강 만들기","star",1,2500,"coin",""],
		["note","노트 열기","unlock",1,1000,"coin","note"],
		["drink","음료수 열기","unlock",1,1500,"coin","drink"],
		["staff1","알바 1명 고용하기","staff",1,3000,"coin",""],
		["member3","단골 3명 모으기","members",3,2,"diamond",""],
		["fridge","냉장고 놓기","put",1,3,"diamond","fridge"],
		["icecream","아이스크림 열기","unlock",1,3,"diamond","icecream"],
		["freezer","냉동고 놓기","put",1,3,"diamond","freezer"],
		["nest5","집 가구 5개 놓기","nest",5,2,"diamond",""],
		["month20k","한 달에 20,000 팔기","month",20000,3,"diamond",""],
		["member5","단골 5명 모으기","members",5,4,"diamond",""],
		["cvs","편의점으로 업그레이드하기","stage",1,10,"diamond",""],   # 연구권·가구·공사권을 하나로 합침 (대표님 2026-12-26)
	],[   # 편의점
		["coffee","커피 머신 놓기","put",1,10000,"coin","coffee_counter"],
		["riceball","삼각김밥 열기","unlock",1,10000,"coin","riceball"],
		["staff2","알바 2명 고용하기","staff",2,15000,"coin",""],
		["goods3","편의점 신상품 3개 연구하기","goods",3,2,"diamond",""],
		["ball","축구공 열기","unlock",1,1,"diamond","soccerball"],
		["micro","전자레인지 놓기","put",1,10000,"coin","microwave_counter"],
		["claw","인형뽑기 놓기","put",1,10000,"coin","claw_machine"],
		["star3","가구 하나 3강 만들기","star",3,20000,"coin",""],
		["nest10","집 가구 10개 놓기","nest",10,3,"diamond",""],
		["member15","단골 15명 모으기","members",15,2,"diamond",""],
		["charm100","매력도 100 만들기","charm",100,20000,"coin",""],
		["goods8","편의점 신상품 8개 연구하기","goods",8,3,"diamond",""],
		["month100k","한 달에 100,000 팔기","month",100000,50000,"coin",""],
		["mart","중형마트로 업그레이드하기","stage",2,5,"diamond",""],
	],[   # 중형마트
		["meat","정육 코너 놓기","put",1,15000,"coin","corner_meat"],
		["produce","채소과일 코너 놓기","put",1,15000,"coin","corner_produce"],
		["corner2","코너 알바 2명 뽑기","corner",2,3,"diamond",""],
		["staff3","알바 3명 고용하기","staff",3,20000,"coin",""],
		["star5","가구 하나 5강 만들기","star",5,150000,"coin",""],
		["charm200","매력도 200 만들기","charm",200,30000,"coin",""],
		["member25","단골 25명 모으기","members",25,3,"diamond",""],
		["month350k","한 달에 350,000 팔기","month",350000,50000,"coin",""],
		["home1","오피스텔로 이사하기","home",1,5,"diamond",""],
		["big","대형마트로 업그레이드하기","stage",3,8,"diamond",""],
	],[   # 대형마트
		["fish","수산 코너 놓기","put",1,100000,"coin","corner_fish"],
		["bakery","베이커리 코너 놓기","put",1,100000,"coin","corner_bakery"],
		["floor2","2층 올리기","floors",2,5,"diamond",""],
		["corners8","코너 여덟 가지 모두 놓기","corners",8,400000,"coin",""],
		["member50","단골 50명 모으기","members",50,5,"diamond",""],
		["home2","투룸으로 이사하기","home",2,8,"diamond",""],
		["month700k","한 달에 700,000 팔기","month",700000,300000,"coin",""],
		["floor3","3층 올리기","floors",3,8,"diamond",""],
		["dept1","백화점 짓기","dept",1,10,"diamond",""],
	],[   # 백화점 (2호점이라 대형마트 것과 함께 보인다)
		["shop1","백화점 매장 하나 들이기","shops",1,100000,"coin",""],
		["shop3","백화점 매장 3곳 들이기","shops",3,5,"diamond",""],
		["dept2","백화점 2층 올리기","dept",2,8,"diamond",""],
		["lux1","최고급 매장 들이기","lux",1,300000,"coin",""],
		["shop10","백화점 매장 10곳 들이기","shops",10,10,"diamond",""],
		["book","서점 들이기","brand",1,200000,"coin","bookstore"],
		["kids","키즈카페 들이기","brand",1,200000,"coin","kidscafe"],
		["home3","24평으로 이사하기","home",3,15,"diamond",""],
		["dept4","백화점 4층 올리기","dept",4,15,"diamond",""],
		["shop20","백화점 매장 20곳 들이기","shops",20,700000,"coin",""],
		["lux5","최고급 매장 5곳 들이기","lux",5,20,"diamond",""],
		["cinema","영화관 짓기","dept",6,30,"diamond",""],
		["home6","펜트하우스로 이사하기","home",6,50,"diamond",""],
		["shop35","백화점 매장 35곳 들이기","shops",35,1500000,"coin",""],
	]]

var sim
var path := ""
var done := {}       # 보상까지 받은 도전과제
var told := {}       # 끝냈다고 알려 준 것
var opened := false  # 창을 한 번이라도 열어 봤는지
var board: Control
var body: Control
var alert: TextureRect
var daily := preload("res://shop3d/daily.gd").new()   # 일일보상 내용. 창은 daily_window.gd
var missions := preload("res://shop3d/missions.gd").new()   # 일일 미션: 이 창의 둘째 탭
var tab := 0
var tabs := []
var tab_dots := []

func setup(game) -> void:
	sim = game
	path = str(sim.decor_path).replace(".cfg","_quests.cfg")
	daily.setup(sim)
	missions.setup.call_deferred(sim)
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK and cfg.has_section_key("goals","done"):
		done = cfg.get_value("goals","done")
		told = cfg.get_value("goals","told",{})
		opened = cfg.get_value("goals","opened",false)
	else:   # 하던 가게면 지나온 가게의 것은 끝낸 것으로
		for i in mini(sim.merchant.stage(),LIST.size()): for q in LIST[i]: done[q[0]] = true
	hide()
	theme = sim.mode_btn.theme
	color = sim.Storefront.DIM
	sim.center_overlay(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	board = Control.new()
	add_child(board)
	# 다른 창과 같은 틀 (2026-12-22): 탭 한 줄과 세 개가 딱 맞게
	UIArt.place(board,sim.SH,TABS+196)
	var heading: Label = sim._sheet_header(board,"도전과제",hide)
	body = Control.new()
	body.position = Vector2(16,24+TABS)
	body.size = Vector2(352,196)
	board.add_child(body)
	_tabs()
	UIArt.dress(board,heading)

func save() -> void:
	if path == "": return
	var cfg := ConfigFile.new()
	cfg.set_value("goals","done",done)
	cfg.set_value("goals","told",told)
	cfg.set_value("goals","opened",opened)
	cfg.save(path)

func _books(): return sim.get_parent().town.books

func progress(q: Array) -> int:
	var d = sim.decor
	var m = sim.merchant
	match q[2]:
		"put": return sim.furniture.filter(func(f): return sim.Upgrade.line(f.kind) == q[6] or f.kind == q[6]).size()
		"unlock": return 1 if d.unlocked(q[6]) else 0
		"sell": return sim.units_sold.get(q[6],0)
		"kinds": return sim.units_sold.values().filter(func(n): return n > 0).size()
		"research": return d.owned.keys().filter(func(id): return id in d.PRICES or id in d.RESEARCH_COST or id in d.CVS_GOODS).size()
		"goods": return d.owned.keys().filter(func(id): return id in d.CVS_GOODS).size()
		"members": return sim.members.size()
		"charm": return sim.staff.attraction()
		"staff": return sim.staff.workers.size()
		"corner": return sim.staff.all_workers().size()-sim.staff.workers.size()
		"star": return sim.furniture.reduce(func(best,f): return maxi(best,f.get("stars",0)),0)
		"stage": return q[3] if m.stage() >= q[3] else 0
		"floors": return m.floors
		"nest":
			var town = sim.get_parent().town
			return town.home.items.size() if town.at_home() else town.state.rooms.get(str(int(town.state.home)),[]).size()
		"home": return int(sim.get_parent().town.state.home)
		"dept": return int(_books().data.floors)
		"shops": return _books().data.owned.size()
		"lux": return _books().data.owned.filter(func(id): return _books().Brands.grade(id) == 2).size()
		"brand": return 1 if q[6] in _books().data.owned else 0
		"corners": return sim.CORNERS.keys().filter(sim.installed).size()
		"month":
			var best: int = sim.records.cur.get("sales",0)
			for one in sim.records.months: best = maxi(best,one.get("sales",0))
			return best
	return 0

func ready_to_claim(q: Array) -> bool: return progress(q) >= q[3]

## 지나온 가게의 못 끝낸 것과 다음 가게 것은 뺀다.
func _eligible() -> Array:
	var out := []
	var stage: int = mini(sim.merchant.stage(),3)
	for i in stage+(2 if _books().built() else 1):
		for q in LIST[i]:
			if done.has(q[0]) or (i < stage and not ready_to_claim(q)): continue
			out.append(q)
	return out

## 알림에서 누른 보상과 지금 받을 수 있는 보상을 먼저 보여 준다.
func active(focus := "") -> Array:
	var ready := []
	var rest := []
	for q in _eligible():
		if not ready_to_claim(q): rest.append(q)
		elif q[0] == focus: ready.push_front(q)
		else: ready.append(q)
	return (ready+rest).slice(0,SHOWN)

func claimable() -> bool: return _eligible().any(ready_to_claim)

## 메뉴의 빨간 점. 새로 끝낸 것은 한 번 알려 준다 (simulation이 가끔 부름)
func refresh_alert() -> void:
	var fresh := false
	var available := false
	for q in _eligible():
		if not ready_to_claim(q): continue
		available = true
		if told.has(q[0]): continue
		told[q[0]] = true
		fresh = true
		sim.notice.achieved(q[1],q[0])
	if fresh: save()
	if missions.sim: missions.roll()
	if alert: alert.visible = available or missions.claimable()
	if visible: _mark_tabs()
	# 게임을 켠 날 처음 한 번은 받을 보상을 먼저 보여 준다. 갓 시작한 가게는 첫 도전과제를 끝낸 뒤부터
	if daily.ready() and not sim.away.waiting() and not daily.popped and not done.is_empty() and _quiet():
		daily.popped = true
		sim.daily_window.open()

func _quiet() -> bool:
	var shop = sim.get_parent()
	var tips = shop.tutorial
	return sim.notice.showing == null and sim.notice.waiting.is_empty() and tips.only.is_empty() and sim.mode == "" and not sim.drop_open and tips._open_now() == "" and tips.showing == "" and (sim.merchant.expanded or sim.decor.guide.done.has("lab")) \
		and not shop.layout.upgrade.visible and not shop.layout.upgrade.other_window_open() and not sim.investor.panel.visible and not sim.records.visible and shop.town.view == null and not shop.town.at_home() and not shop.town.busy()

func claim(id: String) -> void:
	for q in _eligible():
		if q[0] != id or not ready_to_claim(q): continue
		done[id] = true
		told[id] = true
		if q[5] == "diamond":
			sim.decor.gems += q[4]
			sim.records.gems(q[4])
			sim.decor._refresh_gem_label()
			ShopAudio.play("gem")
		else:
			sim.money += q[4]
			sim._refresh_money_label()
			ShopAudio.play("coin")
		sim.decor.save()
		save()
		open()
		refresh_alert()
		return

# ---------- 창 ----------
func _tabs() -> void:
	var strip := Panel.new()
	strip.position = Vector2(16,24)
	strip.size = Vector2(352,36)
	strip.texture_filter = UIArt.FILTER
	strip.add_theme_stylebox_override("panel",UIArt.info_row())
	board.add_child(strip)
	for i in 2:
		var b: Button = sim.decor.action_button(strip,Rect2(4+174*i,3,170,30),["도전과제","일일 미션"][i])
		b.name = "Tab%d" % i
		UIArt.segment(b,i == 0)
		UIArt.CornerText.caption(b)
		b.pressed.connect(open.bind(i))
		tabs.append(b)
		var dot: TextureRect = sim._art(b,"09_alert",Rect2(158,1,10,10))
		dot.hide()
		tab_dots.append(dot)

func _mark_tabs() -> void:
	if tab_dots.is_empty(): return
	tab_dots[0].visible = claimable()
	tab_dots[1].visible = missions.claimable()

## which: 0 도전과제, 1 일일 미션
func open(which := 0, focus := "") -> void:
	tab = which
	if not opened:
		opened = true
		save()
	for i in tabs.size():
		UIArt.segment(tabs[i],i == tab)
		tabs[i].get_node("Caption").add_theme_color_override("font_color",tabs[i].get_theme_color("font_color"))
	_mark_tabs()
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	if tab == 1:
		missions.roll()
		missions.draw(body,open.bind(1))
		show()
		move_to_front()
		UIArt.CornerText.center(body)
		return
	var list := active(focus)
	if list.is_empty():
		for i in 2: sim._catalog_caption(body,["도전과제를 모두 끝냈어요!","새 도전과제를 기다려 주세요"][i],Rect2(0,body.size.y/2-24+24*i,352,24),15)
	for i in list.size():
		var q: Array = list[i]
		var have := mini(progress(q), q[3])
		var whole: int = q[3]
		if q[2] == "stage":   # 했거나 안 했거나
			have = 1 if have >= whole else 0
			whole = 1
		var ready: bool = have >= whole
		var card := UIArt.list_row(body,i*STEP)
		card.size.y = STEP-4
		var title: Label = sim._catalog_caption(card, q[1], Rect2(14,6,218,20), 15)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		sim.staff.view.meter(card,Rect2(14,29,218,10),float(have)/whole,"5dbfa6")
		var count: Label = sim._catalog_caption(card, "%s / %s" % [sim._comma(have), sim._comma(whole)], Rect2(14,41,218,16), 12)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		count.add_theme_constant_override("outline_size",0)
		count.add_theme_color_override("font_color", Color("8c7058"))
		var get := Button.new()
		get.name = q[0]
		get.position = Vector2(244,15)
		get.size = Vector2(94,32)   # 200,000까지 들어가게
		get.disabled = not ready
		UIArt.button(get,not ready)
		card.add_child(get)
		get.pressed.connect(claim.bind(q[0]))
		var reward: HBoxContainer = sim._price_row(get, Rect2(Vector2.ZERO,get.size), q[4], q[5], "", 15)
		sim._catalog_price(reward, 18)
		if ready: UIArt.orange_text(reward.get_node("Amount"))
		get.accessibility_name = "%s 보상 %s %d%s" % [q[1], "다이아" if q[5] == "diamond" else "동전", q[4], "" if ready else " (아직)"]
	show()
	move_to_front()
	UIArt.CornerText.center(body)
