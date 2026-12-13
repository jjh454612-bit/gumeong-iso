extends SceneTree
# 메뉴 버튼 실제 크기 확인
func _initialize():
	run.call_deferred()
func run():
	var g = load("res://main.tscn").instantiate(); root.add_child(g)
	await create_timer(0.5).timeout
	for b in g.drop.get_child(0).get_children():
		if b is Button: print(b.text, " ", b.size, " 최소=", b.get_combined_minimum_size())
	quit()
