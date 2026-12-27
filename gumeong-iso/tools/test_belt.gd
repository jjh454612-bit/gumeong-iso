extends SceneTree
# 레일 계산대: 두 칸을 차지하고 네 방향 모두 놓이며, 손님이 계산하고 직원은 가운데에 선다. 창으로 띄우면 찍는다
var shop; var sim
func _initialize(): run.call_deferred()
func run():
	var windowed := DisplayServer.get_name() != "headless"
	shop = load("res://shop3d/shop.tscn").instantiate(); sim = shop.sim
	var p := "res://.godot/belt_%d_" % Time.get_ticks_usec()
	sim.layout_path = p+"l.cfg"; sim.decor_path = p+"d.cfg"
	var cfg := ConfigFile.new()
	for key in ["expanded","mart"]: cfg.set_value("merchant",key,true)
	cfg.set_value("wallet","money",5000000); cfg.save(sim.decor_path)
	root.add_child(shop)
	for i in 6: await process_frame
	sim.goals.daily.popped = true
	sim.weather = "sunny"
	for f in sim.furniture: if f.has("model"): f.model.queue_free()
	sim.furniture.clear()
	var belt: Dictionary = sim.make_fixture(sim.BELT); sim.furniture.append(belt)
	belt.cell = Vector2i(3,2)
	assert(sim.is_counter(belt) and is_same(sim._counter(),belt))
	for turn in 4:
		belt.turn = turn
		assert(sim.validate()=="")
		assert(sim._fcells(belt).size()==2 and (belt.cell-sim.belt_cell(belt)).length()==1)
		for c in sim._fcells(belt)+[belt.cell-sim._ffront(belt),sim.belt_cell(belt)-sim._ffront(belt)]: assert(sim.grids[1].is_point_solid(c))
		# 모델 좌표 +X 는 계산하는 칸, -X 는 벨트 칸
		var at: Vector3 = shop.furniture_position(sim.BELT,belt.cell,turn)
		var basis := Basis(Vector3.UP,shop.fixture_yaw(sim.BELT,turn))
		assert((at+basis*Vector3(shop.CELL/2,0,0)).distance_to(shop.cell_position(belt.cell))<0.01)
		assert((at+basis*Vector3(-shop.CELL/2,0,0)).distance_to(shop.cell_position(sim.belt_cell(belt)))<0.01)
		assert((basis*Vector3.BACK).distance_to(Vector3(sim._ffront(belt).x,0,sim._ffront(belt).y))<0.01)
	# 뒤쪽 두 칸은 비워야 한다
	belt.turn = 0
	var shelf: Dictionary = sim.make_fixture("shelf"); sim.furniture.append(shelf)
	shelf.turn = 0; shelf.cell = sim.belt_cell(belt)-sim._ffront(belt)
	assert(sim.validate()=="계산대 뒤에 일할 자리가 필요해요")
	shelf.cell = Vector2i(6,1)
	assert(sim.validate()=="")
	for f in sim.furniture: shop.build_fixture(f)
	sim.counter_cell = belt.cell
	sim._rebuild_nav()
	for f in sim.furniture: f.model.queue_free()
	assert(sim.save_layout() and sim.restore_layout())   # 저장했다 다시 불러도 그대로
	belt = sim._counter(); shelf = sim.furniture[1]
	assert(belt.kind==sim.BELT and belt.cell==Vector2i(3,2))
	for f in sim.furniture: if not f.has("model"): shop.build_fixture(f)
	for f in sim.furniture: f.model.show()
	await change()
	belt = sim._counter(); shelf = sim.furniture[1]
	sim.set_process(false); shop.set_process(windowed)
	var pays := 0
	var last := {}
	var shot := false
	for i in 32*60:
		shelf.slots.fill("candy")
		sim._process(1.0/32)
		if not windowed: shop._process(1.0/32)
		if sim.day_t>150: sim.day_t = 20
		for cu in sim.customers:
			if last.get(cu.node)=="pay" and cu.state!="pay": pays += 1
			last[cu.node] = cu.state
			if windowed and not shot and cu.state=="pay" and pays>2:
				shot = true
				for k in 20: await process_frame
				sim.goals.hide()
				for layer in shop.find_children("*","CanvasLayer",true,false): layer.hide()
				shop.set_process(false)
				for v in [["a",Vector3(24,30,34)],["b",Vector3(24,30,-34)]]:
					shop.camera.size = 15; shop.camera.global_position = belt.model.position+v[1]; shop.camera.look_at(belt.model.position+Vector3.UP)
					await process_frame
					await RenderingServer.frame_post_draw
					var im := root.get_texture().get_image(); im.resize(960,540); im.save_png("res://.godot/more/belt_%s.png"%v[0])
				print("BELT OK 사진"); quit(); return
		if windowed and i%4==0: await process_frame
	var clerk: Vector3 = belt.model.transform.affine_inverse()*shop.clerk.position
	print("계산 ",pays," 직원 자리 ",clerk)
	assert(pays>2 and absf(clerk.x)<0.05 and clerk.z<-1.5)
	print("BELT OK")
	quit()

func snap(name: String, wait := 25) -> void:
	if DisplayServer.get_name() == "headless": return
	for i in wait:
		sim.goals.hide()
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/more/beltup_%s.png" % name)

# 신형 포스 계산대 10강 → 레일 (대표님 2026-12-24)
func change() -> void:
	var up = shop.layout.upgrade
	var desk: Dictionary = sim._counter()
	desk.kind = "cvs_counter"; desk.stars = 9; desk.model.queue_free(); shop.build_fixture(desk)
	assert(not sim.belt_allowed(desk) and not sim.make_belt(desk))
	desk.stars = 10
	sim.merchant.mart = false
	assert(sim.belt_ready(desk) and not sim.belt_allowed(desk) and not sim.make_belt(desk))
	up.open(desk); await snap("early"); up.hide()
	sim.merchant.mart = true
	# 양옆이 막히면 그대로 있고 배치 화면이 열린다
	var walls := []
	for x in [-1,1]:
		var f: Dictionary = sim.make_fixture("shelf"); f.cell = desk.cell+Vector2i(x,0); sim.furniture.append(f); shop.build_fixture(f); walls.append(f)
	assert(sim.validate()=="")
	up.open_list(); await snap("list"); up.hide()
	up.open(desk); await snap("ready")
	up._to_belt()
	assert(desk.kind=="cvs_counter" and sim.edit_mode and is_same(shop.layout.belt_wish,desk))
	await snap("edit",8)
	# 취소하면 잊는다
	shop.layout.cancel()
	assert(not sim.edit_mode and desk.kind=="cvs_counter" and shop.layout.belt_wish.is_empty())
	up.open(desk); up._to_belt()
	walls[0].cell = Vector2i(0,5)   # 옆을 비우고 완료
	assert(sim.validate()=="")
	shop.layout.confirm()
	assert(desk.kind==sim.BELT and desk.stars==10 and sim.belt_cell(desk)==desk.cell-Vector2i(1,0))
	assert(sim.installed("cvs_counter") and sim.staff.charm_of(sim.BELT)==22 and not sim.belt_allowed(desk))
	up.open(desk); await snap("done"); up.hide()
	await snap("room")
	# 껐다 켜도 레일 10강
	var cfg := ConfigFile.new(); cfg.load(sim.decor_path)
	var kept: Array = cfg.get_value("stock","upgrades",[])
	assert(kept[0].kind==sim.BELT and kept[0].stars==10)
	# 배치 화면에서 잡았을 때 두 칸 표시
	sim._set_mode("edit"); shop.layout.selected = desk; shop.layout.turn = desk.turn; shop.layout.check(desk.cell); shop.layout.preview()
	assert(shop.layout.error=="" and shop.layout.marker.mesh.size.x>shop.layout.marker.mesh.size.y)
	await snap("pick"); shop.layout.cancel()
	for f in walls: sim.furniture.erase(f); f.model.queue_free()
	sim._rebuild_nav()
