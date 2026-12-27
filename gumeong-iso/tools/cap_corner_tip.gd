extends SceneTree

const OUT := "res://outputs/코너설명/"
var shop
var sim
var win
var f

var card: Control

func _initialize() -> void:
	run.call_deferred()

func snap(id: String, measure_card: Control = null) -> void:
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	assert(image.save_png(OUT+id+".png")==OK)
	print("캡처 ",id," ",image.get_size())
	if measure_card:
		card = measure_card
		var ink: Array = card.find_children("Ink","TextureRect",true,false)
		for child in ink: child.hide()
		await process_frame
		await RenderingServer.frame_post_draw
		measure(image,root.get_texture().get_image())
		measure_badge(image)
		for child in ink: child.show()
func measure(image: Image, background: Image) -> void:
	var scale := image.get_height()/360.0
	for l in card.find_children("*","Label",true,false):
		if l.get_parent().name == "GradeBadge": continue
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
	await wait(0.5)
	await snap("02_정보_직원없음",win.card)
	win.hide()
	shop.tutorial.show_tip("corner")
	await wait(0.8)
	await snap("03_코너설명",shop.tutorial.card)
	shop.tutorial.close_tip()
	sim.staff.recruit(f)
	seed(471)
	sim.staff.post(0)
	var person: Dictionary = sim.staff.applicants[0]
	person.progress = 1.0
	sim.staff.show_results()
	sim.staff.decide(person,true)
	await wait(1.0)
	var hired: Dictionary = f.employee
	var n := 0
	for kind in sim.Corner.GOODS:
		f.kind = kind
		sim.Corner.restore(f,{"employee":hired})
		var holder: Node = f.model.get_parent()
		var place: Transform3D = f.model.transform
		f.model.free()
		shop._build_fixture_model(f,holder)
		f.model.transform = place
		f.stars = 7
		var i := 0
		for id in f.stock:
			f.stock[id] = [10,6,9,4,8,3,7,5][i]
			i += 1
		await wait(0.4)
		await snap("2%d_%s_알바" % [n+1,kind])
		win.info(f)
		n += 1
		await wait(0.5)
		await snap("1%d_%s" % [n,kind],win.card)
		win.hide()
	quit()

# 등급 네모: 두 글씨를 합친 외곽이 흰 네모 가운데에 있어야 한다
func measure_badge(image: Image) -> void:
	var scale := image.get_height()/360.0
	for badge in card.find_children("GradeBadge","Panel",true,false):
		var box: Rect2 = badge.get_global_rect()
		var a := Vector2i((box.position*scale).round())
		var b := Vector2i((box.end*scale).round())
		var low := b
		var high := a
		for y in range(a.y+2,b.y-2):
			for x in range(a.x+20,b.x-20):
				var c := image.get_pixel(x,y)
				if c.r+c.g+c.b < 2.85:
					low = low.min(Vector2i(x,y))
					high = high.max(Vector2i(x+1,y+1))
		var gap := (low-a)-(b-high)
		print("등급 네모 ",box," 여백 차이 ",gap)
		assert(gap==Vector2i.ZERO,"등급 네모 여백 불일치")
