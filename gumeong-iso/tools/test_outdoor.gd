extends SceneTree
# 바깥 물건 자유 배치와 다이아 우편함 (대표님 2026-12-26)
var shop; var sim; var o
var up := Vector3.ZERO
func _initialize(): run.call_deferred()
func enter(p: String):
	if shop: shop.free()
	shop = load("res://shop3d/shop.tscn").instantiate(); sim = shop.sim
	sim.layout_path = p+"l.cfg"; sim.decor_path = p+"d.cfg"
	root.add_child(shop); await process_frame
	o = sim.decor.outdoor
	sim.goals.daily.popped = true; sim.daily_window.hide()
func touch(at: Vector2, down: bool):
	var e := InputEventScreenTouch.new(); e.position = at; e.pressed = down
	if down: shop.layout.start(e)
	else: shop.layout._input(e)
func drag(from: Vector3, to: Vector3):
	var cam: Camera3D = shop.camera
	touch(cam.unproject_position(from+up),true)
	var e := InputEventScreenDrag.new(); e.position = cam.unproject_position(to+up); e.relative = e.position-cam.unproject_position(from+up)
	shop.layout._input(e); touch(e.position,false)
func ground(id: String) -> Vector3:   # 물건 몸통 위쪽을 잡는다
	up = Vector3.UP*o.PROPS[id][1]*0.8
	return Vector3(o.at(id).x,0,o.at(id).y)
func run():
	for stage in [0,1,2]:
		seed(3)
		var p := "res://.godot/outd_%d_%d_" % [Time.get_ticks_usec(),stage]
		var cfg := ConfigFile.new(); cfg.set_value("wallet","money",9000)
		for k in ["expanded","mart"].slice(0,stage): cfg.set_value("merchant",k,true)
		cfg.save(p+"d.cfg")
		await enter(p)
		# 우편함: 사기 전엔 예전 것 하나, 세우면 빨간 것 하나만
		var was: Vector3 = shop.post.mailbox.global_position
		assert(not shop.post.fancy and not shop.get_node("Yard/Mailbox").visible)
		for id in sim.decor.ITEMS.slice(0,6).map(func(i): return i[0]): sim.decor.owned[id] = true; sim.decor.built[id] = true
		sim.decor.refresh()
		assert(shop.post.fancy and not shop.get_node("Yard/Mailbox").visible and shop.post.mailbox.visible and shop.post.mailbox.global_position.is_equal_approx(was))
		assert(shop.post.find_children("*Mailbox*","MeshInstance3D",true,false).size() <= 1)
		await process_frame
		# 끌어 옮기기
		sim._set_mode("edit")
		await process_frame
		var goal := Vector3(o.side()+3.6,0,-1.0)
		for id in ["ParasolSet","Platform"]: assert(o.shown(id))
		drag(ground("ParasolSet"),goal+Vector3(4.5,0,0))
		assert(o.spots.has("ParasolSet") and o.trouble("ParasolSet",o.at("ParasolSet")).is_empty())
		var chair: Vector2 = o.at("ParasolSet")
		drag(ground("SandwichBoard"),Vector3(-7.0,0,11.87))
		assert(absf(o.at("SandwichBoard").x+7.0) < 0.2 or o.trouble("SandwichBoard",Vector2(-7,11.87)) != "")
		# 문 앞, 겹치는 자리는 안 놓이고 돌아온다
		var sign_at: Vector2 = o.at("SandwichBoard")
		drag(ground("SandwichBoard"),Vector3(sim.door_x(),0,11.87))
		assert(o.at("SandwichBoard").distance_to(sign_at) < 0.01)
		drag(ground("Flowerpot"),Vector3(chair.x,0,chair.y))
		assert(o.at("Flowerpot").distance_to(chair) > 3)
		# 멀리 끌어도 둘레 안에 머문다
		shop.layout.reset_selection()
		drag(ground("Streetlamp_001"),Vector3(o.side()+14,0,o.rear()-4))
		assert(o.at("Streetlamp_001").x <= o.side()+o.WIDE and o.at("Streetlamp_001").y >= o.rear()-o.DEEP)
		shop.layout.reset_selection()
		var mail: float = o.at("Mailbox").x
		drag(ground("Mailbox"),Vector3(mail+1.8,0,2.0))
		if o.at("Mailbox").x <= mail+1: print("우편함 ",mail," → ",o.at("Mailbox")," 고른 것 ",shop.layout.prop," ",range(1,6).map(func(d): return o.trouble("Mailbox",Vector2(mail+d,10.85+shop.yard_z))))
		assert(o.at("Mailbox").x > mail+1 and absf(o.at("Mailbox").y-(10.85+shop.yard_z)) < 0.01)
		var places := {}
		for id in o.PROPS: places[id] = o.at(id)
		shop.layout.confirm()
		assert(not sim.edit_mode)
		# 옮긴 의자와 평상에 손님이 가서 앉고, 다시 나온다
		var sat := {}
		for i in 4:
			var cu := {"state":"exit","end":-10.0 if i%2 else 14.0,"pos":Vector2(3,7),"cell":Vector2i(3,7),"path":[],"animal":"cat","item":null,"side_route":false,"node":shop}
			sim.decor._reserve_moved(cu,i)
			if cu.has("seat"):
				sat[i] = true
				for v in cu.path.slice(1): assert(not o._blocked((Vector2(v)-Vector2(3,3))*shop.CELL),"길이 물건을 지나감 %d %s" % [i,v])
		print("단계 ",stage," 앉을 수 있는 자리 ",sat.keys())
		assert(sat.has(0) and sat.has(1) and sat.has(2) and sat.has(3))
		# 다시 켜도 그대로
		await enter(p)
		for id in places: assert(places[id].distance_to(o.at(id)) < 0.02,"%s %s %s" % [id,places[id],o.at(id)])
		assert(shop.post.fancy)
		# 취소하면 처음 자리로
		sim._set_mode("edit"); await process_frame
		drag(ground("ParasolSet"),ground("ParasolSet")+Vector3(-1.5,0,-2.0))
		shop.layout.cancel()
		assert(places.ParasolSet.distance_to(o.at("ParasolSet")) < 0.02)
		# 넓어져도 가게에 안 묻힌다
		if stage < 2:
			sim.merchant.expanded = true; sim.merchant.mart = stage==1
			sim.merchant.apply_size(sim); sim.merchant.resize(stage+1); shop.move_right_yard(sim.merchant.extra(stage+1).x)
			for id in ["ParasolSet","Platform","Mailbox"]: assert(o.at(id).x-o.PROPS[id][0].x > 10.8+shop.extension_x,id)
	print("OUTDOOR OK")
	quit()
