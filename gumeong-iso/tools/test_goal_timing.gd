extends "res://tools/test_press_all.gd"
# 공사와 연구 도전과제는 시작할 때가 아니라 끝났을 때 달성된다. 끝났다는 알림이 먼저, 달성 알림이 그다음 (대표님 2026-12-27)
func goal(id: String) -> Array:
	for list in sim.goals.LIST: for q in list: if q[0] == id: return q
	return []
func done(id: String) -> bool: return sim.goals.ready_to_claim(goal(id))
func told_order(work: String, reward: String):
	var lines: Array = sim.notice.waiting.map(func(e): return e[0])
	var a: int = lines.find_custom(func(t): return work in t)
	var b: int = lines.find_custom(func(t): return reward in t)
	print("OK 알림 ",lines)
	assert(a >= 0 and b > a)
func ready_notice():
	sim.goals.refresh_alert()
	sim.notice.waiting.clear()
	if not sim.notice.showing: sim.notice.tell("먼저 뜬 알림",func(_c,_a): pass)   # 다른 알림이 떠 있는 사이 끝난 경우
func run():
	stage = "구멍가게"
	await fresh()
	# 연구
	var lab := goal("lab1")
	var had: int = sim.goals.progress(lab)
	ready_notice()
	d.labs.append({"id":"pen","left":3.0,"total":3.0})
	d.tick_research(1.0); sim.goals.refresh_alert()
	assert(sim.goals.progress(lab) == had)
	sim.goals.told.erase("lab1")
	d.tick_research(5.0); sim.goals.refresh_alert()
	assert(sim.goals.progress(lab) == had+1 and done("lab1"))
	told_order("연구가 완료","물품 하나 연구하기")
	# 가게 넓히는 공사와 층 공사
	for job in [["편의점","mart",false],["중형마트","big",false],["대형마트","floor3",true]]:
		stage = job[0]
		await fresh()
		var m = sim.merchant
		if job[2]: m.start_floor()
		else: m.start()
		assert(m.remaining > 0 and not done(job[1]))
		ready_notice()
		m.remaining = 0.5
		m.tick(0.2); sim.goals.refresh_alert()
		assert(not done(job[1]) and not sim.goals.told.has(job[1]))
		m.tick(1.0); sim.goals.refresh_alert()
		assert(done(job[1]))
		told_order("공사가 완료",goal(job[1])[1])
	# 백화점 층
	var books = town.books
	books.data.floors = 1; books.data.raising = 2; books.data.left = 10.0
	assert(not done("dept2"))
	books.data.floors = 2
	assert(done("dept2"))
	print("도전과제 때 OK")
	quit()
