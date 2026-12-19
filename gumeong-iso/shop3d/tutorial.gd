extends Control
# 튜토리얼 (대표님 2026-12-15)
# 1) 처음 시작: 건설에서 진열대 놓기 → 발주에서 사탕 주문까지 말풍선과 화살표로 안내
# 2) 화면을 처음 열면 그 대표 그림 + 짧은 설명 창을 한 번 보여 준다 (art/tips/<id>.png)

const SAVE := "user://tutorial.cfg"
const TIPS := {
	"build": ["건설", "진열대·냉장고 같은 설비와\n야외 시설, 장식을 사서 가게를 꾸며요."],
	"edit": ["배치", "가구를 끌어서 옮기고\n✓를 누르면 그 자리에 놓여요."],
	# 가구를 처음 놓고 나면 한 번 (대표님 2026-12-17)
	"charm": ["매력도", "매력도가 높을수록 손님이 많이 오고, 단골이 늘어나고,\n더 좋은 알바를 쓸 수 있어요."],
	"order": ["발주", "상품을 누르면 레벨과 매입가가 보여요.\n수량을 고르면 배송이 시작돼요."],
	"research": ["연구", "다이아로 새 물품과 가구를 열어요.\n열린 물품은 발주에서 주문할 수 있어요."],
	"staff": ["직원 고용", "공고를 내면 세 명이 면접을 보러 와요.\n고용한 직원에게는 매달 월급을 줘요."],
	"regulars": ["단골", "가게에 온 손님들을 모아 봐요.\n자주 오는 손님은 단골이 돼요."],
	"merchant": ["떠돌이 장사꾼", "가끔 들르는 장사꾼에게서\n특별한 물품과 가구를 살 수 있어요."],
	"contest": ["동네 대회", "8월에 신청서가 와요. 한 종목을 골라\n그해 기록으로 이웃 가게와 겨뤄요."],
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
	if cfg.load(SAVE) == OK:
		seen = cfg.get_value("tips","seen",{})
		guide_done = cfg.get_value("guide","done",false)
	# 이미 진열대가 있는 가게는 처음 안내가 필요 없다
	if not guide_done and sim.installed("shelf"): guide_done = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(sim.SW, sim.SH)
	sim.hud_root.get_parent().add_child(self)
	_build_bubble()

func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("tips","seen",seen)
	cfg.set_value("guide","done",guide_done)
	cfg.save(SAVE)

# ---------- 처음 여는 화면 설명 ----------
func _open_now() -> String:
	if sim.edit_mode: return "edit"
	if sim.order_panel.visible: return "order"
	if sim.decor.modal.visible: return "research" if sim.decor.researching else "build"
	if sim.staff.visible: return "staff"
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
		"staff":"menu_staff","regulars":"menu_guest","merchant":"gonggi","contest":"contest_seal"}
	var h := 205.0
	card = sim._dialog(dim,Vector2(324,h))
	card.theme = sim.mode_btn.theme
	if id=="build":
		var preview := TextureRect.new()
		preview.texture = sim.decor.preview_texture("shelf")
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		preview.position = Vector2(98,12)
		preview.size = Vector2(128,54)
		card.add_child(preview)
	elif id=="charm":
		var heart: Label = sim._catalog_caption(card, "♥", Rect2(0,8,324,60), 46)
		heart.add_theme_color_override("font_color", Color("ff6f9c"))
	else:
		sim._art(card,icons[id],Rect2(136,13,52,52))
	sim._catalog_caption(card, TIPS[id][0], Rect2(0,68,324,30), 19)
	var body: Label = sim._catalog_caption(card, TIPS[id][1], Rect2(16,98,292,52), 13)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size = Vector2(292,52)
	body.add_theme_constant_override("outline_size",0)
	var ok := Button.new()
	ok.text = "확인"
	ok.position = Vector2(13,h-51)
	ok.size = Vector2(298,38)
	ok.focus_mode = Control.FOCUS_NONE
	sim.Storefront.button(ok,"ffd066","e9ae2e")
	ok.add_theme_font_size_override("font_size",16)
	ok.pressed.connect(close_tip)
	card.add_child(ok)
	move_to_front()

func close_tip() -> void:
	showing = ""
	if dim: dim.queue_free()
	dim = null

# ---------- 처음 시작 안내 ----------
func _build_bubble() -> void:
	bubble = sim._plate(self, Rect2(30,0,300,58), "fffdf3", "b87042")
	bubble.add_theme_stylebox_override("panel",sim.Storefront.surface("fffdf8","ebddc6",16))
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

## 아래 버튼 위에서 까딱이는 화살표 높이
func _arrow_y() -> float:
	var base: float = sim.SH - 86.0 - 40.0 if _wide() else sim.SH - sim.BOT_H - 52.0
	return base + sin(clock*6.0)*5.0

func _say(text: String, point_at := -1.0, top := false) -> void:
	bubble_text.text = text
	bubble.size.y = 58.0 if "\n" in text else 42.0
	bubble_text.size.y = bubble.size.y-8.0
	bubble.position.x = floorf((sim.SW-300.0)*0.5)
	if _wide():
		bubble.position.y = 52.0 if top else sim.SH - 72.0 - bubble.size.y
	else:
		bubble.position.y = sim.SAFE + 76.0 if top else sim.SH - sim.BOT_H - 60.0 - bubble.size.y
	bubble.show()
	arrow.visible = point_at >= 0.0
	if point_at >= 0.0:
		arrow.position = Vector2(point_at-20, _arrow_y())

func _guide() -> void:
	bubble.hide()
	arrow.hide()
	if guide_done or showing != "" or is_instance_valid(sim.fixture_notice): return
	var other := _open_now()
	if other in ["staff","regulars","merchant","contest","research"]: return
	var order_x: float = 46.0 if _wide() else 93.0
	var build_x: float = sim.SW - 46.0 if _wide() else 266.0
	# 배치 중에는 진열대가 이미 목록에 들어가 있으니 확정 전까지는 첫 단계로 본다
	if not sim.installed("shelf") or sim.edit_mode:
		if sim.edit_mode: _say("진열대를 끌어서 자리를 잡고\n✓를 눌러 놓아요", -1, true)
		elif sim.decor.modal.visible:
			_say("진열대를 눌러요", -1, true)
			if sim.decor.note: bubble.position.y = sim.decor.card.position.y - bubble.size.y - 4
			if _wide(): bubble.position.y = sim.SH - 154.0 - bubble.size.y - 6.0   # 아래 한 줄 건설 창 바로 위
		elif sim.order_panel.visible: return
		else: _say("먼저 진열대를 놓아 볼까요?\n건설을 눌러요", build_x)
		return
	if wait_left < 0.0 and sim.pending.is_empty() and sim._stocked_shelves().is_empty():
		if sim.edit_mode: return
		if sim.order_panel.visible:
			_say("사탕을 누르고 수량을 골라요", -1, true)
			bubble.position.y = sim.order_panel.position.y - bubble.size.y - 4
			if _wide(): bubble.position.y = sim.SH - bubble.size.y - 6.0   # 가로 화면은 발주 창이 위까지 차서 아래쪽에
		elif sim.decor.modal.visible: _say("X를 눌러 닫고 발주로 가요", -1, true)
		else: _say("이제 물건을 들여와요!\n발주를 눌러요", order_x)
		return
	if wait_left < 0.0: wait_left = 7.0
	if sim.order_panel.visible: return
	_say("트럭이 오면 진열대가 채워져요.\n손님들이 곧 올 거예요!")

func _process(dt: float) -> void:
	if not enabled or sim == null: return
	clock += dt
	if wait_left > 0.0:
		wait_left -= dt
		if wait_left <= 0.0:
			guide_done = true
			_save()
	tick -= dt
	if tick <= 0.0:
		tick = 0.15
		if showing == "":
			var id := _open_now()
			if id in ["edit","regulars","merchant","contest"] and not seen.has(id): show_tip(id)
			elif id == "" and seen.has("edit") and not seen.has("charm") and sim.furniture.size() >= 2: show_tip("charm")
		_guide()
	elif arrow.visible:
		arrow.position.y = _arrow_y()
