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
const KOREAN_GRADES := ["에프","이","디","씨","비","에이","에스"]
const GRADES = ["F","E","D","C","B","A","S"]
const SALARY = [1800,3000,4200,6000,18000,24000,36000]
const NEED = [0,0,0,20,40,70,100]
const RATES = [[10,30,35,17,8,0,0],[0,0,0,0,35,50,15],[0,0,0,0,20,50,30]]
# 전단지는 가게가 커질수록 높은 등급이 잘 나옴: 구멍가게·편의점·중형마트·대형마트 (대표님 2026-12-19)
const FLYER = [[50,30,10,8,2,0,0],[30,35,20,10,5,0,0],[15,30,30,17,8,0,0],[5,20,35,25,12,3,0]]
const PRICE = [500,15,25]
const POST_TITLES = ["전단지 배포","SNS 게시물","인터넷 채용공고"]
const POST_DESCRIPTIONS = [
	"가게 근처에 전단지를 나눠 줘요.",
	"SNS에서 B등급 이상 직원을 모집해요.",
	"S등급 지원 확률이 SNS의 2배예요."
]
const POST_ART = [
	preload("res://art/blender_ui/recruit_flyer.png"),
	preload("res://art/blender_ui/recruit_social.png"),
	preload("res://art/blender_ui/recruit_web.png")
]
var post_index := 0
const GRADE_COLORS = ["ac9583","99bf73","51c3b4","65b7ef","ab94ef","ff8c83","ffc444"]
## 설득 다이아: 만족도 1%가 모자랄 때마다 다이아 1개 (대표님 2026-12-19)
static func persuade_cost(p: Dictionary) -> int:
	return 0 if p.progress>=1.0 else 100-mini(99,roundi(p.progress*100))
const STAY := 12.0 # 입장 후 둘러보는 시간(초)
# 매력도: 10 단위로 딱 떨어지지 않게 가구마다 다르게 (대표님 2026-12-17)
const POINTS = {"counter":2,"shelf":1,"fridge":4,"freezer":3,"Flowerpot":2,"Mailbox":3,"Doormat":1,
	"SandwichBoard":4,"Streetlamp":6,"ParasolSet":9,"counter_deluxe":7,
	"cvs_counter":17,"cvs_shelf":12,"cvs_fridge":19,
	"wall_calendar":2,"wall_clock":3,"pendulum_clock":8,"wood_window":5,
	"shelf_metal":6,"shelf_double":11,"shelf_wall":7,"shelf_endcap":9,"shelf_candy":8,
	"fridge_double":13,"fridge_triple":18,"freezer_icecream":12,"freezer_upright":14,
	"bakery_case":16,"produce_stand":13,"warmer":11,"basket_stack":4,
	"coffee_counter":15,"magazine_rack":6,"microwave_counter":10,"recycling_station":5,
	"slush_counter":14,"umbrella_stand":3,"snack_table":12}

## 가구 하나가 처음 놓일 때 오르는 매력도 (목록 칸 오른쪽 위에 표시)
func charm_of(id: String) -> int:
	if sim.Corner.GOODS.has(id): return sim.Corner.BASE_CHARM
	if POINTS.has(id): return POINTS[id]
	if id in sim.merchant.FURNITURE: return clampi(sim.cost_of(id)/50,10,20)
	return 0
var sim
var shop
var workers := []
var applicants := []
# 한 종류의 코너는 하나만 설치할 수 있다. 면접 중에는 지원자에게 모집 대상을 기록한다.
var recruit_kind := ""

func assignment(kind: String) -> Dictionary:
	if kind.is_empty(): return {}
	for f in sim.furniture:
		if f.kind == kind and f.has("employee"): return f
	return {}

func corner_of(p: Dictionary) -> Dictionary:
	for f in sim.furniture:
		if f.has("employee") and is_same(f.employee,p): return f
	return {}

func all_workers() -> Array:
	var list := workers.duplicate()
	for f in sim.furniture:
		if f.has("employee") and not f.employee.is_empty(): list.append(f.employee)
	return list

func interview_kind() -> String:
	return "" if applicants.is_empty() else applicants[0].get("corner","")

func rank_text(rank: int) -> String:
	return KOREAN_GRADES[rank] if recruit_kind else GRADES[rank]

func recruit(f: Dictionary) -> void:
	if sim.edit_mode or not f.employee.is_empty() or not is_same(assignment(f.kind),f): return
	open("",f.kind)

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
	color = Color("10293999")
	sim.center_overlay(self)
	hide()
	dot = sim.staff_alert  # 메뉴의 직원 고용 칸 빨간 점 (세로·가로 화면 모두)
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
	for p in applicants:
		if p.progress >= 1.0: p.stay = STAY

func sync() -> void:
	dot.visible = not applicants.is_empty()
	sim.set_regular_alert(sim.regular_unread)
	sim.decor._refresh_gem_label()
	sim._refresh_money_label()

static func grade(stats: Array) -> int:
	var total := 0
	for v in stats: total += v
	return clampi(floori((total-150)/50.0),0,6)

func rates(level: int) -> Array:
	return FLYER[mini(sim.merchant.stage(),FLYER.size()-1)] if level==0 else RATES[level]

static func roll(table: Array, draw: int) -> int:
	for i in GRADES.size():
		draw -= table[i]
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
	for w in all_workers(): amount += SALARY[grade(w.stats)]
	return amount

func _charm_points(id: String, repeated: bool) -> int:
	var points := charm_of(id)
	return maxi(1,roundi(points*0.4)) if points>0 and repeated else points

func fixture_charm(f: Dictionary) -> int:
	if sim.Corner.GOODS.has(f.kind): return charm_of(f.kind) + sim.Corner.CHARM_STEP * f.stars
	var repeated: bool = sim.decor.built.has(f.kind)
	for other in sim.furniture:
		if is_same(other,f): break
		if other.kind == f.kind: repeated = true
	return _charm_points(f.kind,repeated) + f.stars

func attraction() -> int:
	var seen := {}
	var score := 0
	var ids: Array = sim.decor.built.keys()
	for f in sim.furniture:
		if sim.Corner.GOODS.has(f.kind):
			score += fixture_charm(f)
			continue
		ids.append(f.kind)
		score += f.get("stars",0)
	for id in ids:
		score += _charm_points(id,seen.has(id))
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
	var desk: Dictionary = cu.get("register",sim._counter())
	var duration := 1.5
	if cu.has("register"):
		duration += -bonus(cu,1)*20 + (1.0-bonus(cu,2)*20 if night else 0.0)
	return duration * (1.0 - desk.stars * sim.Upgrade.CHECKOUT_REDUCTION / 100.0)

func fill_factor(worker := {}) -> float:
	if not worker.is_empty(): return 1.0-clampi(worker.stats[3],0,100)/200.0
	var best := 0
	for w in workers: best = maxi(best,w.stats[3])
	return 1.0-best/200.0

func post(level: int) -> void:
	if not applicants.is_empty(): return
	if recruit_kind:
		var target := assignment(recruit_kind)
		if target.is_empty() or not target.employee.is_empty(): return
	var ticket: bool = level>0 and sim.merchant.tickets>0
	var price: int = PRICE[level]
	if not ticket and (sim.money if level==0 else sim.decor.gems)<price:
		open("돈이 부족해요" if level==0 else "다이아가 부족해요",recruit_kind)
		return
	var names := NAMES.filter(func(n): return not GuestNames.values().has(n))
	var looks: Array = sim.STAFF_CANDIDATES.duplicate()
	for w in all_workers():
		names.erase(w.title)
		looks.erase(w.look)
	if names.size()<3 or looks.size()<3:
		open("지원할 수 있는 동물이 부족해요",recruit_kind)
		return
	names.shuffle()
	looks.shuffle()
	if ticket: sim.merchant.tickets -= 1
	elif level==0: sim.money -= price
	else: sim.decor.gems -= price
	for i in 3:
		applicants.append({"look":looks[i],"title":names[i],"stats":generate(roll(rates(level),randi_range(0,99))),"progress":0.0})
		if recruit_kind: applicants.back().corner = recruit_kind
	if not sim.decor.save():
		applicants.clear()
		if ticket: sim.merchant.tickets += 1
		elif level==0: sim.money += price
		else: sim.decor.gems += price
		open("공고를 저장하지 못했어요",recruit_kind)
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
	var kind: String = person.get("corner","")
	var target := assignment(kind) if accept else corner_of(person)
	if accept and kind and (target.is_empty() or not target.employee.is_empty()): return
	var employed := workers.has(person) or (not accept and not target.is_empty())
	if accept:
		if not results_ready or not applicants.has(person): return
	elif not employed: return
	var cost := 0
	if accept:
		if person.progress<1.0:
			cost = persuade_cost(person)
			if sim.decor.gems<cost:
				status.text = "다이아가 부족해요"
				return
	# 설득은 만족도만큼의 확률로 성공, 거절당하면 다이아는 돌려주지 않고 그 지원자만 돌아감 (대표님 2026-12-19)
	var refused: bool = accept and cost>0 and randf()>=person.progress
	var old_workers := workers.duplicate()
	var old_applicants := applicants.duplicate()
	sim.decor.gems -= cost
	if employed:
		if target.is_empty(): workers.erase(person)
		else: target.employee = {}
	elif refused: applicants.erase(person)
	elif accept: applicants = []  # 한 번 방문에 한 명만 고용 (대표님 2026-12-19)
	else: applicants.erase(person)
	if refused: accept = false
	if accept:
		if target.is_empty():
			person.returning = true
			workers.append(person)
		else:
			target.employee = person
	if not sim.decor.save():
		if not target.is_empty(): target.employee = person if employed else {}
		workers = old_workers
		applicants = old_applicants
		if accept: person.erase("returning")
		sim.decor.gems += cost
		status.text = "저장하지 못했어요"
		return
	if not target.is_empty() and (employed or accept):
		view.clear_corner(person)
	elif employed:
		reset_routes(false)
		shop.delivery.stocker.dismiss(person)
		view.release(person)
	sync()
	if results_ready and not applicants.is_empty():
		show_results()
		if refused: status.text = "%s님이 설득을 거절했어요"%person.title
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

func post_title(i: int) -> String:
	return "소셜 미디어 게시물" if recruit_kind and i == 1 else POST_TITLES[i]

func show_rates(message: String) -> void:
	var h := minf(492,sim.SH-28)
	panel("menu_panel",h)
	sim._caption(board,"직원 고용 안내",Rect2(16,19,308,32),19)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(24,52)
	scroll.size = Vector2(294,h-112)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	board.add_child(scroll)
	var body := Control.new()
	scroll.add_child(body)
	var y := 72
	var guide: Label = sim._caption(body,"공고 한 번에 세 명이 지원해요.\n매력도가 높으면 만족도가 올라요.\n월급은 직원 등급에 따라 달라져요.",Rect2(4,0,282,68),13)
	guide.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	for level in RATES.size():
		var header := Panel.new()
		header.position = Vector2(0,y)
		header.size = Vector2(288,28)
		header.add_theme_stylebox_override("panel",sim._sbox("a6efdc","398579",1,10))
		body.add_child(header)
		sim._caption(header,post_title(level),Rect2(12,0,152,28),14).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		sim._price_row(header,Rect2(164,0,112,28),PRICE[level],"coin" if level==0 else "diamond","",13).alignment = BoxContainer.ALIGNMENT_END
		y += 32
		for j in range(GRADES.size()-1,-1,-1):
			var rate: int = rates(level)[j]
			if rate == 0: continue
			var badge: Label = sim._caption(body,rank_text(j),Rect2(9,y,28,20),13)
			var style: StyleBoxFlat = sim._sbox(GRADE_COLORS[j],"835733",0,8)
			style.set_content_margin_all(0)
			badge.add_theme_stylebox_override("normal",style)
			view.meter(body,Rect2(47,y+5,181,10),rate/100.0,GRADE_COLORS[j])
			sim._caption(body,"%d%%"%rate,Rect2(229,y,48,20),13).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			y += 22
		y += 5
	body.custom_minimum_size = Vector2(288,y-5)
	button(board,Rect2(110,h-51,120,34),"닫기",open.bind(message,recruit_kind))

func show_results() -> void:
	recruit_kind = interview_kind()
	results_ready = true
	var h := 134 + 62*applicants.size()
	panel("menu_panel",h)
	if recruit_kind:
		sim._caption(board,sim.label_of(recruit_kind)+" 면접 결과",Rect2(16,16,308,36),20)
	else:
		sim._art(board,"menu_staff",Rect2(89,17,33,33))
		sim._caption(board,"면접 결과",Rect2(120,16,116,36),20)
	for i in applicants.size():
		var p: Dictionary = applicants[i]
		var y := 57+i*62
		sim._art(board,"menu_row",Rect2(17,y,306,58))
		var row := Button.new()
		row.flat = true
		row.position = Vector2(23,y+1)
		row.size = Vector2(185,56)
		row.accessibility_name = p.title+" 직원 카드"
		row.pressed.connect(card.bind(p))
		board.add_child(row)
		var photo := Panel.new()
		photo.mouse_filter = MOUSE_FILTER_IGNORE
		photo.position = Vector2(11,5)
		photo.size = Vector2(46,46)
		photo.add_theme_stylebox_override("panel",sim._sbox("fff9e9","18354a",2,27))
		photo.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
		row.add_child(photo)
		face(photo,p,Rect2(-2,1,50,50))
		sim._caption(row,p.title,Rect2(72,3,108,25),17).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var full: bool = p.progress>=1.0
		var percent := 100 if full else mini(99,roundi(p.progress*100))
		sim._caption(row,"만족도 %d%%"%percent,Rect2(72,28,110,23),13).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var action := button(board,Rect2(209,y+11,95,36),"고용" if full else "",decide.bind(p,true))
		if not full:
			action.accessibility_name = "설득 다이아 %d개"%persuade_cost(p)
			sim._price_row(action,Rect2(0,0,95,36),persuade_cost(p),"diamond","설득")
	status = sim._caption(board,"닫으면 남은 지원자는 고용할 수 없어요",Rect2(16,h-76,308,22),12)
	button(board,Rect2(110,h-51,120,34),"닫기",close_results)

func turn_post(step: int) -> void:
	post_index = wrapi(post_index+step,0,RATES.size())
	open("",recruit_kind)

func recruitment_card(body: Control) -> int:
	var i := post_index
	# 코너 공고는 가로 화면에서도 모집 버튼까지 한눈에 보인다.
	var compact := 80 if recruit_kind else 0
	var height := 296-compact
	var art_h := 130-(64 if compact else 0)
	var sheet: Panel = sim._plate(body,Rect2(0,0,294,height),"fffdf8")
	var scene: Panel = sim._plate(sheet,Rect2(8,8,278,art_h),["fff0ce","fce8ef","e3f4ee"][i])
	var art := TextureRect.new()
	art.texture = POST_ART[i]
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.position = Vector2(21,6)
	art.size = Vector2(236,art_h-12)
	art.mouse_filter = MOUSE_FILTER_IGNORE
	scene.add_child(art)
	for step in [-1,1]:
		var arrow := button(scene,Rect2(5 if step<0 else 233,(art_h-40)/2,40,40),"",turn_post.bind(step))
		arrow.name = "Previous" if step<0 else "Next"
		arrow.accessibility_name = "이전 모집 방법" if step<0 else "다음 모집 방법"
		sim._tab_style(arrow,false)
		var line := Line2D.new()
		line.points = PackedVector2Array([Vector2(20-3*step,13),Vector2(20+4*step,20),Vector2(20-3*step,27)])
		line.width = 3
		line.default_color = Color("4a3426")
		line.antialiased = true
		arrow.add_child(line)
	sim._caption(sheet,post_title(i),Rect2(48,art_h+14,198,26),17)
	sim._caption(sheet,"%d/%d"%[i+1,RATES.size()],Rect2(241,art_h+14,42,26),13).add_theme_color_override("font_color",Color("8c7058"))
	var description: String = POST_DESCRIPTIONS[i]
	if recruit_kind:
		if i==1: description = "소셜 미디어로 비등급 이상을 모집해요."
		if i==2: description = "에스등급 지원 확률이 소셜 미디어의 두 배예요."
	sim._caption(sheet,description,Rect2(6,art_h+41,282,23),13)
	var count: int = GRADES.size()-rates(i).count(0)
	var x := (294-76-count*32)/2.0
	sim._caption(sheet,"지원 등급",Rect2(x,art_h+(65 if compact else 71),68,25),13)
	x += 78
	for j in GRADES.size():
		if not rates(i)[j]: continue
		var badge: Label = sim._caption(sheet,rank_text(j),Rect2(x,art_h+(65 if compact else 71),27,25),12 if compact else 14)
		var style: StyleBoxFlat = sim._sbox(GRADE_COLORS[j],"835733",0,8)
		style.set_content_margin_all(0)
		badge.add_theme_stylebox_override("normal",style)
		x += 32
	var action := button(sheet,Rect2(12,height-57,270,44),"",post.bind(i))
	action.name = "Recruit"
	sim._caption(action,"모집하기",Rect2(27,0,108,44),16)
	action.accessibility_name = post_title(i)+" 모집하기 "
	if i>0 and sim.merchant.tickets>0:
		sim._caption(action,"공고권 1장",Rect2(135,0,108,44),14)
		action.accessibility_name += "공고권 1장"
	else:
		var price: HBoxContainer = sim._price_row(action,Rect2(135,0,108,44),PRICE[i],"coin" if i==0 else "diamond","",16)
		action.accessibility_name += price.accessibility_name
	return height

func open(message := "", kind := "") -> void:
	recruit_kind = kind if applicants.is_empty() else interview_kind()
	if not applicants.is_empty() and kind != recruit_kind and kind:
		message = "진행 중인 면접이 끝나면 모집할 수 있어요"
	if results_ready:
		show_results()
		return
	var h := minf(456,sim.SH-28)
	if applicants.is_empty():
		h = minf((418 if all_workers().is_empty() else 540)+(24 if message else 0),sim.SH-28)
	panel("menu_panel",h)
	sim._window_header(board,sim.label_of(recruit_kind)+" 고용" if recruit_kind else "직원 고용",hide,show_rates.bind(message),"staff_help")
	for i in 3:
		var x := 17+i*102
		sim._caption(board,["매력도","공고권","직원"][i],Rect2(x,52,102,18),12).add_theme_color_override("font_color",Color("57716f"))
		sim._caption(board,str([attraction(),sim.merchant.tickets,all_workers().size()][i]),Rect2(x,70,102,24),16)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(18,103)
	scroll.size = Vector2(304,h-116-(24 if message else 0))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	board.add_child(scroll)
	var body := Control.new()
	scroll.add_child(body)
	var y := 0
	if applicants.is_empty():
		y += recruitment_card(body)+(4 if recruit_kind else 10)
	else:
		sim._caption(body,"면접 중인 지원자",Rect2(0,0,282,25),15)
		y += 29
	var roster: Array = all_workers() if not recruit_kind else []
	for group in [applicants,roster]:
		if group.is_empty(): continue
		if is_same(group,roster):
			sim._price_row(body,Rect2(0,y,282,27),payroll(),"coin","직원   ·   월급 합계")
			y += 30
		for p in group:
			var label := "면접"
			if is_same(group,roster):
				if p.has("corner"):
					label = sim.label_of(p.corner)
				else:
					var index := workers.find(p)+1
					label = "%d번 계산대"%(index+1) if index<desks().size() else "발주 담당"
			var row := button(body,Rect2(0,y,294,40),"",card.bind(p))
			sim._tab_style(row,false)
			face(row,p,Rect2(11,3,34,34))
			row.accessibility_name = "%s %s등급 %s"%[p.title,GRADES[grade(p.stats)],label]
			sim._caption(row,p.title,Rect2(58,0,68,40),15).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			sim._caption(row,(KOREAN_GRADES[grade(p.stats)] if p.has("corner") else rank_text(grade(p.stats)))+"등급",Rect2(126,0,58,40),13)
			sim._caption(row,label,Rect2(184,0,105,40),13)
			y += 44
	body.custom_minimum_size = Vector2(294,y-4)
	if message: sim._caption(board,message,Rect2(16,h-34,308,22),12)

func card(p: Dictionary, confirm := false) -> void:
	recruit_kind = p.get("corner","")
	var hired := workers.has(p) or not corner_of(p).is_empty()
	panel("staff_card",230)
	face(board,p,Rect2(20,20,94,100))
	sim._caption(board,p.title,Rect2(15,122,104,27),17)
	for i in 5:
		var y := 18+26*i
		sim._caption(board,["대화","민첩","체력","꼼꼼","행운"][i],Rect2(125,y,40,22),13)
		view.meter(board,Rect2(170,y+5,113,12),p.stats[i]/100.0,["e77f69","4aadd0","87b752","9986ce","f0aa35"][i])
		sim._caption(board,str(p.stats[i]),Rect2(284,y,40,22),13)
	var rank := grade(p.stats)
	sim._price_row(board,Rect2(31,145,278,23),SALARY[rank],"coin","%s등급    월급"%rank_text(rank),16)
	status = sim._caption(board,"",Rect2(12,167,316,19),12)
	button(board,Rect2(19 if hired else 117,187,68 if hired else 106,30),"닫기",show_results if results_ready else hide)
	if hired:
		status.text = "정말 해고할까요?" if confirm else ("발주 담당" if is_orderer(p) else "근무 중")
		button(board,Rect2(191,187,130,30),"해고 확정" if confirm else "해고",decide.bind(p,false) if confirm else card.bind(p,true))
	else:
		selected = p
		status.text = "여기서 일할래요!" if p.progress>=1 else "매력도 %d / %d"%[attraction(),need(p)]

# 계산대가 없는 직원은 발주 담당: 진열 칸의 10% 아래로 줄면 10개씩 자동 발주 (대표님 2026-12-19)
var order_timer := 0.0
func is_orderer(p: Dictionary) -> bool:
	return workers.has(p) and workers.find(p)+1>=desks().size()

func tick_orders(dt: float) -> void:
	if workers.is_empty() or sim.edit_mode: return
	order_timer -= dt
	if order_timer > 0: return
	order_timer = 1.0
	if not workers.any(func(p): return is_orderer(p) and not p.get("returning",false)): return
	for it in sim.ITEMS:
		var id: String = it.id
		if sim.pending.has(id) or not sim.decor.unlocked(id): continue
		var shelf := 0
		for f in sim.furniture:
			if f.has("want"): shelf += f.want.count(id)
		if shelf == 0 or sim._stock_count(id)*10 > shelf: continue
		if sim.money < it.cost: continue
		var keep: String = sim.selected_product
		sim.selected_product = id
		sim._place_order(id,10)
		if keep != id: sim.selected_product = keep
		return
