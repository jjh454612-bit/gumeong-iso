extends SceneTree

const OUT := "res://outputs/정육코너/"
var shop
var sim
var win
var f

func _initialize() -> void:
	run.call_deferred()

func snap(id: String) -> void:
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	assert(image.save_png(OUT+id+".png")==OK)
	print("캡처 ",id," ",image.get_size())
	if win.visible and id in ["05_정보_07강","06_강화","02_정보_고용전","05_정보_10강","05_정보_03강"]:
		var ink: Array = win.card.find_children("Ink","TextureRect",true,false)
		for child in ink: child.hide()
		await process_frame
		await RenderingServer.frame_post_draw
		measure(image,root.get_texture().get_image())
		for child in ink: child.show()

func measure(image: Image, background: Image) -> void:
	var scale := image.get_height()/360.0
	for l in win.card.find_children("*","Label",true,false):
		var col: Color = l.get_theme_color("font_color")
		var box: Rect2 = l.get_global_rect()
		var a := Vector2i((box.position*scale).round())
		var b := Vector2i((box.end*scale).round())
		var low := b
		var high := a
		for y in range(a.y,b.y):
			for x in range(a.x,b.x):
				var c := image.get_pixel(x,y)
				var painted := c != background.get_pixel(x,y) if l.has_node("Ink") else absf(c.r-col.r)+absf(c.g-col.g)+absf(c.b-col.b)<0.12
				if painted:
					low = low.min(Vector2i(x,y))
					high = high.max(Vector2i(x+1,y+1))
		assert(high.y > low.y,l.text+" 글씨 누락")
		var gap := (low-a)-(b-high)
		if l.horizontal_alignment != HORIZONTAL_ALIGNMENT_CENTER: gap.x = 0
		print(l.text," ",box," 여백 차이 ",gap)
		assert(gap==Vector2i.ZERO,l.text+" 여백 불일치")

func wait(seconds: float) -> void:
	await create_timer(seconds,true,false,true).timeout

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.cheat = false
	var path := "res://.godot/cap_corner_%d_"%Time.get_ticks_usec()
	sim.layout_path = path+"layout.cfg"
	sim.decor_path = path+"decor.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("merchant","large_mart",true)
	cfg.set_value("calendar","weather","sun")
	cfg.set_value("calendar","elapsed",32.0)
	cfg.set_value("wallet","money",1500000)
	cfg.set_value("wallet","gems",500)
	assert(cfg.save(sim.decor_path)==OK)
	root.add_child(shop)
	sim.set_process(false)
	shop.apply_quality(2)
	sim._set_mode("edit")
	assert(shop.layout.add_fixture("corner_meat"))
	f = sim.furniture.back()
	f.cell = Vector2i(4,-2)
	shop.layout.confirm()
	assert(not sim.edit_mode)
	sim.set_process(false)
	win = shop.layout.upgrade
	shop.close = true
	shop.orbit_distance = 18
	shop.orbit_pitch = 40
	shop.orbit_yaw = 18
	shop.pan = shop.furniture_position(f.kind,f.cell,0) + Vector3.UP * 1.45
	shop.frame_shop()
	await wait(1.6)
	await snap("01_직원없음")
	win.info(f)
	await snap("02_정보_고용전")
	win.hide()
	sim.staff.recruit(f)
	await snap("03_고용공고")
	seed(471)
	sim.staff.post(0)
	var person: Dictionary = sim.staff.applicants[0]
	person.progress = 1.0
	sim.staff.show_results()
	sim.staff.decide(person,true)
	sim.Corner.tick(sim,0)
	sim.Corner.tick(sim,sim.DELIVERY_TIME)
	await snap("04_직원배치")
	var i := 0
	for id in f.stock:
		f.stock[id] = [10,6,9,4,8,3,7][i]
		i += 1
	for level in [3,7,10]:
		f.stars = level
		win.info(f)
		await snap("05_정보_%02d강"%level)
		win.hide()
		if level == 7:
			win.open(f)
			await wait(0.4)
			await snap("06_강화")
			win.hide()
			win.info(f)
			win.corner_info.actions[1].pressed.emit()
			await wait(1.3)
			await snap("07_강화성공")
			await wait(1.5)
			assert(win.corner_info!=null and f.stars==8)
			# 실제 강화 추첨에서 실패하는 시드를 골라 실패 연출과 보정도 확인한다.
			var draw := 0
			while true:
				seed(draw)
				if randi_range(0,99)>=sim.Upgrade.chance(f): break
				draw += 1
			seed(draw)
			win.corner_info.actions[0].pressed.emit()
			await wait(1.3)
			await snap("08_강화실패")
			await wait(1.5)
			assert(win.corner_info!=null and f.stars==8 and f.pity==2)
			win.hide()
	shop.queue_free()
	await process_frame
	quit()
