extends Control
# 위에서 스르륵 내려왔다 사라지는 알림과, 돈 칸 밑에 뜨는 지출. 지출은 알바 월급과 발주만 (대표님 2026-12-26)
# 알림은 끝난 일만 알린다: 연구 완료·도전과제 달성·공사 완료·새 단골·연구창에 새 물품. 발주하라는 식의 재촉은 넣지 않는다.
const UIArt = preload("res://shop3d/ui_art.gd")
const CornerText = preload("res://shop3d/corner_text.gd")
const TALL := 28.0   # 돈 칸(26)과 가운데를 맞춘다
const PX := 13
const HOLD := 2.2        # 알림이 머무는 시간(초)
const SPEND_HOLD := 1.9
const LINE := 18.0
const ROWS := 3
const RED := Color("d8352a")
const INK := Color("241a14")

var sim
var waiting := []        # [글, 그림 넣는 함수, 도전과제 여부, 과제 아이디]
var showing: Panel
var later := {}          # 창이 열려 있는 동안 나간 돈. 창을 닫으면 돈 칸 밑에 뜬다
var spends := {}         # 까닭 -> {row, sum, slot, tween}

func setup(game) -> void:
	sim = game
	theme = sim.mode_btn.theme
	process_mode = Node.PROCESS_MODE_ALWAYS   # 시간이 멈춘 창 위에 뜬 까닭도 밀어서 치운다
	fit()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = UIArt.FILTER

func fit() -> void:
	size = Vector2(sim.SW,sim.SH)
	for card in [showing,poor]: if is_instance_valid(card) and grab.get("card") != card: card.position.x = _middle(card)

func _middle(card: Control) -> float: return roundf((size.x-card.size.x)/2)
func _top() -> float: return roundf(_pill().get_center().y-TALL/2)

# ---------- 위에서 내려오는 알림 ----------
## 창이 열려 있으면 돈 칸도 알림 자리도 창에 가려진다. 닫을 때까지 기다린다
func covered() -> bool:
	var shop = sim.get_parent()
	return shop.tutorial.sim != null and shop.tutorial._open_now() != "" or shop.layout.upgrade.visible or sim.investor.panel.visible or sim.records.visible

## 기다리는 알림까지 모두 치운다 (시험용)
func clear() -> void:
	waiting.clear()
	if showing: showing.free()
	showing = null

func _ready() -> void:
	var t := Timer.new()
	t.wait_time = 0.25
	t.autostart = true
	t.ignore_time_scale = true
	t.timeout.connect(_catch_up)
	add_child(t)

func _catch_up() -> void:
	if not sim or get_tree().paused or (later.is_empty() and waiting.is_empty()) or covered(): return
	var due := later
	later = {}
	for reason in due: spend(due[reason],reason)
	if not showing: _next()

func tell(text: String, picture: Callable, goal := false, id := "", finished := false) -> void:
	var entry := [text,picture,goal,id,finished]
	if goal: waiting.insert(waiting.rfind_custom(func(one): return one[4])+1,entry)   # 공사·연구가 끝났다는 알림 다음에 달성
	else: waiting.append(entry)
	if not showing: _next()

func _next() -> void:
	showing = null
	# 앞 알림에서 창을 열고 뒤 과제의 보상까지 받은 경우
	while not waiting.is_empty() and waiting[0][2] and sim.goals.done.has(waiting[0][3]):
		waiting.pop_front()
	if waiting.is_empty() or covered(): return
	var one: Array = waiting.pop_front()
	var card := _card(self,one[0],one[1])
	showing = card
	# 늘 화면 가운데, 돈 칸을 가려도 된다 (대표님 2026-12-27)
	card.position = Vector2(_middle(card),-TALL-4)
	move_to_front()
	if one[2]: card.set_meta("goal",one[3])
	CornerText.center(card)
	_come(card,0.1,0.38)

func _ride(card: Panel) -> Tween:
	if card.has_meta("ride"): card.get_meta("ride").kill()
	var t := card.create_tween().set_ignore_time_scale(true)
	card.set_meta("ride",t)
	return t

## 한 칸씩 움직여 글씨가 안 떨린다
func _to(card: Panel, at: Vector2) -> void: card.position = at.round()

func _come(card: Panel, wait: float, time: float) -> void:
	card.set_meta("clock",-1.0)
	var t := _ride(card)
	t.tween_interval(wait)
	t.tween_method(func(at: Vector2): _to(card,at),card.position,Vector2(_middle(card),_top()),time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_callback(func(): card.set_meta("clock",0.0))

## way 쪽으로 나가며 사라진다. 나가는 동안은 다시 안 잡힌다
func _leave(card: Panel, way: Vector2, time: float, fade := false) -> void:
	card.set_meta("clock",-1.0)
	card.set_meta("gone",true)
	var goal := card.position+way
	if way.x == 0.0: goal.y = -TALL-4
	var t := _ride(card)
	t.tween_method(func(at: Vector2): _to(card,at),card.position,goal,time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if fade else Tween.EASE_IN)
	if fade: t.parallel().tween_property(card,"modulate:a",0.0,time)
	t.tween_callback(func():
		card.queue_free()
		if card == showing: _next())

# ---------- 손가락으로 밀어서 치우기 (대표님 2026-12-27) ----------
# 알림 위에서 시작한 손가락을 받아 둔다. 밀면 알림이 따라가고, 그냥 눌렀으면 밑에 있던 것에 그대로 넘긴다
const SLIP := 8.0     # 이만큼 움직이면 미는 것
const THROW := 18.0   # 이만큼 밀고 떼면 사라진다
var grab := {}
var passing := false

func _under(at: Vector2) -> Panel:
	var town = sim.get_parent().town
	for card in [poor,showing]:
		if not is_instance_valid(card) or card.is_queued_for_deletion() or card.has_meta("gone") or not card.is_visible_in_tree() or not card.get_global_rect().has_point(at): continue
		if card == showing and (covered() or town.view != null or town.at_home()): continue   # 알림을 덮은 창을 누른 것
		return card
	return null

func _input(e: InputEvent) -> void:
	if passing or not sim: return
	var tap: bool = e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT or e is InputEventScreenTouch and e.index == 0
	if tap and e.pressed and (grab.is_empty() or grab.up):
		if not grab.is_empty(): _let_go()
		var card := _under(e.position)
		if card == null: return
		grab = {"card":card,"from":e.position,"base":card.position,"axis":Vector2.ZERO,"gone":0.0,"up":false,"events":[]}
	if grab.is_empty() or not (tap or e is InputEventMouseMotion or e is InputEventScreenDrag and e.index == 0): return
	get_viewport().set_input_as_handled()
	grab.events.append(e.duplicate())
	if tap:
		if not e.pressed: grab.up = true   # 손가락과 마우스 신호가 짝으로 온다. 다음 장면에서 마무리한다
		return
	if grab.up or not is_instance_valid(grab.card): return
	var far: Vector2 = e.position-grab.from
	if grab.axis == Vector2.ZERO:
		if far.length() < SLIP: return
		grab.axis = Vector2.RIGHT if absf(far.x) > absf(far.y) else Vector2.UP
		grab.card.set_meta("clock",-1.0)
		_ride(grab.card).kill()
		grab.base = grab.card.position
	grab.gone = far.x if grab.axis == Vector2.RIGHT else minf(far.y,0.0)
	_to(grab.card,grab.base+(Vector2(grab.gone,0) if grab.axis == Vector2.RIGHT else Vector2(0,grab.gone)))
	grab.card.modulate.a = clampf(1.0-absf(grab.gone)/160.0,0.35,1.0)

func _let_go() -> void:
	var g := grab
	grab = {}
	var alive: bool = is_instance_valid(g.card) and not g.card.is_queued_for_deletion()
	if g.axis != Vector2.ZERO:
		if not alive: return
		if absf(g.gone) >= THROW: _leave(g.card,Vector2(signf(g.gone)*140.0,0) if g.axis == Vector2.RIGHT else Vector2(0,-40),0.2,true)
		else:
			g.card.modulate.a = 1.0
			_come(g.card,0.0,0.15)
		return
	var tips = sim.get_parent().tutorial
	if alive and g.card.has_meta("goal") and not tips.locked and tips.only.is_empty() and not covered():
		_open_goal(g.card)
		return
	passing = true
	for e in g.events: get_viewport().push_input(e,true)
	passing = false

func _card(parent: Node, text: String, picture: Callable) -> Panel:
	var card := Panel.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.texture_filter = UIArt.FILTER
	card.theme = theme
	card.add_theme_stylebox_override("panel",UIArt.card_box())
	parent.add_child(card)
	if picture.is_valid(): picture.call(card,Rect2(10,4,20,20))
	var label: Label = sim._caption(card,text,Rect2(),PX)
	label.add_theme_color_override("font_color",sim.Storefront.TEXT)
	var wide := ceilf(label.get_theme_font("font").get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,PX).x)
	label.position = Vector2(35,0)
	label.size = Vector2(wide,TALL)
	card.size = Vector2(ceilf((35+wide+12)/2.0)*2.0,TALL)
	if not picture.is_valid():   # 글만 있으면 양옆이 똑같게
		card.size.x = ceilf((wide+28)/2.0)*2.0
		label.position.x = 1.0/get_viewport().get_stretch_transform().get_scale().x   # 판 그림이 화면 한 점 오른쪽으로 보인다
		label.size.x = card.size.x
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.set_meta("even_ink",true)
	return card

# ---------- 안 되는 까닭 ----------
var poor: Panel
var poor_layer: CanvasLayer
var said := ""

func lack(gem := false) -> void:
	warn("다이아가 부족해요" if gem else "돈이 부족해요","diamond" if gem else "coin")

## 눌렀는데 안 될 때 까닭을 도전과제 알림처럼 바로 띄운다. 창이 열려 있어도 맨 위에 뜬다 (대표님 2026-12-27)
func warn(text: String, icon := "") -> void:
	if is_instance_valid(poor):
		if said == text and not poor.has_meta("gone"): return   # 연달아 눌러도 하나만
		poor.free()
	said = text
	if poor_layer == null:
		poor_layer = CanvasLayer.new()
		poor_layer.process_mode = Node.PROCESS_MODE_ALWAYS   # 대회 창처럼 시간이 멈춘 창에서도 움직인다
		poor_layer.layer = 30   # 집·지도 화면(20)보다 위
		add_child(poor_layer)
	var card := _card(poor_layer,text,func(c,area):
		if sim.equipment(icon): UIArt.fitted(c,icon,sim.decor.preview_texture(icon),area)
		else: sim._art(c,icon if icon else "menu_decor",area))
	poor = card
	card.position = Vector2(_middle(card),-TALL-4)
	CornerText.center(card)
	_come(card,0.0,0.2)

func watch(button: Control, short: Callable, gem := false) -> void:
	explain(button,func(): return "" if not short.call() else "다이아가 부족해요" if gem else "돈이 부족해요","diamond" if gem else "coin")

## 꺼진 단추도 누르면 까닭을 알린다. 줄을 미는 손가락에는 안 뜬다
func explain(button: Control, why: Callable, icon := "") -> void:
	var from := [Vector2.INF]
	button.gui_input.connect(func(e):
		if not e is InputEventMouseButton or e.button_index != MOUSE_BUTTON_LEFT: return
		if e.pressed:
			from[0] = e.global_position
			return
		if from[0].distance_to(e.global_position) >= 9.0: return
		var text: String = why.call()
		if text: warn(text,icon))

func _open_goal(card: Panel) -> void:
	sim.goals.open(0,card.get_meta("goal"))
	card.hide()
	card.queue_free()
	if card == showing: showing = null

func _process(dt: float) -> void:
	if not grab.is_empty() and grab.up: _let_go()
	# 못 하는 까닭이 떠 있는 동안 도전과제 알림은 비켰다가 마저 보여 준다
	var aside := is_instance_valid(poor)
	if is_instance_valid(showing): showing.visible = not aside
	var step := dt / maxf(Engine.time_scale,0.001)
	if aside: _wait(poor,step,1.8)
	elif is_instance_valid(showing) and not get_tree().paused: _wait(showing,step,HOLD if waiting.is_empty() else 1.2)

func _wait(card: Panel, step: float, hold: float) -> void:
	var clock: float = card.get_meta("clock",-1.0)
	if clock < 0 or grab.get("card") == card: return
	card.set_meta("clock",clock+step)
	if clock+step >= hold: _leave(card,Vector2.ZERO,0.3)

func _pill() -> Rect2: return (sim.money_label.get_parent().get_parent() as Control).get_global_rect()

func researched(id: String, title: String) -> void:
	tell("%s 연구가 완료되었습니다" % title,func(card,area):
		if id == "car_center": sim._art(card,"menu_research",area)
		else: sim.decor.job_icon(card,id,area),false,"",true)

## 단골이 늘어 연구창에 새 물품이 생겼을 때. 그림 없이 글만 (대표님 2026-12-27)
func opened(title: String) -> void:
	tell("연구창에 %s 추가되었습니다" % (title+("이" if (title.unicode_at(title.length()-1)-0xAC00)%28 else "가")),Callable())

func achieved(title: String, id := "") -> void:
	tell("%s 도전과제를 달성했습니다" % title,func(card,area): sim._art(card,"menu_goal",area),true,id)

func stored(id: String, title: String) -> void:
	tell("%s 집 보관함에 있어요" % (title+("은" if (title.unicode_at(title.length()-1)-0xAC00)%28 else "는")),func(card,area): UIArt.fitted(card,"home:"+id,sim.decor.preview_texture("home:"+id),area))

func befriended(animal: String) -> void:
	tell("단골이 추가되었습니다",func(card,area): UIArt.picture(card,load("res://art/regulars/%s.png" % animal),area))

func built(title: String) -> void:
	tell("%s 공사가 완료되었습니다" % title,func(card,area): sim._art(card,"hud_build",area),false,"",true)

# ---------- 돈 칸 밑 지출 ----------
## 같은 까닭이 잇달아 나가면 떠 있는 줄에 더한다
func spend(amount: int, reason: String) -> void:
	if amount <= 0 or sim.closed or not sim.is_inside_tree(): return
	if covered():
		later[reason] = later.get(reason,0)+amount
		return
	var one: Dictionary = spends.get(reason,{})
	if one.is_empty():
		var used := spends.values().map(func(s): return s.slot)
		var open := range(ROWS).filter(func(i): return not i in used)
		if open.is_empty(): return
		var row := Control.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(row)
		one = {"row":row,"sum":0,"slot":open[0],"minus":_word(row,RED),"why":_word(row,INK)}
		one.why.text = reason
		spends[reason] = one
		row.modulate.a = 0.0
	else: one.tween.kill()
	one.sum += amount
	one.minus.text = "-"+sim._comma(one.sum)
	_lay(one)
	move_to_front()
	var row: Control = one.row
	CornerText.center(row,[one.minus,one.why])
	var t := row.create_tween().set_ignore_time_scale(true)
	one.tween = t
	t.tween_property(row,"modulate:a",1.0,0.18)
	t.tween_interval(SPEND_HOLD)
	t.tween_property(row,"modulate:a",0.0,0.4)
	t.tween_callback(func():
		spends.erase(reason)
		row.queue_free())

func _word(row: Control, color: Color) -> Label:
	var l: Label = sim._caption(row,"",Rect2(),14)
	l.add_theme_color_override("font_color",color)
	l.add_theme_color_override("font_outline_color",Color("fffaf0"))
	l.add_theme_constant_override("outline_size",4)
	l.set_meta("live_text",true)
	return l

## 빨간 금액, 검은 까닭을 한 줄로 돈 칸 한가운데 밑에
func _lay(one: Dictionary) -> void:
	var x := 0.0
	for l: Label in [one.minus,one.why]:
		var wide := ceilf(l.get_theme_font("font").get_string_size(l.text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x)
		l.position = Vector2(x,0)
		l.size = Vector2(wide,LINE)
		x += wide+5
	var pill := _pill()
	one.row.size = Vector2(x-5,LINE)
	one.row.position = Vector2(roundf(minf(pill.get_center().x-one.row.size.x/2,size.x-one.row.size.x-6)),roundf(pill.end.y+4+LINE*one.slot))
