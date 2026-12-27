extends ColorRect

const UIArt = preload("res://shop3d/ui_art.gd")
const INNER := 234.0
const INK := "4a3426"
const CornerText = preload("res://shop3d/corner_text.gd")
const MUTED := "8c7058"
const GREEN := "2f8a74"
const RED := "c94f45"
# 부문마다 그림. 설명 글은 넣지 않는다 (대표님 2026-12-24)
const CARDS := {"매출":"coin","물건":"ramen","손님":"menu_guest"}
var sim
var contest
var page: Control
var selected := ""
var checks := {}
var buttons := {}
var submit: Button
var note: Label

func setup(game) -> void:
	sim = game
	contest = sim.contest
	hide()
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = sim.mode_btn.theme
	color = sim.Storefront.DIM
	sim.center_overlay(self)

func label(parent: Control, title: String, area: Rect2, px := 14, ink := INK) -> Label:
	var l: Label = sim._catalog_caption(parent,title,area,px)
	l.add_theme_constant_override("outline_size",0)
	l.add_theme_color_override("font_color",Color(ink))
	return l

func price(parent: Control, area: Rect2, amount: int, diamond: bool, px := 14):
	var row = sim._price_row(parent,area,amount,"diamond" if diamond else "coin","",px)
	sim._catalog_price(row,16)
	row.accessibility_name = currency(amount,diamond)
	return row

func currency(amount: int, diamond: bool) -> String:
	return ("다이아 " if diamond else "동전 ")+sim._comma(amount)

func button(area: Rect2, title: String, art: String, action: Callable, px := 16) -> Button:
	var b := Button.new()
	b.position = area.position
	b.size = area.size
	b.text = title
	b.add_theme_font_size_override("font_size",px)
	match art:
		"gold":
			UIArt.button(b)
			UIArt.orange_text(b)
		"mint": UIArt.segment(b,true)
		_: UIArt.segment(b,art != "off")
	page.add_child(b)
	b.pressed.connect(action)
	return b

func clear(parent: Control) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

## 대회 상태에 맞는 종이: 신청서, 종목 발표, 결과
func show_form() -> void:
	get_tree().paused = true
	show()
	move_to_front()
	if page:
		remove_child(page)
		page.queue_free()
	page = Control.new()
	add_child(page)
	UIArt.place(page,sim.SH,INNER)
	var phase: String = contest.data.phase
	var heading := label(page,{"apply":"대회 참가 신청","result":"대회 결과"}.get(phase,"이번 대회 종목"),Rect2(17,1,200,56),18)
	match phase:
		"apply": application()
		"result": results()
		_: letter()
	UIArt.dress(page,heading)
	CornerText.center(page)

func picture(id: String) -> Texture2D:
	return load(sim._icon_path(id))   # 슬러시·잡지는 기계 그림으로

func left(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return l

func application() -> void:
	selected = ""
	checks.clear()
	buttons.clear()
	left(label(page,contest.title(),Rect2(18,24,170,24),14,GREEN))
	note = label(page,"",Rect2(196,24,170,24),12,MUTED)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	note.set_meta("live_text",true)
	for i in contest.DIVISIONS.size():
		var id: String = contest.DIVISIONS[i]
		var b := Button.new()
		b.position = Vector2(16,51+i*50)
		b.size = Vector2(352,46)
		b.toggle_mode = true
		b.texture_filter = UIArt.FILTER
		var picked := UIArt.card_box()
		picked.tint = Color(0.84,0.96,0.86)
		for state in ["normal","hover","focus","disabled"]: b.add_theme_stylebox_override(state,UIArt.card_box())
		for state in ["pressed","hover_pressed"]: b.add_theme_stylebox_override(state,picked)
		page.add_child(b)
		UIArt.badge(b,"contest:"+id,picture(CARDS[id]))
		left(label(b,id+" 부문",Rect2(UIArt.NAME_X,0,190,46),16))
		checks[id] = label(b,"○",Rect2(312,0,28,46),17,MUTED)
		b.accessibility_name = id+" 부문"
		b.toggled.connect(toggle_event.bind(id))
		buttons[id] = b
	label(page,"참가비",Rect2(18,202,60,22),12,MUTED)
	price(page,Rect2(78,202,84,22),contest.fee(),false)
	label(page,"1등 상금",Rect2(204,202,60,22),12,MUTED)
	price(page,Rect2(264,202,92,22),contest.prize(1),false)
	CornerText.caption(button(Rect2(28,227,162,31),"취소","plain",close))
	submit = button(Rect2(194,227,162,31),"참가","gold",enter)
	CornerText.caption(submit)
	sim.notice.explain(submit,func():
		if sim.money < contest.fee(): return "돈이 부족해요"
		return "부문을 골라 주세요" if selected == "" else "","coin" if sim.money < contest.fee() else "menu_goal")
	update_total()

# 대회는 한 해에 한 부문만 (대표님): 하나를 고르면 다른 건 풀림
func toggle_event(on: bool, id: String) -> void:
	selected = id if on else ""
	for other in checks:
		if other != id: buttons[other].set_pressed_no_signal(false)
		checks[other].text = "●" if other == selected else "○"
	update_total()

func update_total() -> void:
	var enough: bool = sim.money >= contest.fee()
	note.text = sim._comma(contest.shops())+"곳 참가" if enough else "참가비가 부족해요"
	note.add_theme_color_override("font_color",Color(MUTED if enough else RED))
	submit.disabled = selected == "" or not enough
	UIArt.dim(submit)
	if submit.has_node("Caption"):   # 글씨 색이 바뀌면 다시 맞춤
		var c: Label = submit.get_node("Caption")
		var ink: Color = submit.get_theme_color("font_disabled_color" if submit.disabled else "font_color")
		if c.get_meta("ink_color",Color.TRANSPARENT) != ink:
			c.set_meta("ink_color",ink)
			c.set_meta("ink_outline",submit.get_theme_constant("outline_size"))
			CornerText.center(submit,[c])

func enter() -> void:
	if selected != "" and contest.enter(sim,selected): dismiss()

func close() -> void:
	match contest.data.phase:
		"apply": contest.enter(sim,"")
		"mail":
			contest.data.phase = "registered"
			sim._save_stock()
		"result":
			contest.data.phase = "closed"
			sim._save_stock()
	dismiss()

func dismiss() -> void:
	hide()
	get_tree().paused = false

## 기록 한 칸: 돈이면 동전 그림과 숫자, 아니면 단위를 붙인 글씨
func record(area: Rect2, amount: int, px := 14, ink := INK) -> void:
	if contest.cash(): price(page,area,amount,false,px)
	else: label(page,sim._comma(amount)+contest.unit(),area,px,ink)

func row(y: float, tall: float) -> Control:
	var r := UIArt.list_row(page,y)
	r.position.x = 16
	r.size = Vector2(352,tall)
	return r

func event_picture() -> String:
	var id: String = contest.data.event
	if id.begins_with("i:"): return id.substr(2)
	return CARDS[contest.data.division]

func prizes(y: float) -> void:
	for i in 3:
		var x := 16+119*i
		label(page,"%d등 상금"%(i+1),Rect2(x,y,114,15),11,MUTED)
		price(page,Rect2(x,y+15,114,20),contest.prize(i+1),false,13)

## 갈매기가 가져온 발표 편지. 참가 중에 우편함을 누르면 지금 기록도 볼 수 있다
func letter() -> void:
	label(page,"%s  ·  %s 부문  ·  %s곳 참가"%[contest.title(),contest.data.division,sim._comma(contest.shops())],Rect2(16,24,352,24),12,MUTED)
	row(51,82)
	UIArt.picture(page,UIArt.CIRCLE,Rect2(34,62,60,60))
	UIArt.fitted(page,"contest_big:"+event_picture(),picture(event_picture()),Rect2(42,70,44,44))
	label(page,contest.name_of(),Rect2(104,51,252,82),21,GREEN)
	row(137,46)
	if sim.month < 9:
		label(page,"대회 기간",Rect2(28,137,160,46),14)
		label(page,"9월 ~ 12월",Rect2(196,137,160,46),16,GREEN)
	else:
		label(page,"지금까지 기록",Rect2(28,137,160,46),14)
		record(Rect2(196,137,160,46),contest.score(),16,GREEN)
	prizes(188)
	CornerText.caption(button(Rect2(111,227,162,31),"확인","gold",close))

## 건너뛴 등수 자리: 위아래 줄 사이에 세로 점 세 개 (대표님 2026-12-24)
const GAP := 15
func gap(y: float) -> void:
	for x in [48,151,300]:
		for i in 3: label(page,"●",Rect2(x-5,y+i*5,10,5),3,MUTED)

func results() -> void:
	label(page,contest.name_of(),Rect2(16,24,352,30),17,GREEN)
	row(57,126)
	label(page,"순위",Rect2(28,60,41,17),11,MUTED)
	label(page,"가게",Rect2(76,60,150,17),11,MUTED)
	label(page,"기록",Rect2(246,60,108,17),11,MUTED)
	var list: Array = contest.rows()
	# 등수를 건너뛰면 점이 들어갈 만큼 줄을 조금 좁힌다
	var skips: bool = list[-1][0]>5
	var tall := 17 if skips else 20
	var y := 78
	for i in list.size():
		if i and list[i][0]>list[i-1][0]+1:
			gap(y)
			y += GAP
		var mine: bool = list[i][3]
		var ink := GREEN if mine else INK
		label(page,sim._comma(list[i][0]),Rect2(28,y,41,tall),14,ink)
		label(page,list[i][1],Rect2(76,y,150,tall),15 if mine else 13,ink)
		record(Rect2(246,y,108,tall),list[i][2],13,ink)
		y += tall
	prizes(186)
	var place: int = contest.rank_of()
	var won := place <= 3
	label(page,"%s곳 중 %s등"%[sim._comma(contest.shops()),sim._comma(place)],Rect2(16,224,174,17) if won else Rect2(16,227,174,31),14 if won else 16,GREEN)
	if won: price(page,Rect2(16,241,174,19),contest.prize(place),false,13)
	CornerText.caption(button(Rect2(194,227,162,31),"확인","gold",close))
