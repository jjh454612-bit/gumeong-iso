extends SceneTree
# "돈이 부족해요" 알림과 체크 단추 그림 안내를 찍는다
var shop
func _initialize(): run.call_deferred()
func shot(n):
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/lack_%s.png" % n)
func tap(b):
	for down in [true,false]:
		var e := InputEventMouseButton.new(); e.button_index = 1; e.pressed = down
		e.position = b.get_global_rect().get_center(); e.global_position = e.position
		root.push_input(e,true)
		await process_frame
func run():
	var tag := "res://.godot/lk_%d_" % Time.get_ticks_usec()
	shop = load("res://shop3d/shop.tscn").instantiate()
	var sim = shop.sim
	sim.layout_path = tag+"l.cfg"; sim.decor_path = tag+"d.cfg"; shop.tutorial.save_file = tag+"t.cfg"
	root.add_child(shop)
	await create_timer(1.0).timeout
	sim.daily_window.hide(); sim.regular_talk.hide(); shop.tutorial.enabled = false
	sim.money = 100; sim._refresh_ui()
	sim.decor.open_build_tab(0)
	await create_timer(0.3).timeout
	await tap(sim.decor.buttons.arcade)
	await shot("build")
	print("알림 ",is_instance_valid(sim.notice.poor))
	await create_timer(1.6).timeout
	sim.decor.gems = 0
	sim.decor.open_research()
	await create_timer(0.3).timeout
	await tap(sim.decor.buttons.values()[1])
	await shot("lab")
	print("알림 ",is_instance_valid(sim.notice.poor))
	sim.decor.modal.hide()
	await create_timer(1.6).timeout
	sim.money = 90000
	sim._set_mode("edit"); shop.layout.add_fixture("shelf")
	shop.tutorial.enabled = false
	shop.tutorial._say_edit()
	await shot("tick")
	print("자리 ",shop.tutorial.bubble.get_global_rect())
	# 놓을 수 없는 자리에 놓았을 때와 계산대 없이 확인했을 때
	var c = sim._counter().cell
	shop.layout.check(c)
	await shot("over")
	shop.layout.check(Vector2i(4,3)); shop.layout.cancel()
	await create_timer(2.3).timeout
	sim._set_mode("edit"); shop.layout.drop(sim._counter(),false); shop.layout.confirm()
	await shot("desk")
	shop.layout.cancel()
	await create_timer(2.3).timeout
	shop.tutorial.bubble.hide()
	sim._toggle_order(); await create_timer(0.3).timeout
	sim._order("candy")
	await shot("shelf")
	if sim.order_panel.visible: sim._toggle_order()
	await create_timer(2.3).timeout
	shop.tutorial.show_tip("edit")
	await shot("tip")
	print("창 ",shop.tutorial.card.get_global_rect() if shop.tutorial.get("card") else "")
	quit()
