extends "res://tools/cap_windows_1221.gd"
## 12/21 창 안 버튼 줄이기 확인: 버튼 글씨도 칸 가운데인지 잰다

func measure(image: Image, background: Image, strict: bool) -> void:
	super(image, background, strict)
	var scale := image.get_height()/360.0
	for b in card.find_children("*","Button",true,false):
		if not b.is_visible_in_tree() or b.text.strip_edges() == "" or "\n" in b.text: continue
		var box: Rect2 = b.get_global_rect()
		if not Rect2(Vector2.ZERO,Vector2(image.get_size())/scale).encloses(box): continue
		var col: Color = b.get_theme_color("font_disabled_color" if b.disabled else "font_color")
		var a := Vector2i((box.position*scale).round())
		var e := Vector2i((box.end*scale).round())
		var low := e
		var high := a
		for y in range(a.y+3,e.y-3):
			for x in range(a.x+3,e.x-3):
				var c := image.get_pixel(x,y)
				if absf(c.r-col.r)+absf(c.g-col.g)+absf(c.b-col.b) < 0.12:
					low = low.min(Vector2i(x,y))
					high = high.max(Vector2i(x+1,y+1))
		if high.y <= low.y: continue
		var gap := (low-a)-(e-high)
		var bad := gap != Vector2i.ZERO
		print("  [버튼] ",b.text," ",box.size," 여백 차이 ",gap,"  ← 어긋남" if bad else "")
		if bad and strict: fails += 1

func run() -> void:
	OUT2 = "res://outputs/버튼줄이기1221/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT2))
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.cheat = false
	var path := "res://.godot/cap_btn_%d_"%Time.get_ticks_usec()
	sim.layout_path = path+"layout.cfg"
	sim.decor_path = path+"decor.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("merchant","mart",true)
	cfg.set_value("calendar","weather","sun")
	cfg.set_value("calendar","elapsed",32.0)
	cfg.set_value("wallet","money",150000)
	cfg.set_value("wallet","gems",500)
	assert(cfg.save(sim.decor_path)==OK)
	root.add_child(shop)
	sim.set_process(false)
	shop.apply_quality(2)
	await wait(1.2)
	# 직원 고용 첫 화면 (모집하기 버튼)
	sim.staff.open()
	await wait(0.4)
	await shot("01_직원고용",sim.staff.board)
	sim.staff.show_rates("")
	await wait(0.4)
	await shot("02_고용안내",sim.staff.board)
	seed(5)
	sim.staff.post(0)
	for p in sim.staff.applicants: p.progress = 1.0
	sim.staff.applicants[1].progress = 0.4
	sim.staff.show_results()
	await wait(0.4)
	await shot("03_면접결과",sim.staff.board)
	sim.staff.decide(sim.staff.applicants[0],true)
	sim.staff.close_results()
	sim.staff.card(sim.staff.workers[0])
	await wait(0.4)
	await shot("04_직원카드",sim.staff.board)
	sim.staff.hide()
	# 강화 창
	var f = sim.furniture.filter(func(x): return sim.Upgrade.eligible(x) and shop.layout.installed_index(x) >= 0)[0]
	var win = shop.layout.upgrade
	win.open(f)
	await wait(0.5)
	await shot("05_강화",win.card)
	win._request_sale(true)
	await wait(0.4)
	await shot("06_팔기",win.card)
	win.hide()
	win.open_list()
	await wait(0.4)
	await shot("07_강화목록",win.card)
	win.hide()
	# 발주
	sim._toggle_order()
	var r0: Dictionary = sim.order_rows[sim.ITEMS[0].id]
	r0.choices.show()
	r0.detail.show()
	r0.tune.show()
	for o in r0.buttons:
		var q: Label = r0.buttons[o].get_node("Quantity")
		q.text = "%d개" % (o if o else 20)
		r0.buttons[o].get_node("Price/Amount").text = "1,200"
		sim.CornerText.center(r0.buttons[o],[q,r0.buttons[o].get_node("Price/Amount")])
	await wait(0.4)
	await shot("08_발주",r0.card)
	sim._toggle_order()
	# 연구·장사꾼
	sim.decor.open_research(0)
	await wait(0.4)
	await shot("09_연구",sim.decor.card)
	sim.decor.modal.hide()
	sim.merchant.open()
	await wait(0.4)
	await shot("10_장사꾼",sim.merchant.panel)
	quit()

var OUT2 := ""
func shot(id: String, c: Control) -> void:
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.save_png(OUT2+id+".png")
	print("캡처 ",id)
	card = c
	var ink: Array = card.find_children("Ink","TextureRect",true,false)
	for child in ink: child.hide()
	await process_frame
	await RenderingServer.frame_post_draw
	measure(image,root.get_texture().get_image(),false)
	measure_badge(image)
	for child in ink: child.show()
