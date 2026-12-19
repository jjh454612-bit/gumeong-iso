extends SceneTree
# 발주 담당 확인: 계산대 없는 직원을 두고 진열 칸을 비운 뒤 자동 발주가 10개씩 되는지 본다.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var s = load("res://shop3d/shop.tscn").instantiate()
	root.add_child(s)
	for i in 30: await process_frame
	var sim = s.sim
	var staff = sim.staff
	sim.money = 100000
	sim.pending.clear()
	var person := {"look":sim.STAFF_CANDIDATES[0],"title":"시험","stats":[50,50,50,50,50],"progress":1.0}
	staff.workers = [person]
	print("계산대 수 ", staff.desks().size(), " 발주 담당? ", staff.is_orderer(person))
	var target := ""
	for f in sim.furniture:
		if not f.has("slots"): continue
		for j in f.slots.size():
			if f.want[j] != "" and target == "": target = f.want[j]
	for f in sim.furniture:
		if not f.has("slots"): continue
		for j in f.slots.size():
			if f.want[j] == target: f.slots[j] = ""
	print("비운 물품 ", target, " 재고 ", sim._stock_count(target))
	var before: int = sim.money
	staff.order_timer = 0.0
	staff.tick_orders(0.1)
	print("발주됨? ", sim.pending.has(target), " 수량 ", sim.pending.get(target,{}).get("amount",0), " 쓴 돈 ", before - sim.money)
	staff.workers = []
	quit()
