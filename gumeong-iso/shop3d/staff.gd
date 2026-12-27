extends ColorRect

const Variants = preload("res://shop3d/guest_variants.gd")
const GuestNames = preload("res://shop3d/regulars.gd").NAMES
const StaffView = preload("res://shop3d/staff_view.gd")
const CornerText = preload("res://shop3d/corner_text.gd")
const UIArt = preload("res://shop3d/ui_art.gd")
# 사람 이름 말고 동물 이름 (대표님 2026-12-24). 손님 이름과 겹치지 않게
const NAMES = [
	"콩이","뽀삐","해피","몽이","뭉치","둥이","방울이","복실이","순돌이","누렁이",
	"흰둥이","점순이","쿠키","마루","나비","모찌","라떼","푸딩","탄이","루비",
	"체리","버터","우유","두유","감자","고구마","호빵","찐빵","붕어빵","단팥이",
	"만두","꼬미","쪼꼬미","짱아","땅콩","아몬드","쫀득이","시루","송편","경단",
	"백설기","쑥떡","모나카","와플","도넛","젤리","사탕","솜사탕","비스킷","머핀",
	"타르트","호떡","약밥","식혜","수제비","옥수수","완두","강낭이","팥이","보름이",
	"반달이","초롱이","재롱이","아롱이","다롱이","깨비","통통이","동글이","빵이","토실이",
	"보들이","포근이","꾸꾸","쭈쭈","뿌꾸","미미","모모","나나","루루","토토",
	"포포","보보","두두","무무","치치","동동이","촐랑이","깡총이","덜렁이","느긋이",
	"반짝이","샛별이","은하","무지개","이슬이","꼬물이","쫑알이","몽글이","보송이","뽀송이"
]

const GRADES = ["F","E","D","C","B","A","S"]
const SALARY = [2500,4500,6500,10000,27000,36000,54000]
const NEED = [0,0,0,20,40,70,100]
const RATES = [[10,30,35,17,8,0,0],[0,0,0,0,35,50,15],[0,0,0,0,20,50,30]]
# 전단지는 가게가 커질수록 높은 등급이 잘 나옴: 구멍가게·편의점·중형마트·대형마트 (대표님 2026-12-19)
const FLYER = [[50,30,10,8,2,0,0],[30,35,20,10,5,0,0],[15,30,30,17,8,0,0],[5,20,35,25,12,3,0]]
const PRICE = [2000,15,25]
## 가게마다 둘 수 있는 알바 수: 구멍가게·편의점·중형마트·대형마트·백화점. 코너 알바는 따로 (대표님 2026-12-25)
const LIMIT := [1,3,5,8,10]
const POST_TITLES = ["전단지 배포","SNS 게시물","인터넷 채용공고"]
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
	"belt_counter":22,"cvs_counter":17,"cvs_shelf":12,"cvs_fridge":19,
	"wall_calendar":2,"wall_clock":3,"pendulum_clock":8,"wood_window":5,
	"shelf_metal":6,"shelf_double":18,"shelf_wall":16,"shelf_endcap":4,"shelf_candy":2,
	"fridge_double":8,"fridge_triple":24,"freezer_icecream":20,"freezer_upright":9,
	"bakery_case":13,"produce_stand":14,"warmer":11,"basket_stack":4,
	"coffee_counter":15,"magazine_rack":6,"microwave_counter":10,"recycling_station":5,
	"slush_counter":14,"umbrella_stand":3,"snack_table":12,"arcade":5,"claw_machine":13}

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

## 예전 저장의 사람 이름을 동물 이름으로 바꾼다. 같은 직원은 켤 때마다 같은 이름
func pet_name(p: Dictionary) -> void:
	if p.is_empty() or p.title in NAMES: return
	var used := (all_workers()+applicants).map(func(w): return w.title)
	var i: int = absi(hash(p.title))%NAMES.size()
	while NAMES[i] in used: i=(i+1)%NAMES.size()
	p.title = NAMES[i]

func all_workers() -> Array:
	var list := workers.duplicate()
	for f in sim.furniture:
		if f.has("employee") and not f.employee.is_empty(): list.append(f.employee)
	return list

func interview_kind() -> String:
	return "" if applicants.is_empty() else applicants[0].get("corner","")

func _ticket_icon(row: HBoxContainer, area: Vector2) -> void:
	var icon: TextureRect = row.get_node("Icon")
	icon.custom_minimum_size = area
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_theme_constant_override("separation",4)

func rank_text(rank: int) -> String:
	return GRADES[rank]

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
	color = sim.Storefront.DIM   # 다른 창과 같은 어둠
	sim.center_overlay(self)
	hide()
	dot = sim.staff_alert  # 메뉴의 직원 고용 칸 빨간 점 (세로·가로 화면 모두)
	sync()
	shop.add_child(view)
	for p in workers+applicants: pet_name(p)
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

func limit() -> int: return LIMIT[mini(sim.merchant.stage(),LIMIT.size()-1)]

# 저녁 7시가 되면 알바는 보던 손님까지 마치고 퇴근, 아침 9시에 출근한다. 밤에는 사장님 혼자 (대표님 2026-12-26)
const OFF_WORK := 19.0
const TIRED := 14.0   # 체력이 낮으면 오후부터 계산이 느려진다 (예전에는 밤)

func night() -> bool: return sim.hour() >= OFF_WORK

## 새 일을 맡길 수 없는 알바: 출근하는 길이거나, 퇴근했거나, 퇴근할 시간
func away(p: Dictionary) -> bool:
	return p.get("returning",false) or p.get("off",false) or night()

## 직원이 지키고 있는 코너
func manned(f: Dictionary) -> bool:
	return not f.employee.is_empty() and not away(f.employee)

func payroll() -> int:
	var amount := 0
	for w in all_workers(): amount += SALARY[grade(w.stats)]
	return amount

func fixture_charm(f: Dictionary) -> int:
	if sim.Corner.GOODS.has(f.kind): return charm_of(f.kind) + sim.Corner.CHARM_STEP * f.stars
	return charm_of(f.kind) + f.get("stars",0)

## 같은 가구가 여럿이어도 매력도는 한 번만 센다 (대표님 2026-12-26). 코너는 종류마다 하나뿐이다
func attraction() -> int:
	var best := {}
	var score := 0
	for id in sim.decor.built:
		score += charm_of(id)
	for f in sim.furniture:
		if sim.Corner.GOODS.has(f.kind):
			score += fixture_charm(f)
			continue
		var id: String = f.kind if f.kind == sim.BELT else sim.Upgrade.line(f.kind)   # 나무 진열대와 신형 진열대가 같이 있으면 좋은 쪽만
		best[id] = maxi(best.get(id,0),fixture_charm(f))
	for id in best: score += best[id]
	return maxi(0,score - shop.delivery.stocker.cleaner.charm_loss())

func need(person: Dictionary) -> int:
	return NEED[grade(person.stats)] * (2 if sim.merchant.expanded else 1)

func desks() -> Array:
	var result: Array = sim.furniture.filter(func(f): return sim.is_counter(f))
	result.sort_custom(func(a,b): return a.get("floor",1)<b.get("floor",1))
	return result

func idle_desk(level := 1) -> Dictionary:
	var counters := desks()
	var count := mini(counters.size(),workers.size()+1)
	for i in count:
		var index := (turn+i)%count
		if index==0:
			if level==1 and sim.checkout.is_empty():
				turn = 1
				return {}
			continue
		if away(workers[index-1]) or shop.delivery.stocker.assigned(workers[index-1]): continue
		var desk: Dictionary = counters[index]
		if desk.get("floor",1)!=level: continue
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
	return duration * (1.0 - sim.Upgrade.checkout_cut(desk.kind,desk.stars) / 100.0)

func fill_factor(worker := {}) -> float:
	if not worker.is_empty(): return 1.0-clampi(worker.stats[3],0,100)/200.0
	var best := 0
	for w in workers: best = maxi(best,w.stats[3])
	return 1.0-best/200.0

## 메뉴의 직원 고용이 열렸는지. 구멍가게에서 알바를 뽑을 돈이 모일 때까지 잠겨 있다 (대표님 2026-12-27)
func opened() -> bool:
	var done: Dictionary = sim.decor.guide.done
	return not shop.tutorial.enabled or sim.cheat or sim.merchant.expanded or done.has("staff") or done.has("staff_open") or not workers.is_empty() or not applicants.is_empty()

func post(level: int) -> void:
	if not applicants.is_empty(): return
	if recruit_kind:
		var target := assignment(recruit_kind)
		if target.is_empty() or not target.employee.is_empty(): return
	elif workers.size() >= limit():   # 이미 있는 직원은 그대로 두고 새로 뽑는 것만 막는다
		sim.notice.warn("알바 자리가 다 찼어요","menu_staff")
		return
	var ticket: bool = level>0 and sim.merchant.tickets>0
	var price: int = PRICE[level]
	if not ticket and (sim.money if level==0 else sim.decor.gems)<price:
		sim.notice.lack(level>0)
		return
	var names := NAMES.filter(func(n): return not GuestNames.values().has(n))
	var looks: Array = sim.STAFF_CANDIDATES.duplicate()
	for w in all_workers():
		names.erase(w.title)
		looks.erase(w.look)
	if names.size()<3 or looks.size()<3:
		sim.notice.warn("지원할 수 있는 동물이 부족해요","menu_staff")
		return
	names.shuffle()
	looks.shuffle()
	if ticket: sim.merchant.tickets -= 1
	elif level==0: sim.money -= price
	else: sim.decor.gems -= price
	for i in 3:
		applicants.append({"look":looks[i],"title":names[i],"stats":generate(roll(rates(level),randi_range(0,99))),"progress":0.0})
		if recruit_kind: applicants.back().corner = recruit_kind
	# 첫 면접에는 바로 뽑을 수 있는 동물이 꼭 하나는 온다. 안내가 막히지 않게
	if shop.tutorial.rush_step == "staff" and applicants.all(func(p): return need(p) > 0): applicants[0].stats = generate(2)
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
		set_status("저장하지 못했어요")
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
				sim.notice.lack(true)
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
		set_status("저장하지 못했어요")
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
		if refused: set_status("%s님이 설득을 거절했어요"%person.title)
		return
	results_ready = false
	hide()

func hit(point: Vector2) -> bool:
	var person: Dictionary = view.pick(point)
	if person.is_empty(): return false
	card(person)
	return true

func panel(art: String, h: float, w := 340.0) -> void:
	if board:
		board.hide()
		board.queue_free()
	selected = {}
	board = sim._art(self,art,Rect2(roundf((360-w)/2),roundf((sim.SH-h)/2),w,h))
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
	# 시안과 같은 틀 (2026-12-22): 모집 방법마다 밝은 카드 한 장
	# 전단지 한 장 밑에 다이아 공고 두 장을 나란히: 끌지 않아도 다 보인다 (대표님 2026-12-24 설명 글 뺌)
	var count_of := func(level: int) -> int: return GRADES.size()-rates(level).count(0)
	var first: int = 38+20*count_of.call(0)
	var second: int = 38+20*maxi(count_of.call(1),count_of.call(2))
	var inner := first+4+second
	panel("menu_panel",inner+38,384)
	UIArt.place(board,sim.SH,inner)
	var heading: Label = sim._sheet_header(board,"직원 고용 안내",open.bind(message,recruit_kind))
	for level in RATES.size():
		var w := 352.0 if level==0 else 174.0
		var sheet := art_panel(board,Rect2(16 if level<2 else 194,24 if level==0 else 28+first,w,first if level==0 else second),UIArt.card_box())
		sim._caption(sheet,post_title(level),Rect2(14,6,w-70,22),14).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		sim._price_row(sheet,Rect2(w-74,6,60,22),PRICE[level],"coin" if level==0 else "diamond","",13).alignment = BoxContainer.ALIGNMENT_END
		var line := 31
		for j in range(GRADES.size()-1,-1,-1):
			var rate: int = rates(level)[j]
			if rate == 0: continue
			grade_chip(sheet,Rect2(14,line,18,16),j,rank_text(j))
			view.meter(sheet,Rect2(42,line+3,w-(106 if level==0 else 92),10),rate/100.0,GRADE_COLORS[j])
			sim._caption(sheet,"%d%%"%rate,Rect2(w-50,line,36,16),12).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			line += 20
	UIArt.dress(board,heading)
	CornerText.center(board)

func show_results() -> void:
	recruit_kind = interview_kind()
	results_ready = true
	var inner := UIArt.ROW_STEP*applicants.size()+20
	panel("menu_panel",inner+38,384)
	UIArt.place(board,sim.SH,inner)
	var heading: Label = sim._sheet_header(board,sim.label_of(recruit_kind)+" 알바 결과" if recruit_kind else "알바 결과",close_results)
	for i in applicants.size():
		var p: Dictionary = applicants[i]
		var line := UIArt.list_row(board,24+UIArt.ROW_STEP*i)
		line.position.x = 16
		UIArt.picture(line,UIArt.CIRCLE,Rect2(8,5,36,36))
		face(line,p,Rect2(10,6,32,32))
		var full: bool = p.progress>=1.0
		var percent := 100 if full else mini(99,roundi(p.progress*100))
		sim._caption(line,p.title,Rect2(54,4,90,20),15).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var pay: HBoxContainer = sim._price_row(line,Rect2(146,4,100,20),SALARY[grade(p.stats)],"coin","월급",12)   # 고용하기 전에 월급을 안다
		pay.alignment = BoxContainer.ALIGNMENT_END
		sim._catalog_price(pay,13)
		# 만족도 · 색 막대 · 숫자 한 줄 (대표님 2026-12-25)
		sim._caption(line,"만족도",Rect2(54,24,40,18),12).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var mood := view.meter(line,Rect2(94,28,112,10),percent/100.0,view.mood_color(percent/100.0))
		sim._caption(line,"%d%%"%percent,Rect2(208,24,38,18),12).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		mood.accessibility_name = "만족도 %d%%"%percent
		var row := Button.new()
		row.flat = true
		row.size = Vector2(250,46)
		row.accessibility_name = p.title+" 직원 카드"
		row.pressed.connect(card.bind(p))
		line.add_child(row)
		var action := button(line,Rect2(264,9,80,28),"",decide.bind(p,true))
		UIArt.button(action)
		if full:
			action.accessibility_name = "고용"
			var hire: Label = sim._caption(action,"고용",Rect2(0,0,80,28),14)
			hire.set_meta("even_ink",true)
			UIArt.orange_text(hire)
		else:
			var ask: HBoxContainer = sim._price_row(action,Rect2(0,0,80,28),persuade_cost(p),"diamond","설득",13)
			action.accessibility_name = "설득 다이아 %d개"%persuade_cost(p)
			for part in ask.get_children():
				if part is Label: UIArt.orange_text(part)
	status = sim._caption(board,"닫으면 남은 지원자는 고용할 수 없어요",Rect2(16,24+inner-20,352,20),12)
	UIArt.dress(board,heading)
	CornerText.center(board)


func turn_post(step: int) -> void:
	post_index = wrapi(post_index+step,0,RATES.size())
	open("",recruit_kind)

## 한 줄이 칸보다 길면 띄어쓰기에서 두 줄로 나눠 가운데 정렬
func two_lines(parent: Control, text: String, area: Rect2, px: int, color := "") -> void:
	var probe: Label = sim._caption(parent,text,area,px)
	var font := probe.get_theme_font("font")
	probe.free()
	var lines := [text]
	if font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > area.size.x:
		var cut := -1
		for i in text.length():
			if text[i]==" " and (cut<0 or absi(i*2-text.length())<absi(cut*2-text.length())): cut = i
		if cut > 0: lines = [text.substr(0,cut),text.substr(cut+1)]
	var h := area.size.y/lines.size()
	for i in lines.size():
		var l: Label = sim._caption(parent,lines[i],Rect2(area.position.x,area.position.y+h*i,area.size.x,h),px)
		if color != "": l.add_theme_color_override("font_color",Color(color))

## 등급 글자 한 칸 (등급 색 바탕에 흰 글씨)
func grade_chip(parent: Control, area: Rect2, rank: int, text := "") -> void:
	var box = UIArt.info_row()
	box.tint = Color(GRADE_COLORS[rank]).darkened(0.2)
	box.scale = 0.12
	var chip := art_panel(parent,area,box)
	chip.name = "GradeBadge"
	chip.accessibility_name = GRADES[rank]+"등급"
	sim._caption(chip,text if text else GRADES[rank],Rect2(Vector2.ZERO,area.size),12).add_theme_color_override("font_color",Color("fffaf0"))

## 왼쪽 카드: 모집 방법 한 장 (시안 2026-12-22)
func recruitment_card(sheet: Control, message: String) -> void:
	var i := post_index
	sim._caption(sheet,post_title(i),Rect2(12,8,130,20),14).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var page: Label = sim._caption(sheet,"%d/%d"%[i+1,RATES.size()],Rect2(142,8,28,20),12)
	page.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	page.add_theme_color_override("font_color",Color("8c7058"))
	# 설명 글 없이 그림을 크게. 돈이 모자란 것 같은 알림이 있을 때만 그림을 줄이고 그 밑에 쓴다 (대표님 2026-12-24)
	var tall := 66 if message else 91
	var scene := art_panel(sheet,Rect2(10,31,162,tall),UIArt.info_row())
	var art := UIArt.picture(scene,POST_ART[i],Rect2(23,3,116,tall-6))
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	for step in [-1,1]:
		var arrow := UIArt.picture_button(sheet,UIArt.PREV if step<0 else UIArt.NEXT,Rect2(14 if step<0 else 146,31+roundf(tall/2.0)-11,22,22),"이전 모집 방법" if step<0 else "다음 모집 방법",6)
		arrow.name = "Previous" if step<0 else "Next"
		arrow.pressed.connect(turn_post.bind(step))
	if message: two_lines(sheet,message,Rect2(8,99,166,26),11,"c94f45")
	var count: int = GRADES.size()-rates(i).count(0)
	var x := roundf((182-46-count*19+3)/2.0)
	sim._caption(sheet,"지원 등급",Rect2(x,128,40,16),11)
	x += 46
	for j in GRADES.size():
		if not rates(i)[j]: continue
		grade_chip(sheet,Rect2(x,128,16,16),j,rank_text(j))
		x += 19
	var action := button(sheet,Rect2(17,150,148,30),"",post.bind(i))
	action.name = "Recruit"
	UIArt.button(action)
	UIArt.orange_text(sim._caption(action,"모집하기",Rect2(12,0,62,26),14))
	action.accessibility_name = post_title(i)+" 모집하기 "
	if i>0 and sim.merchant.tickets>0:
		var use: HBoxContainer = sim._price_row(action,Rect2(76,0,60,26),1,"ticket_staff","",14)
		_ticket_icon(use,Vector2(32,20))
		UIArt.orange_text(use.get_node("Amount"))
		action.accessibility_name += "공고권 1장"
	else:
		var price: HBoxContainer = sim._price_row(action,Rect2(76,0,60,26),PRICE[i],"coin" if i==0 else "diamond","",14)
		action.accessibility_name += price.accessibility_name
		UIArt.orange_text(price.get_node("Amount"))

## 직원·지원자 줄을 세 줄씩 딱 맞게 보여 주는 목록
func people_list(parent: Control, area: Rect2, people: Array) -> void:
	const STEP := 44
	var scroll := ScrollContainer.new()
	scroll.position = area.position
	scroll.size = area.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	preload("res://shop3d/drag_scroll.gd").attach(scroll,null,STEP)
	var list := Control.new()
	list.custom_minimum_size = Vector2(area.size.x,maxi(STEP*people.size()-3,0))
	scroll.add_child(list)
	for i in people.size():
		var p: Dictionary = people[i]
		var label := "면접"
		if p.has("corner"): label = sim.label_of(p.corner)
		elif p in workers:
			var index := workers.find(p)+1
			label = "%d번 계산대"%(index+1) if index<desks().size() else "발주 담당"
		if p in applicants: label = "면접"
		var row := button(list,Rect2(0,STEP*i,area.size.x,41),"",card.bind(p))
		row.texture_filter = UIArt.FILTER
		for state in ["normal","hover","pressed","disabled","focus","hover_pressed"]: row.add_theme_stylebox_override(state,UIArt.card_box())
		UIArt.picture(row,UIArt.CIRCLE,Rect2(8,6,29,29))
		face(row,p,Rect2(10,7,25,25))
		row.accessibility_name = "%s %s등급 %s"%[p.title,GRADES[grade(p.stats)],label]
		sim._caption(row,p.title,Rect2(44,3,area.size.x-52,18),13).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		grade_chip(row,Rect2(44,20,16,15),grade(p.stats))
		var place := art_panel(row,Rect2(area.size.x-81,20,73,15),UIArt.tag_box())
		sim._caption(place,label,Rect2(0,0,73,15),10)

func open(message := "", kind := "") -> void:
	recruit_kind = kind if applicants.is_empty() else interview_kind()
	if not applicants.is_empty() and kind != recruit_kind and kind:
		message = "진행 중인 면접이 끝나면 모집할 수 있어요"
	if results_ready:
		show_results()
		return
	# 시안(2026-12-22): 위에 숫자 세 칸, 왼쪽에 모집 방법, 오른쪽에 직원 목록. 스크롤 없이 한눈에
	const INNER := 245
	panel("menu_panel",INNER+38,384)
	UIArt.place(board,sim.SH,INNER)
	var heading: Label = sim._sheet_header(board,sim.label_of(recruit_kind)+" 고용" if recruit_kind else "직원 고용",hide,show_rates.bind(message))
	for i in 3:
		var cell := art_panel(board,Rect2(16+i*120,24,112,50),UIArt.card_box())
		art_panel(cell,Rect2(4,4,104,18),UIArt.info_row())
		sim._caption(cell,["매력도","공고권","직원"][i],Rect2(4,4,104,18),12).add_theme_color_override("font_color",Color("8c5a34"))
		if i==1:
			var held: HBoxContainer = sim._price_row(cell,Rect2(4,22,104,25),sim.merchant.tickets,"ticket_staff","",18)
			_ticket_icon(held,Vector2(28,19))
			held.accessibility_name = "공고권 %d장" % sim.merchant.tickets
			continue
		sim._caption(cell,str([attraction(),0,all_workers().size() if recruit_kind else "%d / %d" % [workers.size(),limit()]][i]),Rect2(4,22,104,25),18)
	var left := art_panel(board,Rect2(16,81,182,188),UIArt.card_box())
	left.mouse_filter = Control.MOUSE_FILTER_PASS
	if applicants.is_empty(): recruitment_card(left,message)
	else:
		sim._caption(left,"면접 중인 지원자",Rect2(0,8,182,20),14)
		people_list(left,Rect2(8,31,166,129),applicants)
		if message: two_lines(left,message,Rect2(8,161,166,24),11,"c94f45")
	var right := art_panel(board,Rect2(204,81,164,188),UIArt.info_row())
	right.mouse_filter = Control.MOUSE_FILTER_PASS
	var roster := all_workers()
	sim._caption(right,"직원 목록 (%d명)"%roster.size(),Rect2(0,8,164,18),14)
	var pay := art_panel(right,Rect2(8,29,148,20),UIArt.tag_box(Color(0.95,0.9,0.84)))
	sim._catalog_price(sim._price_row(pay,Rect2(0,0,148,20),payroll(),"coin","직원 월급 합계",11),13)
	if roster.is_empty(): sim._caption(right,"아직 직원이 없어요",Rect2(0,54,164,129),12).add_theme_color_override("font_color",Color("8c7058"))
	else: people_list(right,Rect2(8,54,148,129),roster)
	UIArt.dress(board,heading)
	UIArt.help_beside(board,heading)
	board.get_node("Help").name = "staff_help"
	CornerText.center(board)


# 직원 카드: 대표님이 고른 시안(2026-12-22)과 같은 치수. 왼쪽 카드에 얼굴·이름·등급·월급,
# 오른쪽 카드에 능력 다섯 줄, 오른쪽 아래에 빨간 해고. 발주 맡은 직원은 왼쪽 아래에 "자동 발주" 스위치.
const STAT_NAMES := ["대화","민첩","체력","꼼꼼","행운"]
const STAT_BARS := ["f0685e","4a9be6","5cb85c","a274d6","f7ac35"]
const STAT_INKS := ["c94f45","3a72b0","4b9147","7b55ae","bd7f28"]
func card(p: Dictionary, confirm := false) -> void:
	recruit_kind = p.get("corner","")
	var hired := workers.has(p) or not corner_of(p).is_empty()
	panel("staff_card",262,348)
	board.position.y += 4   # 나무 간판이 위로 나가는 만큼
	sim._close_button(board,show_results if results_ready else hide)
	var heading: Label = sim._caption(board,"직원 정보",Rect2(),18)
	var ink: Color = sim.Storefront.TEXT
	var rank := grade(p.stats)
	# 왼쪽 카드
	var left := art_panel(board,Rect2(18,28,118,218),UIArt.card_box())
	var photo := art_panel(left,Rect2(5,5,108,124),UIArt.info_row())
	UIArt.picture(photo,body_photo(p,hired),Rect2(0,10,108,104))
	sim._caption(left,p.title,Rect2(5,134,108,26),18).add_theme_color_override("font_color",ink)
	grade_tag(left,Rect2(38,163,42,19),rank)
	var pay_box := art_panel(left,Rect2(5,189,108,24),UIArt.info_row())
	var pay: HBoxContainer = sim._price_row(pay_box,Rect2(0,0,108,24),SALARY[rank],"coin","월급:",13)
	sim._catalog_price(pay,14)
	# 오른쪽 카드: 이름은 막대 위에, 숫자는 오른쪽에 막대와 같은 계열 색으로
	var right := art_panel(board,Rect2(149,28,181,181),UIArt.card_box())
	for i in 5:
		var y := 1+35*i
		if i > 0: rule(right,Rect2(8,y,165,1))
		var label: Label = sim._caption(right,STAT_NAMES[i],Rect2(10,y+4,60,16),12)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.add_theme_color_override("font_color",ink)
		view.meter(right,Rect2(10,y+21,132,10),p.stats[i]/100.0,STAT_BARS[i])
		sim._caption(right,str(p.stats[i]),Rect2(145,y+9,34,18),14).add_theme_color_override("font_color",Color(STAT_INKS[i]))
	# 맨 아래 줄
	status = sim._caption(board,"",Rect2(149,217,181,29),13)
	status.set_meta("live_text",true)   # 나중에 글씨가 바뀌므로 아래에서 따로 맞춤
	status.add_theme_color_override("font_color",ink)
	if hired:
		status.text = "정말 해고할까요?" if confirm else ""
		status.size.x = 105
		status.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var fire := button(board,Rect2(260,217,70,29),"해고",decide.bind(p,false) if confirm else card.bind(p,true))
		UIArt.button(fire,false,UIArt.BTN_RED,Color(0.97,0.84,0.72))   # 시안의 주홍빛 빨강
		fire.accessibility_name = "해고 확정" if confirm else "해고"
		for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]: fire.add_theme_color_override(state,Color("fff8e6"))
		fire.add_theme_color_override("font_outline_color",Color("8f2b22"))
		fire.add_theme_constant_override("outline_size",4)
		fire.add_theme_font_size_override("font_size",14)
		var word := CornerText.caption(fire)
		word.add_theme_color_override("font_outline_color",Color("8f2b22"))
		word.add_theme_constant_override("outline_size",3)
		if not confirm and is_orderer(p): auto_switch(board,Vector2(149,217),p)
	else:
		selected = p
		status.text = "여기서 일할래요!" if p.progress>=1 else "매력도 %d / %d"%[attraction(),need(p)]
	UIArt.dress(board,heading)
	CornerText.center(board)
	CornerText.center(board,[status])

## 전신 사진 (시안): 가게에 있는 3D 동물을 따로 한 번만 찍어 둔다
var photos := {}
func body_photo(p: Dictionary, hired: bool) -> Texture2D:
	var key := "%s%s" % [p.look,hired]
	if photos.has(key): return photos[key]
	var shot := SubViewport.new()
	shot.size = Vector2i(432,416)
	shot.transparent_bg = true
	shot.own_world_3d = true
	shot.msaa_3d = Viewport.MSAA_4X
	shot.render_target_update_mode = SubViewport.UPDATE_ONCE
	sim.decor.add_child(shot)
	var actor: Node3D = shop.model(p.look,shot)
	if hired: view.Variants.set_employed(actor,true)
	actor.rotation.y = 0.2
	var cam := Camera3D.new()
	shot.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.rotation_degrees = Vector3(-6,0,0)
	var bounds := AABB()
	var first := true
	for part in shot.find_children("*","MeshInstance3D",true,false):
		if not part.is_visible_in_tree(): continue
		var box: AABB = (cam.transform.inverse()*part.global_transform)*part.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	cam.size = maxf(bounds.size.y,bounds.size.x*416.0/432.0)*1.04
	cam.position = cam.basis*(bounds.get_center()+Vector3.BACK*20)
	cam.environment = Environment.new()
	cam.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color = Color.WHITE
	cam.environment.ambient_light_energy = 0.7
	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-40,-30,0)
	key_light.light_energy = 0.5
	shot.add_child(key_light)
	photos[key] = shot.get_texture()
	return photos[key]

## 제미나이 그림 판 하나
func art_panel(parent: Control, area: Rect2, box: StyleBox) -> Panel:
	var p := Panel.new()
	p.position = area.position
	p.size = area.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.texture_filter = UIArt.FILTER
	p.add_theme_stylebox_override("panel",box)
	parent.add_child(p)
	return p

## 가는 구분선 (베이지 칸 그림의 가운데를 얇게)
func rule(parent: Control, area: Rect2) -> void:
	var line := AtlasTexture.new()
	line.atlas = UIArt.PANEL
	line.region = Rect2(40,40,8,40)
	UIArt.picture(parent,line,area).modulate = Color(0.9,0.85,0.78)

## 등급 색 꼬리표에 흰 글씨 "E 등급"
func grade_tag(parent: Control, area: Rect2, rank: int) -> void:
	var box = UIArt.info_row()
	box.tint = Color(GRADE_COLORS[rank]).darkened(0.28)
	box.scale = 0.12
	var tag := art_panel(parent,area,box)
	tag.name = "GradeBadge"
	tag.accessibility_name = GRADES[rank]+"등급"
	var label: Label = sim._caption(tag,GRADES[rank]+" 등급",Rect2(Vector2.ZERO,area.size),12)
	label.add_theme_color_override("font_color",Color("fffaf0"))
	label.add_theme_constant_override("outline_size",0)

## 상태 글씨를 바꾸고 글자 외곽 기준으로 다시 맞춘다
func set_status(text: String) -> void:
	if not is_instance_valid(status): return
	status.text = text
	CornerText.center(status.get_parent(),[status])

## 흰 둥근 네모 안에 등급 글자는 등급 색, "등급"은 진한 글씨
func grade_badge(parent: Control, area: Rect2, rank: int) -> Panel:
	var badge := Panel.new()
	badge.name = "GradeBadge"
	badge.position = area.position
	badge.size = area.size
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.texture_filter = UIArt.FILTER
	badge.add_theme_stylebox_override("panel",UIArt.info_row())   # 흰 코드 네모 대신 그림 칸
	parent.add_child(badge)
	var parts := [[GRADES[rank],Color(GRADE_COLORS[rank]).darkened(0.42)],["등급",sim.Storefront.TEXT]]
	var px := 14
	var widths: Array[float] = []
	var total := 0.0
	for part in parts:
		var probe: Label = sim._catalog_caption(badge,part[0],Rect2(),px)
		var w: float = probe.get_theme_font("font").get_string_size(part[0],HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		probe.free()
		widths.append(w)
		total += w
	var left := roundf((area.size.x-total)/2.0)
	for i in parts.size():
		var piece: Label = sim._catalog_caption(badge,parts[i][0],Rect2(left,0,ceilf(widths[i]),area.size.y),px)
		piece.add_theme_color_override("font_color",parts[i][1])
		# 등급 글자는 테두리 대신 같은 색을 진하게 해서 샌드 칸 위에서 또렷하게 (2026-12-22)
		piece.add_theme_constant_override("outline_size",0)
		piece.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		piece.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		piece.set_meta("live_text",true)
		left += widths[i]
	badge.accessibility_name = GRADES[rank]+"등급"
	CornerText.center_group(badge)
	return badge

## 자동 발주 켜기·끄기 스위치 (켜면 진열 칸 10% 아래 물건을 10개씩 알아서 주문)
func auto_switch(parent: Control, at: Vector2, p: Dictionary) -> void:
	var on: bool = p.get("auto_order",true)
	var title: Label = sim._catalog_caption(parent,"자동 발주",Rect2(at.x,at.y,60,28),13)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("outline_size",0)
	var sw := Button.new()
	sw.name = "AutoOrder"
	sw.flat = true
	sw.focus_mode = Control.FOCUS_NONE
	sw.position = at + Vector2(64,3)
	sw.size = Vector2(40,22)
	sw.accessibility_name = "자동 발주 " + ("켜짐" if on else "꺼짐")
	parent.add_child(sw)
	sw.draw.connect(func():
		# 대표님 2026-12-22: 이 스위치는 예전 모양(초록 바탕, 흰 동그라미)이 더 낫다
		var track := StyleBoxFlat.new()
		track.bg_color = Color("5dbfa6") if on else Color("cfc3b3")
		track.set_corner_radius_all(11)
		track.anti_aliasing = true
		sw.draw_style_box(track,Rect2(Vector2.ZERO,sw.size))
		sw.draw_circle(Vector2(29 if on else 11,11),8.0,Color.WHITE,true,-1.0,true))
	sw.pressed.connect(func():
		p.auto_order = not p.get("auto_order",true)
		sim.decor.save()
		card(p))

# 계산대가 없는 직원은 발주 담당: 진열 칸의 10% 아래로 줄면 10개씩 자동 발주 (대표님 2026-12-19)
var order_timer := 0.0
func is_orderer(p: Dictionary) -> bool:
	return workers.has(p) and workers.find(p)+1>=desks().size()

func tick_orders(dt: float) -> void:
	if workers.is_empty() or sim.edit_mode: return
	order_timer -= dt
	if order_timer > 0: return
	order_timer = 1.0
	if not workers.any(func(p): return is_orderer(p) and not away(p) and p.get("auto_order",true)): return
	var target := ""
	var best := -1
	for it in sim.ITEMS:
		var id: String = it.id
		if sim.pending.has(id) or not sim.decor.unlocked(id): continue
		var sold: int = sim.units_sold.get(id,0)
		if sold <= best: continue
		var shelf := 0
		for f in sim.furniture:
			if f.has("want"): shelf += f.want.count(id)
		if shelf == 0 and sold == 0: continue
		if sim._stock_count(id)*10 > shelf: continue
		# 기존 묶음과 다른 배송이 예약한 빈 묶음까지 반영한다.
		var amount: int = sim._order_amount(id,10)
		if amount <= 0 or sim.money < amount*it.cost: continue
		target = id
		best = sold
	if target == "": return
	var keep: String = sim.selected_product
	sim.selected_product = target
	sim._place_order(target,10)
	if keep != target: sim.selected_product = keep
