extends SceneTree
# 게임 진행과 별개로 세단 진입부터 재생한다.
func _initialize():
	run.call_deferred()
func run():
	var tag := str(Time.get_unix_time_from_system())
	var shop = load("res://shop3d/shop.tscn").instantiate()
	shop.sim.layout_path = "user://layout_preview_owls_%s.cfg" % tag
	shop.sim.decor_path = "user://preview_owls_%s_decor.cfg" % tag
	root.add_child(shop)
	shop.orbit_distance = 17.0
	shop.orbit_yaw = -36.0
	shop.orbit_pitch = 49.0
	shop.free_pan = Vector3(7.8, 0, 18.0)
	shop.frame_shop()
	await create_timer(0.6).timeout
	var sim = shop.sim
	var scene = sim.investor
	sim.year = 1
	sim.month = 1
	sim.day_t = 0
	sim.records._fresh_month()
	sim.records.cur.sales = 15000
	for i in 11:
		sim.records.months.append({"sales":10000})
	scene.checked = scene.month_id()
	scene.visit = scene.checked
	scene.depart_at = scene.READY_AT + sim.DAY_LEN
	sim._refresh_hud()
	while not scene.waiting: await process_frame
	await create_timer(1).timeout
	if scene.waiting and not scene.panel.visible: scene.open()
	await create_timer(6).timeout
	if scene.panel.visible:
		scene.panel.find_child("Double",true,false).pressed.emit()
	while scene.car.visible: await process_frame
	print("OWL PREVIEW COMPLETE")
	if DisplayServer.get_name()=="headless": quit()
