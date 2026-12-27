extends RefCounted
# 대회 (대표님 2026-12-24 새로 만듦)
# 8월에 갈매기가 신청서를 가져온다. 큰 부문 셋(매출·물건·손님)만 보이고, 참가비를 내면
# 갈매기가 다시 와서 이번 종목을 알려 준다. 기록은 9월부터 12월까지만 센다.
# 상대는 5~8월 우리 가게 평소 실력에 맞춰 나온다: 평소대로면 가운데쯤, 그 종목을 밀어야 3등 안.

const Corner := preload("res://shop3d/corner.gd")
const Looks := preload("res://shop3d/guest_variants.gd")
const DIVISIONS := ["매출","물건","손님"]
# 가게 단계마다: 구멍가게, 편의점, 중형마트, 대형마트, 백화점
const TITLES := ["동네 대회","구 대회","시 대회","전국 대회","세계 대회"]
const SHOPS := [10,60,90,200,1000]
const FEES := [5000,20000,50000,100000,100000]   # 3등이 본전, 1등이 세 배라 상금과 묶여 있다
const PRIZES := [[15000,8000,5000],[60000,32000,20000],[150000,80000,50000],[300000,160000,100000],[300000,160000,100000]]
const NOTICE := 20.0   # 참가비를 낸 뒤 발표 우편이 출발하기까지 (게임 시간 초)
const MONTHS := 4      # 평소 기록(5~8월)과 대회 기록(9~12월)의 달 수
const CHASE := 0.5     # 돈 종목: 우리 가게가 통째로 커지면 상대도 이만큼 따라 큰다 (장사가 두 배면 상대는 1.4배)
const TOP := [1.62,1.45,1.32]   # 1·2·3등 상대는 평소의 몇 배인지. 참가 가게가 많아도 같다
const MIDDLE := [1.24,1.0,0.35] # 4등, 한가운데, 꼴찌

const GROUPS := {
	"문구":["pen","eraser","note","mechpencil"],
	"장난감":["top","cardpack","soccerball","boardgame","rccar","ttakji","marbles","gonggi","paperdoll","yoyo","bubbles"],
	"악기":["recorder","xylophone","melodica"],
	"옛날 간식":["jjondeugi","dalgona","apollo","ppopai"],
	"군것질":["candy","snack","gum","jelly","icecream"],
	"마실 것":["drink","cupcoffee","slush_cup","bananamilk","warm_coffee"],
	"끼니":["ramen","cupramen","riceball","sandwich","lunchbox","hotbar","frozen"],
	"살림":["tissue","shampoo","battery","umbrella"],
}
const CORNERS := {"corner_meat":"정육 코너","corner_produce":"채소과일 코너","corner_fish":"수산 코너","corner_bakery":"빵 코너",
	"corner_deli":"반찬 코너","corner_dairy":"유제품 코너","corner_snacks":"과자 코너","corner_home":"생활용품 코너"}
const SPECIES := {"gcat":"고양이","wcat":"고양이","cat":"고양이","dog":"강아지","wdog":"강아지","rabbit":"토끼","bear":"곰","hamster":"햄스터",
	"sheep":"양","deer":"사슴","horse":"말","lion":"사자","tiger":"호랑이","cheetah":"치타","elephant":"코끼리","turtle":"거북이",
	"pig":"돼지","otter":"수달","seaotter":"해달","penguin":"펭귄","fennec":"사막여우","arcticfox":"북극여우","chick":"병아리",
	"hen":"닭","duck":"오리","squirrel":"다람쥐","rhino":"코뿔소","gibbon":"긴팔원숭이","giraffe":"기린"}
# 열쇠: [부문, 이름]. 설명 글이 없으니 이름만 보고 알 수 있게 (대표님 2026-12-24)
const COMMON := {
	"net":["매출","순이익"], "sales":["매출","총매출"],
	"night":["매출","야간 매출"], "best":["매출","한 달 최고 매출"],
	"rain":["매출","비 오는 날 매출"], "snow":["매출","눈 오는 날 매출"],
	"guests":["손님","계산한 손님"], "peak":["손님","한 달 최다 손님"],
	"late":["손님","저녁 손님"], "fast":["손님","4초 안에 계산한 손님"],
	"happy":["손님","손님 만족도"], "regular":["손님","새 단골"],
	"bench":["손님","평상 손님"],
}
const BEASTS := ["토끼","곰돌이","여우","다람쥐","너구리","고양이","강아지","병아리","오리","펭귄","수달","해달","사슴","고라니","노루","양","염소","송아지",
	"망아지","돼지","사자","호랑이","표범","치타","코끼리","기린","하마","코뿔소","원숭이","고릴라","판다","코알라","캥거루","두더지","고슴도치","햄스터","생쥐",
	"부엉이","올빼미","참새","제비","까치","두루미","홍학","공작","앵무새","거북이","개구리","도마뱀","악어","물개","돌고래","고래","오소리","족제비","청설모","알파카","낙타","늑대","담비"]
const KINDS := [["상회","구멍가게","문방구","슈퍼"],["편의점","24시 가게","나들가게","간이마트"],["마트","식자재마트","생활마트","할인마트"],
	["대형마트","창고마트","도매마트","종합마트"],["백화점","쇼핑몰","아울렛","명품관"]]

# data: 저장되는 대회 상태
# phase: "" 없음 / apply 신청서 옴 / waiting 발표 기다림 / mail 발표 우편 옴(기록은 셈) / registered 참가 중 / result 결과 / closed 끝
# base: 5~8월 기록, months: 그중 센 달 수, now: 9~12월 기록, today: 이번 달 기록
# recent: 다 센 마지막 평소 달의 기록, seen: 종목마다 기록이 나온 달 수
var data := {}
var window

func setup(sim) -> void:
	window = preload("res://shop3d/contest_window.gd").new()
	sim.hud_root.get_parent().add_child(window)
	window.setup(sim)
	if data.has("events"): _drop_old(sim)
	if sim.month == 8 and data.get("year",-1) != sim.year:
		draw(sim)
		sim._save_stock()
	# 신청서와 발표는 우편함으로 옴 (누르면 열림). 결과는 바로 보여 줌
	if data.get("phase","") == "result": window.show_form()

## 예전 방식으로 참가 중이던 대회는 참가비를 돌려주고 접는다
func _drop_old(sim) -> void:
	if data.get("phase","") == "registered":
		if data.get("entered","") == data.get("major",""): sim.decor.gems += 3
		else: sim.money += 5000
	var year: int = data.get("year",-1)
	var again: bool = data.get("phase","") == "apply"
	data = {"year":year-1 if again else year,"phase":"closed"}

func draw(sim) -> void:
	_ensure_year(sim)
	data.year = sim.year
	data.phase = "apply"
	data.stage = sim.merchant.stage()
	for key in ["division","event","seed","rank","score","wait"]: data.erase(key)

func stage() -> int: return clampi(data.get("stage",0),0,SHOPS.size()-1)
func fee() -> int: return FEES[stage()]
func prize(place: int) -> int: return PRIZES[stage()][place-1] if place>=1 and place<=3 else 0
func shops() -> int: return SHOPS[stage()]
func title() -> String: return TITLES[stage()]

## 부문 하나를 골라 참가. 빈 이름이면 올해는 넘어간다
func enter(sim, division: String) -> bool:
	if data.get("phase","") != "apply": return false
	if division == "":
		data.phase = "closed"
		refresh(sim)
		return true
	if not division in DIVISIONS or sim.money < fee(): return false
	sim.money -= fee()
	data.division = division
	data.phase = "waiting"
	data.wait = NOTICE
	data.seed = randi()
	refresh(sim)
	return true

func refresh(sim) -> void:
	sim._refresh_money_label()
	sim.decor.refresh()
	sim._refresh_ui()
	sim._save_stock()

## 이번 종목을 뽑는다. 우편을 안 열어도 9월부터 기록은 센다
func reveal(sim) -> void:
	if data.get("phase","") != "waiting": return
	var pool := events(sim,data.division)
	if pool.size() > 1: pool.erase(data.get("last",""))
	data.event = pool.pick_random()
	data.last = data.event
	data.phase = "mail"
	sim._save_stock()

# ---------- 종목 ----------
## 요즘 우리 가게에서 실제로 기록이 나오는 종목만 (못 파는 물건이 종목으로 나오지 않게)
func events(sim, division: String) -> Array:
	var out := []
	var m: float = maxf(1.0,data.get("months",0))
	# 새로 들여와 기록이 짧거나 이제 안 파는 것은 평소 실력을 알 수 없어 뺀다
	var had := func(key: String, least: float) -> bool:
		if key in ["best","peak"]: return base(key) >= least
		return base(key)/m >= least and data.get("seen",{}).get(key,0) >= minf(3,m) and data.get("recent",{}).get(key,0) > 0
	match division:
		"물건":
			for it in sim.ITEMS:
				# 우산은 비 오는 날만 팔려서 뺀다
				if it.id != "umbrella" and had.call("i:"+it.id,2): out.append("i:"+it.id)
			for kind in Corner.GOODS:
				if not sim.installed(kind): continue
				for it in Corner.GOODS[kind]:
					if had.call("i:"+it.id,2): out.append("i:"+it.id)
			if out.is_empty(): out.append("i:candy")
		"매출":
			for key in ["net","sales","night","best"]:
				if had.call(key,300): out.append(key)
			if had.call("sales",300): out.append_array(["rain","snow"])
			for id in GROUPS:
				if had.call("g:"+id,300): out.append("g:"+id)
			for kind in CORNERS:
				if sim.installed(kind) and had.call("c:"+kind,300): out.append("c:"+kind)
			if out.is_empty(): out.append("sales")
		"손님":
			for key in ["guests","peak","late","fast","bench"]:
				if had.call(key,3) and not (key=="bench" and sim.merchant.large_mart): out.append(key)
			if had.call("guests",3) and usual("happy") < 97: out.append("happy")
			if base("regular")/m >= 0.5 and sim.GUESTS.size()-sim.members.size() >= 12: out.append("regular")
			var seen := {}
			for id in SPECIES.values():
				if not seen.has(id) and had.call("s:"+id,2): out.append("s:"+id)
				seen[id] = true
			if out.is_empty(): out.append("guests")
	return out

func name_of(key := "") -> String:
	if key == "": key = data.get("event","")
	if COMMON.has(key): return COMMON[key][1]
	var id := key.substr(2)
	match key.left(2):
		"g:": return id+" 매출"
		"c:": return CORNERS[id]+" 매출"
		"s:": return id+" 손님"
		"i:": return item_name(id)+" 판매"
	return ""

func item_name(id: String) -> String:
	var plain := {}
	for it in Main.ITEMS:
		if it.id == id: return it.name
		plain[it.name] = true
	for kind in Corner.GOODS:
		for it in Corner.GOODS[kind]:
			if it.id == id: return CORNERS[kind]+" "+it.name if plain.has(it.name) else it.name   # 진열대 물건과 이름이 같으면 코너를 붙인다
	return id
const Main := preload("res://main.gd")

func cash(key := "") -> bool:
	if key == "": key = data.get("event","")
	return COMMON.get(key,[""])[0] == "매출" or key.left(2) in ["g:","c:"]

func unit(key := "") -> String:
	if key == "": key = data.get("event","")
	if key == "happy": return "%"
	return "개" if key.begins_with("i:") else "명"

# ---------- 기록 ----------
func _ensure_year(sim) -> void:
	if data.get("stat_year",-1) == sim.year and data.has("base"): return
	data.stat_year = sim.year
	data.base = {}
	data.now = {}
	data.today = {}
	data.recent = {}
	data.seen = {}
	data.months = 0

## 지금 달의 장부. 1~4월은 세지 않고, 결과가 나온 뒤에는 멈춘다
func _book(sim):
	_ensure_year(sim)
	if data.get("phase","") == "result" or sim.month < 5: return null
	return data.base if sim.month <= 8 else data.now

func _put(book: Dictionary, key: String, amount: int) -> void:
	book[key] = book.get(key,0) + amount
	data.today[key] = data.today.get(key,0) + amount

func add(sim, key: String, amount := 1) -> void:
	var book = _book(sim)
	if book != null: _put(book,key,amount)

func sale(sim, it: Dictionary) -> void:
	var book = _book(sim)
	if book == null: return
	var price: int = sim.sale_price(it)
	_put(book,"i:"+it.id,1)
	_put(book,"net",price-it.cost)
	_put(book,"sales",price)
	if sim.hour() >= 19: _put(book,"night",price)
	if sim.weather in ["rain","snow"]: _put(book,sim.weather,price)
	if it.has("corner_price"):
		for kind in Corner.GOODS:
			if Corner.GOODS[kind].any(func(g): return g.id == it.id): _put(book,"c:"+kind,price)
	else:
		for id in GROUPS:
			if it.id in GROUPS[id]: _put(book,"g:"+id,price)

func checkout(sim, cu: Dictionary, satisfied: bool) -> void:
	var book = _book(sim)
	if book == null: return
	_put(book,"guests",1)
	if satisfied: _put(book,"smile",1)
	if sim.hour() >= 19: _put(book,"late",1)
	if cu.checkout_time <= 4.0: _put(book,"fast",1)
	var kind: String = SPECIES.get(Looks.model_id(cu.get("animal","")),"")
	if kind != "": _put(book,"s:"+kind,1)

func finish_day(sim) -> void:
	var book = _book(sim)
	if book != null:
		_put(book,"net",-sim.staff.payroll())
		book.best = maxi(book.get("best",0),data.today.get("sales",0))
		book.peak = maxi(book.get("peak",0),data.today.get("guests",0))
		if sim.weather in ["rain","snow"]: _put(book,sim.weather+"_days",1)
		if sim.month > 8: _put(book,"days",1)
		if sim.month <= 8:
			data.months += 1
			data.recent = data.today.duplicate()
			for key in data.today: data.seen[key] = data.seen.get(key,0) + 1
	data.today = {}

func start_day(sim) -> void:
	if sim.month == 1 and data.get("phase","") in ["result","closed"]: data.phase = ""
	_ensure_year(sim)
	var post = null
	var shop = sim.get_parent()
	if shop and "post" in shop: post = shop.post
	if sim.month == 8:
		draw(sim)
		# 갈매기 집배원이 우편함에 신청서를 넣고 감 (대표님)
		if post: post.deliver()
		else: window.show_form()
	elif data.get("phase","") == "waiting" and sim.month >= 9:   # 8월 끝에 신청했으면 9월 첫머리에 발표
		reveal(sim)
		if post: post.deliver()
	# 비·눈 종목인데 겨룰 날이 하루도 없으면 안 되니 마지막 기회에 내리게 한다
	if data.get("phase","") in ["mail","registered"] and data.now.get(str(data.get("event",""))+"_days",0) == 0:
		if (data.event == "rain" and sim.month == 11) or (data.event == "snow" and sim.month == 12): sim.weather = data.event

func base(key: String) -> int: return data.get("base",{}).get(key,0)

## 우리 기록
func score(key := "") -> int:
	if key == "": key = data.get("event","")
	var book: Dictionary = data.get("now",{})
	if key == "happy": return roundi(100.0*book.get("smile",0)/maxi(1,book.get("guests",0)))
	if key == "best": return maxi(book.get("best",0),data.get("today",{}).get("sales",0))
	if key == "peak": return maxi(book.get("peak",0),data.get("today",{}).get("guests",0))
	return book.get(key,0)

## 평소 실력대로 넉 달을 보내면 나올 기록. 상대 기록은 이 값에 맞춘다
func usual(key := "") -> float:
	if key == "": key = data.get("event","")
	var m: float = maxf(1.0,data.get("months",0))
	match key:
		"happy": return 100.0*base("smile")/maxi(1,base("guests"))
		"best": return maxf(5.0,base(key)*growth())
		"peak": return maxf(5.0,base(key))
		"rain","snow": return maxf(5.0,base("sales")/m*data.get("now",{}).get(key+"_days",0)*growth())
	# 여름에 부쩍 는 종목은 마지막 달도 함께 본다 (한 달 우연히 잘 팔린 정도로는 안 움직이게 0.6배)
	var month: float = maxf(base(key)/m,data.get("recent",{}).get(key,0)*0.6)
	return maxf(3.0 if key == "regular" else 5.0,month*MONTHS*(growth() if cash(key) else 1.0))

## 가을에 가게 매출이 통째로 커진 만큼 상대도 따라 큰다 (돈 종목이 늘 1등이 되지 않게)
func growth() -> float:
	var book: Dictionary = data.get("now",{})
	var days: int = book.get("days",0)
	var before: float = base("sales")/maxf(1.0,data.get("months",0))
	if days == 0 or before <= 0.0: return 1.0
	return clampf(pow(book.get("sales",0)/float(days)/before,CHASE),1.0,3.0)

## 참가한 다른 가게들의 기록, 잘한 순서. 씨앗만 저장하고 필요할 때 다시 만든다
func rivals(key := "") -> Array:
	if key == "": key = data.get("event","")
	var rng := RandomNumberGenerator.new()
	rng.seed = data.get("seed",0)
	var par := usual(key)
	var out := []
	var n := shops()-1
	for i in n:
		var k: float
		if i < 3: k = TOP[i]+rng.randf_range(-0.05,0.05)
		else:
			var q := (i-3+rng.randf())/float(n-3)   # 0 = 4등, 1 = 꼴찌
			k = lerpf(MIDDLE[0],MIDDLE[1],q*2) if q < 0.5 else lerpf(MIDDLE[1],MIDDLE[2],q*2-1)
		if key == "happy": out.append(maxi(0,roundi(100.0-maxf(4.0,100.0-par)/k)))   # 불만 손님이 그만큼 적거나 많다
		else: out.append(maxi(0,roundi(par*k)))
	out.sort()
	out.reverse()
	return out

func rank_of(key := "") -> int:
	if data.has("rank") and key in ["",data.get("event","")]: return data.rank
	var mine := score(key)
	return 1+rivals(key).filter(func(v): return v > mine).size()

func rival_name(place: int) -> String:
	var kinds: Array = KINDS[stage()]
	var at: int = (absi(data.get("seed",0))%997+place*37) % (BEASTS.size()*kinds.size())   # 37은 240과 서로소라 이웃 등수끼리 겹치지 않는다
	return BEASTS[at%BEASTS.size()]+"네 "+kinds[at/BEASTS.size()]

## 결과 창에 보일 줄: [등수, 이름, 기록, 우리인지]. 5등 안이면 1~5등, 아니면 1~3등과 우리 앞뒤
func rows() -> Array:
	var all := rivals()
	var mine := rank_of()
	var places := [1,2,3,4,5]
	if mine > 5: places = [1,2,3,mine-1,mine]
	var out := []
	var used := {}
	for p in places:
		if p == mine:
			out.append([p,"우리 가게",data.get("score",score()),true])
			continue
		var who: int = p
		while used.has(rival_name(who)): who += 1   # 이름표가 한 바퀴 돌아 겹치면 다음 이름
		used[rival_name(who)] = true
		out.append([p,rival_name(who),all[p-1 if p < mine else p-2],false])
	return out

func settle(sim) -> void:
	if not data.get("phase","") in ["mail","registered"]: return
	data.score = score()
	data.rank = rank_of()
	data.phase = "result"
	sim.money += prize(data.rank)
	if data.rank == 1: sim.get_parent().town.books.invite()   # 1등 소식을 듣고 최고급 매장 관계자가 온다
	refresh(sim)
	window.show_form()
