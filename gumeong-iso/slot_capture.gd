extends Node
func _ready():
	print("START CAP")
	run.call_deferred()
var path := "res://.godot/slots_%s" % Time.get_ticks_usec()
func game():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	shop.sim.layout_path = path+"layout.cfg"
	shop.sim.decor_path = path+"stock.cfg"
	get_tree().root.add_child(shop)
	shop.sim.set_process(false)
	return shop
func snap(file):
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	print("SNAP_",file)
	while not JavaScriptBridge.eval("window.done_"+file+"===true"): await get_tree().process_frame
func run():
	var shop = game()
	var s = shop.sim
	s.money=10000
	for x in [2,3]:
		var f = s.make_fixture("shelf")
		f.cell=Vector2i(x,2)
		s.furniture.append(f)
		shop.build_fixture(f)
	s.validate()
	var a = s.furniture[1]
	var b = s.furniture[2]
	assert(s._max_count("candy")==80 and s.needs_fixture("drink") and s.needs_fixture("icecream"))
	s.decor.owned={"eraser":true,"pen":true}
	s._put_stock("candy",20)
	s._put_stock("eraser",20)
	s._put_stock("pen",20)
	s._put_stock("candy",20)
	assert(a.slots[20]=="eraser" and b.slots[20]=="candy")
	shop.close=true
	shop.orbit_yaw=12
	shop.orbit_pitch=28
	shop.orbit_distance=12.6
	shop.pan=(shop.cell_position(a.cell)+shop.cell_position(b.cell))/2+Vector3(0,-1,0)
	shop.frame_shop()
	await create_timer(1.1).timeout
	await snap("free_slots")
	s._toggle_order()
	assert(s.order_rows.candy.btn.text=="발주" and not s.order_rows.candy.btn.disabled)
	s.order_rows.candy.btn.pressed.emit()
	await snap("need_shelf")
	s.fixture_notice.get_child(0).get_child(2).pressed.emit()
	await get_tree().process_frame
	assert(not is_instance_valid(s.fixture_notice) and s.order_panel.visible)
	print("CAPTURE PASS")
