extends SceneTree
# 발주 창: 버튼 위·제목 위 어디서 끌어도 스크롤, 끌면 버튼 안 눌림, 그냥 누르면 눌림
func _initialize():
	run.call_deferred()
func touch(pos: Vector2, down: bool):
	var t := InputEventScreenTouch.new(); t.index = 0; t.position = pos; t.pressed = down
	Input.parse_input_event(t)
	await process_frame
	await process_frame
func drag(from: Vector2, dy: float, steps := 8):
	await touch(from, true)
	var p := from
	for i in steps:
		var d := InputEventScreenDrag.new(); d.index = 0
		d.relative = Vector2(0, dy/steps); p += d.relative; d.position = p; d.velocity = Vector2(0, dy/steps*60)
		Input.parse_input_event(d)
		await process_frame
	await touch(p, false)
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	shop.sim.layout_path = "res://.godot/os_layout.cfg"
	shop.sim.decor_path = "res://.godot/os_decor.cfg"
	root.add_child(shop)
	shop.delivery.prep_time = 0.0  # 시험은 배송 준비 시간 없이
	await create_timer(0.5).timeout
	var sim = shop.sim
	sim.money = 5000
	for it in sim.ITEMS: sim.decor.owned[it.id] = true
	sim._toggle_order()
	await create_timer(0.3).timeout
	var sc: ScrollContainer = sim.order_scroll
	var xf: Transform2D = sim.order_panel.get_global_transform_with_canvas()
	var pick_id := ""
	for it in sim.ITEMS:
		if sim._max_count(it.id) > 0: pick_id = it.id; break
	var btn: Button = sim.order_rows[sim.ITEMS[0].id].btn
	var win: Transform2D = root.get_final_transform()
	var on_btn: Vector2 = win * (btn.get_global_transform_with_canvas() * (btn.size*0.5))
	var on_title: Vector2 = win * (xf * Vector2(170, 30))
	var ok := true
	print("보임=", sim.order_panel.visible, " 버튼위치=", on_btn, " 제목=", on_title, " 최대=", sc.get_v_scroll_bar().max_value, " 창높이=", sc.size.y, " max=", sim._max_count(sim.ITEMS[0].id))
	var fired := []
	for id in sim.order_rows:
		var b: Button = sim.order_rows[id].hit
		b.pressed.connect(func(): fired.append(not (sim.order_dragged or Time.get_ticks_msec() < sim.order_block_until)))
	var before := sc.scroll_vertical
	await drag(on_btn, -120)
	await create_timer(0.8).timeout
	print("버튼에서 위로 끌기: ", before, " -> ", sc.scroll_vertical, "  선택됨=", sim.selected_product)
	if sc.scroll_vertical <= before + 40 or sim.selected_product != "": ok = false
	before = sc.scroll_vertical
	await drag(on_title, 120)
	await create_timer(0.8).timeout
	print("제목에서 아래로 끌기: ", before, " -> ", sc.scroll_vertical)
	if sc.scroll_vertical >= before - 40: ok = false
	sc.scroll_vertical = 0
	await process_frame
	if pick_id == "": pick_id = "candy"
	# 고정 프레임 시험에서도 실제 시간 기준의 드래그 직후 차단이 끝나야 한다.
	while Time.get_ticks_msec() < sim.order_block_until: await process_frame
	print("누를 물품 ", pick_id, " 자리 ", sim._max_count(pick_id))
	btn = sim.order_rows[pick_id].hit
	sc.ensure_control_visible(btn)
	await process_frame
	on_btn = win * (btn.get_global_transform_with_canvas() * (btn.size*0.5))
	await touch(on_btn, true)
	await touch(on_btn, false)
	print("눌림 기록(참=실제로 주문 동작) ", fired)
	if fired.is_empty() or fired.back() != true or fired.slice(0,fired.size()-1).has(true): ok = false
	print("ORDER SCROLL OK" if ok else "ORDER SCROLL FAIL")
	quit()
