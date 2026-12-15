extends Control
# 튜토리얼 (대표님 2026-12-15)
# 1) 처음 시작: 건설에서 진열대 놓기 → 발주에서 사탕 주문까지 말풍선과 화살표로 안내
# 2) 화면을 처음 열면 그 화면 캡처 + 짧은 설명 창을 한 번 보여 준다 (art/tips/<id>.png)

const SAVE := "user://tutorial.cfg"
const TIPS := {
	"build": ["건설", "진열대·냉장고 같은 설비와\n야외 시설, 장식을 사서 가게를 꾸며요."],
	"edit": ["배치", "가구를 끌어서 옮기고\n✓를 누르면 그 자리에 놓여요."],
	"order": ["발주", "물품을 골라 주문하면 트럭이 가져다줘요.\n진열대 빈자리만큼 주문할 수 있어요."],
	"research": ["물품 연구", "다이아로 새 물품과 설비를 열어요.\n열린 물품은 발주에서 주문할 수 있어요."],
	"staff": ["직원 고용", "공고를 내서 알바를 뽑아요.\n등급이 높을수록 일을 잘하고, 매달 월급이 나가요."],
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
	size = Vector2(360, sim.SH)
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
	showing = id
	seen[id] = true
	_save()
	dim = ColorRect.new()
	dim.color = Color(0.05,0.03,0.08,0.6)
	dim.size = Vector2(360, sim.SH)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var picture: Texture2D = null
	var path := "res://art/tips/%s.png" % id
	if ResourceLoader.exists(path): picture = load(path)
	var image_h := 236.0 if picture else 0.0
	var h := 150.0 + image_h
	card = sim._plate(dim, Rect2(18,(sim.SH-h)*0.5,324,h), "fff6dc", "b87042")
	if picture:
		var frame := Panel.new()
		frame.position = Vector2(14,14)
		frame.size = Vector2(296,image_h-8)
		frame.add_theme_stylebox_override("panel", sim._soft("f3e2c4","deb584",10))
		frame.clip_contents = true
		card.add_child(frame)
		var shot := TextureRect.new()
		shot.texture = picture
		shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		shot.position = Vector2(4,4)
		shot.size = frame.size-Vector2(8,8)
		shot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(shot)
	sim._caption(card, TIPS[id][0], Rect2(0,image_h+8,324,30), 19)
	var body: Label = sim._caption(card, TIPS[id][1], Rect2(16,image_h+38,292,52), 13)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_constant_override("outline_size",0)
	var ok := Button.new()
	ok.text = "확인"
	ok.position = Vector2(102,h-54)
	ok.size = Vector2(120,40)
	ok.focus_mode = Control.FOCUS_NONE
	for state in ["normal","hover","pressed"]:
		ok.add_theme_stylebox_override(state, sim._soft({"normal":"8ddfc5","hover":"a6ead4","pressed":"6fcbb0"}[state],"368377",12))
	ok.add_theme_color_override("font_color", Color(sim.C_TEXT))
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
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble_text = sim._caption(bubble, "", Rect2(10,4,280,50), 14)
	bubble_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble_text.add_theme_constant_override("outline_size",0)
	arrow = sim._caption(self, "▼", Rect2(0,0,40,40), 30)
	arrow.add_theme_color_override("font_color", Color("ff6f5e"))
	arrow.add_theme_color_override("font_outline_color", Color.WHITE)
	arrow.add_theme_constant_override("outline_size",6)
	bubble.hide()
	arrow.hide()

func _say(text: String, point_at := -1.0, top := false) -> void:
	bubble_text.text = text
	bubble.size.y = 58.0 if "\n" in text else 42.0
	bubble_text.size.y = bubble.size.y-8.0
	bubble.position.y = sim.SAFE + 76.0 if top else sim.SH - sim.BOT_H - 60.0 - bubble.size.y
	bubble.show()
	arrow.visible = point_at >= 0.0
	if point_at >= 0.0:
		arrow.position = Vector2(point_at-20, sim.SH - sim.BOT_H - 52.0 + sin(clock*6.0)*5.0)

func _guide() -> void:
	bubble.hide()
	arrow.hide()
	if guide_done or showing != "": return
	var other := _open_now()
	if other in ["staff","regulars","merchant","contest","research"]: return
	var order_x := 93.0
	var build_x := 266.0
	# 배치 중에는 진열대가 이미 목록에 들어가 있으니 확정 전까지는 첫 단계로 본다
	if not sim.installed("shelf") or sim.edit_mode:
		if sim.edit_mode: _say("진열대를 끌어서 자리를 잡고\n✓를 눌러 놓아요", -1, true)
		elif sim.decor.modal.visible: _say("진열대를 눌러요", -1, true)
		else: _say("먼저 진열대를 놓아 볼까요?\n건설을 눌러요", build_x)
		return
	if wait_left < 0.0 and sim.pending.is_empty() and sim._stocked_shelves().is_empty():
		if sim.edit_mode: return
		if sim.order_panel.visible: _say("사탕을 누르고 수량을 골라요", -1, true)
		elif sim.decor.modal.visible: _say("닫기를 누르고 발주로 가요", -1, true)
		else: _say("이제 물건을 들여와요!\n발주를 눌러요", order_x)
		return
	if wait_left < 0.0: wait_left = 7.0
	if sim.order_panel.visible: return
	_say("트럭이 오면 진열대가 채워져요.\n손님이 오면 저절로 팔려요!")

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
			if id != "" and not seen.has(id) and TIPS.has(id): show_tip(id)
		_guide()
	elif arrow.visible:
		arrow.position.y = sim.SH - sim.BOT_H - 52.0 + sin(clock*6.0)*5.0
