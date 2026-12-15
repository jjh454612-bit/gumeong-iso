extends SceneTree
# 기록·평점 확인: 진열대 놓고 사탕 채워 실제 손님 받기 → 메뉴에서 평점·기록 열어 찍기
func _initialize():
	run.call_deferred()
func shot(name: String):
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://outputs/rec_%s.png" % name))
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var tag := str(Time.get_ticks_usec())
	shop.sim.layout_path = "res://.godot/rec_%s_layout.cfg" % tag
	shop.sim.decor_path = "res://.godot/rec_%s_decor.cfg" % tag
	root.add_child(shop)
	await create_timer(0.6).timeout
	var sim = shop.sim
	var r = sim.records
	sim.weather = "sun"
	sim.money = 20000
	sim._set_mode("edit")
	shop.layout.add_fixture("shelf")
	shop.layout.check(Vector2i(3,3))
	shop.layout.commit()
	shop.layout.confirm()
	await create_timer(0.3).timeout
	if sim.edit_mode: shop.layout.finish()
	for f in sim.furniture:
		if f.kind == "shelf":
			sim._set_section(f, 0, "candy")
			for i in sim.PER_PRODUCT: f.slots[i] = "candy"
			sim._rebuild_nav()
	Engine.time_scale = 6.0
	await create_timer(90.0*6.0/6.0).timeout
	Engine.time_scale = 1.0
	print("손님수 ", sim.customers.size(), " 진열 ", sim._stocked_shelves().size(), " 상태 ", sim.customers.map(func(c): return c.state), " 시간 ", sim.day_t, " 달 ", sim.month)
	print("REAL guests=", r.cur.guests, " sales=", r.cur.sales, " scores=", r.scores.size(), " rating=", r.rating())
	# 지난달 기록 몇 개를 넣어 목록 모양 확인
	for k in 3:
		r.months.append({"y":1,"m":k+1+0,"sales":12000+k*4300,"guests":40+k*9,"best":["candy","pen","drink"][k],"gems":2+k,"rating":3.6+k*0.4})
	for rv in [{"a":"rabbit","s":3,"t":"줄이 좀 길었어요","y":1,"m":3},{"a":"bear","s":1,"t":"텅 비었어요…","y":1,"m":3},{"a":"dog","s":5,"t":"계산이 정말 빨라요","y":1,"m":3}]: r.reviews.append(rv)
	sim._menu_pick("평점")
	await shot("rating")
	r.hide()
	sim._menu_pick("기록")
	await shot("records")
	quit()
