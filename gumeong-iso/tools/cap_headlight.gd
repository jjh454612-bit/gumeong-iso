extends SceneTree
# 밤 헤드라이트 확인용: 밤으로 맞추고 장사꾼 차(인자 car) 또는 택배 트럭을 길에 세운 뒤 화면 저장. 인자: 저장 경로, car|van
func _initialize():
	run.call_deferred()
func run():
	var a := OS.get_cmdline_user_args()
	var shop = load("res://shop3d/shop.tscn").instantiate()
	root.add_child(shop)
	await create_timer(1.0).timeout
	var sim = shop.sim
	sim.day_t = sim.DAY_LEN*0.92
	var m = sim.merchant
	var v = shop.delivery.van
	for i in 90:
		await RenderingServer.frame_pre_draw
		if a[1] == "car":
			m.car.visible = true
			m.car.position = m.PARK + Vector3(-9,0,0)
			m.eagle.hide()
		else:
			v.show()
			v.position = shop.delivery.PARK + Vector3(6,0,0)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0])
	quit()
