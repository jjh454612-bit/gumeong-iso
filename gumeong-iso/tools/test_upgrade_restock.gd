extends SceneTree
# 채우는 중인 진열대를 강화해도 발주한 개수만큼 채우고, 코너는 가격을 올리면 덜 팔리는지 확인
func _initialize(): run.call_deferred()
func run():
	var up := true
	seed(3)
	var prefix := "res://.godot/test_upgrade_restock_"
	for tail in ["layout.cfg","decor.cfg","decor_records.cfg","decor_quests.cfg"]:
		if FileAccess.file_exists(prefix+tail): DirAccess.remove_absolute(ProjectSettings.globalize_path(prefix+tail))
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var sim = shop.sim
	sim.layout_path = prefix+"layout.cfg"
	sim.decor_path = prefix+"decor.cfg"
	root.add_child(shop)
	await process_frame
	sim.money = 1000000
	sim.decor.gems = 100
	sim.decor.owned["pen"] = true
	var f: Dictionary = sim.make_fixture("shelf")
	f.stars = 1
	sim.furniture.append(f)
	for y in range(sim.first_row,sim.ROWS):
		for x in sim.COLS:
			f.cell = Vector2i(x,y)
			if sim.validate()=="":
				break
		if sim.validate()=="": break
	shop.build_fixture(f)
	sim._rebuild_nav()
	sim._set_section(f,0,"candy")   # 앞 묶음은 사탕, 뒤 묶음에 볼펜을 채우게 한다
	sim.pending["pen"] = {"amount":10,"remaining":10,"time":0.1,"free":true}
	sim._send_truck()
	var k = shop.delivery.stocker
	var hit := false
	for i in 32*60:
		await process_frame
		if not hit and k.active() and k.phase=="fill" and is_same(k.plan.fixture,f) and k.plan.entries[0][1]==20:
			hit = true
			sim._set_section(f,0,"")   # 그 사이 사탕이 다 팔림
			print("채우는 중 칸 ",k.plan.entries[0]," 폭 ",f.width)
			if up: print("강화: ",sim.Upgrade.attempt(sim,f,true,0)," 폭 ",f.width)
	var ok: bool = hit and not sim.pending.has("pen") and f.width==22 and k.phase!="fill"
	var C = load("res://shop3d/corner.gd")
	var rates := [-30,0,30].map(func(p): return C.sale_rate({"kind":"corner_meat","price_pct":p}))
	ok = ok and rates[0]>rates[1] and rates[1]>rates[2]
	print("UPGRADE RESTOCK PASS" if ok else "FAIL 남은 배송 %s 상태 %s 확률 %s"%[sim.pending.get("pen"),k.phase,rates])
	quit(0 if ok else 1)
