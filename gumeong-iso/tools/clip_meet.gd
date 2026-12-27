extends SceneTree
# 계약서에 싸인하고 악수하는 장면 자세 재기 (대표님 2026-12-27)
func _initialize(): run.call_deferred()
func run():
	for id in ["cat","manager_flamingo","manager_gazelle"]:
		var a: Node3D = load("res://shop3d/models/%s.glb"%id).instantiate(); root.add_child(a)
		for n in ["Body","ArmL","ArmR","Left"]:
			var m: MeshInstance3D = a.find_child(n,true,false)
			var b := m.get_aabb()
			print(id," ",n," 자리 ",m.position," 칸 ",b.position.snappedf(.01)," ~ ",b.end.snappedf(.01))
	print("OK"); quit()
