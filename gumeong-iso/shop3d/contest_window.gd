extends ColorRect

const INK := "543421"
const RED := "ab3929"
const GREEN := "176453"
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
var page: TextureRect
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
	color = Color("28192791")
	size = Vector2(360,sim.SH)
	page = sim._art(self,"contest_paper",Rect2(0,0,328,468))
	var ratio := minf(1.0,(sim.SH-sim.SAFE-8)/468)
	page.scale = Vector2.ONE*ratio
	page.position = ((size-page.size*ratio)/2).round()
	page.position.y = maxf(page.position.y,sim.SAFE)

func label(parent: Control, title: String, area: Rect2, px := 14, ink := INK) -> Label:
	var l: Label = sim._caption(parent,title,area,px)
	l.add_theme_constant_override("outline_size",0)
	l.add_theme_color_override("font_color",Color(ink))
	return l

func price(parent: Control, area: Rect2, amount: int, diamond: bool, px := 14):
	var row = sim._price_row(parent,area,amount,"diamond" if diamond else "coin","",px)
	row.accessibility_name = currency(amount,diamond)
	return row

func currency(amount: int, diamond: bool) -> String:
	return ("다이아 " if diamond else "동전 ")+sim._comma(amount)

func button(area: Rect2, title: String, art: String, action: Callable, px := 16) -> Button:
	var b = sim.ArtButton.new("contest_"+art,area,sim.HUD_ART)
	page.add_child(b)
	b.accessibility_name = title
	label(b.face,title,Rect2(0,-2,area.size.x,area.size.y),px)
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
	var seal = sim._art(page,"contest_seal",Rect2(252,31,45,45))
	seal.pivot_offset = seal.size/2
	seal.rotation = .22
	label(page,"%d년  ·  동네 상인회"%contest.data.year,Rect2(28,21,218,21),12,RED)
	var heading := label(page,"경연대회 참가신청서" if apply else "경연대회 결과 발표",Rect2(20,43,230,31),21)
	heading.add_theme_constant_override("outline_size",1)
	heading.add_theme_color_override("font_outline_color",Color(INK))
	if apply: application()
	else: results(tab)

func application() -> void:
	selected.clear()
	checks.clear()
	buttons.clear()
	label(page,"참가할 종목 하나를 골라 주세요",Rect2(20,98,288,25),14,GREEN)
	for i in 3:
		var id: String = contest.data.events[i]
		var diamond: bool = id == contest.data.major
		var b := Button.new()
		b.position = Vector2(23,133+i*57)
		b.size = Vector2(282,54)
		b.flat = true
		b.toggle_mode = true
		for state in ["normal","hover","pressed","hover_pressed"]:
			b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		page.add_child(b)
		checks[id] = sim._art(b,"contest_no",Rect2(2,13,25,25))
		label(b,id,Rect2(37,3,154,24),16).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label(b,DETAILS[id],Rect2(37,27,242,20),11,"805e44").horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		price(b,Rect2(193,3,88,26),contest.fee(id),diamond)
		b.accessibility_name = id+" 참가비 "+currency(contest.fee(id),diamond)
		b.toggled.connect(toggle_event.bind(id))
		buttons[id] = b
	note = label(page,"",Rect2(20,302,288,22),12,RED)
	totals = Control.new()
	page.add_child(totals)
	totals.position = Vector2(22,328)
	label(page,"참가비",Rect2(25,328,93,26),14)
	button(Rect2(28,388,128,46),"취소","plain",close)
	submit = button(Rect2(171,388,128,46),"참가","gold",enter)
	update_total()

# 대회는 한 해에 한 종목만 (대표님): 하나를 고르면 다른 건 풀림
func toggle_event(on: bool, id: String) -> void:
	selected.clear()
	if on: selected.append(id)
	for other in checks:
		var picked: bool = other in selected
		if other != id: buttons[other].set_pressed_no_signal(false)
		checks[other].texture = load(sim.HUD_ART+("contest_yes.png" if picked else "contest_no.png"))
	update_total()

func update_total() -> void:
	var diamond := int(contest.data.major in selected)
	clear(totals)
	# 고른 종목의 참가비 하나만 (동전 또는 다이아)
	if not selected.is_empty():
		price(totals,Rect2(105,0,94,26),contest.fee(selected[0]),diamond==1)
	var enough: bool = contest.affordable(sim,selected)
	note.text = "" if enough else "참가비가 부족해요"
	submit.disabled = selected.is_empty() or not enough
	submit.modulate = Color("ffffff88") if submit.disabled else Color.WHITE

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
		label(page,id,Rect2(23,99,282,35),17,GREEN)
	else:
		var width := 282.0/events.size()
		for i in events.size():
			button(Rect2(23+i*width,99,width-2,35),events[i],"mint" if i==tab else "plain",show_form.bind(i),12)
	label(page,"순위",Rect2(24,142,41,21),12,RED)
	label(page,"가게",Rect2(66,142,134,21),12,RED)
	label(page,"기록",Rect2(199,142,102,21),12,RED)
	var rows: Array = contest.ranking(id)
	for i in rows.size():
		var y := 166+i*30
		var mine: bool = rows[i][1]=="우리 가게"
		var ink := GREEN if mine else INK
		label(page,str(i+1),Rect2(24,y,41,26),15,ink)
		label(page,rows[i][1],Rect2(66,y,134,26),16 if mine else 14,ink)
		if id in contest.CASH:
			price(page,Rect2(199,y,102,26),rows[i][0],false)
		else:
			label(page,str(rows[i][0])+("%" if id=="고객 만족" else ""),Rect2(199,y,102,26),15,ink)
	for i in 3:
		var x := 23+94*i
		label(page,"%d등 보상"%(i+1),Rect2(x,318,94,20),11,RED)
		price(page,Rect2(x,337,94,24),contest.prize(id,i+1),diamond,13)
	var place: int = contest.rank_of(id)
	label(page,"우리 가게  %d등"%place,Rect2(24,378,145,25),15,GREEN)
	if place <= 3:
		price(page,Rect2(24,404,145,26),contest.prize(id,place),diamond)
	else:
		label(page,"입상하지 못했어요",Rect2(24,404,145,26),12)
	button(Rect2(174,383,122,46),"확인","gold",close)
