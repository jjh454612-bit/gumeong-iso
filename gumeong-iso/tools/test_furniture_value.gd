extends SceneTree

const U = preload("res://shop3d/upgrade.gd")
# 설치비, 0성 칸, 매력도, 권, 연구
const GROUPS := [
	[["shelf",500,40,1,0,0],["shelf_candy",800,40,2,0,0],["shelf_endcap",1200,44,4,0,0],
	["shelf_metal",1800,48,6,0,0],["cvs_shelf",3000,60,12,2,5],["bakery_case",5000,64,13,0,0],
	["produce_stand",6000,68,14,0,0],["shelf_wall",12000,72,16,3,4],["shelf_double",18000,88,18,3,6]],
	[["fridge",2000,20,4,0,5],["fridge_double",3000,24,8,0,0],["cvs_fridge",4000,30,19,2,7],["fridge_triple",15000,44,24,3,6]],
	[["freezer",3000,20,3,0,6],["freezer_upright",4000,24,9,0,0],["freezer_icecream",18000,40,20,3,6]],
	[["counter",2000,0,2,0,0],["cvs_counter",4000,0,17,2,6]]
]

func _initialize(): run.call_deferred()

func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var sim = shop.sim
	var p := "res://.godot/value_%d_" % Time.get_ticks_usec()
	sim.layout_path = p+"l.cfg"
	sim.decor_path = p+"d.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("merchant","offers",{"shelf_candy":3,"cvs_shelf":2,"apollo":4})
	cfg.save(sim.decor_path)
	root.add_child(shop)
	var m = sim.merchant
	assert(not m.offers.has("shelf_candy") and m.offers.cvs_shelf == 2 and m.offers.apollo == 4)
	for i in 20:
		sim.year = i
		m.restock()
		assert(not m.offers.keys().any(func(k): return k in m.FURNITURE and k not in m.GOOD))
	for group in GROUPS:
		var last := [0,0,0,0]
		for row in group:
			var k: String = row[0]
			var f: Dictionary = sim.make_fixture(k)
			var ticket: int = m.CVS_TICKET if k in sim.STORE_FIXTURES else m.GOOD_TICKET if k in m.GOOD else 0
			var research := maxi(0,sim.decor.price_of(k))
			var gems := ticket+research
			var slots: int = f.get("slots",[]).size()
			var charm: int = sim.staff.fixture_charm(f)
			assert([k,f.paid,slots,charm,ticket,research] == row,k)
			assert(f.paid > last[0] and slots >= last[1] and charm >= last[2] and (not gems or gems >= last[3]),k)
			last = [f.paid,slots,charm,maxi(last[3],gems)]
			var basic: bool = k in sim.EQUIPMENT
			assert(U.max_level(f) == (10 if k in ["cvs_counter","cvs_shelf"] else 5))
			for n in U.max_level(f):
				f.stars = n
				assert(U.price(f) == ([300,600,1000,1500,2500] if basic else [2400,7200,18000,48000,144000,168000,204000,240000,300000,360000])[n])
				assert(U.chance(f) == ([90,80,70,60,50] if basic else [80,60,50,35,15,50,40,30,20,12])[n])
				assert(U.gem_price(f) == ([1,1,2,3,4] if basic else [2,4,8,15,30,36,44,54,66,80])[n])
				if slots:
					assert(U.capacity(f,n+1) % f.sections == 0)
					assert(U.capacity(f,n+1) == slots + roundi(slots*n/(10.0*f.sections))*f.sections)
	assert(U.capacity(sim.make_fixture("shelf"),5) < sim.make_fixture("cvs_shelf").slots.size())
	assert(U.checkout_cut("counter",5) == 20 and U.checkout_cut("cvs_counter",0) == 30 and U.checkout_cut("belt_counter",0) == 40)
	assert(sim.staff.charm_of("belt_counter") == 22)
	assert(U.sale_bonus("shelf",5) == 5 and U.sale_bonus("cvs_shelf",0) == 8 and U.sale_bonus("cvs_shelf",1) == 11)
	for k in ["shelf","counter"]: assert(sim.staff.charm_of(k)+5 < sim.staff.charm_of("cvs_"+k))
	assert(m.SPECIAL.all(func(k): return m.offers.has(k)))
	var old: Dictionary = sim.make_fixture("cvs_shelf")
	sim.furniture.append(old)
	sim.saved_slots.resize(sim.furniture.size())
	sim.saved_slots.fill([])
	var saved := []
	for id in ["candy","snack"]:
		for j in 20: saved.append(id)
	sim.saved_slots[-1] = saved
	sim._restore_slots({"candy":20,"snack":20})
	assert(old.slots.count("candy") == 20 and old.slots.count("snack") == 20 and old.slots[30] == "snack")
	sim.furniture.pop_back()
	print("FURNITURE VALUE OK")
	quit()
