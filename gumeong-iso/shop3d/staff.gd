extends ColorRect

const Variants = preload("res://shop3d/guest_variants.gd")
const GuestNames = preload("res://shop3d/regulars.gd").NAMES
const StaffView = preload("res://shop3d/staff_view.gd")
const NAMES = [
	"지우","서준","유진","지민","수아","은우","도윤","민재","예린","윤서",
	"다은","지호","하준","예원","시윤","나연","지안","준영","서연","채원",
	"현우","은지","시우","혜원","재윤","우진","건우","다현","승민","가은",
	"수빈","민준","지수","하윤","소윤","태희","정우","유나","해준","동현",
	"성민","아영","지환","소영","세진","유리","민서","다인","연우","수현",
	"지훈","예슬","채영","영준","경민","주원","승우","도현","준서","진아",
	"유찬","세아","지율","선우","시현","정민","은재","재희","가영","주희",
	"태윤","예진","다정","성준","연수","시은","주하","현진","민지","서영",
	"지유","민규","준호","윤재","보민","하진","수연","은호","지혜","예나",
	"수진","현서","다솜","지영","윤아","도영","소율","이준","진우","한솔"
]
const GRADES = ["F","E","D","C","B","A","S"]
const SALARY = [1800,3000,4200,6000,18000,24000,36000]
const NEED = [0,0,0,20,40,70,100]
const RATES = [[10,30,35,17,8,0,0],[0,0,0,0,35,50,15],[0,0,0,0,20,50,30]]
const PRICE = [500,15,25]
const POST_TITLES = ["일반 알바 공고","고급 알바 공고","고급 알바 공고 +"]
const GRADE_COLORS = ["ac9583","99bf73","51c3b4","65b7ef","ab94ef","ff8c83","ffc444"]
const PERSUADE = 3 # 임시
const STAY := 40.0 # 입장 후 둘러보는 시간(초)
const POINTS = {"fridge":5,"freezer":5,"Flowerpot":3,"Mailbox":3,"Doormat":3,
	"SandwichBoard":5,"Streetlamp":5,"ParasolSet":8,"counter_deluxe":10}
var sim
var shop
var workers := []
var applicants := []
var view := StaffView.new()
var dot: TextureRect
var board: Control
var selected := {}
var results_ready := false
var status: Label
var turn := 0

func setup(game) -> void:
	sim = game
	shop = sim.get_parent()
	theme = sim.mode_btn.theme
	color = Color("31203580")
	size = Vector2(360,sim.SH)
	hide()
	dot = sim._art(sim.drop.get_child(0).get_node("menu_staff"),"09_alert",Rect2(100,2,12,12))
	sync()
	shop.add_child(view)
	view.setup(self)
	if finished(): show_results()

func write(cfg: ConfigFile) -> void:
	cfg.set_value("staff","workers",workers)
	cfg.set_value("staff","applicants",applicants)

func restore(cfg: ConfigFile) -> void:
	workers = cfg.get_value("staff","workers",[])
	applicants = cfg.get_value("staff","applicants",[])

func sync() -> void:
	dot.visible = not applicants.is_empty()
	sim.set_regular_alert(sim.regular_unread)
	sim.decor._refresh_gem_label()
	sim._refresh_money_label()

static func grade(stats: Array) -> int:
	var total := 0
	for v in stats: total += v
	return clampi(floori((total-150)/50.0),0,6)

static func roll(level: int, draw: int) -> int:
	for i in GRADES.size():
		draw -= RATES[level][i]
		if draw<0: return i
	return 0

static func generate(rank: int) -> Array:
	var total := randi_range(0 if rank==0 else 150+rank*50,500 if rank==6 else 199+rank*50)
	var stats := []
	for i in 5:
		var v := randi_range(maxi(0,total-100*(4-i)),mini(100,total))
		stats.append(v)
		total -= v
	stats.shuffle()
	return stats

func payroll() -> int:
	var amount := 0
	for w in workers: amount += SALARY[grade(w.stats)]
	return amount

func attraction() -> int:
	var seen := {}
	var score := 0
	var ids: Array = sim.decor.built.keys()
	for f in sim.furniture: ids.append(f.kind)
	for id in ids:
		var points: int = POINTS.get(id,0)
		if id in sim.merchant.FURNITURE:
			points = clampi(sim.cost_of(id)/50,10,20)
		score += maxi(1,roundi(points*0.4)) if points>0 and seen.has(id) else points
		seen[id] = true
	return score

func need(person: Dictionary) -> int:
	return NEED[grade(person.stats)] * (2 if sim.merchant.expanded else 1)

func desks() -> Array:
	return sim.furniture.filter(func(f): return sim.is_counter(f))

func idle_desk() -> Dictionary:
	var counters := desks()
	var count := mini(counters.size(),workers.size()+1)
	for i in count:
		var index := (turn+i)%count
		if index==0:
			if sim.checkout.is_empty():
				turn = 1
				return {}
			continue
		if workers[index-1].get("returning",false) or shop.delivery.stocker.assigned(workers[index-1]): continue
		var desk: Dictionary = counters[index]
		if not sim.customers.any(func(c): return is_same(c.get("register"),desk)):
			turn = index+1
			return desk
	return {}

func reset_routes(layout_changed := true) -> void:
	for cu in sim.customers:
		if cu.has("register"):
			cu.erase("register")
			cu.state = "topay"
	if layout_changed: view.reset_routes()

func bonus(cu: Dictionary, stat: int) -> float:
	if not cu.has("register"): return 0.0
	var index := desks().find_custom(func(d): return is_same(cu.register,d))-1
	if index<0 or index>=workers.size(): return 0.0
	return workers[index].stats[stat]/2000.0

func seconds(cu: Dictionary, night: bool) -> float:
	if not cu.has("register"): return 1.5
	return 1.5 - bonus(cu,1)*20 + (1.0-bonus(cu,2)*20 if night else 0.0)

func fill_factor(worker := {}) -> float:
	if not worker.is_empty(): return 1.0-clampi(worker.stats[3],0,100)/200.0
	var best := 0
	for w in workers: best = maxi(best,w.stats[3])
	return 1.0-best/200.0

func post(level: int) -> void:
	if not applicants.is_empty(): return
	var ticket: bool = level>0 and sim.merchant.tickets>0
	var price: int = PRICE[level]
	if not ticket and (sim.money if level==0 else sim.decor.gems)<price:
		open("돈이 부족해요" if level==0 else "다이아가 부족해요")
		return
	var names := NAMES.filter(func(n): return not GuestNames.values().has(n))
	var looks: Array = sim.STAFF_CANDIDATES.duplicate()
	for w in workers:
		names.erase(w.title)
		looks.erase(w.look)
	if names.size()<3 or looks.size()<3:
		open("지원할 수 있는 동물이 부족해요")
		return
	names.shuffle()
	looks.shuffle()
	if ticket: sim.merchant.tickets -= 1
	elif level==0: sim.money -= price
	else: sim.decor.gems -= price
	for i in 3:
		applicants.append({"look":looks[i],"title":names[i],"stats":generate(roll(level,randi_range(0,99))),"progress":0.0})
	if not sim.decor.save():
		applicants.clear()
		if ticket: sim.merchant.tickets += 1
		elif level==0: sim.money += price
		else: sim.decor.gems += price
		open("공고를 저장하지 못했어요")
		return
	sync()
	hide()

func finished() -> bool:
	return not applicants.is_empty() and applicants.all(func(p): return p.get("stay",0.0)>=STAY)

func close_results() -> void:
	var remaining := applicants
	applicants = []
	if not sim.decor.save():
		applicants = remaining
		status.text = "저장하지 못했어요"
		return
	results_ready = false
	sync()
	hide()

func decide(person: Dictionary, accept: bool) -> void:
	var employed := workers.has(person)
	if accept:
		if not results_ready or not applicants.has(person): return
	elif not employed: return
	var cost := 0
	if accept:
		if person.progress<1.0:
			cost = PERSUADE
			if sim.decor.gems<cost:
				status.text = "다이아가 부족해요"
				return
	var old_workers := workers.duplicate()
	var old_applicants := applicants.duplicate()
	sim.decor.gems -= cost
	if employed: workers.erase(person)
	else: applicants.erase(person)
	if accept:
		person.returning = true
		workers.append(person)
	if not sim.decor.save():
		workers = old_workers
		applicants = old_applicants
		if accept: person.erase("returning")
		sim.decor.gems += cost
		status.text = "저장하지 못했어요"
		return
	if employed:
		reset_routes(false)
		shop.delivery.stocker.dismiss(person)
		view.release(person)
	sync()
	if results_ready and not applicants.is_empty():
		show_results()
		return
	results_ready = false
	hide()

func hit(point: Vector2) -> bool:
	var person: Dictionary = view.pick(point)
	if person.is_empty(): return false
	card(person)
	return true

func panel(art: String, h: float) -> void:
	if board:
		board.hide()
		board.queue_free()
	selected = {}
	board = sim._art(self,art,Rect2(10,(sim.SH-h)/2,340,h))
	show()

func button(parent: Control, area: Rect2, title: String, action: Callable) -> Button:
	var b: Button = sim.decor.action_button(parent,area,title)
	b.pressed.connect(action)
	return b

func face(parent: Control, person: Dictionary, area: Rect2) -> void:
	var pic := TextureRect.new()
	pic.texture = load("res://art/regulars/"+person.look+".png")
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.position = area.position
	pic.size = area.size
	parent.add_child(pic)

func show_rates(message: String) -> void:
	var h := minf(492,sim.SH-28)
	panel("menu_panel",h)
	sim._caption(board,"지원자 등급별 확률",Rect2(16,19,308,32),19)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(24,52)
	scroll.size = Vector2(294,h-112)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	board.add_child(scroll)
	var body := Control.new()
	scroll.add_child(body)
	var y := 0
	for level in RATES.size():
		var header := Panel.new()
		header.position = Vector2(0,y)
		header.size = Vector2(288,28)
		header.add_theme_stylebox_override("panel",sim._sbox("ffda89","eeb460",1,10))
		body.add_child(header)
		sim._caption(header,POST_TITLES[level],Rect2(12,0,152,28),14).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		sim._price_row(header,Rect2(164,0,112,28),PRICE[level],"coin" if level==0 else "diamond","",13).alignment = BoxContainer.ALIGNMENT_END
		y += 32
		for j in range(GRADES.size()-1,-1,-1):
			var rate: int = RATES[level][j]
			if rate == 0: continue
			var badge: Label = sim._caption(body,GRADES[j],Rect2(9,y,28,20),13)
			var style: StyleBoxFlat = sim._sbox(GRADE_COLORS[j],"835733",0,8)
			style.set_content_margin_all(0)
			badge.add_theme_stylebox_override("normal",style)
			view.meter(body,Rect2(47,y+5,181,10),rate/100.0,GRADE_COLORS[j])
			sim._caption(body,"%d%%"%rate,Rect2(229,y,48,20),13).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			y += 24
		y += 5
	body.custom_minimum_size = Vector2(288,y-5)
	button(board,Rect2(110,h-51,120,34),"닫기",open.bind(message))

func show_results() -> void:
	results_ready = true
	var h := 134 + 76*applicants.size()
	panel("menu_panel",h)
	sim._art(board,"menu_staff",Rect2(89,17,33,33))
	sim._caption(board,"면접 결과",Rect2(120,16,116,36),20)
	for i in applicants.size():
		var p: Dictionary = applicants[i]
		var y := 57+i*76
		sim._art(board,"menu_row",Rect2(17,y,306,72))
		var row := Button.new()
		row.flat = true
		row.position = Vector2(23,y+5)
		row.size = Vector2(185,62)
		row.accessibility_name = p.title+" 직원 카드"
		row.pressed.connect(card.bind(p))
		board.add_child(row)
		var photo := Panel.new()
		photo.mouse_filter = MOUSE_FILTER_IGNORE
		photo.position = Vector2(7,4)
		photo.size = Vector2(54,54)
		photo.add_theme_stylebox_override("panel",sim._sbox("fff4d9","d69c5e",2,27))
		photo.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
		row.add_child(photo)
		face(photo,p,Rect2(-2,2,58,58))
		sim._caption(row,p.title,Rect2(72,5,108,26),17).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var full: bool = p.progress>=1.0
		var percent := 100 if full else mini(99,roundi(p.progress*100))
		sim._caption(row,"만족도 %d%%"%percent,Rect2(72,31,110,23),13).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var action := button(board,Rect2(209,y+16,95,40),"고용" if full else "",decide.bind(p,true))
		if not full:
			action.accessibility_name = "설득 다이아 %d개"%PERSUADE
			sim._price_row(action,Rect2(0,0,95,40),PERSUADE,"diamond","설득")
	status = sim._caption(board,"닫으면 남은 지원자는 고용할 수 없어요",Rect2(16,h-76,308,22),12)
	button(board,Rect2(110,h-51,120,34),"닫기",close_results)

func open(message := "") -> void:
	if results_ready:
		show_results()
		return
	var h := minf(330 if applicants.is_empty() and workers.is_empty() else 456,sim.SH-28)
	panel("menu_panel",h)
	sim._art(board,"menu_staff",Rect2(89,17,33,33))
	sim._caption(board,"직원 고용",Rect2(120,16,116,36),20)
	sim._caption(board,"매력도 %d   ·   공고권 %d장   ·   직원 %d명" % [attraction(),sim.merchant.tickets,workers.size()],Rect2(12,52,316,22),12)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(22,82)
	scroll.size = Vector2(298,h-153)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	board.add_child(scroll)
	var body := Control.new()
	scroll.add_child(body)
	var y := 0
	if applicants.is_empty():
		var help := preload("res://shop3d/art_button.gd").new("staff_help",Rect2(275,15,44,44),sim.HUD_ART)
		help.face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		help.accessibility_name = "지원자 등급별 확률"
		help.pressed.connect(show_rates.bind(message))
		board.add_child(help)
		for i in RATES.size():
			var ticket: bool = i>0 and sim.merchant.tickets>0
			var title: String = POST_TITLES[i]
			var post_btn := button(body,Rect2(11 if workers.is_empty() else 3,y,276,41),title+"   ·   공고권 1장" if ticket else "",post.bind(i))
			if not ticket:
				sim._price_row(post_btn,Rect2(0,0,276,41),PRICE[i],"coin" if i==0 else "diamond",title+"  ",15)
				post_btn.accessibility_name = title
			y += 53
	else:
		sim._caption(body,"면접 중인 지원자",Rect2(0,0,282,25),15)
		y += 29
	for group in [applicants,workers]:
		if group.is_empty(): continue
		if is_same(group,workers):
			sim._price_row(body,Rect2(0,y,282,27),payroll(),"coin","직원   ·   월급 합계")
			y += 30
		for p in group:
			var label := "면접"
			if is_same(group,workers):
				var index := workers.find(p)+1
				label = "%d번 계산대"%(index+1) if index<desks().size() else "대기 중"
			var row := button(body,Rect2(3,y,276,42),"%s    %s등급    %s"%[p.title,GRADES[grade(p.stats)],label],card.bind(p))
			face(row,p,Rect2(8,2,37,37))
			y += 47
	body.custom_minimum_size = Vector2(282,y)
	sim._caption(board,message,Rect2(16,h-74,308,22),12)
	button(board,Rect2(110,h-51,120,34),"닫기",hide)

func card(p: Dictionary, confirm := false) -> void:
	panel("staff_card",230)
	face(board,p,Rect2(20,20,94,100))
	sim._caption(board,p.title,Rect2(15,122,104,27),17)
	for i in 5:
		var y := 18+26*i
		sim._caption(board,["대화","민첩","체력","꼼꼼","행운"][i],Rect2(125,y,40,22),13)
		view.meter(board,Rect2(170,y+5,113,12),p.stats[i]/100.0,["e77f69","4aadd0","87b752","9986ce","f0aa35"][i])
		sim._caption(board,str(p.stats[i]),Rect2(284,y,40,22),13)
	var rank := grade(p.stats)
	sim._price_row(board,Rect2(31,145,278,23),SALARY[rank],"coin","%s등급    월급"%GRADES[rank],16)
	status = sim._caption(board,"",Rect2(12,167,316,19),12)
	button(board,Rect2(19 if workers.has(p) else 117,187,68 if workers.has(p) else 106,30),"닫기",show_results if results_ready else hide)
	if workers.has(p):
		status.text = "정말 해고할까요?" if confirm else ("근무 중" if workers.find(p)+1<desks().size() else "대기 중 · 건설에서 직원 계산대를 놓아 주세요")
		button(board,Rect2(191,187,130,30),"해고 확정" if confirm else "해고",decide.bind(p,false) if confirm else card.bind(p,true))
	else:
		selected = p
		status.text = "여기서 일할래요!" if p.progress>=1 else "매력도 %d / %d"%[attraction(),need(p)]
