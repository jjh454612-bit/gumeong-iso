extends SceneTree
## 창을 하나씩 띄워 놓고 돈이 바뀌고 물건이 팔리는 동안 글씨가 떨리는지 화면 점으로 잰다 (대표님 2026-12-25). 숨은 화면에서 돌린다

var bad := 0
var shop
var sim
var win
var f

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
	sim.receipt.hide()
	sim.goals.hide()
	sim.daily_window.hide()
	sim.regulars.hide()
	shop.tutorial.close_tip()
	if sim.order_panel.visible: sim._toggle_order()
	if sim.drop_open: sim._toggle_drop()

func labels() -> Dictionary:
	var out := {}
	for l: Label in root.find_children("*","Label",true,false):
		if l.text.is_empty() or not l.is_visible_in_tree(): continue
		if l.name == "Bang": continue   # 바탕 없는 느낌표는 뒤 바닥이 비쳐 늘 바뀐다. 자리는 test_hud_side가 본다
		var r := l.get_global_rect()
		if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:   # 글씨 폭만 본다. 빈 옆자리로 뒤 장면이 비칠 수 있다
			var wide := l.get_theme_font("font").get_multiline_string_size(l.text,HORIZONTAL_ALIGNMENT_LEFT,-1,l.get_theme_font_size("font_size")).x+8
			if wide < r.size.x: r = Rect2(r.position.x+(r.size.x-wide)/2,r.position.y,wide,r.size.y)
		var room := Rect2(Vector2.ZERO,Vector2(sim.SW,sim.SH))
		var up := l.get_parent()   # 목록 밖으로 가려진 글씨는 뺀다
		while up is Control:
			if up.clip_contents: room = room.intersection(up.get_global_rect())
			up = up.get_parent()
		if room.encloses(r) and r.has_area(): out["%s @%s" % [l.text.replace("\n"," "),r.position.round()]] = r
	return out

func show(n: int, total: int, title: String) -> void:
	for i in 50: await process_frame
	var z: float = root.get_stretch_transform().get_scale().y
	var before := {}
	var shaken := {}
	var seen := {}
	for i in 40:
		if i%8 == 3:
			sim.money += 50
			for g in sim.furniture:
				if g.has("slots") and g.slots.any(func(x): return x != ""):
					g.slots[g.slots.find_custom(func(x): return x != "")] = ""
					break
			sim._refresh_ui()
		if "흔들기" in OS.get_cmdline_user_args() and i in [20,21]:
			var l: Label = root.find_children("*","Label",true,false).filter(func(x): return x.is_visible_in_tree() and x.text != "").back()
			l.position.x += 0.4 if i == 20 else -0.4
		await process_frame
		await RenderingServer.frame_post_draw
		var page := root.get_texture().get_image()
		var now := {}
		var list := labels()
		for key in list:
			var r: Rect2 = list[key]
			var piece := page.get_region(Rect2i(Rect2(r.position*z,r.size*z)))
			piece.convert(Image.FORMAT_L8)
			now[key] = piece
			if before.has(key) and before[key].get_data() != piece.get_data():
				var a: PackedByteArray = before[key].get_data()
				var b: PackedByteArray = piece.get_data()
				var count := 0
				var from := 99999
				var to := -1
				for k in mini(a.size(),b.size()):
					if absi(a[k]-b[k]) > 25:
						count += 1
						from = mini(from,k%piece.get_width())
						to = maxi(to,k%piece.get_width())
				if count > 3: print("  바뀐 자리 ",key," 글자칸 ",r," 가로 ",r.position.x+from/z,"~",r.position.x+to/z)
				if count > 3: shaken[key] = maxi(shaken.get(key,0),count)
			elif not before.has(key) and seen.has(key): shaken[key] = 9999   # 사라졌다 다시 나타남
			seen[key] = true
		before = now
	print("창 ",title," 글씨 ",before.size()," 떨린 글씨 ",shaken.size()," ",shaken)
	bad += shaken.size()
	if "shot" in OS.get_cmdline_user_args(): root.get_texture().get_image().save_png("res://.godot/ts_%02d.png" % n)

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
	cfg.set_value("wallet","money",950000)
	cfg.set_value("wallet","gems",500)
	cfg.save(sim.decor_path)
	root.add_child(shop)
	shop.apply_quality(2)
	sim.decor.owned["corner_meat"] = true
	sim._set_mode("edit")
	shop.layout.add_fixture("corner_meat")
	f = sim.furniture.back()
	f.cell = Vector2i(4,-2)
	shop.layout.confirm()
	win = shop.layout.upgrade
	sim.set_process(false)
	sim.goals.daily.popped = true
	shop.set_process(false)
	shop.weather_fx.set_process(false)
	shop.tutorial.enabled = false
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
		["발주 펼침", func():
			sim._toggle_order()
			for g in sim.furniture:
				if g.has("want"):
					for j in g.want.size(): if g.want[j] == "candy" and j%2 == 0: g.slots[j] = "candy"
			sim._order("candy")],
		["도전과제", func(): sim.goals.open()],
		["일일보상", func(): sim.daily_window.open()],
		["확장 목록 펼침", func(): sim.side.toggle()],
		["건설", func(): sim._bottom_pick("건설")],
		["연구", func(): sim.decor.open_research(0)],
		["장사꾼", func(): sim.merchant.open()],
		["영수증", func(): sim.receipt.open()],
		["평점", func(): sim.records.open_rating()],
		["손님", func(): sim.regulars.open(sim)],
		["설정", func(): sim.decor.open_audio()],
		["메뉴 + 가게 정보", func(): sim._toggle_drop()],
	]
	# 말에 "코너"를 붙이면 코너와 발주 창만, "흔들기"를 붙이면 일부러 한 번 흔들어 도구가 잡아내는지 본다
	var words := OS.get_cmdline_user_args()
	if "코너" in words: steps = steps.filter(func(t): return "코너" in t[0] or "발주 펼침" in t[0])
	if "밖" in words: steps = [   # 투자자·대회·지도·집
		["투자자", func(): sim.investor.waiting = true; sim.investor.open(); sim.investor.chat.skip() if sim.investor.chat.has_method("skip") else null],
		["대회 신청", func(): sim.investor.panel.hide(); sim.contest.data = {"phase":"apply","stage":2}; sim.contest.window.show_form(); paused = false],
		["지도", func(): sim.contest.window.hide(); shop.town.open()],
		["집 침실 가구", func(): shop.town.go_home(); await wait(3.0); shop.town.open_store(0)],
		["집 장식 가구", func(): shop.town.open_store(3)],
	]
	if "앞" in words: steps = steps.slice(0,10)   # 둘로 나눠 한꺼번에 돌릴 때
	if "뒤" in words: steps = steps.slice(10)
	assert(sim.Corner.GOODS.has(f.kind))
	for i in steps.size():
		close_all()
		await process_frame
		steps[i][1].call()
		await show(i+1,steps.size(),steps[i][0])
	close_all()
	if has_method("quit_note"): call("quit_note")
	print("떨린 글씨 모두 ",bad)
	print("끝OK")
	quit()
