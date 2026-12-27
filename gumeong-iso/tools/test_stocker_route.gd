extends SceneTree
# 자기 계산대가 없는 발주 담당 알바가 길이 막힌 채 물건을 나르게 돼도 멈추지 않는지
func _initialize(): run.call_deferred()
func run():
	var prefix := "res://.godot/route_%d_" % Time.get_ticks_usec()
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var sim = shop.sim
	sim.layout_path = prefix+"layout.cfg"
	sim.decor_path = prefix+"decor.cfg"
	root.add_child(shop)
	for i in 6: await process_frame
	var k = shop.delivery.stocker
	k.set_process(false)
	var p := {"look":sim.STAFF_CANDIDATES[0],"title":"시험","stats":[50,50,50,50,50],"progress":1.0}
	sim.staff.workers = [p]
	assert(sim.staff.is_orderer(p) and sim.staff.desks().size() == 1)
	k.worker = p
	k.person = {"actor":shop.clerk,"cell":Vector2i(3,3),"path":[]}
	var goal := Vector2i(5,2)
	for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]: sim.astar.set_point_solid(goal+d,true)
	k.route(goal,"fetch")
	print("ROUTE PASS" if k.phase == "fetch" else "FAIL 멈춤")
	quit()
