extends SceneTree
# 짧은 영상의 앞(회사 로고)과 뒤(오프닝 제목)를 찍는다: promo/clips/앞, promo/clips/뒤
func _initialize(): run.call_deferred()
func grab(dir: String, i: int):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("res://promo/clips/%s/%04d.jpg" % [dir,i],.97)
func run():
	AudioServer.set_bus_mute(0,true)
	for n in ["앞","뒤"]: DirAccess.make_dir_recursive_absolute("res://promo/clips/"+n)
	var s = load("res://shop3d/splash.tscn").instantiate(); root.add_child(s); s.set_process(false)
	await process_frame
	for i in 54: s.elapsed = minf(1.55,i/29.0); s._animate(); await process_frame; s._animate(); await grab("앞",i)
	s.free()
	var o = load("res://shop3d/opening.tscn").instantiate(); root.add_child(o); o.set_process(false)
	for i in 120: o._process(1.0/30); o.prompt.hide(); await process_frame; o.prompt.hide(); await grab("뒤",i)
	print("OK 앞뒤"); quit()
