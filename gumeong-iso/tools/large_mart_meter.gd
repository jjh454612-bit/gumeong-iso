extends "res://tools/balance_meter.gd"

# 월별 수입만 기록한다. 대회 참가비는 신청 시점에 별도로 잰다.
var income := {}

func add_income(source: String, amount: int) -> void:
	if amount == 0: return
	if not income.has(month): income[month] = {}
	var row: Dictionary = income[month]
	row[source] = row.get(source, 0) + amount

func _restore_slots(stock: Dictionary) -> void:
	super(stock)
	# 기본 가구는 첫 상품만 지정되므로 시작 배치에서 두 번째 가구의 용도를 지정한다.
	for pair in [["warmer", "warm_coffee"], ["freezer_icecream", "frozen"]]:
		var rows := furniture.filter(func(f): return f.kind == pair[0])
		if rows.size() == 2: _set_section(rows[1], 0, pair[1])
	for it in ITEMS:
		_put_stock(it.id, 6 if it.id == "umbrella" else 10)

func _satisfied_purchase(cu: Dictionary) -> void:
	var before := decor.gems
	var count := members.size()
	super(cu)
	# 한 결제에서 팁과 단골 달성 보상이 함께 나올 수 있다.
	var reward: int = MILESTONES.get(members.size(), 0) if members.size() > count else 0
	add_income("단골 보상", reward)
	add_income("만족 구매 팁", decor.gems - before - reward)

func _update_customer(cu: Dictionary, dt: float) -> bool:
	var state: String = cu.state
	if state not in ["rest", "to_seat", "use"]: return super(cu, dt)
	var before := decor.gems
	var source := "매장 설비" if state == "use" else ("평상" if cu.seat >= 2 else "파라솔")
	var alive := super(cu, dt)
	add_income(source, decor.gems - before)
	return alive

func _tick_calendar(dt: float) -> void:
	var previous := month
	var before := decor.gems
	var settling: bool = month == 12 and contest.data.get("phase") in ["mail","registered"]
	super(dt)
	# 3월분은 2월 마감 직후 새 달 장부에, 대회 상금은 12월 결과 창에서 지급된다.
	if previous == 2 and month == 3:
		add_income("3월 지급", decor.gems - before)
	elif settling and contest.data.get("phase") == "result":
		add_income("대회 상금", decor.gems - before)
