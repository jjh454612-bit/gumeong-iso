extends SceneTree
var shop
var sim
var lay
var gui:=DisplayServer.get_name()!="headless"
const OUT="res://outputs/코너_적용/"
func _initialize():
	run.call_deferred()
func snap(path):
	if not gui: return
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	print(path," ",img.get_size()," ",img.save_png(ProjectSettings.globalize_path(path+".png")))
func drag(dest):
	var f=lay.selected
	var p=shop.camera.unproject_position(f.model.position+Vector3.UP)
	var to=p+shop.camera.unproject_position(shop.cell_position(dest))-shop.camera.unproject_position(shop.cell_position(f.cell))
	var e=InputEventScreenTouch.new()
	e.position=p
	e.pressed=true
	lay.start(e)
	assert(not lay.floor_tap)
	var d=InputEventScreenDrag.new()
	d.position=to
	d.relative=to-p
	lay._input(d)
	e.position=to
	e.pressed=false
	lay._input(e)
	assert(lay.candidate==dest)
func run():
	print(OS.get_user_data_dir())
	if not OS.get_user_data_dir().contains(".corner_work") or not "cheat" in OS.get_cmdline_user_args():
		quit(1)
		return
	var cfg=ConfigFile.new()
	cfg.set_value("merchant","large_mart",true)
	cfg.set_value("calendar","elapsed",24.0)
	cfg.set_value("calendar","weather","sun")
	assert(cfg.save("user://cheat_decor.cfg")==OK)
	cfg.clear()
	cfg.set_value("shop","kinds",["counter","shelf"])
	cfg.set_value("shop","cells",[[Vector2i(1,6),1],[Vector2i(0,4),1]])
	assert(cfg.save("user://cheat_layout.cfg")==OK)
	shop=load("res://shop3d/shop.tscn").instantiate()
	root.add_child(shop)
	sim=shop.sim
	lay=shop.layout
	sim.set_process(false)
	shop.front.wanted_up=false
	shop.front._place(false)
	for i in 10: await process_frame
	assert(sim.furniture.size()==2 and sim.cheat)
	var m=sim.merchant
	var b=sim.decor
	sim.cheat=false
	for stage in 4:
		m.expanded=stage>0
		m.mart=stage>=2
		m.large_mart=stage==3
		m.apply_size(sim)
		sim._rebuild_nav()
		b.open_build_tab(3)
		var k=b.buttons.keys().filter(func(id):return id in sim.CORNERS)
		var n=b.card.find_children("*","Button",true,false).filter(func(x): return x.text=="코너").size()
		print("stage ",stage," ",k," tabs ",n)
		assert(k.size()==[0,0,2,8][stage] and n==int(stage>=2))
		if stage==2: assert(k==["corner_meat","corner_produce"])
		if stage==0:
			sim.cheat=true
			b.open_build_tab(3)
			assert(b.buttons.size()==8)
			for id in sim.CORNERS:
				b.build(id)
				assert(lay.selected!=null and lay.selected.kind==id and not lay.selected.has("slots") and not sim.Upgrade.eligible(lay.selected))
				lay.cancel()
				sim.set_process(false)
			sim.cheat=false
			print("all eight OK in first shop")
	sim.cheat=true
	b.open_build_tab(3)
	await snap("res://.corner_work/cards")
	var sc=b.card.find_children("*","ScrollContainer",true,false)[0]
	sc.scroll_horizontal=9999
	await snap("res://.corner_work/cards2")
	var money=sim.money
	for pair in [["corner_meat",Vector2i(0,-6)],["corner_produce",Vector2i(6,-6)],["corner_bakery",Vector2i(0,-1)],["corner_fish",Vector2i(6,-1)]]:
		var id=pair[0]
		b.open_build_tab(3)
		b.buttons[id].pressed.emit()
		var f=lay.selected
		assert(f!=null and f.kind==id)
		for i in 2: await process_frame
		if id=="corner_meat":
			for c in [Vector2i(-1,0),Vector2i(7,0),Vector2i(0,-7),Vector2i(0,3),Vector2i(3,3),Vector2i(0,1)]:
				lay.check(c)
				assert(lay.error!="" and lay.accept_button.disabled)
			lay.check(f.cell)
			lay.rotate_item()
			assert(f.turn==1)
			lay.rotate_item()
			lay.rotate_item()
			lay.rotate_item()
			drag(Vector2i(1,-5))
			assert(f.cell==Vector2i(1,-5))
		drag(pair[1])
		assert(lay.error=="" and f.cell==pair[1])
		if id=="corner_bakery": lay.rotate_item()
		if id=="corner_fish": 
			lay.rotate_item()
			lay.rotate_item()
			lay.rotate_item()
		if id=="corner_produce":
			lay.check(Vector2i(3,-3))
			assert(lay.error!="")
			lay.check(f.cell)
		for i in 3: await process_frame
		if id=="corner_fish": await snap("res://.corner_work/edit")
		lay.confirm()
		sim.set_process(false)
		assert(not sim.edit_mode and sim.money==money and sim._fcells(f).size()==16)
		for c in sim._fcells(f): assert(sim.astar.is_point_solid(c))
		b.open_build_tab(3)
		assert(b.buttons[id].disabled)
		b.build(id)
		assert(not sim.edit_mode)
		print(id," ",f.cell," ",f.turn)
	await snap("res://.corner_work/built")
	b.modal.hide()
	var original=sim.snapshot()
	sim._set_mode("edit")
	var e=InputEventScreenTouch.new()
	e.position=shop.camera.unproject_position(sim.furniture[2].model.position+Vector3.UP)
	lay.start(e)
	assert(is_same(lay.selected,sim.furniture[2]))
	lay.rotate_item()
	lay.cancel()
	sim.set_process(false)
	assert(sim.snapshot()==original)
	shop.queue_free()
	await process_frame
	shop=load("res://shop3d/shop.tscn").instantiate()
	root.add_child(shop)
	sim=shop.sim
	lay=shop.layout
	sim.set_process(false)
	assert(sim.snapshot()==original and sim.validate()=="" and sim.furniture.size()==6)
	print("RESTORE OK ",sim.snapshot())
	shop.front.wanted_up=false
	shop.front._place(false)
	shop.apply_quality(2)
	for i in 12: await process_frame
	if gui:
		shop.set_process(false)
		var cam=shop.camera
		sim._set_mode("edit")
		lay.back_button.hide()
		cam.rotation_degrees=Vector3(-90,0,0)
		cam.position=Vector3(shop.extension_x/2,65,-shop.extension/2)
		cam.size=45
		await snap(OUT+"코너_위")
		sim._set_mode("")
		sim.set_process(false)
		sim.hud_root.hide()
		cam.rotation_degrees=Vector3(-41,32,0)
		cam.position=Vector3(4.65,1.7,-9.3)+cam.basis.z*78
		cam.size=39
		await snap(OUT+"코너_사선")
	print("PASS")
	quit()

