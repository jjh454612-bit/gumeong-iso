extends SceneTree

var shop
var sim
var staff
var path := "res://.godot/staff_test_%s"%Time.get_ticks_usec()

func _initialize() -> void:
	run.call_deferred()

func make_shop() -> void:
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.layout_path = path+"_layout.cfg"
	sim.decor_path = path+"_decor.cfg"
	root.add_child(shop)
	sim.merchant.roomy = true   # 예전 7×7칸에 짜 둔 배치
	sim.merchant.apply_size(sim)
	sim.set_process(false)
	staff = sim.staff
	staff.view.set_process(false)
	sim.weather = "sun"
	sim.day_t = 40
	sim._tick_calendar(0)
	shop.weather_fx._process(0.1)

func shot(id: String) -> void:
	if DisplayServer.get_name()=="headless": return
	if "--result-only" in OS.get_cmdline_user_args() and id!="result": return
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	var filename := "interview_result" if id=="result" else "staff_"+id
	assert(root.get_texture().get_image().save_png("res://outputs/"+filename+".png")==OK)

func check_rates() -> void:
	for label in staff.board.find_children("*","Label",true,false):
		assert("%" not in label.text)
	var menu: Image
	if DisplayServer.get_name()!="headless" and "--result-only" not in OS.get_cmdline_user_args() and "--cards" not in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		menu = root.get_texture().get_image()
	staff.board.get_node("staff_help").pressed.emit()
	var expected := []
	for level in staff.RATES.size():
		var rates: Array = staff.rates(level)
		for j in range(rates.size()-1,-1,-1):
			if rates[j]: expected.append_array([staff.GRADES[j],"%d%%"%rates[j]])
	var actual := []
	for label in staff.board.find_children("*","Label",true,false):
		if label.text in staff.GRADES or "%" in label.text: actual.append(label.text)
	assert(actual==expected)
	if menu:
		for i in 5: await process_frame
		await RenderingServer.frame_post_draw
		var rates := root.get_texture().get_image()
		var size := menu.get_size()
		var pair := Image.create_empty(size.x*2,size.y,false,menu.get_format())
		pair.blit_rect(menu,Rect2i(Vector2i.ZERO,size),Vector2i.ZERO)
		pair.blit_rect(rates,Rect2i(Vector2i.ZERO,size),Vector2i(size.x,0))
		assert(pair.save_png("res://outputs/staff_rates.png")==OK)
	for x in staff.board.get_children():
		if x is TextureButton and x.accessibility_name=="닫기":
			x.pressed.emit()
			break
	assert(staff.board.has_node("staff_help") and staff.applicants.is_empty())

func fixture(kind: String, cell: Vector2i, turn := 0) -> void:
	var f = sim.make_fixture(kind)
	sim.furniture.append(f)
	f.cell = cell
	f.turn = turn
	if kind=="shelf":
		sim._set_section(f,0,"candy")
		sim._set_section(f,20,"note")
	if f.has("slots"): f.slots = f.want.duplicate()
	shop.build_fixture(f)

# 설득은 만족도만큼의 확률이라 원하는 결과가 나오는 무작위 번호로 맞춘다
func fix_luck(rate: float, agree: bool) -> void:
	for i in 1000:
		seed(i)
		if (randf()<rate)==agree:
			seed(i)
			return

func run() -> void:
	make_shop()
	seed(471)
	assert(sim.STAFF_CANDIDATES.size()==104)
	for n in staff.NAMES: assert(n not in staff.GuestNames.values())
	for i in 3:
		var counts := [0,0,0,0,0,0,0]
		for j in 100: counts[staff.roll(staff.rates(i),j)] += 1
		assert(counts==staff.rates(i))
	for r in 7:
		for i in 100:
			var stats: Array = staff.generate(r)
			assert(stats.min()>=0 and stats.max()<=100 and staff.grade(stats)==r)
	sim.money = 65000
	sim.decor.gems = 45
	sim._refresh_money_label()
	sim.decor._refresh_gem_label()
	sim.decor.owned = {"fridge":true,"freezer":true,"note":true}
	sim.decor.guide.done.staff_open = true   # 잠금 해제 후의 모집·면접 검사
	sim._menu_pick("직원 고용")
	assert(staff.visible)
	for i in [0,1,2]:
		assert(staff.post_index==i)
		var recruit = staff.board.find_child("Recruit",true,false)
		assert(recruit.accessibility_name.begins_with(staff.POST_TITLES[i]))
		assert(recruit.get_node("Price/Amount").text==sim._comma(staff.PRICE[i]))
		if "--cards" in OS.get_cmdline_user_args(): await shot("recruit_%d"%i)
		staff.board.find_child("Next",true,false).pressed.emit()
	assert(staff.post_index==0)
	staff.board.find_child("Previous",true,false).pressed.emit()
	assert(staff.post_index==2)
	if "--cards" in OS.get_cmdline_user_args():
		await check_rates()
		assert(staff.post_index==2)
		sim.decor.gems = 0
		staff.board.find_child("Recruit",true,false).pressed.emit()
		assert(staff.applicants.is_empty() and staff.post_index==2)
		sim.merchant.tickets = 1
		staff.open()
		var ticket_button = staff.board.find_child("Recruit",true,false)
		assert("공고권 1장" in ticket_button.accessibility_name)
		ticket_button.pressed.emit()
		assert(sim.merchant.tickets==0 and staff.applicants.size()==3)
		print("CARDS PASS")
		quit()
		return
	staff.board.find_child("Next",true,false).pressed.emit()
	if "--rates" in OS.get_cmdline_user_args():
		for i in 5: await process_frame
		await check_rates()
		print("RATES PASS")
		quit()
		return
	await shot("menu")
	await check_rates()
	staff.board.find_child("Recruit",true,false).pressed.emit()
	assert(sim.money==63000 and staff.applicants.size()==3)
	staff.post(0)
	assert(sim.money==63000)
	for p in staff.applicants: p.stay = staff.STAY
	staff.view._process(0.05)
	staff.close_results()
	sim.merchant.tickets = 1
	staff.post(2)
	assert(sim.merchant.tickets==0 and sim.decor.gems==45)
	for p in staff.applicants: p.stay = staff.STAY
	staff.view._process(0.05)
	staff.close_results()
	staff.post(1)
	assert(sim.decor.gems==30)
	for p in staff.applicants: p.stay = staff.STAY
	staff.view._process(0.05)
	staff.close_results()
	fixture("shelf",Vector2i(1,1))
	fixture("shelf",Vector2i(3,1))
	fixture("fridge",Vector2i(5,1))
	fixture("fridge",Vector2i(6,1))
	fixture("freezer",Vector2i(0,2),1)
	assert(staff.attraction()==10) # 계산대 2 + 진열대 1 + 냉장고 4 + 냉동고 3 (같은 가구는 한 번만)
	for item in sim.decor.ITEMS:
		sim.decor.owned[item[0]]=true
		sim.decor.built[item[0]]=true
	sim.decor.refresh()
	assert(staff.attraction()==53) # 집기 10 + 야외 장식 25 + 벽 장식 18
	sim._set_mode("edit")
	shop.layout.add_fixture("counter")
	shop.layout.check(Vector2i(5,4))
	shop.layout.commit()
	shop.layout.confirm()
	sim.set_process(false)
	assert(not sim.edit_mode and staff.desks().size()==2 and sim.validate()=="")
	assert(staff.idle_desk().is_empty())
	staff.post(2)
	var p0 = staff.applicants[0]
	p0.look = "seaotter_rose"
	p0.stats = [89,95,79,86,83]
	staff.applicants[1].look = "dog_honey"
	staff.applicants[1].stats = [90,90,90,90,90]  # 매력도가 모자라 끝까지 둘러보는 지원자
	staff.applicants[2].look = "rabbit_ash"
	staff.applicants[2].stats = [100,99,97,90,89]
	assert(staff.need(p0)==70)
	sim.merchant.expanded=true
	assert(staff.need(p0)==140)
	sim.merchant.expanded=false
	shop.orbit_distance = 30
	shop.orbit_yaw = 17
	shop.orbit_pitch = 33
	shop.frame_shop()
	shop._process(2)
	seed(13)
	for i in 190: staff.view._process(0.05)
	# Stop at three separate points in the central aisle for the portrait capture.
	for i in 3:
		var a = staff.view.actors[staff.applicants[i].title]
		a.cell = [Vector2i(3,4),Vector2i(2,3),Vector2i(4,3)][i]
		a.actor.position = shop.cell_position(a.cell)
		a.actor.rotation.y = [0.35,0.85,-0.35][i]
		a.path.clear()
		a.pause = 1.0
	staff.view._process(0.05)
	print("INTERVIEW ",staff.applicants)
	await shot("interview")
	shop.focus_tap(shop.camera.unproject_position(staff.view.actors[p0.title].actor.position+Vector3.UP*1.4))
	assert(staff.visible and staff.selected==p0)
	await shot("card")
	staff.decide(p0,true)
	assert(staff.workers.is_empty() and not staff.results_ready)
	staff.hide()
	for i in 1000:
		staff.view._process(0.05)
		if staff.finished(): break
	assert(staff.finished())
	assert(not staff.results_ready and not staff.view.leaving.is_empty())
	for i in 400:
		staff.view._process(0.05)
		if staff.results_ready: break
		assert(staff.view.leaving.any(func(a): return a.cell!=sim.DOOR))
		assert(staff.view.leaving.all(func(a): return not a.interview or a.bar != null))   # 막대를 띄운 채 나간다
	assert(staff.results_ready and staff.visible and staff.view.actors.is_empty())
	await shot("result")
	# 만족도가 모자란 만큼 다이아로 설득하고, 한 번 방문에 한 명만 고용한다 (대표님 2026-12-19)
	assert(p0.progress<1.0 and staff.applicants.size()==3)
	var fee: int = staff.persuade_cost(p0)
	assert(fee==100-roundi(p0.progress*100))
	sim.decor.gems = fee+2
	fix_luck(p0.progress,true)
	staff.decide(p0,true)
	assert(staff.workers==[p0] and sim.decor.gems==2 and staff.payroll()==36000)
	assert(staff.applicants.is_empty() and not staff.results_ready and not staff.visible)
	for i in 500:
		staff.view._process(0.05)
		if not p0.has("returning"): break
	assert(not p0.has("returning"))
	assert(staff.view.actors[p0.title].actor.has_node("Torso/Body/StaffApron"))
	var desk = staff.desks()[1]
	var cu := {"register":desk}
	assert(is_equal_approx(staff.seconds(cu,false),0.55))
	assert(is_equal_approx(staff.seconds(cu,true),0.76))
	assert(is_equal_approx(staff.fill_factor(),0.57))
	assert(is_equal_approx(staff.bonus(cu,0),0.0445) and is_equal_approx(staff.bonus(cu,4),0.0415))
	staff.turn = 0
	for counter in staff.desks():
		sim._spawn_customer()
		var c = sim.customers.back()
		c.animal = "bear_trip" if is_same(counter,desk) else "dog"
		c.pos = Vector2(sim._stand_cell(counter))
		c.cell = Vector2i(c.pos)
		c.path = []
		sim.furniture[1].slots[sim.customers.size()-1] = ""
		c.item = sim._item("candy")
		c.state = "topay"
		sim._update_customer(c,0.05)
		assert(c.state=="pay")
	var buyer = sim.customers.back()
	assert(is_same(buyer.register,desk))
	shop.close = true
	shop.orbit_distance = 18
	shop.orbit_yaw = 38
	shop.orbit_pitch = 28
	shop.pan = shop.world_point(Vector2(4.6,4.3))-Vector3.UP*1.4
	shop.frame_shop()
	shop._process(2)
	staff.view._process(0.05)
	await shot("work")
	var previous = sim.money
	sim._update_customer(buyer,0.56)
	assert(buyer.state=="exit" and sim.money==previous+buyer.item.price)
	previous = sim.money
	sim.day_t = sim.DAY_LEN-0.1
	sim._tick_calendar(0.2)
	assert(sim.money==previous-36000)
	staff.post(0)
	assert(staff.applicants.is_empty())   # 구멍가게 알바는 한 명까지
	sim.merchant.expanded = true
	staff.post(0)
	sim.merchant.expanded = false
	var balance = sim.money
	var saved = staff.applicants.duplicate(true)
	shop.free()
	make_shop()
	print("RESTORE ",staff.workers.size()," ",staff.applicants==saved," ",sim.money," ",balance," ",staff.desks().size())
	assert(staff.workers.size()==1 and staff.applicants==saved and sim.money==balance and staff.desks().size()==2)
	staff.view._process(0.05)
	staff.card(staff.workers[0],true)
	staff.decide(staff.workers[0],false)
	assert(staff.payroll()==0 and staff.idle_desk().is_empty())
	var willing = staff.applicants[0]
	willing.stats = [40,40,40,40,40]
	for i in [1,2]: staff.applicants[i].stats = [100,100,100,100,100]
	var gems = sim.decor.gems
	for i in 300:
		staff.view._process(0.05)
		if willing.progress==1.0: break
	assert(willing.progress==1.0 and not staff.finished())   # 마음에 들면 먼저 결정하고 나간다
	var elapsed: float = willing.stay
	shop.free()
	make_shop()
	assert(not staff.results_ready and staff.applicants.size()==3)
	assert(absf(staff.applicants[0].stay-elapsed)<1.1 and staff.applicants[0].progress==1.0)
	for i in 1000:
		staff.view._process(0.05)
		if staff.finished(): break
	assert(staff.finished())
	assert(not staff.results_ready)
	shop.free()
	make_shop()
	assert(staff.results_ready and staff.visible and staff.applicants.size()==3)
	willing = staff.applicants[0]
	staff.decide(willing,true)
	assert(staff.workers==[willing] and sim.decor.gems==gems)
	shop.free()
	make_shop()
	assert(not staff.results_ready and staff.applicants.is_empty() and staff.workers.size()==1)
	# 다이아가 모자라면 설득하지 못하고, 거절당하면 다이아를 쓰고 그 지원자만 돌아간다
	sim.money = 35000
	staff.post(0)
	for p in staff.applicants:
		p.progress = 0.5
		p.stay = staff.STAY
	staff.view._process(0.05)
	assert(staff.results_ready)
	var refused = staff.applicants[0]
	sim.decor.gems = 0
	staff.decide(refused,true)
	assert(staff.applicants.has(refused) and sim.decor.gems==0)
	assert(sim.notice.said=="다이아가 부족해요")
	sim.decor.gems = 50
	fix_luck(0.5,false)
	staff.decide(refused,true)
	assert(not staff.applicants.has(refused) and staff.applicants.size()==2 and sim.decor.gems==0)
	assert(staff.workers.size()==1 and staff.results_ready)
	staff.close_results()
	shop.free()
	make_shop()
	assert(not staff.visible and staff.applicants.is_empty() and staff.workers.size()==1)
	print("STAFF PASS")
	quit()
