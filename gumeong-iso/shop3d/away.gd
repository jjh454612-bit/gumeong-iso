extends "res://shop3d/contest_window.gd"
# 오프라인 보상 (대표님 2026-12-24): 게임을 꺼 둔 동안에도 가게가 돈을 번다. 네 시간까지 쌓인다 (대표님 2026-12-26: 여덟 시간은 오바, 네 시간).
# 앞 두 시간에 요즘 한 달 순이익의 한 달 반치, 나머지 두 시간에 한 달치를 더 번다. 두 시간을 켜 두면 서른 달이 가니 직접 하는 것이 훨씬 낫다.

const LIMIT := 14400      # 쌓이는 가장 긴 시간(초)
const LEAST := 300       # 5분도 안 비웠으면 없던 일로
const FAST := 7200       # 빨리 쌓이는 앞부분(초)
const FULL := 1.5        # 앞부분을 채웠을 때 한 달 순이익의 몇 배
const MORE := 1.0        # 끝까지 채우면 그만큼 더
const RECENT := 3        # 요즘 순이익은 최근 석 달 평균

var path := ""
var since := 0       # 마지막으로 게임이 돌던 때
var secs := 0       # 아직 안 받은 시간
var beat := 0.0
var written := 0
var clock := 0      # 시험용 시각

func setup(game) -> void:
	super(game)
	path = str(sim.decor_path).replace(".cfg","_away.cfg")
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		since = cfg.get_value("away","left",0)
		secs = clampi(cfg.get_value("away","secs",0),0,LIMIT)
	count()

func now() -> int: return clock if clock else int(Time.get_unix_time_from_system())

func write() -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("away","left",since)
	cfg.set_value("away","secs",secs)
	written = since
	return cfg.save(path) == OK

## 마지막으로 돌던 때부터 비운 시간을 더한다. 폰에서 잠깐 내렸다 돌아와도 여기서 잡힌다
func count() -> void:
	var gone := now()-since if since else 0
	since = now()
	if gone >= LEAST: secs = mini(LIMIT,secs+gone)
	if gone >= LEAST or absi(since-written) >= 30: write()

func reward() -> int:
	var months: Array = sim.records.months.filter(func(m): return m.has("net")).slice(-RECENT)
	var net := 0.0
	for m in months: net += m.net/float(months.size())
	var books = sim.get_parent().town.books
	if books.built(): net += books.income()*books.AWAY
	var part := FULL*minf(secs,FAST)/FAST+MORE*maxf(0.0,secs-FAST)/(LIMIT-FAST)
	return maxi(0,roundi(net*part/10.0)*10)

func waiting() -> bool: return secs > 0 and reward() > 0

func _process(dt: float) -> void:
	if sim == null: return
	beat += dt/maxf(Engine.time_scale,0.01)
	if beat < 1.0: return
	beat = 0.0
	count()
	if not visible and waiting() and sim.goals.sim and sim.goals._quiet(): open()

func _notification(what: int) -> void:
	if sim and path and what in [NOTIFICATION_WM_CLOSE_REQUEST,NOTIFICATION_APPLICATION_PAUSED]:
		count()
		write()

func span() -> String:
	var m := secs/60
	if m < 60: return "%d분"%m
	return "%d시간"%(m/60) if m%60 == 0 else "%d시간 %d분"%[m/60,m%60]

func open() -> void:
	show()
	move_to_front()
	if page:
		remove_child(page)
		page.queue_free()
	page = Control.new()
	add_child(page)
	UIArt.place(page,sim.SH,140)
	var heading := label(page,"다시 오셨네요!",Rect2(17,1,200,56),18)
	row(26,46)
	label(page,"자리를 비운 시간",Rect2(28,26,160,46),14)
	_span(Rect2(196,26,160,46))
	row(76,46)
	label(page,"그동안 번 돈",Rect2(28,76,160,46),14)
	price(page,Rect2(196,76,160,46),reward(),false,16)
	CornerText.caption(button(Rect2(111,133,162,31),"받기","gold",close))
	UIArt.dress(page,heading)
	CornerText.center(page)

## 비운 시간 옆에 아주 작게 "/4시간" (대표님 2026-12-24)
func _span(area: Rect2) -> void:
	var box := Control.new()
	box.position = area.position
	box.size = area.size
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(box)
	var big := label(box,span(),Rect2(Vector2.ZERO,area.size),16,GREEN)
	var small := label(box,"/%d시간" % (LIMIT/3600),Rect2(0,3,area.size.x,area.size.y),9,MUTED)
	var wide := [big,small].map(func(l): return l.get_theme_font("font").get_string_size(l.text,HORIZONTAL_ALIGNMENT_LEFT,-1,l.get_theme_font_size("font_size")).x)
	var from: float = (area.size.x-wide[0]-wide[1]-2)/2
	for l in [big,small]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.set_meta("live_text",true)   # 두 글씨를 한 덩어리로 가운데에 맞춘다
	big.position.x = from
	small.position.x = from+wide[0]+2
	CornerText.center_group(box)

func close() -> void:
	var amount := reward()
	var before := secs
	secs = 0
	if not write():
		secs = before
		sim._hint("저장할 수 없어 보상을 받지 못했어요")
		hide()
		return
	sim.money += amount
	ShopAudio.play("coin")
	sim._refresh_money_label()
	sim._refresh_ui()
	sim._save_stock()
	hide()
