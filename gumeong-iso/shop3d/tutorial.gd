extends Control
# 튜토리얼 (대표님 2026-12-15)
# 1) 처음 시작: 건설에서 진열대 놓기 → 발주에서 사탕 주문까지 말풍선과 화살표로 안내
#    가리킨 것만 눌린다. 다이아가 처음 생기면 연구 창에서 물품 하나를 연구하게 이끈다 (대표님 2026-12-24)
#    구멍가게 동안은 새 물건 발주, 보상 받기, 진열대 하나 더, 강화, 알바까지 연달아 시킨다 (대표님 2026-12-26 "휘몰아쳐, 강제로")
# 그 뒤는 도전과제(quests.gd)를 보고 스스로 한다
# 2) 화면을 처음 열면 그 대표 그림 + 짧은 설명 창을 한 번 보여 준다 (art/tips/<id>.png)

const CornerText = preload("res://shop3d/corner_text.gd")
const UIArt = preload("res://shop3d/ui_art.gd")
var save_file := "user://tutorial.cfg"
const TIPS := {
	"build": ["건설", "진열대·냉장고 같은 설비와\n야외 시설, 장식을 사서 가게를 꾸며요."],
	"edit": ["배치", "가구를 끌어서 옮기고\n✓를 누르면 그 자리에 놓여요."],
	# 가구를 처음 놓고 나면 한 번 (대표님 2026-12-17)
	"charm": ["매력도", "매력도가 높을수록 손님이 많이 오고, 단골이 늘어나고,\n더 좋은 알바를 쓸 수 있어요."],
	"order": ["발주", "상품을 누르면 레벨과 매입가가 보여요.\n수량을 고르면 배송이 시작돼요."],
	"research": ["연구", "다이아로 새 물품과 가구를 열어요.\n열린 물품은 발주에서 주문할 수 있어요."],
	"staff": ["직원 고용", "공고를 내면 세 명이 면접을 보러 와요.\n고용한 직원에게는 매달 월급을 줘요."],
	"regulars": ["단골", "가게에 온 손님들을 모아 봐요.\n자주 오는 손님은 단골이 돼요."],
	"merchant": ["떠돌이 장사꾼", "메뉴의 상점을 누르면 장사꾼이 와요.\n해마다 1월에 새 물건을 들고 와요."],
	"contest": ["동네 대회", "부문을 고르면 갈매기가 종목을 알려 줘요.\n9월부터 12월까지 기록으로 겨뤄요."],
	# 코너를 처음 놓고 나면 한 번 (대표님 2026-12-21)
	"corner": ["코너 알바", "코너는 알바가 있어야 매출이 생겨요.\n코너 위 +를 눌러 알바를 뽑아 주세요."],
}


var sim
var seen := {}
var guide_done := false
var enabled := true
var dim: ColorRect
var card: Panel
var bubble: Panel
var bubble_text: Label
var arrow: Label
var showing := ""
var wait_left := -1.0
var tick := 0.0
var clock := 0.0

func setup(game) -> void:
	if not is_instance_valid(game) or not game.is_inside_tree(): return
	sim = game
	# 자동 검사·미리보기 도구는 따로 저장하므로 튜토리얼을 띄우지 않는다
	enabled = str(sim.layout_path).begins_with("user://shop_layout")
	var cfg := ConfigFile.new()
	if cfg.load(save_file) == OK:
		seen = cfg.get_value("tips","seen",{})
		guide_done = cfg.get_value("guide","done",false)
	# 이미 진열대가 있는 가게는 처음 안내가 필요 없다
	if not guide_done and sim.installed("shelf"): guide_done = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(sim.SW, sim.SH)
	sim.hud_root.get_parent().add_child(self)
	_build_bubble()
	get_viewport().size_changed.connect(func():
		await get_tree().process_frame   # 화면 폭을 다시 잰 뒤에
		size = Vector2(sim.SW, sim.SH)
		if is_instance_valid(dim): dim.size = size)

func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("tips","seen",seen)
	cfg.set_value("guide","done",guide_done)
	cfg.save(save_file)

# ---------- 처음 여는 화면 설명 ----------
func _open_now() -> String:
	if sim.edit_mode: return "edit"
	if sim.order_panel.visible: return "order"
	if sim.decor.modal.visible: return "research" if sim.decor.researching else "build"
	if sim.staff.visible: return "staff"
	if sim.goals.visible: return "goal"
	if sim.away.visible: return "away"
	if sim.regular_talk.visible: return "talk"
	if sim.receipt.visible: return "receipt"
	if sim.daily_window.visible: return "daily"
	if sim.regulars.visible: return "regulars"
	if sim.merchant.panel and sim.merchant.panel.visible: return "merchant"
	if sim.contest.window and sim.contest.window.visible: return "contest"
	return ""

func show_tip(id: String) -> void:
	if showing != "": return
	showing = id
	if enabled:
		seen[id] = true
		_save()
	dim = ColorRect.new()
	dim.color = sim.Storefront.DIM
	dim.size = Vector2(sim.SW, sim.SH)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var icons := {"build":"shelf_candy","edit":"menu_decor","order":"cupramen","research":"note",
		"staff":"menu_staff","regulars":"menu_guest","merchant":"gonggi","contest":"contest_seal","corner":"menu_staff"}
	# 작게 정리 (대표님 2026-12-21): 280×166, 버튼 30
	# 설명 글 줄 수만큼만 높이를 잡는다
	var font: Font = sim.mode_btn.theme.default_font if sim.mode_btn.theme and sim.mode_btn.theme.default_font else ThemeDB.fallback_font
	var text_h := ceilf(font.get_multiline_string_size(TIPS[id][1],HORIZONTAL_ALIGNMENT_CENTER,256,12).y)
	if TIPS[id][1].contains("✓"): text_h += 12.0
	var h := 74.0 + text_h + 10.0 + 30.0 + 12.0
	card = sim._dialog(dim,Vector2(280,h))
	card.theme = sim.mode_btn.theme
	if id=="build":
		var preview := TextureRect.new()
		preview.texture = sim.decor.preview_texture("shelf")
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		preview.position = Vector2(88,27)
		preview.size = Vector2(104,40)
		card.add_child(preview)
	elif id=="charm":
		var heart: Label = sim._catalog_caption(card, "♥", Rect2(0,26,280,42), 34)
		heart.add_theme_color_override("font_color", Color("ff6f9c"))
	else:
		sim._art(card,icons[id],Rect2(120,27,40,40))
	var heading: Label = sim._catalog_caption(card, TIPS[id][0], Rect2(0,54,280,24), 17)
	var body: Label = sim._catalog_caption(card, TIPS[id][1], Rect2(12,74,256,text_h), 12)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size = Vector2(256,text_h)
	body.add_theme_constant_override("outline_size",0)
	if TIPS[id][1].contains("✓"):
		body.text = TIPS[id][1].get_slice("\n",0)
		body.size.y = 20
		_tick_line(card,Rect2(12,94,256,20),TIPS[id][1].get_slice("✓",1),12,false)
	var ok := Button.new()
	ok.text = "확인"
	ok.position = Vector2(28,h-42)   # 창 틀의 둥근 모서리에 안 걸리게
	ok.size = Vector2(224,30)
	ok.focus_mode = Control.FOCUS_NONE
	UIArt.button(ok)
	UIArt.orange_text(ok)
	ok.add_theme_font_size_override("font_size",14)
	ok.pressed.connect(close_tip)
	card.add_child(ok)
	CornerText.caption(ok)
	UIArt.dress(card,heading)
	move_to_front()
	# 글씨를 실제 글자 외곽 기준으로 칸 가운데에 맞춘다 (글씨 정렬 필수)
	CornerText.center(card)

func close_tip() -> void:
	showing = ""
	if dim: dim.queue_free()
	dim = null

# ---------- 처음 시작 안내 ----------
func _build_bubble() -> void:
	bubble = sim._plate(self, Rect2(30,0,300,58), "fffdf3", "b87042")
	bubble.texture_filter = UIArt.FILTER
	bubble.add_theme_stylebox_override("panel",UIArt.card_box())
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble_text = sim._speech(sim._catalog_caption(bubble, "", Rect2(10,4,280,50), 14), 16)
	bubble_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble_text.add_theme_constant_override("outline_size",0)
	arrow = sim._catalog_caption(self, "▼", Rect2(0,0,40,40), 30)
	arrow.add_theme_color_override("font_color", Color("ff6f5e"))
	arrow.add_theme_color_override("font_outline_color", Color.WHITE)
	arrow.add_theme_constant_override("outline_size",6)
	bubble.hide()
	arrow.hide()

## 가로 화면 (대표님 2026-12-17): 발주는 왼쪽 아래 끝, 건설은 오른쪽 아래 끝, 윗줄은 한 줄
func _wide() -> bool:
	return sim.SW > sim.SH

## beside: 창이 열려 있을 때. 창을 가리지 않게 왼쪽 빈자리에 좁게 띄운다 (가로 화면)
func _say(text: String, top := false, beside := false) -> void:
	beside = beside and _wide() and sim.SW >= SIDE_BUBBLE*2.0+384.0+16.0
	var wide := SIDE_BUBBLE if beside else 300.0
	var tick := text.contains("✓")   # 둘째 줄의 체크는 위에 떠 있는 배치 완료 단추 그림으로 (대표님 2026-12-27)
	var first: String = text.get_slice("\n",0) if tick else text
	var changed: bool = bubble_text.text != first or bubble.size.x != wide or is_instance_valid(tick_line) != tick
	bubble_text.text = first
	bubble.size.x = wide
	bubble_text.size.x = wide-(8.0 if beside else 20.0)
	bubble_text.position.x = 4.0 if beside else 10.0
	bubble.size.y = 58.0 if "\n" in text else 42.0
	bubble_text.size.y = 25.0 if tick else bubble.size.y-8.0
	bubble.position.x = floorf((sim.SW-wide)*0.5)
	if _wide():
		bubble.position.y = 52.0 if top else sim.SH - 72.0 - bubble.size.y
	else:
		bubble.position.y = sim.SAFE + 76.0 if top else sim.SH - sim.BOT_H - 60.0 - bubble.size.y
	if beside: bubble.position = Vector2(floorf(((sim.SW-394.0)*0.5-wide)*0.5),floorf((sim.SH-bubble.size.y)*0.5))
	side_bubble = beside
	bubble.show()
	if changed or bubble_text.get_node_or_null("Ink") == null:
		bubble_text.set_meta("even_ink",rush_step == "staff")
		if is_instance_valid(tick_line): tick_line.free()
		tick_line = _tick_line(bubble,Rect2(10,29,wide-20,25),text.get_slice("✓",1),16,true) if tick else null
		CornerText.center(bubble,[bubble_text]+([tick_line.get_node("Words")] if tick else []))
	arrow.hide()

var tick_line: Control

## 체크 단추 그림 + 글 한 줄, 둘을 합쳐 가운데
func _tick_line(parent: Control, area: Rect2, words: String, px: int, speech: bool) -> Control:
	var line := Control.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.position = area.position
	line.size = area.size
	parent.add_child(line)
	var label: Label = sim._catalog_caption(line,words,Rect2(),px)
	label.name = "Words"
	if speech: sim._speech(label,px)
	label.add_theme_constant_override("outline_size",0)
	var wide := ceilf(label.get_theme_font("font").get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)
	var mark := Button.new()
	mark.focus_mode = Control.FOCUS_NONE
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.theme = sim.mode_btn.theme
	mark.size = Vector2(33,32)
	UIArt.button(mark)
	mark.draw.connect(sim.get_parent().layout.draw_symbol.bind(mark,"배치 완료"))
	line.add_child(mark)
	mark.size = Vector2(33,32)
	mark.scale = Vector2.ONE*(17.0 if speech else 13.5)/32.0   # 글씨 높이와 같게 (화면 점으로 재서 정함)
	var side: float = mark.size.x*mark.scale.x
	var gap := 6.0 if speech else 5.0
	var left := roundf((area.size.x-side-gap-wide)/2)
	mark.pivot_offset = mark.size/2
	mark.position = Vector2(left+side/2,area.size.y/2)-mark.size/2
	label.position = Vector2(left+side+gap,0)
	label.size = Vector2(wide,area.size.y)
	return line

const SIDE_BUBBLE := 180.0
var side_bubble := false

## 옆에 못 띄우는 좁은 화면에서만 아래나 위로 옮긴다
func _shift(y: float) -> void:
	if not side_bubble: bubble.position.y = y

var bob := Vector2.DOWN      # 화살표가 까딱이는 쪽 (가리키는 쪽)
var arrow_at := Vector2.ZERO

## 버튼을 가리킨다: 아래 줄 버튼은 위에서, 메뉴 버튼은 아래에서, 펼친 메뉴 칸은 왼쪽에서
func _point(button: Control, toward: Vector2) -> void:
	if not is_instance_valid(button) or not button.is_visible_in_tree(): return
	var area: Rect2 = get_global_transform().affine_inverse() * button.get_global_rect()
	bob = toward
	var reach := area.size.y/2 if toward.x == 0.0 else area.size.x/2
	arrow_at = area.get_center() - toward*(reach+18.0) - Vector2(20,20)
	arrow.pivot_offset = Vector2(20,20)
	arrow.rotation = Vector2.DOWN.angle_to(toward)
	arrow.show()
	_bob()

func _bob() -> void:
	arrow.position = arrow_at + bob*sin(clock*6.0)*4.0

# ---------- 가리킨 것만 눌리게 (대표님 2026-12-24) ----------
var only: Array = []   # 지금 누를 수 있는 버튼들. 비어 있고 locked도 아니면 아무거나 눌러도 된다
var locked := false    # 누를 버튼이 없어도 막는다 (기다리는 동안)
var floor_free := false   # 버튼만 막고 바닥은 끌 수 있게 (가구 자리 잡기)

func _unlock() -> void:
	only = []
	locked = false
	floor_free = false

## 가구를 끌어서 자리를 잡는 동안: 체크와 회전만 눌린다 (대표님 2026-12-26)
func _placing(buttons: Array, zones: Array) -> void:
	only = buttons.filter(func(b): return is_instance_valid(b) and b.is_visible_in_tree())
	locked = true
	floor_free = true
	for zone in zones: zone.hide()   # 보관·팔기 칸에 떨어뜨리지 않게

func _on_button(p: Vector2) -> bool:
	return sim.get_parent().find_children("*","BaseButton",true,false).any(func(b): return b.is_visible_in_tree() and b.get_global_rect().has_point(p))

## 가리키면서 다른 곳은 못 누르게 한다. 누를 수 없는 버튼이면 막지 않는다 (갇히지 않게)
func _force(targets: Array, toward: Vector2) -> void:
	only = targets.filter(func(b): return is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled and not _covered(b))
	arrow.hide()
	if not only.is_empty(): _point(only[0],toward)

## 다른 창이 버튼을 덮고 있는지
func _covered(target: Control) -> bool:
	return _over(sim.hud_root.get_parent(),target,false) or _over(sim.get_parent().town,target,true)

func _over(parent: Node, target: Control, above: bool) -> bool:
	for c in parent.get_children():
		if not c is Control or c == self or not c.visible or c.size.x < sim.SW*0.9 or c.size.y < sim.SH*0.9: continue
		if c.is_ancestor_of(target) or not (above or c.is_greater_than(target)): continue
		if c.mouse_filter == Control.MOUSE_FILTER_STOP or _over(c,target,above): return true
	return false

func _input(e: InputEvent) -> void:
	if sim and sim.closed: return   # 출근 장면의 SKIP은 안내 잠금에서 제외한다
	if only.is_empty() and not locked: return
	if not (e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventMouseButton or e is InputEventGesture): return
	if (e is InputEventScreenTouch or e is InputEventMouseButton) and not e.pressed: return   # 떼는 것은 늘 지나간다
	for b in only: if is_instance_valid(b) and b.is_visible_in_tree() and b.get_global_rect().has_point(e.position): return
	if floor_free and (e is InputEventScreenDrag or e is InputEventGesture or not _on_button(e.position)): return
	get_viewport().set_input_as_handled()
	# 안내 중에 다른 단추를 누르면 왜 안 눌리는지 알린다 (대표님 2026-12-27)
	if not only.is_empty() and (e is InputEventMouseButton or e is InputEventScreenTouch) and _on_button(e.position): sim.notice.warn("안내부터 따라 해 주세요","menu_goal")

## 메뉴 안의 칸을 누르게: 메뉴가 닫혀 있으면 메뉴 버튼부터
func _say_menu(text: String, entry: String) -> void:
	_say(text)
	if sim.drop_open: _force([sim.drop.find_child(entry,true,false)],Vector2.RIGHT)
	else: _force([sim.menu_button],Vector2.UP)

func _say_trophy() -> void:
	_say("첫 도전과제를 끝냈어요!\n도전과제에서 보상을 받아요")
	_force([sim.side.trophy],Vector2.UP)

func _say_dock(text: String, entry: String) -> void:
	_say(text)
	_force([sim.build_button.get_parent().get_node(entry)],Vector2.LEFT if entry == "07_order" else Vector2.DOWN)   # 발주 위에는 독수리·부엉이 얼굴이 온다

# ---------- 첫 보상과 첫 연구 ----------
## 진열대를 놓은 보상으로 다이아를 받고, 그 다이아로 물품 하나를 연구할 때까지만 이끈다
func _guide_on() -> void:
	var d = sim.decor
	var goals = sim.goals
	if d.guide.done.has("lab"):
		if lab_shown and not (d.modal.visible and d.researching): lab_shown = false   # 창을 닫으면 끝
		if lab_shown and rush_step == "": _guide_lab(false)
		else: _rush()
		return
	if sim.merchant.expanded or not d.labs.is_empty() or d.owned.keys().any(func(k): return k in d.PRICES or k in d.RESEARCH_COST):
		d.guide.done.lab = true
		d.save()
		return
	if d.modal.visible and d.researching:
		_guide_lab(true)
		return
	if goals.visible:
		if get_index() < goals.get_index(): move_to_front()
		var reward: Button = goals.body.find_child("shelf",true,false)
		if not reward or reward.disabled:
			_say("다이아를 받았어요!\nX를 눌러 닫아요",false,true)
			_force([_close_of(goals.board)],Vector2.LEFT)
		else:
			_say("끝낸 도전과제예요\n보상을 받아요",false,true)
			_force([reward],Vector2.LEFT)
		_shift(sim.SH-bubble.size.y-4.0)
		return
	var windows = sim.get_parent().layout.upgrade
	if _open_now() != "" or sim.edit_mode or windows.visible or sim.investor.panel.visible or sim.records.visible: return
	if d.PRICES.keys().any(func(k): return d.gems >= d.price_of(k)): _say_menu("다이아가 생겼어요!\n연구에서 새 물건을 열어 봐요","note")
	elif goals.sim and not goals.done.has("shelf") and goals.claimable(): _say_trophy()

## 연구 창 안: 살 수 있는 가장 싼 물품 하나를 누르게 하고, 시작하면 닫는 법까지
var lab_shown := false
func _guide_lab(choosing: bool) -> void:
	var d = sim.decor
	lab_shown = true
	if choosing:
		var ids: Array = d.PRICES.keys().filter(func(k): return d.buttons.has(k) and d.gems >= d.price_of(k))
		if ids.is_empty(): return
		ids.sort_custom(func(a,b): return d.price_of(a) < d.price_of(b))
		_say("이 물건을 연구해 볼까요?\n다이아를 눌러요",false,true)
		_force([d.buttons[ids[0]]],Vector2.LEFT)
	else:
		_say("연구를 시작했어요!\n끝나면 발주할 수 있어요",false,true)
		_force([_close_of(d.card)],Vector2.LEFT)
	_shift(sim.SH-bubble.size.y-4.0)

# ---------- 휘몰아치는 초반 (구멍가게 동안만) ----------
const BREATH := 5.0     # 하나 끝내고 다음을 시키기까지
const GIVE_UP := 90.0   # 이만큼 안 하면 그 일은 더 시키지 않는다
const TASKS := ["star","staff"]
var rush_step := ""
var rush_time := 0.0
var rest := 0.0

func _task_done(id: String) -> bool:
	if sim.decor.guide.done.has(id): return true
	match id:
		"star": return sim.furniture.any(func(f): return f.get("stars",0) > 0 or f.get("pity",0) > 0)
		"staff": return not sim.staff.workers.is_empty()
	return true

## 지금 할 수 있는 일인지. 돈은 물건을 들일 만큼 남을 때만 시킨다
func _task_ready(id: String) -> bool:
	match id:
		"star": return sim.furniture.any(func(f): return f.kind == "shelf" and sim.money >= sim.Upgrade.price(f)+2000)
		"staff": return sim.money >= sim.staff.PRICE[0]+3000 or not sim.staff.applicants.is_empty()
	return false

func _rush() -> void:
	if sim.merchant.expanded:
		rush_step = ""
		return
	if rush_step != "" and _task_done(rush_step):
		if rush_step == "staff" and not sim.staff.workers.is_empty(): sim.regular_talk.newbie = sim.staff.workers[0]   # 첫 알바의 인사
		_task_over(rush_step)
		rush_step = ""
		rest = BREATH
	if rush_step == "":
		if sim.get_parent().town.waiting_home() or rest > 0.0 or not _calm(): return
		for id in TASKS:
			if _task_done(id) or not _task_ready(id): continue
			rush_step = id
			rush_time = 0.0
			break
		if rush_step == "": return
	if rush_time > GIVE_UP:
		_task_over(rush_step)
		rush_step = ""
		return
	call("_task_"+rush_step)

func _task_over(id: String) -> void:
	sim.decor.guide.done[id] = true
	sim.decor.save()

## 아무 창도 안 열려 있는지
func _calm() -> bool:
	var windows = sim.get_parent().layout.upgrade
	return _open_now() == "" and not sim.edit_mode and not windows.visible and not sim.investor.panel.visible and not sim.records.visible and sim.get_parent().town.view == null

## 확인·회전·취소가 물건 위에 뜨므로 안내는 맨 아래 보관과 팔기 사이에
func _say_edit() -> void:
	_say("진열대를 끌어서 자리를 잡고\n✓를 눌러 놓아요",not _wide())
	if _wide(): bubble.position.y = sim.SH-bubble.size.y-8.0
	var l = sim.get_parent().layout
	_placing([l.accept_button,l.rotate_button] if l.panel.visible else [l.back_button],[l.stash_zone,l.sell_zone])

## 창 아래가 비었으면 아래에, 아니면 위에. 위에 띄우면 돈과 제목을 가린다
func _clear_of(window: Control) -> void:
	var under: float = (get_global_transform().affine_inverse()*window.get_global_rect()).end.y+6.0
	_shift(maxf(under,sim.SH-bubble.size.y-12.0) if under+bubble.size.y <= sim.SH-2.0 else 4.0)

func _task_star() -> void:
	var w = sim.get_parent().layout.upgrade
	if w.visible:
		if get_index() < w.get_index(): move_to_front()
		var go: Array = w.card.find_children("*","BaseButton",true,false).filter(func(b): return not b.disabled and (b.accessibility_name.begins_with("강화 도전") or b.accessibility_name == sim.label_of("shelf")+" 강화"))
		if w.busy: locked = true   # 강화하는 동안
		if w.busy or go.is_empty(): return
		_force([go[0]],Vector2.RIGHT)
	elif _calm(): _say_menu("돈이 모였어요!\n진열대를 강화해 볼까요?","menu_upgrade")

## 잠겨 있던 직원 메뉴가 풀리면서 공고 → 면접 → 고용까지 이어진다 (대표님 2026-12-27)
func _task_staff() -> void:
	var s = sim.staff
	if not s.opened():
		sim.lock_opening = true
		sim.decor.guide.done.staff_open = true
		sim.decor.save()
	if not s.applicants.is_empty():
		if s.visible: rush_time = 0.0   # 면접 보는 동안은 기다린다
		if not s.visible or not s.results_ready: return
		if get_index() < s.get_index(): move_to_front()
		_say("마음에 드는 알바를\n한 명 뽑아요",false,true)
		# 오른쪽 여백이 있으면 만족도 숫자를 가리지 않게 바깥에서 가리킨다.
		_force(s.board.find_children("*","BaseButton",true,false).filter(func(b): return b.accessibility_name == "고용"),Vector2.LEFT if side_bubble else Vector2.RIGHT)
		_clear_of(s.board)
		return
	if s.visible:
		var b = s.board.get_node_or_null("Recruit") if s.board else null
		if b == null: b = s.board.find_child("Recruit",true,false)
		if b == null: return
		if get_index() < s.get_index(): move_to_front()
		_say("알바를 모집해요",false,true)
		_force([b],Vector2.LEFT)
		_clear_of(s.board)
		if not side_bubble: bubble.hide()   # 옆자리가 없으면 창 제목을 가리니 화살표만
	elif _calm(): _say_menu("직원 고용이 열렸어요!\n알바를 뽑아 볼까요?","menu_staff")

func _close_of(window: Control) -> Control:
	for b in window.find_children("*","BaseButton",true,false): if b.accessibility_name == "닫기": return b
	return null

func _guide() -> void:
	bubble.hide()
	arrow.hide()
	_unlock()
	if showing != "": return
	if sim.get_parent().town.waiting_home():
		if rush_step != "": _rush()
		return
	if guide_done:
		_guide_on()
		return
	var other := _open_now()
	if other in ["staff","regulars","merchant","contest","research","away"]: return
	# 배치 중에는 진열대가 이미 목록에 들어가 있으니 확정 전까지는 첫 단계로 본다
	if not sim.installed("shelf") or sim.edit_mode:
		if sim.edit_mode: _say_edit()
		elif sim.decor.modal.visible:
			_say("진열대를 눌러요", true)
			_force([sim.decor.buttons.get("shelf")],Vector2.DOWN)
			if sim.decor.note: bubble.position.y = sim.decor.card.position.y - bubble.size.y - 4
			if _wide(): bubble.position.y = sim.SH - 154.0 - bubble.size.y - 6.0   # 아래 한 줄 건설 창 바로 위
		elif sim.order_panel.visible: return
		else: _say_dock("먼저 진열대를 놓아 볼까요?\n건설을 눌러요","08_build")
		return
	if wait_left < 0.0 and sim.pending.is_empty() and sim._stocked_shelves().is_empty():
		if sim.edit_mode: return
		if sim.order_panel.visible:
			_say("사탕을 누르고\n수량을 골라요",true,true)
			var candy: Dictionary = sim.order_rows.candy
			if sim.selected_product == "candy": _force([candy.buttons[10] if candy.buttons[10].visible else candy.buttons[0]],Vector2.RIGHT)   # 최대를 눌러 돈이 0이 되지 않게
			else: _force([candy.btn,candy.hit],Vector2.LEFT)
			_shift(sim.order_panel.position.y - bubble.size.y - 4)
			if _wide(): _shift(sim.SH - bubble.size.y - 6.0)   # 가로 화면은 발주 창이 위까지 차서 아래쪽에
		elif sim.decor.modal.visible:
			_say("X를 눌러 닫고 발주로 가요", true)
			_force([_close_of(sim.decor.card)],Vector2.DOWN)
		else: _say_dock("이제 물건을 들여와요!\n발주를 눌러요","07_order")
		return
	if wait_left < 0.0: wait_left = 7.0
	if sim.order_panel.visible: return
	_say("트럭이 오면 진열대가 채워져요.\n손님들이 곧 올 거예요!")
	locked = _calm()

func _process(dt: float) -> void:
	if not enabled or sim == null or sim.closed: return
	clock += dt
	var real := dt/maxf(Engine.time_scale,0.01)
	rest = maxf(0.0,rest-real)
	if rush_step != "": rush_time += real
	if wait_left > 0.0:
		wait_left -= dt
		if wait_left <= 0.0:
			guide_done = true
			_save()
	tick -= dt
	if tick <= 0.0:
		tick = 0.15
		if showing == "" and not sim.get_parent().town.waiting_home():
			var id := _open_now()
			if id in ["regulars","merchant","contest"] and not seen.has(id): show_tip(id)
			elif id == "" and sim.decor.guide.done.has("lab") and not seen.has("charm") and sim.furniture.size() >= 2: show_tip("charm")
			elif id == "" and not seen.has("corner") and sim.furniture.any(func(f): return f.has("employee")): show_tip("corner")
		_guide()
	elif arrow.visible: _bob()
