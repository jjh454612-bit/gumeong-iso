extends SceneTree
# 소리: 모두 있고 쓰이는 이름이 맞는지, 빗소리가 비를 따라가는지, 지나가는 차마다 제 소리가 한 번 나는지 (대표님 2026-12-26)
func _initialize(): run.call_deferred()
func run():
	var audio = root.get_node("ShopAudio")
	audio.started = true
	audio.effects_on = true
	for id in audio.LEVELS: assert(audio.effects[id].stream.get_length() > 0.04,id)
	for file in DirAccess.get_files_at("res://shop3d"):
		if not file.ends_with(".gd"): continue
		var text := FileAccess.get_file_as_string("res://shop3d/"+file)
		for hit in RegEx.create_from_string("ShopAudio\\.play(?:\\.bind)?\\(\"(\\w+)\"").search_all(text): assert(audio.LEVELS.has(hit.get_string(1)),file+" "+hit.get_string(1))
	audio.set_rain(1.0)
	assert(audio.rain.playing and audio.rain.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD)
	var loud: float = audio.rain.volume_linear
	audio.place = "home"; audio.set_rain(1.0)
	assert(is_equal_approx(audio.rain.volume_linear,loud/2))
	audio.place = "shop"; audio.set_rain(0.0)
	assert(not audio.rain.playing)
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var p := "res://.godot/sound_%d_" % Time.get_ticks_usec()
	shop.sim.layout_path = p+"l.cfg"; shop.sim.decor_path = p+"d.cfg"
	root.add_child(shop)
	for i in 5: await process_frame
	shop.sim.weather = "rain"
	for i in 60: await process_frame
	assert(audio.rain.playing)
	shop.sim.weather = "sun"
	for i in 60: await process_frame
	assert(not audio.rain.playing)
	var t = shop.get_node("Traffic")
	t.others()
	shop.sim.investor.set_process(false); shop.sim.merchant.set_process(false)
	for kind in ["car_coupe","street_schoolbus","street_taxi"]:
		for id in ["car_pass","heavy_pass","sport_pass"]: audio.effects[id].stop()
		if t.car: t.car.hide()
		t.kinds = [kind]; t.clock = 0.0
		var heard := ""
		for i in 32*12:
			await process_frame
			for id in ["car_pass","heavy_pass","sport_pass"]: if audio.effects[id].playing: heard = id
			if heard: break
		assert(heard == t.SOUND.get(kind,"car_pass"),kind+" "+heard)
	print("SOUND OK")
	quit()
