extends "res://shop3d/simulation.gd"
# sim_balance.gd의 월별 계측용. 게임 난수, 거래 함수, 배송과 시간 경과는 원본 사용.
var run_seed: int
var visits := 0
var payments := 0
var satisfied := 0
var first20 := 0
var receipts := 0
var orders := 0
var premium := 0
var sold := {}
var wages := 0
var prize := 0

func _process(dt: float) -> void:
	# shop._process의 손님 모델·카메라는 생략해도, 배송원이 기다리는 문과
	# 점주·설비 위치는 같은 순서로 갱신해야 한다. full 인자로 대조 가능.
	var shop = get_parent()
	if not shop.is_processing():
		if not shop.delivery.stocker.owner_away():
			shop.clerk.position = shop.cell_position(_owner_cell())
		for f in furniture:
			f.model.position = shop.furniture_position(f.kind,f.cell,f.turn)
			if not f.has("doors"): continue
			var opening: bool = f.get("restocking",false)
			for cu in customers:
				if is_same(cu.shelf,f) and (cu.state=="pick" or cu.get("taking",0.0)>0): opening=true
			f.openness = move_toward(f.openness,1.0 if opening else 0.0,dt*2.25)
	super(dt)

func _pick_weather() -> void:
	# main._ready()의 randomize 이후 첫 날씨와 선호 물품 추첨부터 재현.
	if decor == null: seed(run_seed)
	super()

func _update_customer(cu: Dictionary, dt: float) -> bool:
	var previous: String = cu.state
	var alive := super(cu, dt)
	if previous == "pass" and cu.state == "enter": visits += 1
	if previous == "pay" and cu.state != previous: payments += 1
	return alive

func _satisfied_purchase(cu: Dictionary) -> void:
	satisfied += 1
	if GUESTS.find(cu.animal) < 20: first20 += 1
	super(cu)

func _complete_sale(it: Dictionary, cell: Vector2) -> void:
	var before := money
	super(it, cell)
	receipts += money - before
	premium += money - before - it.price
	sold[it.id] = sold.get(it.id, 0) + 1

func _auto_refill() -> void:
	var before := money
	super()
	orders += before - money

func _receive(id: String) -> void:
	var before := money
	super(id)
	orders += before - money # 미진열 환불 차감

func _place_order(id: String, option: int) -> void:
	var before := money
	super(id, option)
	orders += before - money

func _tick_calendar(dt: float) -> void:
	var old_month := month
	var before := money
	var settlement: bool = month == 12 and day_t + dt >= DAY_LEN and contest.data.get("phase") in ["mail","registered"]
	super(dt)
	if month != old_month: wages += staff.payroll()
	if settlement: prize += money - before

func reset_month() -> void:
	visits = 0
	payments = 0
	satisfied = 0
	first20 = 0
	receipts = 0
	orders = 0
	premium = 0
	sold.clear()
	wages = 0
	prize = 0

# 재로드 없는 일회성 측정이라 매 낱개마다 디스크에 백업할 필요가 없다.
func _save_stock() -> void:
	pass
