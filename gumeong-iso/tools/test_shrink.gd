extends SceneTree
# 줄이기 전(구멍가게 7×7, 편의점 8×9)에 저장한 가게: 가구를 하나도 잃지 않고 열리는지, 너무 많으면 예전 크기로 남는지 (대표님 2026-12-26)
var shop; var sim
func _initialize(): run.call_deferred()
func enter(p: String):
	if shop: shop.free()
	shop = load("res://shop3d/shop.tscn").instantiate(); sim = shop.sim
	sim.layout_path = p+"l.cfg"; sim.decor_path = p+"d.cfg"
	root.add_child(shop)
	await process_frame
func fill(kinds: Array) -> int:
	var n := 0
	for k in kinds:
		var f: Dictionary = sim.make_fixture(k)
		sim.furniture.append(f)
		var ok := false
		for y in range(sim.first_row,sim.ROWS): for x in range(sim.COLS-1,-1,-1): for t in 4:
			if ok: continue
			f.cell = Vector2i(x,y); f.turn = t
			ok = sim.validate()==""
			if ok: break
		if ok: n += 1; shop.build_fixture(f)
		else: sim.furniture.pop_back()
	return n
func run():
	for st in 2:
		for heavy in [false,true]:
			var p := "res://.godot/shrink_%d_%d_%s_" % [Time.get_ticks_usec(),st,heavy]
			var cfg := ConfigFile.new()
			cfg.set_value("merchant","expanded",st==1); cfg.set_value("merchant","roomy",true)
			cfg.set_value("wallet","money",1000); cfg.save(sim.decor_path if false else p+"d.cfg")
			await enter(p)
			assert([sim.COLS,sim.ROWS-sim.first_row] == [[7,7],[8,9]][st])
			for id in ["shelf","fridge","freezer","counter"]+sim.STORE_FIXTURES.keys(): sim.decor.owned[id] = true
			fill(["shelf","shelf","fridge","freezer","cvs_shelf","shelf"]+(["shelf","shelf","shelf","shelf"] if st else []))
			if heavy: for i in 40: fill(["shelf"])
			sim._rebuild_nav()
			for f in sim.furniture: if f.kind=="shelf": f.slots[0] = "candy"; f.want[0] = "candy"
			sim.furniture.back().stars = 2
			assert(sim.save_layout())
			sim._save_stock()
			sim.merchant.roomy = false
			assert(sim.decor.save())
			var kinds: Array = sim.furniture.map(func(f): return f.kind)
			var stars: Array = sim.furniture.map(func(f): return f.stars)
			var candy: int = sim._stock_count("candy")
			await enter(p)
			assert(sim.furniture.map(func(f): return f.kind) == kinds,"가구가 사라짐")
			assert(sim.furniture.map(func(f): return f.stars).max() == stars.max() and sim._stock_count("candy") == candy)
			assert(sim.validate()=="")
			var now := [sim.COLS,sim.ROWS-sim.first_row]
			print("단계 ",st," 가구 ",kinds.size()," 크기 ",now," 예전 크기로 남음 ",sim.merchant.roomy)
			if not heavy: assert(now == [[6,5],[8,8]][st] and not sim.merchant.roomy)
			assert(is_equal_approx(shop.extension,(now[1]-7)*shop.CELL))
			# 한 번 더 열어도 그대로
			var cells: Array = sim.furniture.map(func(f): return f.cell)
			sim.save_layout(); sim.decor.save()
			await enter(p)
			assert(sim.furniture.map(func(f): return f.cell) == cells and [sim.COLS,sim.ROWS-sim.first_row] == now)
	print("SHRINK OK")
	quit()
