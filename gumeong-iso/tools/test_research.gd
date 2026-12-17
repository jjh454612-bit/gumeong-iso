extends SceneTree
# 연구: 실제 1분, 동시에 3개까지
func _initialize():
	run.call_deferred()
func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var tag := str(Time.get_ticks_usec())
	shop.sim.layout_path = "res://.godot/rs_%s_layout.cfg" % tag
	shop.sim.decor_path = "res://.godot/rs_%s_decor.cfg" % tag
	root.add_child(shop)
	await create_timer(0.5).timeout
	var d = shop.sim.decor
	d.gems = 100
	d.open_research(2)
	var ids := ["Doormat","Mailbox","Flowerpot","SandwichBoard"]
	for id in ids: d.buttons[id].pressed.emit()
	assert(d.labs.size()==3 and not d.unlocked("Doormat") and not d._running("SandwichBoard").size())
	Engine.time_scale = 2.0
	d.tick_research(60.0)   # 배속 2배에서 게임 60초 = 실제 30초 → 아직
	assert(d.labs.size()==3)
	d.tick_research(62.0)
	Engine.time_scale = 1.0
	assert(d.labs.is_empty() and d.unlocked("Doormat") and d.unlocked("Mailbox") and d.unlocked("Flowerpot"))
	print("RESEARCH OK")
	quit()
