extends SceneTree
## 모든 팝업창을 10초 간격으로 차례로 띄워 보여 주는 도구 (대표님 2026-12-21)

const GAP := 10.0
var shop
var sim
var win
var f
var tag: Label

func _initialize() -> void:
	run.call_deferred()

func wait(seconds: float) -> void:
	await create_timer(seconds,true,false,true).timeout

func close_all() -> void:
	win.hide()
	sim.staff.hide()
	sim.decor.modal.hide()
	sim.merchant.panel.hide()
	sim.records.hide()
	sim.regulars.hide()
	shop.tutorial.close_tip()
	if sim.order_panel.visible: sim._toggle_order()
	if sim.drop_open: sim._toggle_drop()

func show(n: int, total: int, title: String) -> void:
	tag.text = "%d / %d  %s" % [n,total,title]
	tag.get_parent().move_child(tag,-1)
	print(tag.text)
	await wait(GAP)

func run() -> void:
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.cheat = false
	var path := "res://.godot/tour_%d_"%Time.get_ticks_usec()
	sim.layout_path = path+"layout.cfg"
	sim.decor_path = path+"decor.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("merchant","mart",true)
	cfg.set_value("calendar","weather","sun")
	cfg.set_value("calendar","elapsed",32.0)
	cfg.set_value("wallet","money",150000)
	cfg.set_value("wallet","gems",500)
	cfg.save(sim.decor_path)
	root.add_child(shop)
	shop.apply_quality(2)
	sim._set_mode("edit")
	shop.layout.add_fixture("corner_meat")
	f = sim.furniture.back()
	f.cell = Vector2i(4,-2)
	shop.layout.confirm()
	win = shop.layout.upgrade
	sim.set_process(false)
	# 위쪽 가운데 작은 안내 글씨 (몇 번째 창인지)
	var layer := CanvasLayer.new()
	layer.layer = 100
	root.add_child(layer)
	tag = Label.new()
	tag.position = Vector2(0,4)
	tag.size = Vector2(sim.SW,20)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size",13)
	tag.add_theme_color_override("font_color",Color.WHITE)
	tag.add_theme_color_override("font_outline_color",Color.BLACK)
	tag.add_theme_constant_override("outline_size",4)
	layer.add_child(tag)
	await wait(1.5)
	var steps := [
		["코너 정보 (알바 없음)", func(): win.info(f)],
		["코너 정보 (알바 있음)", func():
			sim.staff.recruit(f); seed(471); sim.staff.post(0)
			var p: Dictionary = sim.staff.applicants[0]; p.progress = 1.0
			sim.staff.show_results(); sim.staff.decide(p,true); sim.staff.hide()
			f.stars = 3
			var lim: int = sim.Corner.capacity(3); var i := 0
			for id in f.stock: f.stock[id] = [lim,roundi(lim*0.6),roundi(lim*0.4),roundi(lim*0.26),roundi(lim*0.15),1][i%6]; i += 1
			win.info(f)],
		["코너 알바 카드", func(): sim.staff.card(f.employee)],
		["코너 설명", func(): shop.tutorial.show_tip("corner")],
		["직원 고용", func(): sim.staff.open()],
		["직원 고용 안내", func(): sim.staff.show_rates("")],
		["알바 결과", func():
			seed(5); sim.staff.post(0)
			for p in sim.staff.applicants: p.progress = 1.0
			sim.staff.applicants[1].progress = 0.4
			sim.staff.show_results()],
		["지원자 카드", func(): sim.staff.card(sim.staff.applicants[1])],
		["직원 카드 (자동 발주)", func():
			sim.staff.decide(sim.staff.applicants[0],true); sim.staff.close_results()
			sim.staff.card(sim.staff.workers[0])],
		["직원 목록", func(): sim.staff.open()],
		["가구 정보", func():
			var g = sim.furniture.filter(func(x): return sim.Upgrade.eligible(x) and not sim.Corner.GOODS.has(x.kind) and shop.layout.installed_index(x) >= 0)[0]
			win.info(g)],
		["가구 강화", func():
			var g = sim.furniture.filter(func(x): return sim.Upgrade.eligible(x) and not sim.Corner.GOODS.has(x.kind) and shop.layout.installed_index(x) >= 0)[0]
			win.open(g)],
		["코너 강화", func(): win.open(f)],
		["가구 팔기", func():
			var g = sim.furniture.filter(func(x): return sim.Upgrade.eligible(x) and not sim.Corner.GOODS.has(x.kind) and shop.layout.installed_index(x) >= 0)[0]
			win.fixture = g; win._request_sale(true)],
		["강화 목록", func(): win.open_list()],
		["발주", func(): sim._toggle_order()],
		["건설", func(): sim._bottom_pick("건설")],
		["연구", func(): sim.decor.open_research(0)],
		["장사꾼", func(): sim.merchant.open()],
		["영수증", func(): sim.receipt.open()],
		["평점", func(): sim.records.open_rating()],
		["손님", func(): sim.regulars.open(sim)],
		["설정", func(): sim.decor.open_audio()],
		["메뉴 + 가게 정보", func(): sim._toggle_drop()],
	]
	for i in steps.size():
		close_all()
		await process_frame
		steps[i][1].call()
		await show(i+1,steps.size(),steps[i][0])
	close_all()
	tag.text = "끝"
	await wait(3.0)
	quit()
