extends SceneTree
# 일일보상: 하루 한 번, 빠져도 이어지고, 7일째 가구, 저장, 받은 가구는 팔아도 0. 창으로 띄우면 찍는다
var shop
var sim
var g
var d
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
	g = sim.goals
	d = g.daily
func shoot(name: String):
	if DisplayServer.get_name() == "headless": return
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/bus/daily_%s.png" % name)
func press():
	var b: Button = sim.daily_window.body.find_child("Daily",true,false)
	assert(b)
	b.pressed.emit()
func run():
	DirAccess.make_dir_recursive_absolute("res://.godot/bus")
	var prefix := "res://.godot/daily_%d_" % Time.get_ticks_usec()
	await enter(prefix)
	assert(d.today() > 20000 and d.ready())
	# 갓 시작한 가게에는 저절로 안 뜬다
	g.refresh_alert()
	await create_timer(0.4).timeout
	assert(not g.visible and not sim.daily_window.visible and not g.alert.visible and sim.side.gift_dot.visible)
	d.today_override = 100
	sim.daily_window.open()
	await shoot("1")
	var gems: int = sim.decor.gems
	press()
	assert(sim.decor.gems == gems+2 and d.count == 1 and not d.ready())
	d.claim()
	assert(d.count == 1)
	assert(sim.daily_window.body.find_child("Daily",true,false) == null)
	d.today_override = 99   # 시계를 뒤로 돌려도 못 받는다
	assert(not d.ready())
	for i in 5:
		d.today_override = 105+i*3   # 며칠씩 빠져도 이어진다
		sim.daily_window.open()
		press()
	assert(sim.decor.gems == gems+25 and d.count == 6)
	d.today_override = 200
	sim.daily_window.open()
	await shoot("7")
	press()
	var town = shop.town
	assert(town.state.box == ["bed_single"] or town.state.box.size() == 1)
	var gift: String = town.state.box[0]
	assert(d.given == [gift] and town.state.gifts[gift] == 1 and d.got() == 7 and d.next_gift(0) == gift)
	await shoot("7_done")
	for i in 7:
		d.today_override = 201+i
		if i == 6:
			sim.daily_window.open()
			await shoot("14")
		d.claim()
	assert(town.state.box.size() == 2 and town.state.box[1] != gift and d.given.size() == 2)
	sim._save_stock()
	g.save()
	await enter(prefix)
	d.today_override = 300
	assert(d.count == 14 and d.given.size() == 2 and d.given[0] == gift and d.ready() and not d.next_gift(2) in d.given)
	assert(shop.town.state.box == d.given and int(shop.town.state.gifts[gift]) == 1)
	# 하던 가게는 켜면 한 번 저절로 뜬다
	g.hide()
	sim.decor.guide.done.lab = true
	g.done["shelf"] = true
	d.popped = false

	assert(g._quiet())
	g.refresh_alert()
	assert(sim.daily_window.visible and not g.visible)
	sim.daily_window.hide()
	g.refresh_alert()
	assert(not g.visible and not sim.daily_window.visible)
	g.open()
	await shoot("goals")
	print("DAILY OK")
	quit()
