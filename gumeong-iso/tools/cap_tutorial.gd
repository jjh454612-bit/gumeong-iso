extends SceneTree
# 튜토리얼 확인: 처음 안내(건설 화살표) → 건설 처음 열기 설명창 → 진열대 안내 → 발주 안내
func _initialize():
	run.call_deferred()
func shot(name: String):
	await create_timer(0.7).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://outputs/tut_%s.png" % name))
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var tag := str(Time.get_ticks_usec())
	shop.sim.layout_path = "res://.godot/tut_%s_layout.cfg" % tag
	shop.sim.decor_path = "res://.godot/tut_%s_decor.cfg" % tag
	root.add_child(shop)
	await create_timer(0.8).timeout
	var sim = shop.sim
	var t = shop.tutorial
	sim.weather = "sun"
	t.enabled = true
	t.seen = {}
	t.guide_done = false
	await shot("1_start")
	sim._bottom_pick("건설")
	await shot("2_tip")
	print("설명창 ", t.showing)
	t.close_tip()
	await shot("3_build")
	sim.decor.modal.hide()
	sim._set_mode("edit")
	shop.layout.add_fixture("shelf")
	shop.layout.check(Vector2i(3,3))
	await create_timer(0.3).timeout
	t.close_tip()
	await shot("4_edit")
	shop.layout.commit()
	shop.layout.confirm()
	await create_timer(0.3).timeout
	if sim.edit_mode: shop.layout.finish()
	await shot("5_order")
	print("TUT done=", t.guide_done, " seen=", t.seen.keys())
	quit()
