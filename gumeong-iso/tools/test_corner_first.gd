extends SceneTree
# 중형마트 코너의 첫 물건은 다섯 개, 그다음부터 열 개. 대형마트는 처음부터 열 개. 저장해도 기억한다
const Corner = preload("res://shop3d/corner.gd")
const U = preload("res://shop3d/upgrade.gd")
func _initialize(): run.call_deferred()
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var sim = shop.sim
	var tag := str(Time.get_ticks_usec())
	sim.layout_path = "res://.godot/cf_%s_layout.cfg" % tag
	sim.decor_path = "res://.godot/cf_%s_decor.cfg" % tag
	root.add_child(shop)
	await process_frame
	shop.set_process(false)
	sim.set_process(false)
	for large in [false,true]:
		sim.merchant.mart = true
		sim.merchant.large_mart = large
		var f: Dictionary = sim.make_fixture("corner_meat")
		sim.furniture = [f]
		f.employee = {"look":"cat","title":"가","stats":[50,50,50,50,50],"progress":1.0,"corner":"corner_meat"}
		sim.money = 10000000
		Corner.tick(sim,0.1)
		assert(f.shipments.size() == 7 and f.shipments.values().all(func(s): return s.qty == (10 if large else 5)))
		Corner.tick(sim,sim.DELIVERY_TIME+1)
		assert(f.stock.beef == (10 if large else 5))
		f.stock.beef = 0
		var again: Dictionary = sim.make_fixture("corner_meat")
		U.restore(again,U.pack(f))
		sim.furniture = [again]
		Corner.tick(sim,0.1)
		assert(again.shipments.beef.qty == 10)
	sim.furniture = []
	print("CORNER FIRST OK")
	quit()
