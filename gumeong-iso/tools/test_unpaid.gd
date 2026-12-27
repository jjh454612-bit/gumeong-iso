extends "res://tools/test_press_all.gd"
# 사려던 가구를 두고 다른 가구에서 ✓를 눌러도 말없이 결제되지 않는지, 위층에서 이동 시설을 사고 누를 때 까닭이 뜨는지 (에이전트가 찾은 것, 2026-12-27)
func ftap(at: Vector3):
	var p: Vector2 = shop.layout.cam.unproject_position(at)
	for down in [true,false]:
		var e := InputEventScreenTouch.new(); e.index = 0; e.pressed = down; e.position = p
		root.push_input(e,true); await frames(2)
func run():
	root.size = Vector2i(1560,720)
	stage = "중형마트"
	await fresh()
	for k in sim.CORNERS: d.owned[k] = true
	var kind: String = sim.CORNERS.keys()[0]
	var money: int = sim.money
	var layout = shop.layout
	sim._set_mode("edit"); assert(layout.add_fixture(kind)); await frames(20)
	print("단추 자리 ",layout.panel.get_global_rect()," 누를 자리 ",layout.cam.unproject_position(shelf().model.global_position+Vector3.UP)," 화면 ",root.get_visible_rect())
	await ftap(shelf().model.global_position+Vector3.UP)
	assert(layout.selected.kind == "shelf")
	layout.confirm()
	assert(sim.edit_mode and sim.money == money and layout.selected.kind == kind and "확인" in sim.notice.said)
	layout.confirm()
	assert(not sim.edit_mode and sim.installed(kind) and sim.money == money-sim.cost_of(kind))
	# 나가기는 사지 않는다
	money = sim.money
	sim._set_mode("edit"); assert(layout.add_fixture("shelf"))
	var many: int = sim.furniture.size()
	layout.cancel()
	assert(sim.money == money and sim.furniture.size() == many-1)
	stage = "대형마트"
	await fresh()
	layout = shop.layout
	shop.floor_switch.go(2); await frames(6)
	d.open_build_tab(0); await frames(3)
	d.build("elevator")
	assert(sim.edit_mode and sim.current_floor == 1 and layout.selected.kind == "elevator")
	layout.confirm()
	var lift: Dictionary = sim.furniture.back()
	assert(lift.kind == "elevator")
	shop.floor_switch.go(2); await frames(6)
	sim._set_mode("edit"); await frames(3)
	var at: Vector3 = lift.model.global_position
	at.y = shop.floor_height()+1.0
	await ftap(at)
	assert(sim.notice.said == "1층에서 옮길 수 있어요")
	print("UNPAID OK")
	quit()
