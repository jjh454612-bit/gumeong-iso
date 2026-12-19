extends ColorRect

const FEE_X := 202
const FEE_WIDTH := 96
const INK := "4a3426"
const MUTED := "8c7058"
const GREEN := "2f8a74"
const DETAILS := {
	"동네 순이익":"매출에서 판매 원가와 급여 차감", "발주":"유료 발주 횟수",
	"단골":"새로 만난 단골 수", "사탕 판매왕":"판매한 사탕 수",
	"무품절":"진열 상품이 소진되지 않은 날", "평상 손님":"평상에 앉은 손님 수",
	"야간 매출":"저녁 7시 이후 매출", "신상품 판매":"9월부터 처음 판매한 상품 수량",
	"고객 만족":"만족한 구매 손님 비율", "계산 속도":"4초 이내 결제한 손님 수",
	"비 오는 날 매출":"비 오는 날 매출"
}
var sim
var contest
var page: Panel
var selected := []
var checks := {}
var buttons := {}
var submit: Button
var note: Label
var totals: Control

func setup(game) -> void:
	sim = game
	contest = sim.contest
	hide()
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = sim.mode_btn.theme
	color = sim.Storefront.DIM
	sim.center_overlay(self)
	page = sim._dialog(self,Vector2(336,396))
	var ratio := minf(1.0,(sim.SH-sim.SAFE-8)/468)
	page.scale = Vector2.ONE*ratio
	page.position = ((size-page.size*ratio)/2).round()
	page.position.y = maxf(page.position.y,sim.SAFE)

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
		"gold": sim.Storefront.button(b,"ffd066","e9ae2e")
		"mint": sim.Storefront.button(b,"e3f4ee","bfe3d6")
		_: sim.Storefront.button(b)
	page.add_child(b)
	b.pressed.connect(action)
	return b

func clear(parent: Control) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func show_form(tab := 0) -> void:
	get_tree().paused = true
	show()
	move_to_front()
	clear(page)
	var apply: bool = contest.data.phase == "apply"
	label(page,"대회 참가 신청" if apply else "대회 결과",Rect2(17,1,175,56),19).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label(page,"%d년  ·  동네 상인회"%contest.data.year,Rect2(192,1,127,56),12,MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if apply: application()
	else: results(tab)

func application() -> void:
	selected.clear()
	checks.clear()
	buttons.clear()
	label(page,"참가할 종목 하나를 골라 주세요",Rect2(13,57,FEE_X,26),14,GREEN)
	label(page,"참가비",Rect2(13+FEE_X,57,FEE_WIDTH,26),14)
	for i in 3:
		var id: String = contest.data.events[i]
		var diamond: bool = id == contest.data.major
		var b := Button.new()
		b.position = Vector2(13,87+i*58)
		b.size = Vector2(310,54)
		b.toggle_mode = true
		sim.Storefront.button(b,"fffdf8","ebddc6",sim.Storefront.TEXT,16)
		b.add_theme_stylebox_override("hover_pressed",sim.Storefront.surface("e3f4ee","bfe3d6",16))
		b.add_theme_stylebox_override("pressed",sim.Storefront.surface("e3f4ee","bfe3d6",16))
		page.add_child(b)
		checks[id] = label(b,"○",Rect2(8,0,28,54),17,MUTED)
		label(b,id,Rect2(42,3,154,24),16).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label(b,DETAILS[id],Rect2(42,27,256,23),12,MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		price(b,Rect2(FEE_X,3,FEE_WIDTH,24),contest.fee(id),diamond)
		b.accessibility_name = id+" 참가비 "+currency(contest.fee(id),diamond)
		b.toggled.connect(toggle_event.bind(id))
		buttons[id] = b
	note = label(page,"",Rect2(13,292,310,24),12,MUTED)
	totals = Control.new()
	page.add_child(totals)
	totals.position = Vector2(13,261)
	totals.size = Vector2(310,26)
	button(Rect2(13,343,153,40),"취소","plain",close)
	submit = button(Rect2(170,343,153,40),"참가","gold",enter)
	update_total()

# 대회는 한 해에 한 종목만 (대표님): 하나를 고르면 다른 건 풀림
func toggle_event(on: bool, id: String) -> void:
	selected.clear()
	if on: selected.append(id)
	for other in checks:
		var picked: bool = other in selected
		if other != id: buttons[other].set_pressed_no_signal(false)
		checks[other].text = "●" if picked else "○"
	update_total()

func update_total() -> void:
	var diamond := int(contest.data.major in selected)
	clear(totals)
	# 고른 종목의 참가비 하나만 (동전 또는 다이아)
	if not selected.is_empty():
		price(totals,Rect2(FEE_X,0,FEE_WIDTH,26),contest.fee(selected[0]),diamond==1)
	var enough: bool = contest.affordable(sim,selected)
	note.text = "" if enough else "참가비가 부족해요"
	submit.disabled = selected.is_empty() or not enough

func enter() -> void:
	if not selected.is_empty() and contest.enter(sim,selected): dismiss()

func close() -> void:
	if contest.data.phase == "apply": contest.enter(sim,[])
	elif contest.data.phase == "result":
		contest.data.phase = "closed"
		sim._save_stock()
	dismiss()

func dismiss() -> void:
	hide()
	get_tree().paused = false

func results(tab: int) -> void:
	var events: Array = contest.data.scores.keys()
	tab = clampi(tab,0,events.size()-1)
	var id: String = events[tab]
	var diamond: bool = id == contest.data.major
	if events.size() == 1:
		# 한 종목만 참가하므로 탭 대신 종목 이름
		label(page,id,Rect2(13,57,310,36),17,GREEN)
	else:
		var width := 314.0/events.size()
		for i in events.size():
			button(Rect2(13+i*width,57,width-4,36),events[i],"mint" if i==tab else "plain",show_form.bind(i),12)
	var table := Panel.new()
	table.position = Vector2(13,97)
	table.size = Vector2(310,168)
	table.add_theme_stylebox_override("panel",sim.Storefront.surface("fffdf8","ebddc6",16))
	page.add_child(table)
	label(page,"순위",Rect2(24,103,41,21),12,MUTED)
	label(page,"가게",Rect2(66,103,134,21),12,MUTED)
	label(page,"기록",Rect2(209,103,102,21),12,MUTED)
	var rows: Array = contest.ranking(id)
	for i in rows.size():
		var y := 127+i*26
		var mine: bool = rows[i][1]=="우리 가게"
		var ink := GREEN if mine else INK
		label(page,str(i+1),Rect2(24,y,41,26),15,ink)
		label(page,rows[i][1],Rect2(66,y,134,26),16 if mine else 14,ink)
		if id in contest.CASH:
			price(page,Rect2(209,y,102,26),rows[i][0],false)
		else:
			label(page,str(rows[i][0])+("%" if id=="고객 만족" else ""),Rect2(209,y,102,26),15,ink)
	for i in 3:
		var x := 13+105*i
		label(page,"%d등 보상"%(i+1),Rect2(x,270,100,20),11,MUTED)
		price(page,Rect2(x,290,100,24),contest.prize(id,i+1),diamond,13)
	var place: int = contest.rank_of(id)
	label(page,"우리 가게  %d등"%place,Rect2(13,334,153,25),15,GREEN)
	if place <= 3:
		price(page,Rect2(13,357,153,26),contest.prize(id,place),diamond)
	else:
		label(page,"입상하지 못했어요",Rect2(13,357,153,26),12)
	button(Rect2(170,343,153,40),"확인","gold",close)
