extends SceneTree
# 단골 선물: 단골이 되면 한 번만 선물이 집 보관함으로, 예전 단골은 제외, 장사꾼은 선물을 해마다 하나. 창으로 띄우면 찍는다
const Goods = preload("res://shop3d/home/goods.gd")
var shop
var sim
func _initialize(): run.call_deferred()
func enter(prefix: String):
	if shop:
		shop.queue_free()
		await process_frame
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.layout_path = prefix+"layout.cfg"
	sim.decor_path = prefix+"decor.cfg"
	root.add_child(shop)
	current_scene = shop
	for i in 4: await process_frame
func shoot(name: String):
	if DisplayServer.get_name() == "headless": return
	for i in 20: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/gift/%s.png" % name)
func buy(id: String):
	# 단골이 될 때까지 좋아하는 물건을 사 간다
	var it: Dictionary = sim._item("candy")
	sim.favorites[id] = it.id
	for i in 3000:
		sim._satisfied_purchase({"animal":id,"item":it,"pos":Vector2(3,3)})
		if sim.members.has(id): return
# 부엉이처럼 말을 건다: 다른 창이 있으면 기다리고, 누르면 다음 말, 선물, 닫힘
func chatting(id: String):
	var t = sim.regular_talk
	sim.decor.guide.done["lab"] = true
	sim.goals.daily.popped = true
	assert(t.queue.size() == 1 and t.queue[0][0] == id)
	sim.regulars.open(sim)
	for i in 5: await process_frame
	assert(not t.visible and t.queue.size() == 1)
	sim.regulars.hide()
	sim.notice.clear()
	for i in 5: await process_frame
	assert(t.visible and t.queue.is_empty() and t.chat.talk.text == t.HELLO)
	assert(shop.tutorial._open_now() == "talk" and shop.layout.upgrade.other_window_open())
	var before: int = sim.money
	var gems: int = sim.decor.gems
	t.tap()   # 말을 한 번에
	assert(t.chat.talk.visible_ratio == 1.0 and t.step == 0)
	t.tap()   # 등장하는 동안 연달아 눌러도 첫 인사로 되돌아가지 않는다
	await create_timer(0.6).timeout
	assert(t.step == 1 and t.chat.talk.text == t.thanks() and t.gift_box == null)
	t.tap()
	t.tap()
	assert(t.gift_box != null)
	print(t.thanks().replace("\n"," "))
	t.tap()   # 나오자마자 누른 것은 닫지 않는다
	assert(t.visible and t.find_children("*","Button",true,false).is_empty())
	var since := Time.get_ticks_msec()
	while Time.get_ticks_msec()-since < t.HOLD+100: await process_frame   # 빨리 돌리는 시험에서도 실제 시간으로 기다린다
	t.tap()
	assert(not t.visible and t.get_child_count() == 0 and sim.money == before and sim.decor.gems == gems)
	for i in 5: await process_frame
	assert(not t.visible)
func run():
	DirAccess.make_dir_recursive_absolute("res://.godot/gift")
	var prefix := "res://.godot/gift_%d_" % Time.get_ticks_usec()
	for id in sim_guests():
		var gift: String = Goods.gift_of(id)
		if gift == "": continue   # 줄 가구가 없는 손님
		assert(Goods.GOODS[gift].from == id and ResourceLoader.exists(Goods.file(gift)),id)
	await enter(prefix)
	var town = shop.town
	assert(town.state.box.is_empty())
	seed(3)
	var gems: int = sim.decor.gems
	sim.decor.guide.done.home = true
	assert(town.thank("dog") == "")
	sim.decor.guide.done.erase("home")
	town.state.thanks.gcat = true
	assert(town.thank("dog") == "")
	town.state.thanks.clear()
	shop.tutorial.enabled = true
	sim.day_t = 202.0
	buy("dog")
	assert(sim.members.has("dog") and town.state.box == ["bedding"])
	assert(town.state.fresh and town.state.gifts.bedding == 1)
	await chatting("dog")
	assert(sim.day_t == 202.0 and town.waiting_home())
	shop.tutorial.enabled = false
	sim.day_t = 10.0
	buy("dog")
	assert(town.thank("dog") == "" and town.state.box.size() == 1)
	buy("gcat")
	assert(sim.members.has("gcat"))
	# 두 번째부터는 말을 걸지 않고 위쪽 알림만
	assert(sim.regular_talk.queue.is_empty() and town.state.box.size() == 1 and town.thank("eagle") == "")
	assert(sim.notice.waiting.any(func(n): return n[0] == "단골이 추가되었습니다") or sim.notice.showing.find_children("*","Label",true,false).any(func(l): return l.text == "단골이 추가되었습니다"))
	sim._save_stock()
	# 기존 단골이 있으면 소급하지 않고 예전 선물은 남긴다
	var cfg := ConfigFile.new()
	assert(cfg.load(sim.decor_path) == OK)
	var state: Dictionary = cfg.get_value("town","state")
	assert(state.thanks.size() == 1)
	state.erase("thanks")
	state.erase("first_home")
	state.box = ["photo_fennec",Goods.gift_of("dog")]   # 없앤 액자는 켤 때 사라진다
	state.rooms = {"0":[["photo_fennec",0.0,0.0,0]]}
	cfg.set_value("town","state",state)
	cfg.save(sim.decor_path)
	await enter(prefix)
	town = shop.town
	assert(town.state.box == [Goods.gift_of("dog")] and town.state.thanks.is_empty() and town.state.rooms["0"].is_empty())
	sim._save_stock()
	await enter(prefix)
	town = shop.town
	assert(town.state.box.size() == 1 and town.thank("fennec") == "" and town.state.first_home == "")
	# 일일보상은 한정 가구부터, 단골 선물은 섞이지 않는다
	assert(not Goods.GOODS[sim.goals.daily.next_gift(0)].has("from"))
	# 장사꾼
	var m = sim.merchant
	m.visit = -1
	m.offers.clear()
	m.restock()
	var mine: Array = m.offers.keys().filter(func(id): return id.begins_with("home:"))
	assert(mine.size() == mini(1,Goods.on_sale().size()))
	if mine.size() == 1:
		m.trading = true
		sim.decor.gems = 50
		m.open(3)
		await shoot("merchant")
		m.trading = true
		assert(m.prices.has(mine[0]))
		var before: int = town.state.box.size()
		m.buy(mine[0])
		assert(sim.decor.gems == 40 and town.state.box.size() == before+1 and town.state.box.back() == mine[0].trim_prefix("home:"))
		assert(not m.prices.has(mine[0]))
		m.buy(mine[0])
		assert(sim.decor.gems == 40)
		m.panel.hide()
		m.trading = false
		sim.year += 1
		m.restock()
		assert(m.offers.keys().filter(func(id): return id.begins_with("home:")).size() == 1)
	# 집에 걸기
	for id in Goods.on_sale(): if not id in town.state.box: town.state.box.append(id)
	town.go_home()
	for i in 400:
		await process_frame
		if town.at_home() and not town.moving: break
	assert(town.at_home())
	for id in town.state.box.duplicate():
		var s: Array = town.home.vacancy(id)
		if s.is_empty(): continue
		var it: Dictionary = town.home.add(id,s[0],s[1],s[2])
		assert(it.node.position.y >= 0)
	town.home.ways()
	await shoot("home")
	assert(town.state.fresh and town.home_hud.has_node("Fresh"))
	town.open_store(4)
	await shoot("box")
	assert(not town.state.fresh)
	town.store.hide()
	town.store.closed.emit()
	await process_frame
	assert(town.home_hud.visible and not town.home_hud.has_node("Fresh"))
	print("선물 통과")
	quit()
func sim_guests() -> Array: return Goods.NAMES.keys()
