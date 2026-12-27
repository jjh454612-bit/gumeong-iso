extends SceneTree
# 에이전트가 게임을 직접 해 보는 다리 (대표님 2026-12-26 "에이전트들한테 해보라고 못하나").
# 처음 켠 사람과 똑같이 첫 화면부터 시작한다. 명령이 올 때만 시간이 흐르고, 끝날 때마다 화면을 찍어 둔다.
# 저장은 tools/agent_play.sh 가 따로 잡아 준 폴더로 간다.
var dir := ""
var last := -1
func _initialize() -> void:
	dir = OS.get_cmdline_user_args()[0]
	if not OS.get_user_data_dir().contains("agent"):   # 대표님 저장을 건드리면 안 된다
		print("저장 폴더가 대표님 것이라 멈춤"); quit(3); return
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	run.call_deferred()
func ticks(sec: float, speed := 1.0) -> void:
	Engine.time_scale = speed
	var left := sec
	while left > 0.0:
		await process_frame
		left -= minf(root.get_process_delta_time(),0.2*speed)
	Engine.time_scale = 0.0
func mouse(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = at; e.global_position = at
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	Input.parse_input_event(e)
func move(at: Vector2, by: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at; e.global_position = at; e.relative = by; e.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(e)
func run() -> void:
	await ticks(3.0)
	await shot(0,"시작")
	while true:
		await process_frame
		var text := FileAccess.get_file_as_string(dir+"/cmd.txt") if FileAccess.file_exists(dir+"/cmd.txt") else ""
		var part := text.strip_edges().split(" ",false)
		if part.size() < 2 or not text.ends_with("\n") or int(part[0]) == last: 
			OS.delay_msec(60)
			continue
		last = int(part[0])
		var v := Array(part.slice(2)).map(func(x): return float(x))
		var note := "됨"
		match part[1]:
			"누르기":
				mouse(Vector2(v[0],v[1]),true); await ticks(0.12); mouse(Vector2(v[0],v[1]),false); await ticks(1.2)
			"끌기":
				var a := Vector2(v[0],v[1]); var b := Vector2(v[2],v[3])
				mouse(a,true); await ticks(0.08)
				for i in 12:
					move(a.lerp(b,(i+1)/12.0),(b-a)/12.0); await ticks(0.03)
				await ticks(0.15); mouse(b,false); await ticks(1.0)
			"기다리기": await ticks(clampf(v[0],0.2,120.0),4.0)
			"끝":
				await shot(last,"끝남"); print("OK 끝"); quit(); return
			_: note = "모르는 말"
		await shot(last,note)
## 큰 가게 구경(MORE="cheat three"): 확인용 단추를 숨기고 돈을 그럴듯하게
func tidy() -> void:
	var b := root.find_child("TestStage",true,false)
	if b == null or not b.visible: return
	b.hide()
	var sim = b.get_parent().get_parent().sim
	sim.money = 4820000
	sim.decor.gems = 640
	sim.decor._refresh_gem_label()
	sim._refresh_money_label()
	await process_frame
	await process_frame
func shot(n: int, note: String) -> void:
	await tidy()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir+"/shot.png")
	var f := FileAccess.open(dir+"/done.txt",FileAccess.WRITE)
	f.store_string("%d %s\n" % [n,note])
