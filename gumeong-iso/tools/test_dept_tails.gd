extends SceneTree
# 백화점 직원의 꼬리·귀·팔이 매장 칸(유리벽, 건물 벽)을 뚫고 나가지 않는지 실제 모양으로 검사한다
const Show := preload("res://tools/dept_show.gd")
const EDGE := 4.57       # 유리벽 안쪽 면
const SWAY := 0.04       # 꼬리가 흔들리는 만큼
func _initialize(): run.call_deferred()
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var tag := str(int(Time.get_unix_time_from_system()))
	shop.sim.layout_path = "res://.godot/tails_%s_layout.cfg" % tag
	shop.sim.decor_path = "res://.godot/tails_%s_decor.cfg" % tag
	root.add_child(shop)
	var bad := 0
	var all := []
	for floor_ in Show.FLOORS: all += floor_[0]+floor_[1]
	for info in all:
		if info.is_empty(): continue
		var place: Node3D = load("res://shop3d/models/shops/%s.glb" % info[0]).instantiate()
		root.add_child(place)
		var spot: Node3D = place.find_child("Staff",true,false)
		var who = shop.model(info[3],root)
		who.scale = Vector3.ONE*preload("res://shop3d/guest_variants.gd").size_for(info[3])
		who.rotation.y = atan2(spot.global_basis.x.x,spot.global_basis.x.z)
		who.position = spot.global_position
		var far := 0.0
		for m in who.find_children("*","MeshInstance3D",true,false):
			for s in m.mesh.get_surface_count():
				for v in m.mesh.surface_get_arrays(s)[0]:
					var p: Vector3 = m.global_transform*v
					far = maxf(far,maxf(maxf(-p.x,p.x-21.6/7.0),absf(p.z)))   # 매장은 앞(+x)으로 한 칸 더 길다
		var ok := far+SWAY <= EDGE
		if not ok: bad += 1
		print("%s %s(%s) 끝 %.2f / %.2f" % ["통과" if ok else "벽을 뚫음",info[1],info[3],far+SWAY,EDGE])
		who.free()
		place.free()
	print("PASS dept tails" if bad == 0 else "FAIL dept tails %d" % bad)
	quit(bad)
