extends SceneTree
# 웅덩이가 매장 바닥과 겹치는지 확인 (대표님 2026-12-19: 확장하면 가게 안에 웅덩이)
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var s = load("res://shop3d/shop.tscn").instantiate()
	root.add_child(s)
	for i in 40: await process_frame
	var sim = s.sim
	var fx = s.weather_fx
	sim.weather = "rain"
	fx.wet = 1.0
	for i in 5: await process_frame
	var r: Rect2 = fx.indoor
	print("매장 범위 x ", snappedf(r.position.x,0.1), "~", snappedf(r.end.x,0.1), " z ", snappedf(r.position.y,0.1), "~", snappedf(r.end.y,0.1))
	var shown := 0; var bad := 0
	for pool in fx.pools:
		if not pool.surface.visible: continue
		shown += 1
		var c: Vector3 = pool.surface.position
		if r.grow(pool.full_size.x).has_point(Vector2(c.x,c.z)): bad += 1
	print("보이는 웅덩이 ", shown, " / ", fx.pools.size(), "  매장과 겹치는 것 ", bad)
	quit()
