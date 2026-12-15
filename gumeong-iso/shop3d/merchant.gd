extends Node3D

const SHOW_FAST_FORWARD := true
const EXTRA_ROWS := 4
const EXTRA_COLS := 2      # 확장: 뒤로 4줄 + 오른쪽 2칸 → 9×11 (대표님)
const PERMIT_PRICE := 35     # 확장권 다이아
const BUILD_COST := 75000    # 착공비 (공사 2달)
const SPECIAL := ["jjondeugi","dalgona","apollo","ppopai","ttakji","marbles","gonggi","paperdoll","yoyo","bubbles","gum"]
# 표시명, 설치비, 보관 종류, 진열 수
const FURNITURE := {
	"shelf_metal":["철제 진열대",500,"shelf",40],
	"shelf_double":["양면 진열대",1000,"shelf",80],
	"shelf_wall":["벽면 진열대",750,"shelf",60],
	"shelf_endcap":["끝 진열대",500,"shelf",20],
	"shelf_candy":["사탕 진열대",500,"shelf",12],
	"fridge_double":["2문 냉장고",1000,"fridge",10],
	"fridge_triple":["3문 냉장고",1500,"fridge",15],
	"freezer_icecream":["아이스크림 냉동고",1500,"freezer",20],
	"freezer_upright":["세로 냉동고",1500,"freezer",10],
	"bakery_case":["빵 진열장",500,"shelf",20],
	"produce_stand":["농산물 진열대",500,"shelf",20],
	"warmer":["온장고",500,"shelf",20],
	"basket_stack":["장바구니",500,"",0],
	"coffee_counter":["커피 머신",500,"",0],
	"magazine_rack":["잡지대",500,"",0],
	"microwave_counter":["전자레인지",500,"",0],
	"recycling_station":["분리수거함",500,"",0],
	"slush_counter":["슬러시 기계",500,"",0],
	"umbrella_stand":["우산꽂이",500,"",0]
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
var visit := 0
var tickets := 0
var permit := false
var remaining := 0.0
var expanded := false
var trading := false
var panel: ColorRect
var prices := {}
var speed: Button

func restore(cfg: ConfigFile) -> void:
	visit = cfg.get_value("merchant","visit",0)
	offers = cfg.get_value("merchant","offers",{})
	tickets = cfg.get_value("merchant","tickets",0)
	permit = cfg.get_value("merchant","permit",false)
	remaining = cfg.get_value("merchant","remaining",0.0)
	expanded = cfg.get_value("merchant","expanded",false)

func write(cfg: ConfigFile) -> void:
	for key in ["visit","offers","tickets","permit","remaining","expanded"]:
		cfg.set_value("merchant",key,get(key))

func setup(game) -> void:
	shop = game
	sim = game.sim
	decor = sim.decor
	car = shop.model("scarlet_gt",self)
	eagle = shop.model("merchant_eagle",self)
	shop.weather_fx.lighting.add_headlights(car,["fffdee"],["ff4635"])
	preload("res://shop3d/walk.gd").new().bind(eagle,"eagle")
	add_child(works)
	scaffold()
	works.setup()
	if expanded or remaining > 0: shop.move_right_yard(EXTRA_COLS * shop.CELL)
	works.pose(remaining, sim.DAY_LEN * 2, 0.0)
	resize(1.0 if expanded else 0.0)
	panel = ColorRect.new()
	panel.theme = decor.modal.theme
	panel.size = decor.modal.size
	panel.color = decor.modal.color
	panel.hide()
	decor.modal.get_parent().add_child(panel)
	if SHOW_FAST_FORWARD:
		speed = decor.action_button(sim.hud_root,Rect2(246,sim.SAFE,49,33),"1×")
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

func new_month() -> void:
	if sim.month!=3:
		panel.hide()
		return
	if visit==sim.year: return
	visit = sim.year
	offers.clear()
	for pool in [SPECIAL,FURNITURE.keys()]:
		var available: Array = pool.filter(func(id): return not decor.unlocked(id))
		var id: String = (pool if available.is_empty() else available).pick_random()
		offers[id] = randi_range(3,8)
	offers.ticket = randi_range(3,8)
	decor.save()

func pose(dt: float) -> void:
	# 3월 초에 와서 한 달의 반이 지나면 떠남 (대표님)
	var half: float = sim.DAY_LEN*0.5
	var arriving: bool = sim.month==3 and sim.day_t<half
	var leaving: bool = sim.month==3 and sim.day_t>=half and sim.day_t<half+5.4
	var t: float = sim.day_t if arriving else sim.day_t-half
	if arriving and (t < dt or (dt == 0 and t == 0)): ShopAudio.play("sport_in")
	if leaving and t >= 2.4 and t-dt < 2.4: ShopAudio.play("sport_out")
	if not arriving and panel.visible: panel.hide()
	car.visible = arriving or leaving
	trading = arriving and t>=5.4
	if not car.visible:
		eagle.hide()
		return
	var stage := minf(t,5.4) if arriving else 5.4-t
	var travel := pow(1.0-minf(stage/3.0,1.0),2)
	car.position = PARK + Vector3.RIGHT * travel * (-49 if arriving else 43)
	# 배송차가 정차하는 구간은 바깥 차선으로 통과한다.
	if arriving and stage<3:
		var turn := smoothstep(3.8 if shop.delivery.running else -12.0,PARK.x,car.position.x)
		car.position.z += 4.0*(1.0-turn)
		car.rotation.y = .30*sin(PI*turn)
	else:
		car.rotation.y = 0
	for part in car.get_children():
		if part.name.begins_with("Wheel"): part.rotation.z = -car.position.x/.737
	car.get_node("Door").rotation.y = -1.08*(smoothstep(3,3.55,stage)-smoothstep(4.1,4.74,stage))
	eagle.visible = stage>3.39
	if not eagle.visible: return
	var before := eagle.position
	var hop := smoothstep(3.39,4.14,stage)
	eagle.position = (PARK+Vector3(0,.1,-.77)).lerp(PARK+Vector3(-.52,0,-2.64),hop)
	eagle.position.y += sin(hop*PI)*.48
	eagle.position = eagle.position.lerp(STAND,smoothstep(4.14,5.4,stage))
	eagle.scale = Vector3.ONE*lerpf(.44,1.16,hop)
	eagle.rotation.y = lerpf(PI,0.12,smoothstep(4.76,5.4,stage)) if arriving else .18
	eagle.get_node("Walk").advance(minf(before.distance_to(eagle.position),dt*5),dt)

func hit(point: Vector2) -> bool:
	if not trading: return false
	var center: Vector2 = shop.camera.unproject_position(STAND+Vector3.UP*1.65)
	if point.distance_to(center)>maxf(19,sim.SH*1.65/shop.camera.size): return false
	if sim.drop_open: sim._toggle_drop()
	open()
	return true

func eligible() -> bool:
	if sim.month!=3 or decor.gems<30 or permit or expanded or remaining>0: return false
	return not sim.edit_mode and sim.STORE_FIXTURES.keys().all(sim.installed)

func open() -> void:
	for child in panel.get_children():
		panel.remove_child(child)
		child.queue_free()
	prices.clear()
	var rows := offers.duplicate()
	if eligible(): rows.permit = PERMIT_PRICE
	var height := 82+rows.size()*71
	var card: Control = sim._art(panel,"menu_panel",Rect2(12,(sim.SH-height)/2,336,height))
	sim._caption(card,"장사꾼",Rect2(0,16,336,34),20)
	var close := Button.new()
	close.flat = true
	close.position = Vector2(275,15)
	close.size = Vector2(40,40)
	sim._icon(close,"close",5,5,30)
	close.pressed.connect(panel.hide)
	card.add_child(close)
	for id in rows:
		var row: Panel = sim._plate(card,Rect2(18,57+prices.size()*71,300,66),"fffaf0","edc991")
		var title: String
		if id in SPECIAL:
			title = sim._item(id).name
			sim._art(row,id,Rect2(7,7,52,52))
		elif id in FURNITURE:
			title = FURNITURE[id][0]
			var icon := TextureRect.new()
			icon.texture = decor.preview_texture(id)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.position = Vector2(-10,7)
			icon.size = Vector2(88,52)
			row.add_child(icon)
		else:
			title = "확장공사권" if id=="permit" else "고급 알바 공고권"
			var ticket: Panel = sim._plate(row,Rect2(10,17,48,32),"91e0cd" if id=="permit" else "ffc45e","af7747")
			ticket.rotation = -.13
			sim._caption(ticket,"+" if id=="permit" else "★",Rect2(0,0,48,32),19)
			if id=="ticket": sim._caption(row,"보유 %d" % tickets,Rect2(64,35,125,20),12)
		sim._caption(row,title,Rect2(63,0,130,48 if id=="ticket" else 66),14)
		var b: Button = decor.action_button(row,Rect2(200,12,91,42),"")
		sim._art(b,"diamond",Rect2(9,7,27,27)).name = "Gem"
		sim._caption(b,"",Rect2(34,0,48,42),15).name = "Cost"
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
		var sold: bool = decor.unlocked(id) or offers.get(id,30)==0
		var price: int = PERMIT_PRICE if id=="permit" else offers.get(id,30)
		var b: Button = prices[id]
		b.disabled = sold or decor.gems<price
		b.get_node("Gem").visible = not sold
		b.get_node("Cost").text = "품절" if sold else sim._comma(price)
		b.get_node("Cost").position.x = 21 if sold else 34

func buy(id: String) -> void:
	if not trading or not panel.visible or not prices.has(id) or decor.unlocked(id): return
	if id=="permit" and not eligible(): return
	var price: int = PERMIT_PRICE if id=="permit" else offers.get(id,30)
	if price<=0 or decor.gems<price: return
	decor.gems -= price
	match id:
		"ticket":
			tickets += 1
			offers.ticket = 0
		"permit": permit = true
		_: decor.owned[id] = true
	if not decor.save():
		decor.gems += price
		if id=="ticket":
			tickets -= 1
			offers.ticket = price
		elif id=="permit": permit = false
		else: decor.owned.erase(id)
	decor.refresh()
	sim._refresh_ui()
	open()

func start() -> void:
	if not permit or expanded or remaining>0 or sim.money<BUILD_COST: return
	sim.money -= BUILD_COST
	permit = false
	remaining = sim.DAY_LEN*2
	if not decor.save():
		sim.money += BUILD_COST
		permit = true
		remaining = 0
		return
	shop.move_right_yard(EXTRA_COLS * shop.CELL)
	works.pose(remaining, sim.DAY_LEN * 2, 0.0)
	decor.modal.hide()
	decor.refresh()
	sim._refresh_ui()

func tick(dt: float) -> void:
	pose(dt)
	refresh()
	if remaining<=0: return
	var checkpoint := ceili(remaining/10)
	remaining = maxf(0,remaining-dt)
	works.pose(remaining, sim.DAY_LEN * 2, dt)
	if remaining>0:
		if ceili(remaining/10)!=checkpoint: decor.save()
		return
	expanded = true
	if not sim.edit_mode: shop.show_completed_shop()
	sim.first_row = -EXTRA_ROWS
	sim.COLS = 7 + EXTRA_COLS
	sim._rebuild_nav()
	decor.save()
	if decor.modal.visible and not decor.researching and decor.note: decor.open_build_tab(0)
	create_tween().set_ignore_time_scale(true).set_trans(Tween.TRANS_SINE).tween_method(resize,0.0,1.0,1.65)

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

func scaffold() -> void:
	var cell: float = shop.CELL
	var width := EXTRA_COLS * cell
	var depth := EXTRA_ROWS * cell
	var right := 10.8 + width
	var rear := -10.8 - depth
	# 뒤쪽 전체와 기존 가게 오른편만 흙바닥으로 덮는다.
	shop.block(works, Vector3(width/2,-0.035,-10.8-depth/2),Vector3(21.6+width,.1,depth),"c49970")
	shop.block(works, Vector3(10.8+width/2,-0.035,0),Vector3(width,.1,21.6),"c49970")
	_side_frame(-10.8, rear, EXTRA_ROWS)
	_side_frame(right, rear, shop.GRID + EXTRA_ROWS)
	# 뒤쪽 왼편 세 칸은 공사차 통로다.
	for i in range(3, shop.GRID + EXTRA_COLS):
		shop.block(works,Vector3(-10.8+(i+.5)*cell,1.85,rear),Vector3(cell-.04,3.7,.2),"60c4bc" if i%2 else "49aca9")

func _side_frame(x: float, rear: float, rows: int) -> void:
	var cell: float = shop.CELL
	var frame := Node3D.new()
	works.add_child(frame)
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
