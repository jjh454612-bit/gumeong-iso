extends RefCounted

const LOCAL := ["동네 순이익","발주","단골","사탕 판매왕","무품절","평상 손님"]
const STORE := ["야간 매출","신상품 판매","고객 만족","계산 속도","비 오는 날 매출"]
const SHOPS := ["토끼네 문방구","곰돌 상회","여우네 가게","다람쥐 마트"]
const CASH := ["동네 순이익","야간 매출","비 오는 날 매출"]
# 1년치 기준 (측정 3번: 보통 플레이 2~3등). 각 배열은 강한 상대부터 네 가게의 기록이다.
const TARGETS := {
	"동네 순이익":[68000,52000,36000,18000], "발주":[14,10,7,3],
	"단골":[3,2,1,0], "사탕 판매왕":[55,42,30,15],
	"무품절":[8,5,3,1], "평상 손님":[185,150,110,60],
	"야간 매출":[62000,45000,30000,12000], "신상품 판매":[90,62,38,15],
	"고객 만족":[95,80,65,45], "계산 속도":[75,60,40,20],
	"비 오는 날 매출":[40000,27000,16000,6000]
}
const PRIZES := [[15000,8000,5000],[10,5,3]]
# 기록은 그해 전체(1월~12월, 첫해는 3월부터)를 셈. 신청만 8월 (대표님).
# stats: 모든 종목 기록을 늘 쌓음 / scores: 참가한 종목 하나의 최종 기록(결과 창용)
var data := {}
var window

func setup(sim) -> void:
	window = preload("res://shop3d/contest_window.gd").new()
	sim.hud_root.get_parent().add_child(window)
	window.setup(sim)
	if sim.month == 8 and data.get("year",0) != sim.year:
		draw(sim)
		sim._save_stock()
	# 신청서는 우편함으로 옴 (누르면 열림). 결과는 바로 보여 줌
	if data.get("phase","") == "result": window.show_form()

func draw(sim) -> void:
	var pool := STORE.duplicate() if sim.merchant.expanded else LOCAL.duplicate()
	pool.shuffle()
	var events := pool.slice(0,3)
	var major: String = "단골" if "단골" in events else events[0]
	var stats: Dictionary = data.get("stats",{})
	_ensure_year(sim)
	stats = data.stats
	data = {"year":sim.year,"events":events,"major":major,"phase":"apply","scores":{},
		"stat_year":data.get("stat_year",sim.year),"stats":stats,"orders":data.get("orders",0),"empty":data.get("empty",false),
		"rivals":{},"sold":data.get("sold",0),"happy":data.get("happy",0),"new":data.get("new",[])}
	for id in events:
		var scores: Array = TARGETS[id].duplicate()
		scores.shuffle()
		data.rivals[id] = scores

func fee(id: String) -> int:
	return 3 if id == data.major else 5000

func prize(id: String, place: int) -> int:
	return PRIZES[int(id == data.major)][place-1] if place <= 3 else 0

func affordable(sim, selected: Array) -> bool:
	var diamond := int(data.major in selected)
	return (diamond == 0 or sim.decor.gems >= 3) and (selected.size()==diamond or sim.money >= (selected.size()-diamond)*5000)

func enter(sim, selected: Array) -> bool:
	# 한 해에 한 종목만 참가 (대표님)
	if data.get("phase") != "apply" or selected.size() > 1 or not affordable(sim,selected): return false
	var unique := {}
	for id in selected:
		if id not in data.events or unique.has(id): return false
		unique[id] = 0
	for id in selected:
		if id == data.major: sim.decor.gems -= fee(id)
		else: sim.money -= fee(id)
	data.entered = selected[0] if not selected.is_empty() else ""
	data.phase = "closed" if selected.is_empty() else "registered"
	refresh(sim)
	return true

func refresh(sim) -> void:
	sim._refresh_money_label()
	sim.decor.refresh()
	sim._refresh_ui()
	sim._save_stock()

# 그해 기록을 늘 쌓음 (결과가 나온 12월 말 이후는 멈춤)
func tracking(_id: String) -> bool:
	return data.get("phase","") != "result"

func _ensure_year(sim) -> void:
	if data.get("stat_year",-1) == sim.year and data.has("stats"): return
	data.stat_year = sim.year
	data.stats = {}
	for id in LOCAL + STORE: data.stats[id] = 0
	data.orders = 0
	data.sold = 0
	data.happy = 0
	data.empty = false
	data.new = []

func add(id: String, amount := 1) -> void:
	if tracking(id) and data.has("stats"): data.stats[id] = data.stats.get(id,0) + amount

func sale(sim,it: Dictionary) -> void:
	_ensure_year(sim)
	var price: int = sim.sale_price(it)
	add("동네 순이익",price-it.cost)
	if it.id == "candy": add("사탕 판매왕")
	if sim.hour() >= 19: add("야간 매출",price)
	if sim.weather == "rain": add("비 오는 날 매출",price)
	if it.id in data.new: add("신상품 판매")

func checkout(seconds: float, satisfied: bool) -> void:
	if tracking("고객 만족"):
		data.sold += 1
		data.happy += int(satisfied)
		data.stats["고객 만족"] = roundi(100.0*data.happy/data.sold)
	if seconds <= 4.0: add("계산 속도")

func finish_day(sim) -> void:
	_ensure_year(sim)
	add("동네 순이익",-sim.staff.payroll())
	if not data.empty: add("무품절")

func start_day(sim) -> void:
	if sim.month == 1 and data.get("phase","") in ["result","closed"]:
		data.phase = ""
	_ensure_year(sim)
	if data.new.is_empty():
		for it in sim.ITEMS:
			if not sim.units_sold.has(it.id): data.new.append(it.id)
	if sim.month == 8:
		draw(sim)
		# 갈매기 집배원이 우편함에 신청서를 넣고 감 (대표님)
		var shop = sim.get_parent()
		if shop and "post" in shop: shop.post.deliver()
		else: window.show_form()
	data.empty = sim._stocked_shelves().is_empty()

func ranking(id: String) -> Array:
	var rows := [[data.scores.get(id,data.stats.get(id,0)),"우리 가게"]]
	for i in SHOPS.size(): rows.append([data.rivals[id][i],SHOPS[i]])
	rows.sort_custom(func(a,b): return a[0]>b[0] or (a[0]==b[0] and a[1]=="우리 가게" and b[1]!=a[1]))
	return rows

func rank_of(id: String) -> int:
	return ranking(id).find([data.scores.get(id,data.stats.get(id,0)),"우리 가게"])+1

func settle(sim) -> void:
	if data.get("phase") != "registered": return
	data.phase = "result"
	data.scores = {data.entered: data.stats.get(data.entered,0)}
	for id in data.events:
		if not data.scores.has(id): continue
		var reward := prize(id,rank_of(id))
		if id == data.major: sim.decor.gems += reward
		else: sim.money += reward
	refresh(sim)
	window.show_form()
