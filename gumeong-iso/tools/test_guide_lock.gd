extends SceneTree
# 처음 안내: 가리킨 것만 눌리고, 진열대 → 발주 → 첫 도전과제 보상(다이아) → 연구 하나까지 실제 터치로 이어지는지. 창이 있으면 화면도 찍는다
var shop
var sim
var t
var n := 0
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
	for i in 3: await process_frame
func center(b) -> Vector2: return b.get_global_rect().get_center()
## 다음 안내를 기다렸다가, 엉뚱한 곳을 눌러 보고, 가리킨 것을 누른다
func follow(want: String, wrong: Array = []):
	for i in 200:
		await process_frame
		if t.bubble.visible and t.bubble_text.text.contains(want) and not t.only.is_empty(): break
	if not t.bubble_text.text.contains(want) or t.only.is_empty():
		print("FAIL 바란 말 ",want," 나온 말 ",t.bubble_text.text," ",t.only)
		quit(1)
		return
	assert(t.arrow.visible)
	n += 1
	if DisplayServer.get_name() != "headless":
		await create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/lock_%d.png" % n)
	var before := state()
	for b in wrong:
		if b is Control and not b.is_visible_in_tree(): continue
		await tap(b if b is Vector2 else center(b))
		assert(state() == before)
		if b is Control: assert(is_instance_valid(sim.notice.poor) and sim.notice.said == "안내부터 따라 해 주세요")   # 까닭은 알린다
		if n == 1 and DisplayServer.get_name() != "headless":
			await create_timer(0.4).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.godot/say_lock.png")
	await tap(center(t.only[0]))
func state() -> Array: return [t._open_now(),sim.drop_open,sim.edit_mode,sim.selected_product,sim.pending.size(),sim.decor.labs.size(),shop.town.view != null]
func run():
	var tag := "res://.godot/lock_%d_" % Time.get_ticks_usec()
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	t = shop.tutorial
	sim.layout_path = tag+"l.cfg"
	sim.decor_path = tag+"d.cfg"
	t.save_file = tag+"t.cfg"
	root.add_child(shop)
	for i in 4: await process_frame
	t.enabled = true
	var dock: Node = sim.build_button.get_parent()
	await follow("건설을 눌러요",[sim.menu_button,dock.get_node("07_order")])
	await follow("진열대를 눌러요",[t._close_of(sim.decor.card)])
	for i in 20: await process_frame
	assert(t.showing == "")
	for i in 20: await process_frame
	assert(sim.edit_mode and t.only.has(shop.layout.accept_button) and t.floor_free and not shop.layout.stash_zone.visible)
	var cancel: Control = shop.layout.panel.get_children().filter(func(b): return b.accessibility_name == "취소")[0]
	await tap(center(cancel))   # 취소는 안 눌리고, 바닥은 끌 수 있다
	assert(sim.edit_mode and shop.layout.selected != null)
	assert(t._on_button(center(cancel)) and not t._on_button(Vector2(sim.SW*0.3,sim.SH*0.6)))
	shop.layout.confirm()
	if sim.edit_mode: shop.layout.finish()
	for i in 40:
		await process_frame
		assert(t.showing == "")
	assert(sim.installed("shelf"))
	await follow("발주를 눌러요",[sim.menu_button,dock.get_node("08_build")])
	await follow("사탕을 누르고",[Vector2(20,200)])
	await follow("사탕을 누르고",[sim.order_rows.candy.btn])
	assert(sim.pending.has("candy"))
	if sim.order_panel.visible: sim._toggle_order()
	for i in 20: await process_frame
	assert(t.locked)   # 트럭을 기다리는 동안도 안 눌린다
	for b in [sim.menu_button,dock.get_node("08_build"),dock.get_node("07_order")]:
		var was := state()
		await tap(center(b))
		assert(state() == was)
	t.wait_left = 0.01
	for i in 20: await process_frame
	assert(t.guide_done)
	sim.units_sold.candy = 5   # 다른 보상도 열려 있어도 첫 보상만 안내한다
	await follow("첫 도전과제를 끝냈어요",[sim.menu_button,sim.side.gift,dock.get_node("08_build"),dock.get_node("07_order"),Vector2(sim.SW/2,sim.SH/2)])
	for i in 20: await process_frame
	await follow("보상을 받아요",[t._close_of(sim.goals.board)])
	assert(sim.decor.gems == 1 and sim.goals.done.has("shelf"))
	await follow("X를 눌러 닫아요")
	assert(not sim.goals.visible and not sim.goals.done.has("candy5") and sim.goals.claimable())
	await follow("다이아가 생겼어요",[dock.get_node("08_build"),dock.get_node("07_order"),Vector2(sim.SW/2,sim.SH/2)])
	for i in 30: await process_frame
	await follow("다이아가 생겼어요",[sim.drop.find_child("menu_map",true,false)])
	for i in 20: await process_frame
	await follow("연구해 볼까요",[t._close_of(sim.decor.card)])
	for i in 20: await process_frame
	assert(sim.decor.labs.size() == 1 and t.only == [t._close_of(sim.decor.card)] and t.bubble_text.text.contains("연구를 시작했어요"))
	if DisplayServer.get_name() != "headless":
		await create_timer(0.5).timeout
		root.get_texture().get_image().save_png("res://.godot/lock_9.png")
	await tap(center(t._close_of(sim.decor.card)))
	assert(not sim.decor.modal.visible)
	# 지도가 위를 덮고 있으면 막지 않는다
	sim.decor.labs.clear()
	sim.decor.guide = {"at":"","done":{}}
	shop.town.open()
	for i in 20: await process_frame
	assert(t.only.is_empty())
	print("LOCK OK")
	quit()
