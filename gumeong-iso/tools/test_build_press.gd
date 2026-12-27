extends SceneTree
# 건설 창의 모든 칸을 가게 단계마다 하나씩 실제로 눌러 본다. 아무 반응 없는 칸이 하나라도 있으면 실패 (대표님 2026-12-27 "건축에서 눌리지가 않는다")
var shop
var sim
var d
var bad := []
var count := 0
var over = null   # 누른 자리를 덮고 있던 것
func _initialize(): run.call_deferred()
func tap(p: Vector2):
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = p
		e.global_position = p
		root.push_input(e,true)
		await process_frame
	await process_frame
func press(b: Control):
	for i in 2: await process_frame   # 줄이 자리를 잡은 뒤에 민다
	(d.card.find_children("*","ScrollContainer",true,false)[0] as ScrollContainer).ensure_control_visible(b)
	for i in 2: await process_frame
	await tap(b.get_global_rect().get_center())
	over = root.gui_get_hovered_control()
## 손가락으로 밀면 줄이 넘어가고, 가구는 눌리지 않는다
func swipe(stage: String):
	d.open_build_tab(0)
	for i in 3: await process_frame
	var sc: ScrollContainer = d.card.find_children("*","ScrollContainer",true,false)[0]
	var at: Vector2 = d.buttons.values()[3].get_global_rect().get_center()
	for step in 7:
		var e = InputEventScreenDrag.new() if step in range(1,6) else InputEventScreenTouch.new()
		if step in range(1,6):
			e.relative = Vector2(-30,0)
			at += e.relative
		else: e.pressed = step == 0
		e.position = at
		root.push_input(e,true)
		await process_frame
	if sc.scroll_horizontal < 100 or sim.edit_mode: bad.append([stage,"밀기",sc.scroll_horizontal,sim.edit_mode])
func look() -> Array: return [sim.edit_mode,d.built.keys(),d.wall_slots.size(),sim.merchant.ad,sim.merchant.remaining,d.modal.visible,d.note.visible if is_instance_valid(d.note) else false]
func check(stage: String):
	var tab := 0
	while true:
		sim.money = 900000000
		d.open_build_tab(tab)
		if d.tab_titles.is_empty() or tab >= d.tab_titles.size() or d.tab_titles[tab] == "보관함": break
		for id in d.buttons.keys():
			if id in ["permit","floor_work"]: continue
			sim.money = 0   # 돈이 없으면 흐리고, 누르면 까닭이 뜬다
			d.open_build_tab(tab)
			if d._build_cost(id) > 0:
				if is_instance_valid(sim.notice.poor): sim.notice.poor.free()
				await press(d.buttons[id])
				if not is_instance_valid(sim.notice.poor) or sim.edit_mode or d.buttons[id].modulate.a > 0.9: bad.append([stage,id,"돈 없을 때"])
			sim.money = 900000000   # 창이 열린 채 돈이 생기면 바로 눌린다
			sim._refresh_money_label()
			d.note.hide()
			if d.buttons[id].modulate.a < 0.9: bad.append([stage,id,"돈이 생겨도 흐림"])
			var before := look()
			if d.buttons[id].disabled:   # 이미 설치한 것
				if not d.buttons[id].get_node("State").visible: bad.append([stage,id,"까닭 없이 꺼짐"])
				continue
			await press(d.buttons[id])
			count += 1
			if look() == before: bad.append([stage,id,"눌러도 그대로",(str(over.get_class())+" "+str(over.get_parent().get_script().resource_path if over.get_parent().get_script() else "")+" "+str(over.get_global_rect())+" 칸 "+str(d.buttons[id].get_global_rect() if is_instance_valid(d.buttons.get(id)) else "")+" 창 "+str(d.modal.visible)+str(over.get_parent()==d.modal)+" "+str(over.find_children("*","Label",true,false).slice(0,4).map(func(x): return x.text))) if is_instance_valid(over) else ""])
			if sim.edit_mode:
				var l = shop.layout
				if l.selected == null and l.wall == "" and not (l.reason != ""): bad.append([stage,id,"까닭 없이 못 놓음"])
				elif l.selected == null and l.wall == "": print("  ",stage," ",id," → ",l.reason)
				l.cancel()
		tab += 1
	print(stage," 분류 ",d.tab_titles)
func run():
	var all := ["구멍가게","편의점","중형마트","대형마트","대형마트 3층"]
	var pick := OS.get_cmdline_user_args()
	for stage in all.filter(func(s): return pick.is_empty() or s.replace(" ","") in pick):
		var tag := "res://.godot/press_%d_" % Time.get_ticks_usec()
		var cfg := ConfigFile.new()
		for key in {"편의점":["expanded"],"중형마트":["expanded","mart"],"대형마트":["expanded","mart","large_mart"],"대형마트 3층":["expanded","mart","large_mart"]}.get(stage,[]): cfg.set_value("merchant",key,true)
		if "3층" in stage: cfg.set_value("merchant","floors",3)
		cfg.save(tag+"d.cfg")
		shop = load("res://shop3d/shop.tscn").instantiate()
		sim = shop.sim
		sim.layout_path = tag+"l.cfg"
		sim.decor_path = tag+"d.cfg"
		root.add_child(shop)
		for i in 6: await process_frame
		d = sim.decor
		sim.cheat = true   # 모두 연구한 것으로
		for id in d.WALL_SCALE: d.owned[id] = true
		sim.goals.daily.popped = true
		sim.daily_window.hide()
		sim.set_process(false)
		await swipe(stage)
		await check(stage)
		shop.queue_free()
		for i in 3: await process_frame
	for one in bad: print("FAIL ",one)
	print("눌러 본 칸 ",count)
	if bad.is_empty(): print("BUILD PRESS OK")
	quit(0 if bad.is_empty() else 1)
