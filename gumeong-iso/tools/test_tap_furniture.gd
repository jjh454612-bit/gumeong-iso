extends "res://tools/test_press_all.gd"
# 가구 종류마다 하나씩 놓고, 배치 화면에서 직접 눌러 집히는지 (2026-12-27)
var missed := []
func ftap(f: Dictionary):
	var p: Vector2 = shop.layout.cam.unproject_position(f.model.global_position+Vector3.UP*0.5)
	for down in [true,false]:
		var e := InputEventScreenTouch.new(); e.index = 0; e.pressed = down; e.position = p
		root.push_input(e,true); await frames(2)
func run():
	root.size = Vector2i(1560,720)
	stage = "대형마트"
	await fresh()
	sim.regular_talk.set_process(false)   # 장사꾼 전화가 끼어들지 않게
	var kinds: Array = d.CATALOG.map(func(c): return c[0]) if "CATALOG" in d else d.buttons.keys()
	if not "CATALOG" in d:
		kinds = []
		for tab in 8:
			d.open_build_tab(tab); await frames(2)
			for k in d.buttons: if k not in kinds: kinds.append(k)
		d.modal.hide()
	for k in sim.LIFTS.keys()+sim.CORNERS.keys():
		d.owned[k] = true
		if k not in kinds: kinds.append(k)
	kinds = kinds.filter(func(k): return sim.equipment(k))
	var count := 0
	for k in kinds:
		sim._set_mode("edit"); await frames(2)
		var before: int = sim.furniture.size()
		if not shop.layout.add_fixture(k): print("못 놓음 ",k," ",sim.notice.said); sim._set_mode(""); continue
		await frames(12)
		shop.layout.reset_selection()
		var f: Dictionary = sim.furniture[before]
		await ftap(f)
		var got = shop.layout.selected
		if got == null or not is_same(got,f): print("안 집힘 ",k," → ",got.kind if got else "없음"); missed.append(k)
		else: count += 1
		shop.layout.cancel(); await frames(2)
	print("집힘 %d / %d" % [count,kinds.size()])
	assert(missed.is_empty() and count == kinds.size() and count > 25)
	print("TAP OK")
	quit()
