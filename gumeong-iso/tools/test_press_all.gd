extends SceneTree
# 모든 창의 모든 단추를 하나하나 누른다. 눌러도 화면·돈·알림이 하나도 안 바뀌면 "반응 없음"으로 실패 (대표님 2026-12-27 "모든 곳을 다 봐야돼")
# -- <단계> <부자|가난> [창 이름 ...]
const STAGES := {"구멍가게":[],"편의점":["expanded"],"중형마트":["expanded","mart"],"대형마트":["expanded","mart","large_mart"],"백화점":["expanded","mart","large_mart","department"]}   # 백화점은 홍보영상 촬영에만 쓴다
var shop
var sim
var d
var town
var stage := "구멍가게"
var rich := true
var seen := {}
var dead := []
var count := 0
var step := 0
func _initialize(): run.call_deferred()

func frames(n := 3): for i in n: await process_frame

func fresh():
	if is_instance_valid(shop):
		shop.queue_free()
		await frames(2)
	Engine.time_scale = 1.0
	paused = false
	step += 1
	var tag := "res://.godot/pa_%d_%d_" % [OS.get_process_id(),step%4]
	for e in ["d.cfg","l.cfg","t.cfg"]: if FileAccess.file_exists(tag+e): DirAccess.remove_absolute(tag+e)
	for e in ["d_away.cfg","d_daily.cfg","d_missions.cfg","d_quests.cfg","d_records.cfg"]: if FileAccess.file_exists(tag+e): DirAccess.remove_absolute(tag+e)
	var c := ConfigFile.new()
	for key in STAGES[stage]: c.set_value("merchant",key,true)
	if stage == "대형마트": c.set_value("merchant","floors",2)
	if stage == "백화점": c.set_value("merchant","floors",4)
	c.save(tag+"d.cfg")
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.layout_path = tag+"l.cfg"; sim.decor_path = tag+"d.cfg"; shop.tutorial.save_file = tag+"t.cfg"
	root.add_child(shop)
	await frames(5)
	d = sim.decor
	town = shop.town
	shop.tutorial.enabled = false
	shop.tutorial.guide_done = true
	sim.goals.daily.popped = true
	d.guide.done = {"lab":true,"star":true,"staff":true,"staff_open":true,"home":true}
	sim.money = 900000000 if rich else 0
	d.gems = 99999 if rich else 0
	for f in [["shelf",Vector2i(1,3)]]:
		var x: Dictionary = sim.make_fixture(f[0]); x.cell = f[1]
		sim.furniture.append(x); shop.build_fixture(x)
	sim.staff.workers.append({"look":sim.STAFF_CANDIDATES[0],"title":"시험","stats":[50,50,50,50,50],"progress":1.0})
	sim.merchant.permit = true
	town.state.box = ["bedding"]
	sim._refresh_ui(); sim._refresh_money_label()
	sim.set_process(false)
	for w in [sim.daily_window,sim.regular_talk,sim.away,sim.receipt]: w.hide()
	await frames(2)

func home(): town._enter_home(); await frames(3)
func dept():
	town.books.data.floors = 3
	town._enter_dept(); await frames(3)
func shelf(): return sim.furniture.filter(func(f): return f.kind == "shelf")[0]

func openers() -> Dictionary:
	var o := {"첫 화면":func(): pass, "메뉴":func(): sim._toggle_drop(), "발주":func(): sim._toggle_order(),
		"발주 펼침":func(): sim._toggle_order(); sim._order("candy"); sim._refresh_ui(),
		"직원":func(): sim.staff.open(), "직원 정보":func(): sim.staff.card(sim.staff.workers[0]),
		"도전과제":func(): sim.goals.open(0), "출석":func(): sim.daily_window.open(), "영수증":func(): sim.receipt.open(),
		"평점":func(): sim.records.open_rating(), "손님":func(): sim.regulars.open(sim), "상점":func(): sim.merchant.new_month(); sim.merchant.trading = true; sim.merchant.open(),
		"대회 신청":func(): sim.contest.draw(sim); sim.contest.window.show_form(),
		"강화 목록":func(): shop.layout.upgrade.open_list(), "강화":func(): shop.layout.upgrade.open(shelf()), "가구 정보":func(): shop.layout.upgrade.info(shelf()),
		"충전 동전":func(): d.open_charge("coin"), "충전 다이아":func(): d.open_charge("diamond"), "설정":func(): d.open_audio(),
		"투자자":func(): sim.investor.open(), "지도":func(): town.open(), "퇴근":func(): town.ask(), "이사":func(): await home(); town.offer_move(1),
		"집":home, "집 배치":func(): await home(); town._start_edit("",-1), "집 가구 놓기":func(): await home(); town._start_edit("bedding",0),
		"배치":func(): sim._set_mode("edit"), "가구 놓기":func(): sim._set_mode("edit"); var m = sim.money; sim.money = 900000000; shop.layout.add_fixture("shelf"); sim.money = m}
	for i in 5: o["건설 %d" % i] = func(): d.storage = [{"kind":"shelf"}]; d.open_build_tab(i)
	for i in 3: o["연구 %d" % i] = func(): d.open_research(i)
	for i in 4: o["상점 %d" % i] = func(): sim.merchant.new_month(); sim.merchant.trading = true; sim.merchant.open(i)
	for i in 6: o["집 가구 %d" % i] = func(): await home(); town.open_store(i)
	if stage == "대형마트":
		o["백화점"] = dept
		o["백화점 짓기"] = func(): town.offer_build()
		for i in 5: o["백화점 매장 %d" % i] = func(): await dept(); town.dept.store.open(i)
	return o

func shown(c) -> bool: return c.is_visible_in_tree()
func key(b) -> String:
	var name_text: String = b.accessibility_name if b.accessibility_name else b.text if b is Button and b.text else str(b.name)
	return name_text if not name_text.begins_with("@") else "%s %s" % [b.get_class(),b.tooltip_text]
func buttons() -> Array: return root.find_children("*","BaseButton",true,false).filter(func(b): return shown(b) and b.mouse_filter != Control.MOUSE_FILTER_IGNORE and b.size.x > 4)

## 지금 화면에 보이는 것. 눌린 단추의 눌림 효과는 빼고 글·그림·창·돈·시점만 본다
func look() -> Dictionary:
	var out := {"돈":sim.money,"다이아":d.gems,"배치":sim.edit_mode,"층":sim.current_floor,"속도":Engine.time_scale,"옮김":town.moving,"집":town.home != null,"백화점":town.dept != null,
		"공사":sim.merchant.remaining,"알림":sim.notice.said if is_instance_valid(sim.notice.poor) else "","회전":shop.layout.turn,"집회전":town.edit.chosen.turn if is_instance_valid(town.edit) and town.edit.chosen else 0,"소리":str([AudioServer.is_bus_mute(0)]),"카메라":str(shop.camera.global_transform)}
	for c in root.find_children("*","Control",true,false):
		if not shown(c): continue
		var v := ""
		if c is Label or c is Button: v = c.text
		if c is TextureRect and c.texture: v += c.texture.resource_path
		if c is BaseButton: v += str(c.button_pressed) if c.toggle_mode else ""
		if not c is BaseButton: v += str(c.global_position.round())
		if c is Range: v += str(c.value)
		if c is ScrollContainer: v += str(c.scroll_vertical)+str(c.scroll_horizontal)
		if c is BaseButton: v += str(c.modulate)+str(c.get_theme_stylebox("normal").get_instance_id())+str(c.disabled)
		out[c.get_instance_id()] = v
	return out

func tap(p: Vector2):
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = p
		e.global_position = p
		root.push_input(e,true)
		await process_frame

func press(b: Control) -> String:
	var p = b.get_parent()
	while p and not p is ScrollContainer: p = p.get_parent()
	if p: p.ensure_control_visible(b); await frames(2)
	var at := b.get_global_rect().get_center()
	if not root.get_visible_rect().has_point(at): return "화면 밖"
	var m := InputEventMouseMotion.new()
	m.position = at; m.global_position = at
	root.push_input(m,true)
	var top = root.gui_get_hovered_control()
	if not is_instance_valid(top): return "가려짐"
	if top != b and not (top and (b.is_ancestor_of(top) or top.is_ancestor_of(b) and top is BaseButton)): return "가려짐"
	if is_instance_valid(sim.notice.poor): sim.notice.poor.free()
	sim.drop_swallow = 0   # 시험은 실제 시간보다 빨리 누르므로
	var a := look()
	await frames(4)
	var idle := look()
	await tap(at)
	await frames(4)
	count += 1
	var after := look()
	for k in after: if not idle.has(k) or (after[k] != idle[k] and a.get(k) == idle[k]): return "됨"
	for k in idle: if not after.has(k): return "됨"
	return "반응 없음"

func open(o: Callable, path: Array) -> bool:
	await fresh()
	await o.call()
	await frames(16)
	for k in path:
		var found := buttons().filter(func(b): return key(b) == k)
		if found.is_empty(): return false
		var said: String = await press(found[-1])
		if said != "됨": return false
		for i in 60:
			if not town.moving: break
			await process_frame
	return true

func walk(title: String, o: Callable, path: Array):
	if not await open(o,path): return
	var list := buttons().map(key)
	var top := 0
	var first := true
	for k in list:
		if seen.has(k) : continue
		if not first and not await open(o,path): return
		var b := buttons().filter(func(x): return key(x) == k)
		if b.is_empty(): continue
		first = false
		var said: String = await press(b[-1])
		if said in ["가려짐","화면 밖"]: continue   # 뒤 창의 단추. 앞에 나올 때 누른다
		seen[k] = true
		if said == "반응 없음" and not k.ends_with("(아직)") and not k.ends_with("사는 집") and k != "배송중": dead.append("%s %s: %s > %s" % [stage,"부자" if rich else "가난"," > ".join([title]+path),k])
		elif path.is_empty():
			var more := buttons().map(key).filter(func(x): return not list.has(x) and not seen.has(x))
			if not more.is_empty(): await walk(title,o,[k])
			first = false

func run():
	root.size = Vector2i(1560,720)
	root.get_node("ShopAudio").SETTINGS = "res://.godot/pa_%d_audio.cfg" % OS.get_process_id()   # 이 컴퓨터의 소리·화질 설정은 건드리지 않는다
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: stage = a[0]
	if a.size() > 1: rich = a[1] == "부자"
	await fresh()
	var all := openers()
	var names := all.keys()
	var always := buttons().map(key)   # 늘 떠 있는 단추는 첫 화면에서만 누른다
	if a.size() > 2:   # 몇 번째 조각 / 조각 수
		names = names.filter(func(n): return names.find(n)%int(a[3]) == int(a[2])) if a[2].is_valid_int() else Array(a.slice(2))
	for n in names:
		var was := count
		if n != "첫 화면": for k in always: seen[k] = true
		await walk(n,all[n],[])
		print("  ",n," ",count-was)
	for x in dead: print("FAIL ",x)
	print(stage," ",rich," 누른 단추 ",count," 반응 없음 ",dead.size())
	if dead.is_empty(): print("PRESS ALL OK")
	quit(0 if dead.is_empty() else 1)
