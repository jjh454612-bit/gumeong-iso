extends SceneTree
## 기본 검사는 각 창을 열어 실제 버튼을 잰다. --extra는 다른 탭·단계, --digits는 숫자별 검사.
## --before는 수정 전 코드로 실행할 때 출력 폴더만 구분한다.
const Art = preload("res://shop3d/ui_art.gd")
const VALUES := ["1","5","8","10","12","60","200","3,000","0","2","3","4","6","7","9","3000"]
var shop
var sim
var out: String
var before := false
var baselines := {}
var failures := 0
var samples := 0

func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		print("PASS 화면 없음, 가격 픽셀 측정 생략")
		quit()
		return
	run.call_deferred()

func run() -> void:
	if root.size != Vector2i(2340,1080):
		root.borderless = true
		root.size = Vector2i(2340,1080)
		for i in 4: await process_frame
	print("SIZE ",root.size)
	before = "--before" in OS.get_cmdline_user_args()
	out = "res://.godot/price/%s_%d/" % ["before" if before else "after",root.size.x]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.cheat = false
	var path := out+"test_%d_" % Time.get_ticks_usec()
	sim.layout_path = path+"layout.cfg"
	sim.decor_path = path+"decor.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("merchant","mart",true)
	cfg.set_value("calendar","weather","sun")
	cfg.set_value("calendar","elapsed",32.0)
	cfg.set_value("wallet","money",150000)
	cfg.set_value("wallet","gems",500)
	cfg.save(sim.decor_path)
	seed(471)
	root.add_child(shop)
	shop.apply_quality(2)
	var f: Dictionary = sim._counter()
	sim.set_process(false)
	var win = shop.layout.upgrade
	for i in 48: await process_frame
	shop.tutorial.close_tip()
	sim.goals.hide()
	if "--digits" in OS.get_cmdline_user_args():
		await digits()
		await finish()
		return
	if "--extra" in OS.get_cmdline_user_args():
		await extra(win)
		await finish()
		return
	sim.merchant.offers = {"gonggi":6,"home:pot_carrot":10,"ticket":5}
	sim.merchant._always()
	sim.merchant.offers["home:painting_tiger"] = 10
	sim.merchant.open()
	await check("장사꾼",sim.merchant.panel)
	sim.merchant.panel.hide()
	sim.merchant.permit = true
	sim.decor.open_research(0)
	await check("연구",sim.decor.modal)
	sim.decor.modal.hide()
	win.open_list()
	await check("강화목록",win.card)
	win.hide()
	win.open(f)
	await check("강화",win.card)
	win._request_sale(true)
	await check("팔기",win.card)
	win.hide()
	sim._bottom_pick("건설")
	await check("건설",sim.decor.modal)
	sim.decor.modal.hide()
	sim.goals.open()
	await check("도전과제",sim.goals.body)
	sim.goals.hide()
	sim.merchant.mart = false
	sim.merchant.expanded = false
	sim.goals.done.clear()
	for q in sim.goals.LIST[0].slice(0,13): sim.goals.done[q[0]] = true
	sim.goals.done.erase("counter")
	sim.goals.done["cvsput"] = true
	sim.goals.open()
	await check("보상",sim.goals.body)
	sim.goals.hide()
	sim.merchant.mart = true
	sim.merchant.expanded = true
	for day in 7:
		sim.goals.daily.count = day
		sim.daily_window.open()
		await check("일일보상%d일"%(day+1),sim.daily_window.body)
	sim.daily_window.hide()
	sim.staff.open()
	await check("직원고용",sim.staff.board)
	sim.staff.turn_post(1)
	await check("고급모집",sim.staff.board)
	sim.staff.turn_post(1)
	await check("특급모집",sim.staff.board)
	sim.merchant.tickets = 1
	sim.staff.open()
	await check("공고권",sim.staff.board)
	sim.staff.post(0)
	for i in sim.staff.applicants.size(): sim.staff.applicants[i].progress = [0.0,0.5,0.95][i]
	sim.staff.show_results()
	await check("설득",sim.staff.board)
	if not sim.staff.applicants.is_empty():
		var worker = sim.staff.applicants.pop_back()
		sim.staff.workers.append(worker)
		sim.staff.card(worker)
		await check("직원카드",sim.staff.board)
		sim.staff.workers.pop_back()
	sim.staff.hide()
	var store := preload("res://shop3d/home/shop.gd").new()
	sim.mode_btn.get_parent().add_child(store)
	store.setup(sim)
	store.open(0,[])
	await check("집가구",store)
	store.hide()
	sim.decor.owned.pen = true
	sim._set_mode("edit")
	shop.layout.add_fixture("shelf")
	shop.layout.confirm()
	sim.set_process(false)
	sim._toggle_order()
	sim.order_rows.pen.hit.pressed.emit()
	await check("발주",sim.order_panel)
	sim.order_panel.hide()
	sim.contest.data = {"phase":"apply","stage":0}
	sim.contest.window.show_form()
	await check("대회",sim.contest.window.page)
	sim.contest.window.dismiss()
	shop.tutorial.show_tip("build")
	if shop.tutorial.card: await check("도움말",shop.tutorial.card)
	shop.tutorial.close_tip()
	sim.away.open()
	await check("복귀",sim.away.page)
	sim.away.hide()
	shop.town.ask()
	await check("퇴근",shop.town.ask_box)
	shop.town._ask_done()
	sim.records.cur.sales = 24690
	sim.investor.waiting = true
	sim.investor.open()
	sim.investor.choice_box.show()
	await check("투자",sim.investor.choice_box)
	await finish()

func finish() -> void:
	shop.queue_free()
	for i in 4: await process_frame
	print("TOTAL ",samples," failures=",failures)
	quit(int(failures>0))

# 같은 버튼의 값만 바꿔 글자의 기준선과 쉼표, 통화 그림 간격을 확인한다.
func digits() -> void:
	var panel := ColorRect.new()
	panel.color = Color("fff9ec")
	panel.size = Vector2(480,80)
	panel.position = Vector2((sim.SW-480)/2,140)
	sim.mode_btn.get_parent().add_child(panel)
	var buttons := []
	for i in 4:
		var b := Button.new()
		b.position = Vector2(12+i*118,24)
		b.size = Vector2(94,32)
		panel.add_child(b)
		Art.button(b,i>=2)
		var row: HBoxContainer = sim._price_row(b,Rect2(Vector2.ZERO,b.size),0,"coin" if i%2==0 else "diamond","",15)
		sim._catalog_price(row,18)
		if i<2: Art.orange_text(row.get_node("Amount"))
		buttons.append(b)
	for value in VALUES:
		for b in buttons:
			b.get_node("Price/Amount").text = value
			b.accessibility_name = value
		for i in 3: await process_frame
		var full := await shot()
		full.save_png(out+"숫자"+value+".png")
		await measure("숫자"+value,buttons,full)

func extra(win) -> void:
	sim.merchant.permit = true
	for tab in [1,2]:
		sim.decor.open_research(tab)
		await check("가구연구" if tab == 1 else "장식연구",sim.decor.modal)
		sim.decor.modal.hide()
	sim.merchant.large_mart = true
	sim.decor.open_research(0)
	await check("백화점공사",sim.decor.buttons.permit.get_parent())
	sim.decor.modal.hide()
	sim.merchant.large_mart = false
	sim.merchant.mart = false
	for expanded in [false,true]:
		sim.merchant.expanded = expanded
		sim.decor.open_research(0)
		await check("중형마트공사" if expanded else "편의점공사",sim.decor.buttons.permit.get_parent())
		sim.decor.modal.hide()
	sim.merchant.mart = true
	sim.money = 99000000
	for kind in ["corner_meat","cvs_counter"]:
		sim.decor.owned[kind] = true
		sim._set_mode("edit")
		shop.layout.add_fixture(kind)
		shop.layout.confirm()
		sim.set_process(false)
	var desk: Dictionary = sim.furniture.back()
	assert(desk.kind=="cvs_counter")
	desk.stars = win.Upgrade.max_level(desk)
	win.open(desk)
	await check("계산대전환",win.card)
	win.hide()
	win.info(sim.furniture[1])
	await check("코너정보",win.card)
	win.hide()
	win.open_list()
	await check("강화선택",win.card)
	win.hide()
	shop.town.set_process(false)
	shop.town.off_button.show()
	sim.CornerText.center(shop.town.off_button)
	await check("집으로",shop.town.off_button)
	shop.town.off_button.hide()
	sim.notice.warn("진열대가 부족해요","shelf")
	await check("진열대안내",sim.notice.poor)
	sim.notice.poor.free()
	for phase in ["mail","result"]:
		sim.contest.data = {"phase":phase,"division":"물건","event":"i:candy","stage":0,"seed":4,"year":1}
		sim.contest.window.show_form()
		await check("대회안내" if phase=="mail" else "대회결과",sim.contest.window.page)
		sim.contest.window.dismiss()
	sim.decor.owned.pen = true
	sim._set_mode("edit")
	shop.layout.add_fixture("shelf")
	shop.layout.confirm()
	sim.set_process(false)
	sim._toggle_order()
	sim.order_rows.pen.hit.pressed.emit()
	await create_timer(0.3).timeout
	# 좁을 때의 두 줄 배치를 재현할 긴 주문 예시
	var row: Dictionary = sim.order_rows.pen
	var pick: Button = row.buttons[0]
	pick.get_node("Quantity").text = "최대 1,000개 발주"
	pick.get_node("Price/Amount").text = sim._comma(140000)
	pick.accessibility_name = "볼펜 1,000개 발주, 동전 140,000"
	sim._ink_picks(row)
	await check("두줄발주",sim.order_panel)

func shot() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

# 프로젝트의 snap_2d_transforms_to_pixel은 각 부모의 이동을 화면 픽셀로 반올림한 뒤 합친다.
func screen(c: Control) -> Transform2D:
	var t := root.get_stretch_transform()
	while c:
		t.origin += (c.position*t.get_scale()).round()
		c = c.get_parent_control()
	return t

func check(page: String, panel: Control) -> void:
	await create_timer(0.32).timeout
	for i in 5: await process_frame
	var pending := []
	var candidates := panel.find_children("*","Button",true,false)
	if panel is Button: candidates.append(panel)
	for b: Button in candidates:
		if not b.is_visible_in_tree(): continue
		var row := b.find_child("Price",true,false)
		if row and row.is_visible_in_tree() and row.has_node("Amount") and b.has_meta("pressable"):
			pending.append(b)
		elif b.has_node("Caption") or b.name in ["Daily","Later","Hire"] or (b.has_meta("pressable") and not b.text.is_empty()):
			pending.append(b)
	var batch := 0
	while true:
		var page_id := page if not batch else page+str(batch)
		var full := await shot()
		full.save_png(out+page_id+".png")
		if pending.is_empty():
			print("NO_BUTTON ",page)
			if page not in ["건설","집가구"]: failures += 1
			return
		var buttons := []
		for b: Button in pending:
			var clip := Rect2(Vector2.ZERO,full.get_size())
			var parent := b.get_parent_control()
			while parent:
				if parent.clip_contents: clip = clip.intersection(screen(parent)*Rect2(Vector2.ZERO,parent.size))
				parent = parent.get_parent_control()
			if clip.grow(0.5).encloses(screen(b)*Rect2(Vector2.ZERO,b.size)): buttons.append(b)
		if buttons.is_empty():
			print("MISSING ",page,pending.size())
			failures += 1
			return
		await measure(page_id,buttons,full)
		for b in buttons: pending.erase(b)
		if pending.is_empty(): return
		var next: Control = pending.front()
		var sc := next.get_parent_control()
		while sc and not sc is ScrollContainer: sc = sc.get_parent_control()
		if sc:
			var delta := next.global_position-sc.global_position
			if sc.get_v_scroll_bar().max_value > sc.size.y: sc.scroll_vertical += int(delta.y)-9
			if sc.get_h_scroll_bar().max_value > sc.size.x: sc.scroll_horizontal += int(delta.x)
		for i in 3: await process_frame
		batch += 1

# 숫자, 아이콘, 글씨, 버튼 판을 차례대로 지워 각각의 실제 바깥선을 잰다.
func measure(page: String, buttons: Array, full: Image) -> void:
	var rows := {}
	var titles := []
	var native := {}
	var arrows := {}
	for b in buttons:
		var row = b.find_child("Price",true,false)
		if row and row.is_visible_in_tree() and row.has_node("Amount"):
			rows[b] = row
			row.get_node("Amount").modulate.a = 0
		for l in b.find_children("*","Label",true,false):
			if l.name != "Amount" and l.is_visible_in_tree(): titles.append(l)
	var icons := await shot()
	for row in rows.values(): row.get_node("Icon").modulate.a = 0
	var words := await shot()
	for l in titles: l.modulate.a = 0
	for b: Button in buttons:
		if b.icon:
			arrows[b] = b.icon
			b.icon = null
		if b.text:
			native[b] = b.text
			b.text = ""
	var blank := await shot()
	for b in buttons: b.self_modulate.a = 0
	var background := await shot()
	for l in titles: l.modulate.a = 1
	for b: Button in buttons:
		b.self_modulate.a = 1
		if native.has(b): b.text = native[b]
		if arrows.has(b): b.icon = arrows[b]
		var area := screen(b)*Rect2(Vector2.ZERO,b.size)
		var region := Rect2i(area.grow(3)).intersection(Rect2i(Vector2i.ZERO,full.get_size()))
		var edge := diff(blank,background,region)
		var title := diff(words,blank,region)
		var group := title
		var delta := 0.0
		var key := b.accessibility_name
		if key.is_empty(): key = native.get(b,"")
		if rows.has(b):
			var row: Control = rows[b]
			var amount: Label = row.get_node("Amount")
			amount.modulate.a = 1
			row.get_node("Icon").modulate.a = 1
			var icon := diff(icons,words,region)
			var num := diff(full,icons,region,amount.text)
			if not icon.has_area() or not num.has_area():
				print("MISSING ",page,key,area,icon,num)
				failures += 1
				continue
			if page.begins_with("숫자"):
				if not baselines.has(b): baselines[b] = {}
				var lines: Dictionary = baselines[b]
				lines[amount.text] = num.end.y
				var gap := num.position.x-icon.end.x
				if gap != roundf(3*root.get_stretch_transform().y.y) or lines.values().max()-lines.values().min()>1:
					print("BASELINE ",page," gap=",gap," lines=",lines)
					failures += 1
				if amount.text == "3000" and lines["3,000"] != num.end.y: failures += 1
			delta = icon.get_center().y-num.get_center().y
			group = icon.merge(num)
			if title.has_area(): group = group.merge(title)
			if not key: key = row.accessibility_name
		if not edge.has_area() or not group.has_area():
			print("MISSING ",page,key,edge,group)
			failures += 1
			continue
		var a := group.position-edge.position
		var z := edge.end-group.end
		print("PIX|",page,"|",buttons.find(b),"|",key,"|",a.y,"|",z.y,"|",a.x,"|",z.x,"|",delta,"|",edge,"|",title)
		samples += 1
		if absf(delta)>1 or absf(a.y-z.y)>1 or absf(a.x-z.x)>1: failures += 1

# 실제 화면에서 같은 배경을 뺀 외곽. 쉼표 꼬리는 기준선 검사에서 뺀다.
func diff(a: Image, b: Image, region: Rect2i, value := "") -> Rect2:
	var bounds := Rect2i()
	var columns := []
	for x in range(region.position.x,region.end.x):
		var top := region.end.y
		var end := region.position.y
		for y in range(region.position.y,region.end.y):
			var d := a.get_pixel(x,y)-b.get_pixel(x,y)
			if maxf(absf(d.r),maxf(absf(d.g),absf(d.b))) < 0.12: continue
			top = mini(top,y)
			end = y+1
		if end <= top: continue
		var column := Rect2i(x,top,1,end-top)
		if "," in value: columns.append(column)
		bounds = bounds.merge(column) if bounds.has_area() else column
	if "," in value and bounds.has_area():
		var digits := Rect2i()
		var count := value.replace(",","").length()
		for col: Rect2i in columns:
			var t := float(col.position.x-bounds.position.x)/bounds.size.x
			# 세 자리마다 찍힌 쉼표는 양옆 숫자의 테두리와 붙기도 한다.
			# 첫 숫자와 맨 뒤 두 숫자의 중심부에서 공통 높이를 읽고 폭은 원래 외곽을 쓴다.
			if t > 0.65/count and t < 1.0-1.55/count: continue
			digits = digits.merge(col) if digits.has_area() else col
		return Rect2(bounds.position.x,digits.position.y,bounds.size.x,digits.size.y)
	return Rect2(bounds)
