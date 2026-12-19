extends Node3D

const Lot := preload("res://shop3d/mart_parking.gd")

const SHOW_FAST_FORWARD := false  # 배속은 설정 창으로 옮김 (대표님 2026-12-17)
const EXTRA_ROWS := 2
const EXTRA_COLS := 1      # 뒤로 2줄 + 오른쪽 1칸 → 8×9
const PERMIT_PRICE := 35     # 확장권 다이아
const BUILD_COST := 75000    # 착공비 (공사 2달)
const MART_PERMIT_PRICE := 150
const MART_BUILD_COST := 1300000
const LARGE_MART_PERMIT_PRICE := 300
const LARGE_MART_BUILD_COST := 4000000
const MAX_STAGE := 3
const SPECIAL := ["jjondeugi","dalgona","apollo","ppopai","ttakji","marbles","gonggi","paperdoll","yoyo","bubbles","gum"]
# 표시명, 설치비, 보관 종류, 진열 수
const FURNITURE := {
	"shelf_metal":["철제 진열대",500,"shelf",40],
	"shelf_double":["철제 양면 진열대",1000,"shelf",80],
	"shelf_wall":["철제 벽면 진열대",750,"shelf",60],
	"shelf_endcap":["작은 철제 진열대",500,"shelf",20],
	"shelf_candy":["사탕 진열대",500,"shelf",12],
	"fridge_double":["중고 2문 냉장고",1000,"fridge",10],
	"fridge_triple":["신형 3문 냉장고",1500,"fridge",15],
	"freezer_icecream":["신형 아이스크림 냉동고",1500,"freezer",20],
	"freezer_upright":["중고 세로 냉동고",1500,"freezer",10],
	"bakery_case":["빵 진열장",500,"shelf",20],
	"produce_stand":["농산물 진열대",500,"shelf",20],
	"warmer":["온장고",500,"warmer",20],  # 핫바·따뜻한 캔커피 (대표님 2026-12-17)
	"basket_stack":["장바구니",500,"",0],
	"coffee_counter":["커피 머신",500,"coffee",10],
	"magazine_rack":["잡지대",500,"magazine",10],
	"microwave_counter":["전자레인지",500,"",0],
	"recycling_station":["분리수거함",500,"",0],
	"slush_counter":["슬러시 기계",500,"slush",10],
	"umbrella_stand":["우산꽂이",500,"umbrella",6],
	"snack_table":["편의점 테이블 세트",500,"",0]
}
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
const CVS_TICKET := 5   # 편의점 가구 연구권 (1년째부터, 임시)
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
	offers = cfg.get_value("merchant","offers",{})
	tickets = cfg.get_value("merchant","tickets",0)
	permit = cfg.get_value("merchant","permit",false)
	remaining = cfg.get_value("merchant","remaining",0.0)
	large_mart = cfg.get_value("merchant","large_mart",false)
	mart = large_mart or cfg.get_value("merchant","mart",false)
	expanded = mart or cfg.get_value("merchant","expanded",false)
	if "cheat" in OS.get_cmdline_user_args() and "bigmart" in OS.get_cmdline_user_args():  # 확인용: 대형마트로 바로
		large_mart = true; mart = true; expanded = true; remaining = 0.0

func write(cfg: ConfigFile) -> void:
	for key in ["visit","offers","tickets","permit","remaining","expanded","mart","large_mart"]:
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
	if expanded or remaining > 0: shop.move_right_yard((stage() + int(remaining > 0)) * EXTRA_COLS * shop.CELL)
	works.pose(remaining, duration(), 0.0)
	resize(stage())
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

const VISIT_MONTH := 1  # 장사꾼이 오는 달 (대표님 2026-12-19: 3월이면 물품을 다 연 뒤라 1월로)
func new_month() -> void:
	if sim.month!=VISIT_MONTH:
		panel.hide()
		return
	if visit==sim.year: return
	visit = sim.year
	# 안 팔린 물건은 그대로 두고, 해마다 새 물건을 더 들고 온다 (대표님 2026-12-17)
	for id in offers.keys():
		var sold: bool = offers[id] <= 0 or (id != "ticket" and (decor.unlocked(id) or decor.research_tickets.has(id)))
		if sold: offers.erase(id)
	for pool in [SPECIAL,FURNITURE.keys()]:
		var available: Array = pool.filter(func(id): return not decor.unlocked(id) and not offers.has(id))
		if not available.is_empty(): offers[available.pick_random()] = randi_range(3,8)
	if not offers.has("ticket"): offers.ticket = randi_range(3,8)
	if sim.year >= 1:
		for id in sim.STORE_FIXTURES:
			if not decor.research_tickets.has(id): offers[id] = CVS_TICKET
	decor.save()

var mark := Label3D.new()
var mark_height := 3.0
var mark_bob := 0.0
func pose(dt: float) -> void:
	_pose_mark(dt)
	# 1월 초에 와서 한 달의 반이 지나면 떠남 (대표님 2026-12-19: 3월 → 1월)
	var half: float = sim.DAY_LEN*0.5
	# 투자자의 세단이 떠난 뒤 도착한다.
	var delay: float = sim.investor.march_delay() if sim.month == VISIT_MONTH else 0.0
	var arriving: bool = sim.month==VISIT_MONTH and sim.day_t>=delay and sim.day_t<half
	var visit_time := 6.3 if mart else 5.4
	var leaving: bool = sim.month==VISIT_MONTH and sim.day_t>=half and sim.day_t<half+visit_time
	var t: float = sim.day_t-delay if arriving else sim.day_t-half
	if arriving and (t < dt or (dt == 0 and t == 0)): ShopAudio.play("sport_in")
	if leaving and t >= visit_time-3 and t-dt < visit_time-3: ShopAudio.play("sport_out")
	if not arriving and panel.visible: panel.hide()
	car.visible = arriving or leaving
	trading = arriving and t>=visit_time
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
	if large_mart: return MAX_STAGE
	return 2 if mart else (1 if expanded else 0)

func next_store() -> String:
	return "대형마트" if mart else ("중형마트" if expanded else "편의점")

func apply_size(game) -> void:
	game.first_row = -stage() * EXTRA_ROWS
	game.COLS = 7 + stage() * EXTRA_COLS

func permit_price() -> int:
	if mart: return LARGE_MART_PERMIT_PRICE
	return MART_PERMIT_PRICE if expanded else PERMIT_PRICE

func build_cost() -> int:
	if mart: return LARGE_MART_BUILD_COST
	return MART_BUILD_COST if expanded else BUILD_COST

func duration() -> float:
	return sim.DAY_LEN * (6 if mart else (4 if expanded else 2))

func eligible() -> bool:
	if sim.month!=VISIT_MONTH or permit or large_mart or remaining>0: return false
	if not expanded and decor.gems<30: return false
	return not sim.edit_mode   # 가구 조건은 착공 때 체크리스트로 (대표님 2026-12-18)

## 편의점 가구 3개를 다 설치해야 착공할 수 있다
func fixtures_ready() -> bool:
	return sim.STORE_FIXTURES.keys().all(sim.installed)

func open() -> void:
	for child in panel.get_children():
		panel.remove_child(child)
		child.queue_free()
	prices.clear()
	var rows := offers.duplicate()
	if eligible(): rows.permit = permit_price()
	var card := Control.new()
	panel.add_child(card)
	sim._catalog_sheet(card,"장사꾼",panel.hide)
	var scroll: ScrollContainer = sim._catalog_scroll(card)
	var list := Control.new()
	list.custom_minimum_size = Vector2(310,sim.Storefront.ROW_STEP*rows.size()-sim.Storefront.GAP)
	scroll.add_child(list)
	for id in rows:
		var row: Panel = sim.Storefront.item_row(list,prices.size()*sim.Storefront.ROW_STEP)
		var title: String
		if id in SPECIAL:
			title = sim._item(id).name
			sim._art(row,id,Rect2(15,5,42,42))
		elif id in FURNITURE or id in sim.STORE_FIXTURES:
			title = FURNITURE[id][0] if id in FURNITURE else sim.label_of(id)+" 연구권"
			var icon := TextureRect.new()
			icon.texture = decor.preview_texture(id)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.position = Vector2(2,5)
			icon.size = Vector2(68,42)
			row.add_child(icon)
		else:
			title = (next_store()+" 확장권" if expanded else "확장공사권") if id=="permit" else "고급 알바 공고권"
			var ticket := Panel.new()
			ticket.position = Vector2(14,10)
			ticket.size = Vector2(44,32)
			ticket.add_theme_stylebox_override("panel",sim.Storefront.surface("f3e8d6","",8))
			row.add_child(ticket)
			sim._catalog_caption(ticket,"+" if id=="permit" else "★",Rect2(1 if id=="permit" and mart else 0,0,44,32),19)
			if id=="ticket":
				var held: Label = sim._catalog_caption(row,"보유 %d" % tickets,Rect2(70,26,132,20),12)
				held.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
				held.add_theme_color_override("font_color",sim.Storefront.MUTED)
		var name_label: Label = sim._catalog_caption(row,title,Rect2(70,0,132,32 if id=="ticket" else sim.Storefront.ROW_HEIGHT),14)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.size.x = 132
		var b: Button = decor.price_button(row,rows[id])
		if id == "permit" and mart:
			decor.expansion_font(name_label,0.10)
			var amount: Label = b.get_node("Price/Amount")
			amount.add_theme_font_size_override("font_size",15)
			decor.expansion_font(amount,0.10)
			b.get_node("Price").add_theme_constant_override("separation",3)
		b.set_meta("title",title)
		prices[id] = b
		b.pressed.connect(buy.bind(id))
	panel.show()
	refresh()

func refresh() -> void:
	if not panel.visible: return
	if prices.has("permit")!=eligible():
		open()
		return
	for id in prices:
		var sold: bool = decor.unlocked(id) or decor.research_tickets.has(id) or offers.get(id,30)==0
		var price: int = permit_price() if id=="permit" else offers.get(id,30)
		var b: Button = prices[id]
		b.disabled = sold or decor.gems<price
		b.get_node("Price").visible = not sold
		b.get_node("Price/Amount").text = sim._comma(price)
		b.get_node("Price").accessibility_name = "다이아 " + sim._comma(price)
		b.text = "품절" if sold else ""
		b.accessibility_name = str(b.get_meta("title")) + (" 품절" if sold else " 다이아 " + sim._comma(price))

func buy(id: String) -> void:
	if not trading or not panel.visible or not prices.has(id) or decor.unlocked(id) or decor.research_tickets.has(id): return
	if id=="permit" and not eligible(): return
	var price: int = permit_price() if id=="permit" else offers.get(id,30)
	if price<=0 or decor.gems<price: return
	decor.gems -= price
	match id:
		"ticket":
			tickets += 1
			offers.ticket = 0
		"permit": permit = true
		_:
			if id in sim.STORE_FIXTURES:
				decor.research_tickets[id] = true
				offers[id] = 0
			else: decor.owned[id] = true
	if not decor.save():
		decor.gems += price
		if id=="ticket":
			tickets -= 1
			offers.ticket = price
		elif id=="permit": permit = false
		elif id in sim.STORE_FIXTURES:
			decor.research_tickets.erase(id)
			offers[id] = price
		else: decor.owned.erase(id)
	decor.refresh()
	sim._refresh_ui()
	open()

func start() -> void:
	var cost := build_cost()
	if not permit or large_mart or remaining>0 or sim.money<cost: return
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
	shop.move_right_yard((stage() + 1) * EXTRA_COLS * shop.CELL)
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
	large_mart = mart
	mart = expanded
	expanded = true
	if not sim.edit_mode: shop.show_completed_shop()
	apply_size(sim)
	sim._rebuild_nav()
	if sim.edit_mode: shop.layout.refresh_grid()
	decor.save()
	if decor.modal.visible:
		if decor.researching: decor.open_research(0)
		elif decor.note: decor.open_build_tab(0)
	create_tween().set_ignore_time_scale(true).set_trans(Tween.TRANS_SINE).tween_method(resize,float(stage()-1),float(stage()),1.65)

func resize(amount: float) -> void:
	var depth: float = amount*EXTRA_ROWS*shop.CELL
	var width: float = amount*EXTRA_COLS*shop.CELL
	var store: Node3D = shop.get_node("Store")
	for part in [store.get_node("Floor"),store.get_node("LeftWall")]:
		part.scale.z = 1.0+depth/21.6
		part.position.z = -depth*.5
	# 오른쪽으로도 넓힘: 바닥·뒷벽 폭
	var floor_node: Node3D = store.get_node("Floor")
	floor_node.scale.x = 1.0+width/21.6
	floor_node.position.x = width*.5
	var back: Node3D = store.get_node("BackWall")
	back.position.z = -depth
	back.scale.x = 1.0+width/21.6
	back.position.x = width*.5
	shop.extension = depth
	shop.extension_x = width
	decor.sync_walls()
	shop.weather_fx.lighting.fit_interior(width, depth)
	shop.front.fit_size(width, depth)
	if not shop.close and not sim.edit_mode: shop.frame_shop()

var scaffolding: Node3D

func scaffold() -> void:
	if scaffolding: scaffolding.queue_free()
	scaffolding = Node3D.new()
	works.add_child(scaffolding)
	var cell: float = shop.CELL
	var width := EXTRA_COLS * cell
	var depth := EXTRA_ROWS * cell
	var old_width := width * stage()
	var old_depth := depth * stage()
	var right := 10.8 + old_width + width
	var rear := -10.8 - old_depth - depth
	works.fit_site(old_width, old_depth)
	# 뒤쪽 전체와 기존 가게 오른편만 흙바닥으로 덮는다.
	shop.block(scaffolding, Vector3((old_width+width)/2,-0.035,rear+depth/2),Vector3(21.6+old_width+width,.1,depth),"c49970")
	shop.block(scaffolding, Vector3(right-width/2,-0.035,-old_depth/2),Vector3(width,.1,21.6+old_depth),"c49970")
	_side_frame(-10.8, rear, EXTRA_ROWS)
	_side_frame(right, rear, shop.GRID + (stage()+1)*EXTRA_ROWS)
	# 뒤쪽 왼편 세 칸은 공사차 통로다.
	for i in range(3, shop.GRID + (stage()+1)*EXTRA_COLS):
		shop.block(scaffolding,Vector3(-10.8+(i+.5)*cell,1.85,rear),Vector3(cell-.04,3.7,.2),"60c4bc" if i%2 else "49aca9")

func _side_frame(x: float, rear: float, rows: int) -> void:
	var cell: float = shop.CELL
	var frame := Node3D.new()
	scaffolding.add_child(frame)
	frame.position = Vector3(x,0,rear)
	for i in rows:
		var z := (i+.5)*cell
		shop.block(frame,Vector3(0,1.86,z),Vector3(.17,3.7,cell-.04),"49aca9" if i%2 else "60c4bc")
		shop.block(frame,Vector3(0,.57,z),Vector3(.21,.44,cell),"ffb631")
		shop.block(frame,Vector3(0,4.6,z),Vector3(.15,4.3,.15),"486478")
		frame.get_child(-1).rotation.x = .77 if i%2 else -.77
	for i in rows+1:
		shop.block(frame,Vector3(0,3.53,i*cell),Vector3(.21,7.06,.21),"d1dce2")
	for h in [3.7,6.2,6.9]:
		shop.block(frame,Vector3(0,h,rows*cell/2),Vector3(.38,.18,rows*cell+.4),"ffc355")
