extends SceneTree

var prefix := "res://.godot/contest_test_%d_"%Time.get_ticks_usec()
var shop
var sim
var c

func _initialize():
	run.call_deferred()

func restore():
	if shop:
		shop.free()
		paused = false
	shop = load("res://shop3d/shop.tscn").instantiate()
	sim = shop.sim
	sim.layout_path = prefix+"layout.cfg"
	sim.decor_path = prefix+"decor.cfg"
	root.add_child(shop)
	sim.set_process(false)
	c = sim.contest

func capture(id):
	if DisplayServer.get_name() == "headless": return
	await create_timer(.3,true).timeout
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://outputs/contest_"+id+".png")==OK)

func advance():
	sim.day_t = sim.DAY_LEN-.01
	sim._tick_calendar(.02)

func run():
	restore()
	sim.money = 28300
	sim.decor.gems = 7
	sim.month = 7
	seed(42)
	advance()
	# 8월: 신청서는 바로 안 뜨고 갈매기가 우편함에 넣음 → 우편함 누르면 열림
	assert(not c.window.visible and c.data.phase=="apply" and sim.get_parent().post.stage=="coming")
	c.window.show_form()
	assert(paused and c.window.visible and c.data.events.size()==3)
	var original = c.data.duplicate(true)
	restore()
	# 다시 켜도 신청서는 우편함에 남아 있음 (느낌표)
	assert(not paused and c.data == original and sim.get_parent().post.has_mail())
	assert(not c.enter(sim,[c.data.major,c.data.major]))
	sim.decor.gems = 2
	assert(not c.enter(sim,[c.data.major]))
	sim.decor.gems = 7
	# Fixed fixture with both currencies for reproducible screenshots.
	c.data.events = ["동네 순이익","사탕 판매왕","단골"]
	c.data.major = "단골"
	for id in c.data.events: c.data.rivals[id]=c.TARGETS[id].duplicate()
	c.window.show_form()
	for id in c.data.events: c.window.buttons[id].button_pressed = true
	assert(c.window.selected == ["단골"])
	c.window.buttons["사탕 판매왕"].button_pressed = true
	assert(c.window.selected == ["사탕 판매왕"])
	await capture("apply")
	assert(not c.enter(sim,c.data.events))
	c.window.submit.pressed.emit()
	assert(not paused and sim.money==23300 and sim.decor.gems==7)
	assert(not c.enter(sim,["단골"]))
	# 기록은 그해 전체: 신청 전(8월)에 판 사탕도 셈 (대표님)
	var before: int = c.data.stats["사탕 판매왕"]
	c.sale(sim,sim._item("candy"))
	assert(c.data.stats["사탕 판매왕"]==before+1)
	advance()
	c.sale(sim,sim._item("candy"))
	assert(c.data.stats["사탕 판매왕"]==before+2)
	assert(sim.decor.save())
	restore()
	assert(c.data.stats["사탕 판매왕"]==before+2 and not paused)
	for i in 3: advance()
	assert(sim.month==12)
	c.data.stats["사탕 판매왕"] = 45
	advance()
	assert(c.data.scores == {"사탕 판매왕":45})
	assert(paused and sim.month==12 and sim.money==31300 and sim.decor.gems==7)
	await capture("result")
	restore()
	assert(paused and c.data.phase=="result" and sim.money==31300 and sim.decor.gems==7)
	c.settle(sim)
	assert(sim.money==31300 and sim.decor.gems==7)
	c.window.show_form(2)
	c.window.close()
	advance()
	assert(sim.month==1 and sim.year==1 and not paused)
	sim.month=7
	sim.merchant.expanded=true
	advance()
	for id in c.data.events: assert(id in c.STORE)
	c.window.close()
	assert(not paused and sim.money==31300 and sim.decor.gems==7)
	c.draw(sim)
	assert(c.enter(sim,[c.data.major]))
	assert(sim.money==31300 and sim.decor.gems==4)
	advance()
	assert(c.data.entered==c.data.major and c.data.phase=="registered")
	print("CONTEST OK")
	quit()
