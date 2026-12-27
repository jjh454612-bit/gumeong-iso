extends "res://tools/test_press_all.gd"
# 가구를 가득 놓은 가게와 집의 무게: 그리기 수, 삼각형, 그림 카드가 한 장 그리는 시간 (숨은 화면에서 돌릴 것)
func weigh(title: String, file := ""):
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	for i in 30: await process_frame
	var gpu := 0.0; var cpu := 0.0
	for i in 90:
		await process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)
	print("무게 %s 그리기 %d 삼각형 %d 그림카드 %.2f 처리 %.2f" % [title,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),gpu/90,cpu/90])
	if file:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/full_%s.png" % file)
func fill(kinds: Array, level: int):
	for k in kinds:
		var f: Dictionary = sim.make_fixture(k)
		f.floor = level
		sim.furniture.append(f)
		if sim._find_place(f,Vector2i(1,1),0,level): shop.build_fixture(f)
		else: sim.furniture.pop_back(); print("자리 없음 ",k)
func run():
	stage = "대형마트"
	await fresh()
	await weigh("빈 대형마트")
	fill(sim.CORNERS.keys(),1)
	sim._rebuild_nav()
	await weigh("코너 가득 1층","mart")
	stage = "편의점"
	await fresh()
	fill(["claw_machine","claw_machine","double_shelf","double_shelf","pendulum_clock"].filter(func(k): return sim.equipment(k)),1)
	sim._rebuild_nav()
	await weigh("편의점 가구","cvs")
	quit()
