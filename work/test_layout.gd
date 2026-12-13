extends SceneTree
var g
func _initialize():
	run.call_deferred()
func touch(p,down):
	var e=InputEventMouseButton.new()
	e.position=p
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=down
	Input.parse_input_event(e)
	await process_frame
	await process_frame
func tap(p):
	await touch(p,true)
	await touch(p,false)
func drag(f,c):
	var p=g.camera.unproject_position(f.model.position+Vector3.UP*1.25)
	var q=p+g.camera.unproject_position(g.cell_position(c))-g.camera.unproject_position(g.cell_position(f.cell))
	await touch(p,true)
	var e=InputEventMouseMotion.new()
	e.position=q
	e.global_position=q
	e.relative=q-p
	e.button_mask=MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(e)
	await process_frame
	await process_frame
	print("preview ",g.layout.candidate," expect ",c, " ",q)
	if f.kind=="counter":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../outputs/grid.png"))
	await touch(q,false)
	print(f.kind," -> ",f.cell, " hint ",g.sim.hint_label.text)
func run():
	g=load("res://shop3d/shop.tscn").instantiate()
	g.sim.layout_path=ProjectSettings.globalize_path("res://../work/layout-%d.cfg"%OS.get_process_id())
	root.add_child(g)
	current_scene=g
	await create_timer(.3).timeout
	var s=g.sim
	var before=s.snapshot()
	await tap(Vector2(241,510))
	print("edit ",s.edit_mode)
	await drag(s.furniture[0],Vector2i(4,1))
	await tap(Vector2(62,510))
	await drag(s.furniture[4],Vector2i(0,2))
	await drag(s.furniture[6],Vector2i(4,5))
	await drag(s.furniture[5],Vector2i(2,4))
	await tap(Vector2(62,510))
	print("clerk ",s._owner_cell()," layout ",s.snapshot())
	var edited=s.snapshot()
	await drag(s.furniture[4],Vector2i(4,1))
	await drag(s.furniture[6],Vector2i(3,6))
	print("invalid rejected ",edited==s.snapshot())
	await tap(Vector2(292,510))
	print("done ",not s.edit_mode)
	s.apply_layout(before)
	print("saved ",s.restore_layout() and s.snapshot()==edited)
	s._set_mode("edit")
	s.apply_layout(before)
	g.layout.cancel()
	print("cancel ",s.snapshot()==edited," valid ",s.validate())
	Engine.time_scale=6
	await create_timer(18.0).timeout
	print("after edit sales ",s.money-3000)
	s.furniture[0].slots[0]=""
	s._order("candy")
	await create_timer(33.0).timeout
	print("after delivery ",g.delivery.busy," ",s.pending)
	quit()
