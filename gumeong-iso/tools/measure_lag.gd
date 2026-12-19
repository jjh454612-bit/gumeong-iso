extends SceneTree
# 렉 측정: 날씨(맑음/눈)를 정하고 발주를 넣은 뒤 1초마다 프레임 시간·그리기 횟수·자국 개수를 찍는다.
# 실행: Godot --path . --script res://tools/measure_lag.gd -- cheat snow   (또는 sun)
var s
var frames: Array[float] = []
var worst := 0.0

func _initialize() -> void:
	run.call_deferred()

func wait(sec: float, label: String) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000)
	var next := Time.get_ticks_msec() + 1000
	var last := Time.get_ticks_usec()
	frames.clear(); worst = 0.0
	while Time.get_ticks_msec() < end:
		await process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now
		frames.append(ms); worst = maxf(worst, ms)
		if Time.get_ticks_msec() >= next:
			next += 1000
			report(label)
			frames.clear(); worst = 0.0

func report(label: String) -> void:
	var sum := 0.0
	for f in frames: sum += f
	var avg := sum / maxf(1, frames.size())
	var fx = s.weather_fx
	print("%s 평균 %.1fms(%.0f프레임) 최악 %.1fms 그리기 %d 물체 %d 자국 %d 노드 %d 메모리 %.0fMB" % [
		label, avg, 1000.0 / maxf(avg, 0.01), worst,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		fx.prints.size(), Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])

func run() -> void:
	var snowy := "snow" in OS.get_cmdline_user_args()
	s = load("res://shop3d/shop.tscn").instantiate()
	root.add_child(s)
	for i in 30: await process_frame
	Engine.time_scale = 1.0
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var sim = s.sim
	sim.weather = "snow" if snowy else "sun"
	var fx = s.weather_fx
	fx.snow = 1.0 if snowy else 0.0
	fx.flurry = 1.0 if snowy else 0.0
	var tag := "눈" if snowy else "맑음"
	await wait(5, tag + " 발주 전")
	var ordered := []
	for item in sim.ITEMS:
		if ordered.size() >= 3: break
		var id: String = item.id
		if sim.decor.unlocked(id) and not sim.needs_fixture(id) and not sim.pending.has(id):
			sim.selected_product = id
			sim._place_order(id, 0)
			if sim.pending.has(id): ordered.append(id)
	print("발주: ", ordered)
	await wait(40, tag + " 발주 후")
	quit()
