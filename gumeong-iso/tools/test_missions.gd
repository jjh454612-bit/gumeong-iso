extends SceneTree
# 일일 미션: 날마다 셋(하나는 광고), 다 끝내면 다이아 5 한 번, 날이 바뀌면 새로, 저장 (대표님 2026-12-26)
var shop; var sim; var m
func _initialize(): run.call_deferred()
func enter(p: String, day: int):
	if shop: shop.queue_free(); await process_frame
	shop = load("res://shop3d/shop.tscn").instantiate(); sim = shop.sim
	sim.layout_path = p+"l.cfg"; sim.decor_path = p+"d.cfg"
	sim.goals.daily.today_override = day
	root.add_child(shop); current_scene = shop
	for i in 6: await process_frame
	sim.goals.daily.popped = true; sim.goals.daily.last = 1 << 40
	m = sim.goals.missions
func run():
	var p := "res://.godot/missions_%d_" % Time.get_ticks_usec()
	await enter(p,1000)
	var kinds: Array = m.list.map(func(x): return x.kind)
	print("첫날 ",m.list.map(func(x): return x.title))
	assert(kinds.size() == 3 and kinds[0] == "ad" and kinds[1] != kinds[2])
	assert(not "regular" in kinds and not "upgrade" in kinds)
	# 가게에서 하는 일이 모두 이어져 있는지
	sim.goals.done.shelf = true
	for kind in ["sell","sales","item","guests","night","order","month","gems","trash","receipt","merchant","home","drink","food","corner"]:
		m.list = [{"kind":kind,"title":kind,"goal":1000000,"have":0,"item":"candy" if kind == "item" else ""}]
		match kind:
			"sell","sales","item": sim._complete_sale(sim._item("candy"),Vector2(2,2))
			"drink": sim._complete_sale(sim._item("drink"),Vector2(2,2))
			"food": sim._complete_sale(sim._item("riceball"),Vector2(2,2))
			"corner": sim._complete_sale({"id":"beef","cost":1,"corner_price":2},Vector2(2,2))
			"guests": sim.records.guest_left(true)
			"night": sim.day_t = 80; sim.records.guest_empty(); sim.day_t = 20
			"order":
				var f: Dictionary = sim.make_fixture("shelf"); f.cell = Vector2i(3,2); sim.furniture.append(f); shop.build_fixture(f); sim._rebuild_nav()
				sim.money = 100000; sim.selected_product = "candy"; sim._place_order("candy",10)
			"month": sim.records.close_month()
			"gems": sim.decor.give_gems(Vector2(2,2),2)
			"trash": m.add("trash")
			"receipt": sim.receipt.open(); sim.receipt.hide()
			"merchant": sim.merchant.trading = true; sim.merchant.open(); sim.merchant.panel.hide(); sim.merchant.trading = false
			"home": m.add("home")
		assert(m.list[0].have > 0,kind)
	# 끝내고 받기
	m.list = [{"kind":"ad","title":"광고 1개 보기","goal":1,"have":0,"item":""},{"kind":"guests","title":"손님 2명 받기","goal":2,"have":0,"item":""},{"kind":"order","title":"발주 1번 하기","goal":1,"have":0,"item":""}]
	m.told = 0
	sim.goals.open(1)
	var press := func(id): sim.goals.body.find_child(id,true,false).pressed.emit()
	assert(sim.goals.body.find_child("Claim",true,false).disabled)
	var gems: int = sim.decor.gems
	press.call("Ad")
	assert(m.list[0].have == 1 and sim.goals.body.find_child("Ad",true,false) == null)
	m.claim()
	assert(sim.decor.gems == gems and not sim.goals.tab_dots[1].visible)
	m.guest(); m.guest(); m.guest(); m.add("order")
	assert(m.list[1].have == 2 and m.claimable() and sim.goals.alert.visible and sim.goals.tab_dots[1].visible)
	sim.goals.open(1)
	press.call("Claim")
	assert(sim.decor.gems == gems+5 and m.taken)
	m.claim()
	assert(sim.decor.gems == gems+5)
	sim.goals.open(0)
	assert(sim.goals.body.find_child("Claim",true,false) == null)
	sim.goals.hide()
	sim._save_stock()
	await enter(p,1000)
	assert(m.taken and m.list[1].have == 2 and sim.decor.gems == gems+5)
	# 다음 날: 어제 것은 빼고 새로, 다 끝내고 안 받았으면 넣어 준다
	sim.goals.daily.today_override = 1001
	m.roll()
	assert(not m.taken and m.list.size() == 3 and m.list.all(func(x): return x.have == 0) and not m.list.slice(1).any(func(x): return x.kind in ["guests","order"]))
	for x in m.list: x.have = x.goal
	sim.goals.daily.today_override = 1002
	m.roll()
	assert(sim.decor.gems == gems+10 and not m.taken)
	var seen := {}
	for d in 60:
		sim.goals.daily.today_override = 1003+d
		m.roll()
		assert(m.list.size() == 3 and m.list[0].kind == "ad")
		for x in m.list: seen[x.kind] = x.title
	print("나온 것 ",seen.values())
	print("MISSIONS OK")
	quit()
