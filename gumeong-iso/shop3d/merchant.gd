extends Node3D

const Lot := preload("res://shop3d/mart_parking.gd")
const UIArt = preload("res://shop3d/ui_art.gd")
const Gifts = preload("res://shop3d/home/goods.gd")
const GIFT_PRICE := 10   # 단골 선물 가구: 한 해에 하나 (대표님 2026-12-24)

const SHOW_FAST_FORWARD := false  # 배속은 설정 창으로 옮김 (대표님 2026-12-17)
const EXTRA_ROWS := 2
const EXTRA_COLS := 1      # 뒤로 2줄 + 오른쪽 1칸 → 8×9
const PERMIT_PRICE := 12     # 확장권 다이아
# 2026-12-25 대표님: 발주만 빼고 돈 드는 건 전부 빠듯하게 (예전 5만·90만·400만·층마다 200만씩, 가구는 절반~십분의 일)
const BUILD_COST := 30000    # 1만2천은 너무 쌈 (대표님 2026-12-26). 착공비 (공사 1달). 편의점까지 20분쯤 (초반 휘몰아치기, 대표님 2026-12-26. 예전 7만·2달·확장권 35·연구권 5)
const MART_PERMIT_PRICE := 150
const MART_BUILD_COST := 750000   # 100만은 너무 빡셈, 75만으로 (대표님 2026-12-26).  # 130만은 강화도 하는 판에서 편의점만 5~7년이라 내림 (2026-12-25 자동 아홉 판)
const LARGE_MART_PERMIT_PRICE := 200   # 300 → 250 → 200. 돈 400만보다 다이아가 늘 3~6달 늦게 모여서 (2026-12-24 다시 잼)
const LARGE_MART_BUILD_COST := 1500000   # 중형은 짧게, 편의점·대형은 길게 (대표님 2026-12-25). 350만이면 중형에만 평균 54달
const MAX_STAGE := 4
# 임시 백화점 확장 및 증축 값
const DEPT_PERMIT := 600
const DEPT_COST := 25000000
const DEPT_MONTHS := 8
const FLOOR_COST := {2:3000000,3:6000000,4:9000000,5:12000000}
const FLOOR_MONTHS := 2
var department := false
var department_open := false   # 백화점은 나중에 연다. 지도에 "업데이트 예정" (대표님 2026-12-23)
var floors := 1
var adding_floor := false

func floor_limit() -> int:
	return 5 if department else (3 if large_mart else 1)

func floor_cost() -> int:
	return FLOOR_COST.get(floors+1,0)

func start_floor() -> void:
	if floors >= floor_limit() or remaining > 0 or sim.money < floor_cost() or sim.edit_mode: return
	adding_floor = true
	sim.money -= floor_cost()
	remaining = duration()
	if not decor.save():
		sim.money += floor_cost()
		remaining = 0
		adding_floor = false
		return
	scaffold()
	works.pose(remaining,duration(),0)
	decor.modal.hide()
	decor.refresh()
	sim._refresh_ui()

const SPECIAL := ["jjondeugi","dalgona","apollo","ppopai","ttakji","marbles","gonggi","paperdoll","yoyo","bubbles","gum"]
# 표시명, 설치비, 보관 종류, 모델 자리 수
const FURNITURE := {
	"shelf_metal":["철제 진열대",1800,"shelf",40],
	"shelf_double":["철제 양면 진열대",18000,"shelf",80],
	"shelf_wall":["철제 벽면 진열대",12000,"shelf",60],
	"shelf_endcap":["작은 철제 진열대",1200,"shelf",20],
	"shelf_candy":["사탕 진열대",800,"shelf",12],
	"fridge_double":["중고 2문 냉장고",3000,"fridge",10],
	"fridge_triple":["신형 3문 냉장고",15000,"fridge",15],
	"freezer_icecream":["신형 아이스크림 냉동고",18000,"freezer",20],
	"freezer_upright":["중고 세로 냉동고",4000,"freezer",10],
	"bakery_case":["빵 진열장",5000,"shelf",20],
	"produce_stand":["농산물 진열대",6000,"shelf",20],
	"warmer":["온장고",25000,"warmer",20],  # 핫바·따뜻한 캔커피 (대표님 2026-12-17)
	"basket_stack":["장바구니",2000,"",0],
	"coffee_counter":["커피 머신",25000,"coffee",10],
	"magazine_rack":["잡지대",5000,"magazine",10],
	"microwave_counter":["전자레인지",5000,"",0],
	"recycling_station":["분리수거함",3000,"",0],
	"slush_counter":["슬러시 기계",25000,"slush",10],
	"umbrella_stand":["우산꽂이",3000,"umbrella",6],
	"snack_table":["편의점 테이블 세트",10000,"",0],
	"arcade":["옛날 오락기",2500,"",0],
	"claw_machine":["인형뽑기",10000,"",0]
}
# 백화점 5층을 다 올리면 해마다 한 세트씩 파는 외벽 광고 (대표님 2026-12-22): 이름, 다이아
const ADS := {
	"ad_coat":["가을 코트 광고",300],
	"ad_shoes":["나의 키 운동화 광고",300],
	"ad_beauty":["다옴 화장품 광고",400],
	"ad_jewel":["티아라와 귀 보석 광고",500],
	"ad_gift":["겨울 선물 광고",500]
}
var ad := ""        # 지금 걸린 광고
var ad_year := -1   # 광고를 마지막으로 들고 온 해

func ad_art(id: String, part: String) -> Texture2D:
	return load("res://art/ads/%s_%s.png" % [id,part])

# 올해 광고를 아직 안 들고 왔으면 순서대로 한 세트
func offer_ad() -> void:
	if not department or floors<floor_limit() or ad_year==sim.year: return
	for id in ADS:
		if decor.owned.has(id) or offers.has(id) or not ResourceLoader.exists("res://art/ads/%s_icon.png" % id): continue
		offers[id] = ADS[id][1]
		ad_year = sim.year
		decor.save()
		return

func hang(id: String) -> bool:
	var before := ad
	ad = "" if ad==id else id
	if not decor.save():
		ad = before
		return false
	shop.front.hang_ad()
	return true

const Road := preload("res://shop3d/road.gd")
const PARK := Vector3(7.8,0,19.22)
const STAND := Vector3(6.85,0,13.75)
var shop
var sim
var decor
var car: Node3D
var eagle: Node3D
var works := preload("res://shop3d/works.gd").new()
var offers := {}
var visit := -1
# 좋은 가구: 편의점으로 넓힌 뒤 장사꾼에게 사면 연구 창에 생긴다 (대표님 2026-12-24). 싼 가구는 넓히면 바로 열린다
const GOOD := ["shelf_double","shelf_wall","fridge_triple","freezer_icecream","warmer","coffee_counter","slush_counter"]
const GOOD_TICKET := 3
const CVS_TICKET := 2   # 편의점 가구: 장사꾼에게 사면 연구 창에 생김 (첫해 7월부터, 대표님 2026-12-23)
const CVS_TICKET_MONTH := 3
const STAFF_TICKET := 20   # 고급 알바 공고권: 다이아 25개짜리 인터넷 채용공고와 같은 일을 한다 (대표님 2026-12-26: 3~8개는 너무 쌈)
var tickets := 0
# 확장권과 공사 시간은 현재 진행할 단계에서만 사용한다.
var permit := false
var remaining := 0.0
var expanded := false
var mart := false
var large_mart := false
var trading := false
var panel: ColorRect
var prices := {}
var speed: Button

func restore(cfg: ConfigFile) -> void:
	visit = cfg.get_value("merchant","visit",-1)
	roomy = cfg.get_value("merchant","roomy",false)
	rang = cfg.get_value("merchant","rang",-1)
	due = cfg.get_value("merchant","due",-1)
	offers = cfg.get_value("merchant","offers",{}).duplicate()
	for id in FURNITURE:
		if id not in GOOD: offers.erase(id)
	if offers.get("ticket",0) > 0: offers.ticket = STAFF_TICKET
	tickets = cfg.get_value("merchant","tickets",0)
	ad = cfg.get_value("merchant","ad","")
	ad_year = cfg.get_value("merchant","ad_year",-1)
	permit = cfg.get_value("merchant","permit",false)
	remaining = cfg.get_value("merchant","remaining",0.0)
	department = cfg.get_value("merchant","department",false)
	large_mart = department or cfg.get_value("merchant","large_mart",false)
	mart = large_mart or cfg.get_value("merchant","mart",false)
	expanded = mart or cfg.get_value("merchant","expanded",false)
	floors = clampi(cfg.get_value("merchant","floors",1),1,floor_limit())
	adding_floor = remaining>0 and floors<floor_limit() and cfg.get_value("merchant","adding_floor",false)
	var args := preload("res://shop3d/test_stage.gd").args()
	if "cheat" in args:
		for key in ["small","cvs","mart","bigmart","two","three","department","five"]:
			if key not in args: continue
			department = key in ["department","five"]
			large_mart = department or key in ["bigmart","two","three"]
			mart = large_mart or key=="mart"
			expanded = mart or key=="cvs"
			floors = 5 if key=="five" else 3 if key=="three" else (2 if key in ["two","department"] else 1)
			remaining = 0
			adding_floor = false
			permit = false

func write(cfg: ConfigFile) -> void:
	for key in ["visit","offers","tickets","permit","remaining","expanded","mart","large_mart","department","floors","adding_floor","ad","ad_year","roomy","rang","due"]:
		cfg.set_value("merchant",key,get(key))

func setup(game) -> void:
	shop = game
	sim = game.sim
	decor = sim.decor
	car = shop.model("scarlet_gt",self)
	eagle = shop.model("merchant_eagle",self)
	shop.weather_fx.lighting.add_headlights(car,["fffdee"],["ff4635"])
	shop.weather_fx.track_car(car, shop.weather_fx.lighting._aabb_of(car).size.z*0.36)
	preload("res://shop3d/walk.gd").new().bind(eagle,"eagle")
	# 장사 중이면 독수리 머리 위 느낌표 (우편함 느낌표보다 작게, 대표님 2026-12-17)
	mark.text = "!"
	mark.font = preload("res://fonts/jua_centered.tres")
	mark.font_size = 150
	mark.outline_size = 34
	mark.modulate = Color("ff4b3e")
	mark.outline_modulate = Color("ffffff")
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.no_depth_test = true
	mark.pixel_size = 0.013
	mark.visible = false
	add_child(mark)
	mark_height = shop.weather_fx.lighting._aabb_of(eagle).end.y
	add_child(works)
	works.setup()
	if remaining > 0: scaffold()
	shop.move_right_yard(extra(stage() + int(remaining > 0 and not adding_floor)).x)
	works.pose(remaining, duration(), 0.0)
	resize(stage())
	if stage() < OLD_ROOMS.size(): decor.tidy_walls()
	panel = ColorRect.new()
	panel.theme = decor.modal.theme
	sim.center_overlay(panel)
	panel.color = decor.modal.color
	panel.hide()
	decor.modal.get_parent().add_child(panel)
	if SHOW_FAST_FORWARD:
		speed = decor.action_button(sim.hud_root,Rect2(266,sim._hud_top(),36,36),"1×")
		sim.Storefront.button(speed,sim.Storefront.HUD)
		speed.add_theme_font_size_override("font_size",13)
		speed.pressed.connect(cycle_speed)
	new_month()
	pose(0)

func cycle_speed() -> void:
	# 배속: 1배 → 1.5배 → 2배 → 1배 (대표님)
	var steps := [1.0, 1.5, 2.0]
	var i := steps.find(Engine.time_scale)
	Engine.time_scale = steps[(i+1) % steps.size()]
	speed.text = ("%.1f×" % Engine.time_scale).replace(".0×","×")

func _exit_tree() -> void:
	if speed: Engine.time_scale = 1.0

const VISIT_MONTH := 1  # 새 목록을 들고 오는 달 (대표님 2026-12-19: 3월이면 물품을 다 연 뒤라 1월로)
func new_month() -> void:
	if sim.month==VISIT_MONTH: restock()
	if due>=0 and sim.investor.month_id()>=due:   # 전화로 약속한 달
		due = -1
		if came<0 and not called and (eligible() or dept_ready()):
			restock()
			called = true
			decor.save()

## 공사비의 절반이 모이면 장사꾼이 가게마다 한 번 전화하고 다음 달에 찾아온다 (대표님 2026-12-26)
const RING := "슬슬 가게가 좁아 보이네요.\n확장하셔야겠군요.\n조만간 찾아뵙죠."
var rang := -1   # 전화를 받은 가게 단계
var due := -1    # 찾아오기로 한 달
func wants_call() -> bool:
	if rang>=stage() or trading: return false
	return sim.money>=(shop.town.books.cost()[0] if dept_ready() else build_cost())/2 and (eligible() or dept_ready())

## 대형마트 다음은 백화점. 확장권 대신 장사꾼 목록에서 바로 짓기 창을 연다 (대표님 2026-12-26: 전화는 가게마다 매번)
func dept_ready() -> bool:
	return large_mart and not department and not sim.edit_mode and shop.town.books.sim != null and shop.town.books.can_start() and not shop.town.books.built()

func ring() -> void:
	rang = stage()
	due = sim.investor.month_id()+1
	decor.save()

# 메뉴의 상점에서 부르면 언제든 와서 그해 목록을 판다 (대표님 2026-12-22)
var called := false     # 불렀지만 아직 출발 전
var came := -1.0        # 불러서 온 시각. 부르지 않았으면 -1
var leave_at := 0.0
var skip_month := -1    # 불러서 온 채로 1월이 되면 그달에 또 오지 않는다

func _now() -> float:
	return sim.investor.month_id()*sim.DAY_LEN + sim.day_t

## 낮과 밤을 보내고 아침이 될 때 떠난다. 밤에 부르면 다음 낮과 밤까지 있는다 (대표님 2026-12-26)
func _morning(now: float) -> float:
	var half: float = sim.DAY_LEN*0.5
	return (floorf(now/half)+(2 if sim.staff.night() else 1))*half

func busy() -> bool:
	return called or came>=0 or car.visible

func call_over() -> void:
	if trading:
		open()
		return
	restock()
	if called or (car.visible and not leaving):
		sim._hint("장사꾼이 오고 있어요")
		return
	called = true
	var owl: bool = _now() < sim.investor.gone_at()
	sim._hint("부엉이 투자자가 떠나면 장사꾼이 와요" if owl else "장사꾼을 불렀어요")

func restock() -> void:
	if visit==sim.year:
		if _always(): decor.save()
		return
	visit = sim.year
	# 안 팔린 물건은 그대로 두고, 해마다 새 물건을 더 들고 온다 (대표님 2026-12-17)
	for id in offers.keys():
		var sold: bool = offers[id] <= 0 or (id != "ticket" and (decor.unlocked(id) or decor.research_tickets.has(id)))
		if sold: offers.erase(id)
	var available := SPECIAL.filter(func(id): return not decor.unlocked(id) and not offers.has(id))
	if not available.is_empty(): offers[available.pick_random()] = randi_range(3,8)
	if not offers.keys().any(func(id): return id.begins_with("home:")) and not Gifts.on_sale().is_empty():
		offers["home:"+Gifts.on_sale().pick_random()] = GIFT_PRICE
	if not offers.has("ticket"): offers.ticket = STAFF_TICKET
	_always()
	decor.save()

## 해마다 바뀌는 목록과 별개로 늘 파는 것: 첫해 7월부터 편의점 가구 연구권 (대표님 2026-12-23)
func _always() -> bool:
	var added := false
	if sim.year >= 1 or sim.month >= CVS_TICKET_MONTH:
		for id in sim.STORE_FIXTURES:
			if decor.research_tickets.has(id) or decor.unlocked(id) or offers.get(id,0) > 0: continue
			offers[id] = CVS_TICKET
			added = true
	for id in GOOD:
		if not expanded or decor.research_tickets.has(id) or decor.unlocked(id):
			if offers.has(id): added = offers.erase(id)
		elif offers.get(id,0)!=GOOD_TICKET:
			offers[id] = GOOD_TICKET
			added = true
	return added

var mark := Label3D.new()
var mark_height := 3.0
var mark_bob := 0.0
var leaving := false
var rolling := false   # 차가 움직이는 중
var late := Vector2.ZERO   # 해마다 오는 방문이 길을 기다리느라 늦어진 만큼 (올 때, 갈 때)
func _road_clear() -> bool: return not shop.traffic or Road.clear(shop,car,Lot.EAGLE if mart else PARK.x)

func pose(dt: float) -> void:
	_pose_mark(dt)
	var half: float = sim.DAY_LEN*0.5
	var visit_time := 6.3 if mart else 5.4
	var now := _now()
	var id: int = sim.investor.month_id()
	# 1월 초에 와서 한 달의 반이 지나면 떠남. 투자자의 세단이 떠난 뒤 도착한다.
	var yearly: bool = sim.month==VISIT_MONTH and skip_month!=id
	if not yearly: late = Vector2.ZERO
	var start: float = id*sim.DAY_LEN + (sim.investor.march_delay() if yearly else 0.0) + late.x
	var end: float = id*sim.DAY_LEN + half + late.y
	if yearly and came<0 and dt>0 and dt<1 and now>=start and now-start<=dt+0.001 and now<end and not _road_clear():
		late.x += now-start+0.001
		start = now+0.001
	if came>=0 and now>=leave_at+visit_time and not panel.visible: came = -1.0
	if called:
		if yearly and now<end: called = false   # 어차피 지금 오는 중
		elif came<0 and not (yearly and now<end+visit_time) and now>=sim.investor.gone_at() and (mart or shop.post.stage=="") and _road_clear():
			called = false
			came = now
			leave_at = _morning(now)
	if came>=0:
		if sim.month==VISIT_MONTH: skip_month = id
		if panel.visible and now<leave_at+dt: leave_at = maxf(leave_at,now+dt)   # 물건을 고르는 동안은 기다린다
		start = came
		end = leave_at
	var here: bool = came>=0 or yearly
	if here and dt>0 and dt<1 and now-end>=visit_time-3 and now-end-dt<visit_time-3 and not _road_clear():   # 이제 막 나갈 참인데 길에 차가 있다
		var wait := now-end-(visit_time-3)+0.0001
		end += wait
		if came>=0: leave_at += wait
		else: late.y += wait
	var arriving: bool = here and now>=start and now<end
	leaving = here and now>=end and now<end+visit_time
	var t: float = now-start if arriving else now-end
	if arriving and (t < dt or (dt == 0 and t == 0)): ShopAudio.play("sport_in")
	if leaving and t >= visit_time-3 and t-dt < visit_time-3: ShopAudio.play("sport_out")
	if not arriving and panel.visible: panel.hide()
	car.visible = arriving or leaving
	trading = arriving and t>=visit_time
	rolling = car.visible and (t if arriving else visit_time-t) < 3.0
	if not car.visible:
		eagle.hide()
		return
	var stage := minf(t,visit_time) if arriving else visit_time-t
	var travel := pow(1.0-minf(stage/3.0,1.0),2)
	car.position = PARK + Vector3.RIGHT * travel * (-49 if arriving else 43)
	# 배송차가 정차하는 구간은 바깥 차선으로 통과한다.
	var wheel_pos := car.position.x
	if mart:
		wheel_pos = Lot.drive(car, Lot.EAGLE, 1.0-minf(stage/3.0,1.0), arriving) / Lot.SIZE
	elif arriving and stage<3:
		var turn := smoothstep(3.8 if shop.delivery.running else -12.0,PARK.x,car.position.x)
		car.position.z += 4.0*(1.0-turn)
		car.rotation.y = .30*sin(PI*turn)
	else:
		car.rotation.y = 0
	for part in car.get_children():
		if part.name.begins_with("Wheel"): part.rotation.z = -wheel_pos/.737
	car.get_node("Door").rotation.y = -1.08*(smoothstep(3,3.55,stage)-smoothstep(4.1,4.74,stage))
	eagle.visible = stage>3.39
	if not eagle.visible: return
	var before := eagle.position
	var hop := smoothstep(3.39,4.14,stage)
	eagle.scale = Vector3.ONE*lerpf(.44,1.16,hop)
	if mart:
		var seat := car.position + car.basis * Vector3(0,.1,-.77)
		var out := car.position + car.basis * Vector3(-.52,0,-2.9)
		var progress := clampf((stage-4.14)/(visit_time-4.14),0,1)
		eagle.position = Lot.walk(seat.lerp(out,hop), Vector3(13.25,0,13.4), progress)
		eagle.position.y += sin(hop*PI)*.48
		var yaw := PI if eagle.position.z > Lot.AISLE + .05 else -PI/2
		eagle.rotation.y = lerp_angle(yaw + (0 if arriving else PI), .12, smoothstep(visit_time-.3,visit_time,stage))
	else:
		eagle.position = (PARK+Vector3(0,.1,-.77)).lerp(PARK+Vector3(-.52,0,-2.64),hop)
		eagle.position.y += sin(hop*PI)*.48
		eagle.position = eagle.position.lerp(STAND,smoothstep(4.14,5.4,stage))
		eagle.rotation.y = lerpf(PI,0.12,smoothstep(4.76,5.4,stage)) if arriving else .18
	eagle.get_node("Walk").advance(minf(before.distance_to(eagle.position),dt*5),dt)

func _pose_mark(dt: float) -> void:
	mark.visible = trading and eagle.visible and not panel.visible and not sim.edit_mode
	if not mark.visible: return
	mark_bob += dt
	mark.position = eagle.position + Vector3.UP*(mark_height*eagle.scale.y + 0.9 + sin(mark_bob*4.0)*0.14)
	mark.scale = Vector3.ONE*(1.0 + 0.08*sin(mark_bob*8.0))

func hit(point: Vector2) -> bool:
	if not trading: return false
	var center: Vector2 = shop.camera.unproject_position(eagle.position+Vector3.UP*1.65)
	if point.distance_to(center)>maxf(19,sim.SH*1.65/shop.camera.size): return false
	if sim.drop_open: sim._toggle_drop()
	open()
	return true

func stage() -> int:
	if department: return MAX_STAGE
	if large_mart: return 3
	return 2 if mart else (1 if expanded else 0)

func next_store() -> String:
	if large_mart: return "백화점"
	return "대형마트" if mart else ("중형마트" if expanded else "편의점")

func apply_size(game) -> void:
	var size := room(stage())
	game.first_row = 7 - size.y
	game.COLS = size.x
	game.DOOR = Vector2i(game.COLS/2 if department else 3,7)   # 백화점 입구는 한가운데 (대표님 2026-12-22)

## 가게 크기 (가로, 세로 칸). 구멍가게와 편의점은 휑해서 줄였다 (대표님 2026-12-26. 예전 7×7, 8×9)
const ROOMS := [Vector2i(6,5),Vector2i(8,8),Vector2i(9,11),Vector2i(10,13),Vector2i(11,15)]
const OLD_ROOMS := [Vector2i(7,7),Vector2i(8,9)]
var roomy := false   # 줄이기 전부터 가구를 많이 놓아 새 크기에 안 들어가는 가게는 다음 확장 때까지 예전 크기

func room(n: int) -> Vector2i:
	return OLD_ROOMS[n] if roomy and n == stage() and n < OLD_ROOMS.size() else ROOMS[n]

## 원본 건물(7×7칸)보다 넓어진 길이. x는 오른쪽, y는 뒤쪽. 공사가 끝날 때는 소수로 부드럽게 넘어간다
func extra(amount: float) -> Vector2:
	var low := floori(amount)
	var size := Vector2(room(low)).lerp(Vector2(room(mini(low+1,ROOMS.size()-1))),amount-low)
	return (size-Vector2(7,7))*shop.CELL

# 티켓 그림 (제미나이 2026-12-22): 다음 가게 확장권
func permit_ticket() -> String:
	return "ticket_"+["cvs","mart","bigmart","department"][mini(stage(),3)]

func permit_price() -> int:
	if large_mart: return DEPT_PERMIT
	if mart: return LARGE_MART_PERMIT_PRICE
	return MART_PERMIT_PRICE if expanded else PERMIT_PRICE

func build_cost() -> int:
	if large_mart: return DEPT_COST
	if mart: return LARGE_MART_BUILD_COST
	return MART_BUILD_COST if expanded else BUILD_COST

func duration() -> float:
	if adding_floor: return sim.DAY_LEN * FLOOR_MONTHS
	if large_mart: return sim.DAY_LEN * DEPT_MONTHS
	return sim.DAY_LEN * (6 if mart else (4 if expanded else 1))

## 대형마트 다음 단계(백화점)가 아직 잠겨 있는지. 확장권을 이미 산 저장은 그대로 지을 수 있다
func dept_locked() -> bool:
	return large_mart and not department and not permit and not department_open

func eligible() -> bool:
	if dept_locked(): return false
	if permit or department or remaining>0: return false
	return not sim.edit_mode   # 가구 조건은 착공 때 체크리스트로 (대표님 2026-12-18)

## 편의점 가구 3개를 다 설치해야 착공할 수 있다
func fixtures_ready() -> bool:
	return sim.STORE_FIXTURES.keys().all(sim.installed)

## 칸: 티켓(확장권·백화점·공고권), 추억의 물품, 가게 가구(외벽 광고도), 집 가구 (대표님 2026-12-26)
const TABS := ["티켓","물품","가게 가구","집 가구"]
var tab := 0

func tab_of(id: String) -> int:
	if id.begins_with("home:"): return 3
	if id in SPECIAL: return 1
	return 2 if id in FURNITURE or id in sim.STORE_FIXTURES or id in ADS else 0

## 그 칸에서 지금 파는 것과 값. 품절된 물건은 띄우지 않는다 (대표님 2026-12-21)
func rows(which: int) -> Dictionary:
	var out := {}
	if which==0:   # 다음 가게가 맨 위에. 다이아가 모자라도 보인다 (대표님 2026-12-26)
		if eligible(): out.permit = permit_price()
		if dept_ready(): out.dept = shop.town.books.cost()[1]
	for id in offers: if tab_of(id)==which and not _sold(id): out[id] = offers[id]
	if which==3: for id in Gifts.carried(sim.month): out["home:"+id] = Gifts.GOODS[id].price
	return out

## 돈으로 파는 집 가구. 나머지는 모두 다이아
func _coin(id: String) -> bool:
	return id.begins_with("home:") and Gifts.GOODS[id.trim_prefix("home:")].get("merchant",false)

## which: 볼 칸. 없으면 물건이 있는 첫 칸
func open(which := -1) -> void:
	if which<0: sim.goals.missions.add("merchant")
	var keep := 0
	if which==tab and panel.visible:   # 사고 나서 다시 그릴 때는 보던 자리 그대로
		for s in panel.find_children("*","ScrollContainer",true,false): keep = s.scroll_vertical
	for child in panel.get_children():
		panel.remove_child(child)
		child.queue_free()
	prices.clear()
	_always()
	offer_ad()
	if which<0:
		which = 0
		while which<TABS.size()-1 and rows(which).is_empty(): which += 1
	tab = which
	var goods := rows(tab)
	var card := Control.new()
	panel.add_child(card)
	# 다른 창과 같은 틀 (2026-12-22): 탭 한 줄과 네 줄, 더 있으면 끌어서. 칸을 바꿔도 창 크기는 그대로
	var tall: float = 4*UIArt.ROW_STEP-4
	UIArt.place(card,sim.SH,UIArt.BOARD.end.y-24+4)
	var heading: Label = sim._sheet_header(card,"장사꾼",panel.hide)
	decor.folder_tabs(card,TABS,["merchant_tab_ticket","merchant_tab_goods","merchant_tab_fixture","merchant_tab_home"],tab,open)
	var scroll: ScrollContainer = sim._catalog_scroll(card)
	scroll.position = UIArt.BOARD.position+Vector2(8,8)
	scroll.size = Vector2(UIArt.BOARD.size.x-16,tall)
	var list := Control.new()
	list.custom_minimum_size = Vector2(UIArt.BOARD.size.x-16,maxf(0,UIArt.ROW_STEP*goods.size()-4))
	scroll.add_child(list)
	if goods.is_empty(): sim._catalog_caption(card,"오늘은 물건이 다 팔렸어요",UIArt.BOARD,15)
	for id in goods:
		var row: Panel = UIArt.list_row(list,prices.size()*UIArt.ROW_STEP)
		row.size.x = UIArt.BOARD.size.x-16
		var title: String
		if id in SPECIAL:
			title = sim._item(id).name
			UIArt.badge(row,"art:"+id,load(sim._icon_path(id)))
		elif id in FURNITURE or id in sim.STORE_FIXTURES or id in ADS or id.begins_with("home:"):
			title = Gifts.GOODS[id.trim_prefix("home:")].name if id.begins_with("home:") else FURNITURE[id][0] if id in FURNITURE else (ADS[id][0] if id in ADS else sim.label_of(id))
			UIArt.badge(row,id,decor.preview_texture(id))
		else:
			title = (next_store()+" 확장권" if expanded else "확장공사권") if id=="permit" else "고급 알바 공고권"
			if id=="dept": title = "백화점"
			var art := permit_ticket() if id in ["permit","dept"] else "ticket_staff"
			UIArt.badge(row,"art:"+art,load(sim._icon_path(art)),TICKET)
			if id=="ticket":
				var held: Label = sim._catalog_caption(row,"보유 %d" % tickets,Rect2(UIArt.NAME_X,24,200,18),12)
				held.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
				held.add_theme_color_override("font_color",sim.Storefront.MUTED)
		var name_label: Label = sim._catalog_caption(row,title,Rect2(UIArt.NAME_X,4 if id=="ticket" else 0,200,20 if id=="ticket" else 46),15)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var b := Button.new()
		b.position = Vector2(row.size.x-94,9)   # 오른쪽 여백은 연구 창 버튼과 같고, 400,000까지 들어가게
		b.size = Vector2(86,28)
		UIArt.button(b)
		UIArt.orange_text(b)
		row.add_child(b)
		var tag: HBoxContainer = sim._price_row(b,Rect2(0,0,86,28),goods[id],"coin" if _coin(id) else "diamond","",14)
		tag.name = "Price"
		sim._catalog_price(tag,16)
		UIArt.orange_text(tag.get_node("Amount"))
		b.set_meta("title",title)
		prices[id] = b
		if id != "dept": sim.notice.watch(b,func(): return (sim.money if _coin(id) else decor.gems) < _price(id),not _coin(id))
		b.pressed.connect(buy.bind(id))
	UIArt.dress(card,heading)
	panel.show()
	refresh()
	UIArt.CornerText.center(card)
	if keep: scroll.set_deferred("scroll_vertical",keep)

const TICKET := Vector2(30,24)   # 받침 안에 드는 티켓

func refresh() -> void:
	if not panel.visible: return
	if prices.keys()!=rows(tab).keys():
		open(tab)
		return
	for id in prices:
		if id=="dept": continue   # 누르면 공사비까지 보여 주는 짓기 창
		var price := _price(id)
		var b: Button = prices[id]
		b.disabled = (sim.money if _coin(id) else decor.gems)<price
		UIArt.dim(b)
		b.get_node("Price/Amount").text = sim._comma(price)
		b.get_node("Price").accessibility_name = ("동전 " if _coin(id) else "다이아 ") + sim._comma(price)
		b.accessibility_name = str(b.get_meta("title")) + " " + b.get_node("Price").accessibility_name

func _price(id: String) -> int:
	if id=="permit": return permit_price()
	return Gifts.GOODS[id.trim_prefix("home:")].price if _coin(id) else offers.get(id,30)

func _sold(id: String) -> bool:
	return decor.unlocked(id) or decor.research_tickets.has(id) or offers.get(id,30)==0

func buy(id: String) -> void:
	if id=="dept":
		panel.hide()
		shop.town.offer_build()
		return
	if not trading or not panel.visible or not rows(tab_of(id)).has(id) or decor.unlocked(id) or decor.research_tickets.has(id): return
	if _coin(id):
		_buy_home(id.trim_prefix("home:"))
		return
	var price := _price(id)
	if price<=0 or decor.gems<price: return
	decor.gems -= price
	var before := ad
	match id:
		"ticket":
			tickets += 1
			offers.ticket = 0
		"permit": permit = true
		_:
			if id in sim.STORE_FIXTURES or id in GOOD:
				decor.research_tickets[id] = true
				offers[id] = 0
			elif id.begins_with("home:"):
				_to_home(id.trim_prefix("home:"))
				offers[id] = 0
			else:
				decor.owned[id] = true
				if id in ADS: ad = id   # 사면 바로 걸린다
	if not decor.save():
		decor.gems += price
		if id=="ticket":
			tickets -= 1
			offers.ticket = price
		elif id=="permit": permit = false
		elif id in sim.STORE_FIXTURES or id in GOOD:
			decor.research_tickets.erase(id)
			offers[id] = price
		elif id.begins_with("home:"):
			shop.town.state.box.pop_back()
			offers[id] = price
		else:
			decor.owned.erase(id)
			ad = before
	if ad!=before: shop.front.hang_ad()
	decor.refresh()
	sim._refresh_ui()
	open(tab)

## 산 집 가구는 집 보관함으로
func _to_home(id: String) -> void:
	shop.town.state.box.append(id)
	shop.town.state.fresh = true

func _buy_home(id: String) -> void:
	var cost: int = Gifts.GOODS[id].price
	if sim.money<cost: return
	sim.money -= cost
	_to_home(id)
	if not decor.save():
		sim.money += cost
		shop.town.state.box.pop_back()
		return
	ShopAudio.play("coin")
	sim.notice.stored(id,Gifts.GOODS[id].name)
	sim._refresh_ui()
	open(tab)

## 확장 공사를 못 시작하는 까닭
func why_not() -> String:
	if not permit or department or remaining>0: return ""
	if not expanded and not fixtures_ready(): return "편의점 가구를 더 설치해야 해요"
	return "돈이 부족해요" if sim.money<build_cost() else ""

func start() -> void:
	var cost := build_cost()
	if not permit or department or remaining>0 or sim.money<cost: return
	if not expanded and not fixtures_ready(): return
	sim.money -= cost
	permit = false
	remaining = duration()
	if not decor.save():
		sim.money += cost
		permit = true
		remaining = 0
		return
	scaffold()
	shop.move_right_yard(extra(stage() + 1).x)
	if big_site(): decor.outdoor.clear_seats()
	works.pose(remaining, duration(), 0.0)
	decor.modal.hide()
	decor.refresh()
	sim._refresh_ui()

func tick(dt: float) -> void:
	pose(dt)
	refresh()
	if remaining<=0: return
	var checkpoint := ceili(remaining/10)
	remaining = maxf(0,remaining-dt)
	works.pose(remaining, duration(), dt)
	if remaining>0:
		if ceili(remaining/10)!=checkpoint: decor.save()
		return
	if adding_floor:
		floors += 1
		adding_floor = false
		sim._rebuild_nav()
		shop.front.stack()
		shop.front._puff()
		if decor.modal.visible:
			if decor.researching: decor.open_research(0)
			else: decor.open_build_tab(0)
		decor.save()
		sim.notice.built("%d층" % floors)
		return
	department = large_mart
	large_mart = mart
	mart = expanded
	expanded = true
	roomy = false
	sim.notice.built(["구멍가게","편의점","중형마트","대형마트","백화점"][stage()])
	if not sim.edit_mode: shop.show_completed_shop()
	apply_size(sim)
	var moved: bool = sim.clear_door()
	sim._rebuild_nav()
	if department: sim.move_door(moved)
	if sim.edit_mode: shop.layout.refresh_grid()
	if large_mart: decor.outdoor.clear_seats()
	decor.refresh()
	decor.save()
	if decor.modal.visible:
		if decor.researching: decor.open_research(0)
		elif decor.note: decor.open_build_tab(0)
	if sim.closed:   # 암흑 중 완공되면 출근 장면부터 새 가게를 쓴다.
		resize(float(stage()))
		return
	create_tween().set_ignore_time_scale(true).set_trans(Tween.TRANS_SINE).tween_method(resize,float(stage()-1),float(stage()),1.65)

func resize(amount: float) -> void:
	var depth: float = extra(amount).y
	var width: float = extra(amount).x
	var store: Node3D = shop.get_node("Store")
	var floor_node: Node3D = store.get_node("Floor")
	floor_node.scale.z = 1.0+depth/21.6
	floor_node.position.z = -depth*.5
	floor_node.scale.x = 1.0+width/21.6
	floor_node.position.x = width*.5
	# 첫 확장 때 벽의 끝만 움직여 기둥과 마감재의 단면은 원래 치수로 유지한다.
	var left: MeshInstance3D = store.get_node("LeftWall")
	var back: MeshInstance3D = store.get_node("BackWall")
	left.set_blend_shape_value(0, minf(depth/(2*shop.CELL), 1.0))
	back.set_blend_shape_value(0, minf(width/shop.CELL, 1.0))
	back.position.z = -depth
	shop.extension = depth
	shop.extension_x = width
	decor.sync_walls()
	shop.weather_fx.lighting.fit_interior(width, depth)
	shop.front.fit_size(width, depth)
	if not shop.close and not sim.edit_mode: shop.frame_shop()

var scaffolding: Node3D

## 대형마트 공사장은 평상 자리까지 넓게 두른다. 다 짓고 나면 평상 없이 끝난다 (대표님 2026-12-27)
const BIG_COLS := 3
func big_site() -> bool: return remaining>0 and stage()==2
func site() -> Rect2:
	var left := 10.8+extra(2).x
	return Rect2(left,-10.8-extra(3).y,extra(3).x-extra(2).x+BIG_COLS*shop.CELL,21.6+extra(3).y)

func scaffold() -> void:
	if scaffolding: scaffolding.queue_free()
	scaffolding = Node3D.new()
	works.add_child(scaffolding)
	var cell: float = shop.CELL
	var old := stage()-int(adding_floor)
	var old_width: float = extra(old).x
	var old_depth: float = extra(old).y
	var width: float = extra(old+1).x-old_width
	var depth: float = extra(old+1).y-old_depth
	var whole := room(old+1)
	if big_site():
		width += BIG_COLS*cell
		whole.x += BIG_COLS
	var right := 10.8 + old_width + width
	var rear := -10.8 - old_depth - depth
	if adding_floor:   # 층을 올릴 때는 건물이 이미 다 커져 있으니 그 뒤에서 일한다
		works.fit_site(extra(stage()).x, extra(stage()).y, 0.0, Vector2(0, 9.26), floors)
		scaffolding.position.y = 6.81 * floors
		# 옥상 전체가 공사장이다: 바닥은 모두 흙, 네 면에 가림막. 뒤쪽 한 칸은 두더지가 올라오는 문 (대표님 2026-12-27)
		var wide: float = 21.6+extra(stage()).x
		var deep: float = 21.6+extra(stage()).y
		shop.block(scaffolding,Vector3(wide/2-10.8,-0.035,10.8-deep/2),Vector3(wide,.1,deep),"c49970")
		for x in [-10.8,wide-10.8]: _side_frame(x,10.8-deep,roundi(deep/cell))
		for z in [10.8-deep,10.8]: _side_frame(-10.8,z,roundi(wide/cell),true,1 if z < 0 else -1)
		_weld(scaffolding)
		return
	works.fit_site(old_width, old_depth, BIG_COLS*cell if big_site() else 0.0, Vector2(width, depth))
	# 뒤쪽 전체와 기존 가게 오른편만 흙바닥으로 덮는다.
	shop.block(scaffolding, Vector3((old_width+width)/2,-0.035,rear+depth/2),Vector3(21.6+old_width+width,.1,depth),"c49970")
	shop.block(scaffolding, Vector3(right-width/2,-0.035,-old_depth/2),Vector3(width,.1,21.6+old_depth),"c49970")
	_side_frame(-10.8, rear, roundi(depth/cell))
	_side_frame(right, rear, whole.y)
	# 뒤쪽 왼편 세 칸은 공사차 통로다.
	for i in range(3, whole.x):
		var start := -10.8+i*cell
		var end := minf(start+cell, right-.105)
		shop.block(scaffolding,Vector3((start+end)/2,1.85,rear),Vector3(end-start,3.7,.2),"60c4bc" if i%2 else "49aca9")
	_weld(scaffolding)

## 막대 백여 개를 한 덩어리로 합쳐 한 번에 그린다. 색은 모양에 칠한다
func _weld(root: Node3D) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for block: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		var place := block.transform
		var up := block.get_parent() as Node3D
		while up != root:
			place = up.transform*place
			up = up.get_parent()
		var arrays := (block.mesh as BoxMesh).get_mesh_arrays()
		var paint: Color = (block.mesh as BoxMesh).material.albedo_color
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for i: int in arrays[Mesh.ARRAY_INDEX]:
			tool.set_color(paint)
			tool.set_normal(place.basis*normals[i])
			tool.add_vertex(place*points[i])
	for child in root.get_children(): child.free()
	tool.index()
	var whole := MeshInstance3D.new()
	whole.mesh = tool.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	whole.material_override = mat
	root.add_child(whole)

## across면 옆으로 길게, gate는 가림판을 비워 둘 칸
func _side_frame(x: float, rear: float, rows: int, across := false, gate := -1) -> void:
	var cell: float = shop.CELL
	var frame := Node3D.new()
	scaffolding.add_child(frame)
	frame.position = Vector3(x,0,rear)
	if across: frame.rotation.y = PI/2
	for i in rows:
		if i == gate: continue
		var z := (i+.5)*cell
		# 가림판과 띠를 양쪽 기둥의 안쪽 면에서 끝낸다.
		shop.block(frame,Vector3(0,1.85,z),Vector3(.17,3.7,cell-.21),"49aca9" if i%2 else "60c4bc")
		shop.block(frame,Vector3(0,.57,z),Vector3(.21,.44,cell-.21),"ffb631")
		shop.block(frame,Vector3(0,4.6,z),Vector3(.15,4.3,.15),"486478")
		frame.get_child(-1).rotation.x = .77 if i%2 else -.77
	for i in rows+1:
		shop.block(frame,Vector3(0,3.53,i*cell),Vector3(.21,7.06,.21),"d1dce2")
	for h in [3.7,6.2,6.9]:
		shop.block(frame,Vector3(0,h,rows*cell/2),Vector3(.38,.18,rows*cell+.4),"ffc355")
