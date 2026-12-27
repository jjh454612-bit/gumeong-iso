extends SceneTree
var shop
var sim
var edit

func _initialize(): run.call_deferred()

func touch(p: Vector2, down: bool):
	var e := InputEventScreenTouch.new()
	e.position = p
	e.pressed = down
	root.push_input(e,true)

func move_to(cell: Vector2i):
	for i in 3: await process_frame
	var f = edit.selected
	var at: Vector3 = shop.cell_position(edit.candidate)
	var start: Vector2 = shop.camera.unproject_position(f.model.position+Vector3.UP)
	var delta: Vector2 = shop.camera.unproject_position(shop.cell_position(cell))-shop.camera.unproject_position(at)
	assert(delta.length()>5,str(cell))
	touch(start,true)
	assert(edit.pointer==0 and not edit.floor_tap)
	var drag := InputEventScreenDrag.new()
	drag.position = start+delta
	drag.relative = delta
	root.push_input(drag,true)
	await process_frame
	touch(drag.position,false)
	assert(edit.candidate==cell,str(edit.candidate))
	assert((edit.reason!="") == (edit.error!=""))
	if edit.error=="": assert(f.cell==cell and f.turn==edit.turn)

func run():
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	edit = shop.layout
	var prefix := "res://.godot/touch_%d_" % Time.get_ticks_usec()
	sim.layout_path = prefix+"layout.cfg"
	sim.decor_path = prefix+"decor.cfg"
	root.add_child(shop)
	for i in 5: await process_frame
	assert(sim.COLS==6 and sim.ROWS-sim.first_row==5)
	sim.decor.owned = {"fridge":true,"freezer":true}
	sim._set_mode("edit")
	sim.money = 0
	assert(not edit.add_fixture("shelf") and (edit.reason!=""))
	sim.money = 500000
	assert(not edit.add_fixture("elevator") and "아래층" in edit.reason)
	edit.cancel()
	var desk = sim._counter()
	for selling in [true,false]:
		sim._set_mode("edit")
		edit.drop(desk,selling)
		assert(sim._counter()==null and edit.panel.visible)
		edit.accept_button.pressed.emit()
		assert(sim.edit_mode and (edit.reason!="") and edit.reason=="계산대가 필요해요")
		edit.cancel()
	sim._set_mode("edit")
	edit.selected = desk
	edit.turn = desk.turn
	edit.check(desk.cell)
	edit.rotate_item()
	assert(edit.turn==3 and edit.error=="")
	edit.cancel()
	for pair in [["shelf",0,2],["shelf",1,2],["shelf",3,2],["arcade",4,2],["counter",4,5],["fridge",5,2],["freezer",5,6]]:
		sim._set_mode("edit")
		assert(edit.add_fixture(pair[0]),pair[0])
		if sim.furniture.size()==2:
			await move_to(sim._counter().cell)
			assert("계산대" in edit.reason)
			var old: int = edit.turn
			edit.rotate_item()
			assert(edit.turn==(old+1)%4 and edit.error!="")
			for i in 3: edit.rotate_item()
			assert(edit.turn==old)
			edit.confirm()
			assert((edit.reason!="") and sim.edit_mode)
			for i in 6: await process_frame
			for other in [edit.panel,edit.stash_zone,edit.sell_zone]:
				assert(not sim.notice.poor.get_global_rect().intersects(other.get_global_rect()))
			if DisplayServer.get_name()!="headless":
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://.godot/arrange_hint.png")
		await move_to(Vector2i(pair[1],pair[2]))
		assert(edit.error=="",edit.error)
		if pair[0]=="freezer": assert(edit.turn!=0)
		edit.confirm()
		assert(not sim.edit_mode and not (edit.reason!=""))
	assert(sim.furniture.size()==8 and sim.validate()=="")
	print("TOUCH OK ",sim.snapshot())
	# 매장을 채워 아래로만 놓을 수 있는 자리가 다 떨어져도 다른 방향을 찾는다.
	sim._set_mode("edit")
	assert(edit.sell(sim.staff.desks()[1],true))
	var turned := false
	while edit.add_fixture("shelf"):
		turned = turned or edit.turn!=0
		assert(sim.validate()=="" and sim.furniture.size()<=30)
	assert(turned and (edit.reason!="") and "자리" in edit.reason)
	edit.cancel()
	quit()
