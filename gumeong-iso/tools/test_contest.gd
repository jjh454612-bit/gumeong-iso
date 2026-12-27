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

func advance():
	sim.day_t = sim.DAY_LEN-.01
	sim._tick_calendar(.02)

# 우편차가 다녀갈 때까지
func post(seconds: float):
	for i in int(seconds/0.05): shop.post._process(0.05)

func run():
	restore()
	sim.money = 28300
	sim.month = 4
	c.sale(sim,sim._item("candy"))
	assert(c.base("i:candy")==0)   # 1~4월은 세지 않음
	advance()
	assert(sim.month==5)
	for m in 3:   # 5~7월: 평소 기록
		for i in 20: c.sale(sim,sim._item("candy"))
		for i in 6: c.checkout(sim,{"animal":"gcat","checkout_time":3.0},true)
		advance()
	assert(sim.month==8 and c.data.months==3 and c.base("i:candy")==60 and c.base("s:고양이")==18 and c.base("peak")==6)
	# 8월: 갈매기가 신청서를 넣고 감 → 우편함을 누르면 열림
	assert(not c.window.visible and c.data.phase=="apply" and shop.post.stage=="coming")
	var original = c.data.duplicate(true)
	restore()
	assert(not paused and c.data==original and shop.post.has_mail())
	c.window.show_form()
	assert(paused and c.window.buttons.keys()==["매출","물건","손님"] and c.window.submit.disabled)
	c.window.buttons["매출"].button_pressed = true
	c.window.buttons["물건"].button_pressed = true
	assert(c.window.selected=="물건" and not c.window.buttons["매출"].button_pressed and not c.window.submit.disabled)
	sim.money = 4999
	assert(not c.enter(sim,"물건"))
	sim.money = 28300
	assert(not c.enter(sim,"없는 부문"))
	c.window.submit.pressed.emit()
	assert(not paused and sim.money==23300 and c.data.phase=="waiting" and not c.data.has("event"))
	assert(not c.enter(sim,"손님"))
	# 껐다 켜도 발표를 기다림
	assert(sim.decor.save())
	restore()
	assert(c.data.phase=="waiting" and not shop.post.has_mail())
	post(c.NOTICE+0.2)
	assert(c.data.phase=="mail" and c.data.event=="i:candy" and shop.post.stage=="coming" and not shop.post.has_mail())
	post(12.0)
	assert(shop.post.has_mail())
	c.window.show_form()
	assert(paused)
	c.window.close()
	assert(not paused and c.data.phase=="registered" and not shop.post.has_mail())
	# 8월에 판 것은 평소 기록, 9월부터가 대회 기록
	c.sale(sim,sim._item("candy"))
	assert(c.score()==0 and c.base("i:candy")==61)
	advance()
	c.sale(sim,sim._item("candy"))
	assert(sim.month==9 and c.score()==1 and c.data.months==4)
	assert(sim.decor.save())
	restore()
	assert(c.score()==1 and c.data.phase=="registered")
	for i in 3: advance()
	assert(sim.month==12)
	# 상대: 9곳, 잘한 순서, 다시 만들어도 같음. 평소대로면 가운데, 1.7배면 1등
	assert(c.rivals().size()==9 and c.rivals()==c.rivals())
	var usual: float = c.usual()
	assert(is_equal_approx(usual,61.0))
	c.data.now["i:candy"] = roundi(usual)
	assert(c.rank_of()>=5 and c.rank_of()<=8)
	c.data.now["i:candy"] = roundi(usual*1.7)
	assert(c.rank_of()==1)
	var money: int = sim.money
	advance()
	assert(paused and sim.month==12 and c.data.phase=="result" and c.data.rank==1 and sim.money==money+15000)
	restore()
	assert(paused and c.window.visible and c.data.phase=="result" and sim.money==money+15000)
	c.settle(sim)
	assert(sim.money==money+15000)
	c.window.close()
	advance()
	assert(sim.month==1 and sim.year==1 and not paused and c.data.phase=="" and c.base("i:candy")==0)

	# 가게 단계마다 참가 가게 수·참가비·상금, 결과 줄
	for s in 5:
		c.data.stage = s
		c.data.event = "i:candy"
		c.data.erase("rank")
		c.data.erase("score")
		assert(c.shops()==[10,60,90,200,1000][s] and c.rivals().size()==c.shops()-1)
		assert(c.prize(1)==c.fee()*3 and c.prize(3)==c.fee() and c.prize(4)==0)
		for mine in [0,20,33,1000]:
			c.data.recent = {}
			c.data.base = {"i:candy":32}
			c.data.months = 4
			c.data.now = {"i:candy":mine}
			for seeds in 20:
				c.data.seed = seeds*7919
				var rows: Array = c.rows()
				assert(rows.size()==5 and rows.filter(func(r): return r[3]).size()==1)
				var names := {}
				for i in 5:
					names[rows[i][1]] = true
					if i: assert(rows[i][0]>rows[i-1][0] and rows[i][2]<=rows[i-1][2])
				assert(names.size()==5)
	# 모든 종목에 이름이 있고, 물건은 그림도 있고, 이름이 겹치지 않음
	var titles := {}
	var keys: Array = c.COMMON.keys()
	for id in c.GROUPS: keys.append("g:"+id)
	for id in c.CORNERS: keys.append("c:"+id)
	for id in c.SPECIES.values(): if not keys.has("s:"+id): keys.append("s:"+id)
	for it in sim.ITEMS: keys.append("i:"+it.id)
	for kind in c.Corner.GOODS: for it in c.Corner.GOODS[kind]: keys.append("i:"+it.id)
	for key in keys:
		assert(c.window.picture(key.substr(2)) != null if key.begins_with("i:") else true,key)   # 슬러시·잡지도 그림이 있어야 한다
		assert(c.name_of(key)!="" and not titles.has(c.name_of(key)))
		titles[c.name_of(key)] = true
	for it in sim.ITEMS: assert(c.GROUPS.values().any(func(g): return it.id in g) or it.id=="magazine")
	for id in sim.GUESTS: assert(c.SPECIES.has(c.Looks.model_id(id)))
	print("종목 ",keys.size(),"가지")
	# 비 종목인데 비가 안 왔으면 11월에 내림
	c.data.phase = "registered"
	c.data.event = "rain"
	c.data.now = {}
	sim.month = 11
	sim.weather = "sun"
	c.start_day(sim)
	assert(sim.weather=="rain")
	# 8월 끝에 신청하면 9월 첫머리에 발표, 안 열어도 12월에 결과가 나옴
	c.data.phase = "waiting"
	c.data.division = "손님"
	sim.month = 9
	c.start_day(sim)
	assert(c.data.phase=="mail")
	c.settle(sim)
	assert(c.data.phase=="result")
	c.window.close()
	# 예전 방식으로 참가 중이던 저장: 참가비를 돌려주고 접음
	c.data = {"year":sim.year,"events":["단골"],"major":"단골","entered":"단골","phase":"registered"}
	var gems: int = sim.decor.gems
	c._drop_old(sim)
	assert(sim.decor.gems==gems+3 and c.data.phase=="closed" and not c.data.has("events"))
	print("CONTEST OK")
	quit()
