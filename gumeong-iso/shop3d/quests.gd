extends ColorRect
# 퀘스트 (대표님 2026-12-17)
# 목표를 차례로 하나씩 열어 두고(한 번에 3개), 다 하면 "받기"로 다이아를 받는다.
# 판매·손님 수는 퀘스트가 생긴 뒤부터 센다. 진열대·연구·단골·매력도·직원·확장은 지금 상태를 본다.

const SHOWN := 3
## [아이디, 제목, 종류, 목표, 보상 다이아, 물품(종류가 sell일 때)]
const LIST := [
	["candy20", "사탕 20개 팔기", "sell", 20, 2, "candy"],
	["shelf2", "진열대 2개 놓기", "shelves", 2, 2, ""],
	["guest20", "손님 20명 받기", "guests", 20, 3, ""],
	["sold100", "물건 100개 팔기", "sold", 100, 3, ""],
	["lab3", "연구 3개 끝내기", "research", 3, 3, ""],
	["member5", "단골 손님 5명 모으기", "members", 5, 4, ""],
	["charm30", "매력도 30 넘기기", "charm", 30, 4, ""],
	["earn30k", "물건 팔아 30,000 벌기", "earn", 30000, 4, ""],
	["staff1", "직원 1명 고용하기", "staff", 1, 5, ""],
	["sold500", "물건 500개 팔기", "sold", 500, 5, ""],
	["guest200", "손님 200명 받기", "guests", 200, 6, ""],
	["member15", "단골 손님 15명 모으기", "members", 15, 6, ""],
	["charm80", "매력도 80 넘기기", "charm", 80, 8, ""],
	["expand", "편의점으로 넓히기", "expand", 1, 10, ""],
	["cvs3", "편의점 신상품 3개 연구하기", "cvs", 3, 8, ""],
	["sold2000", "물건 2,000개 팔기", "sold", 2000, 10, ""],
]

var sim
var path := ""
var done := {}       # 보상까지 받은 퀘스트
var counts := {"sold":0, "guests":0, "earn":0, "sell":{}}
var board: Control
var body: Control
var alert: TextureRect

func setup(game) -> void:
	sim = game
	path = str(sim.decor_path).replace(".cfg","_quests.cfg")
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		done = cfg.get_value("quests","done",{})
		counts = cfg.get_value("quests","counts",counts)
	hide()
	theme = sim.mode_btn.theme
	color = sim.Storefront.DIM
	sim.center_overlay(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	board = Control.new()
	add_child(board)
	sim._catalog_sheet(board,"퀘스트",hide)
	body = Control.new()
	body.position = Vector2(13,57)
	body.size = Vector2(310,board.size.y-70)
	board.add_child(body)

func save() -> void:
	if path == "": return
	var cfg := ConfigFile.new()
	cfg.set_value("quests","done",done)
	cfg.set_value("quests","counts",counts)
	cfg.save(path)

# ---------- 세기 ----------
func sale(id: String, amount: int) -> void:
	counts.sold += 1
	counts.earn += amount
	counts.sell[id] = counts.sell.get(id,0) + 1

func guest() -> void:
	counts.guests += 1

func progress(q: Array) -> int:
	match q[2]:
		"sell": return counts.sell.get(q[5],0)
		"sold": return counts.sold
		"guests": return counts.guests
		"earn": return counts.earn
		"shelves": return sim.furniture.filter(func(f): return sim.place_of(f) in sim.SHELF_KINDS).size()
		"research":
			return sim.decor.owned.keys().filter(func(id): return id in sim.decor.PRICES or id in sim.decor.RESEARCH_COST or id in sim.decor.CVS_GOODS).size()
		"members": return sim.members.size()
		"charm": return sim.staff.attraction()
		"staff": return sim.staff.workers.size()
		"expand": return 1 if sim.merchant.expanded else 0
		"cvs": return sim.decor.owned.keys().filter(func(id): return id in sim.decor.CVS_GOODS).size()
	return 0

## 지금 보이는 퀘스트 (아직 안 받은 것 중 앞에서부터 3개)
func active() -> Array:
	var out := []
	for q in LIST:
		if done.has(q[0]): continue
		out.append(q)
		if out.size() >= SHOWN: break
	return out

func claimable() -> bool:
	return active().any(func(q): return progress(q) >= q[3])

## 메뉴의 빨간 점 (simulation이 가끔 부름)
func refresh_alert() -> void:
	if alert: alert.visible = claimable()

func claim(id: String) -> void:
	for q in active():
		if q[0] != id or progress(q) < q[3]: continue
		done[id] = true
		sim.decor.gems += q[4]
		sim.records.gems(q[4])
		sim.decor.save()
		sim.decor._refresh_gem_label()
		save()
		ShopAudio.play("unlock")
		open()
		refresh_alert()
		return

# ---------- 창 ----------
func open() -> void:
	for child in body.get_children(): child.queue_free()
	var list := active()
	if list.is_empty():
		var all_done: Label = sim._catalog_caption(body,"모든 퀘스트를 끝냈어요!\n새 퀘스트를 기다려 주세요",Rect2(0,20,310,60),15)
		all_done.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in list.size():
		var q: Array = list[i]
		var have := mini(progress(q), q[3])
		var ready := have >= q[3]
		var card := Panel.new()
		card.position = Vector2(0, i*(86+sim.Storefront.GAP))
		card.size = Vector2(310,86)
		card.add_theme_stylebox_override("panel", sim.Storefront.surface("fffdf8","ebddc6",16))
		body.add_child(card)
		var title: Label = sim._catalog_caption(card, q[1], Rect2(14,8,190,24), 15)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.position = Vector2(14,40)
		bar.size = Vector2(190,10)
		bar.max_value = q[3]
		bar.value = have
		for key in ["background","fill"]:
			var style := StyleBoxFlat.new()
			style.bg_color = Color("ebddc6" if key=="background" else "5dbfa6")
			style.set_corner_radius_all(5)
			bar.add_theme_stylebox_override(key,style)
		card.add_child(bar)
		var count: Label = sim._catalog_caption(card, "%s / %s" % [sim._comma(have), sim._comma(q[3])], Rect2(14,54,190,20), 12)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		count.add_theme_constant_override("outline_size",0)
		count.add_theme_color_override("font_color", sim.Storefront.MUTED)
		var get := Button.new()
		get.position = Vector2(214,22)
		get.size = Vector2(84,42)
		get.disabled = not ready
		if ready: sim.Storefront.button(get,"ffd066","e9ae2e")
		else: sim.Storefront.button(get,"f3e8d6","e3d3b6")
		card.add_child(get)
		var reward: HBoxContainer = sim._price_row(get, Rect2(0,0,84,42), q[4], "diamond", "", 15)
		sim._catalog_price(reward, 18)
		get.accessibility_name = "%s 보상 다이아 %d%s" % [q[1], q[4], "" if ready else " (아직)"]
		get.pressed.connect(claim.bind(q[0]))
	show()
	move_to_front()
