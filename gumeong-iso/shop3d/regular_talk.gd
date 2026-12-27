extends ColorRect
## 줄 가구가 있는 손님만 말을 건다. 나머지는 위쪽 알림만 (대표님 2026-12-26)
## 단골이 된 손님이 부엉이처럼 말을 걸고 선물을 준다 (대표님 2026-12-22 "부엉이 채팅 나오듯", 2026-12-24)
## "단골할게요!" → 한 번 누르면 "단골이 된 기념으로 …" → 선물 그림 → 한 번 더 누르면 닫힘 (버튼 없음, 대표님 2026-12-24)
const UIArt = preload("res://shop3d/ui_art.gd")
const CornerText = preload("res://shop3d/corner_text.gd")
const Talk = preload("res://shop3d/talk.gd")
const HELLO := "가게가 너무 좋아요.\n단골할게요!"
var sim
var chat := Talk.new()
var queue: Array = []      # [손님, 선물, 옷] 다른 창이 닫힐 때까지 기다린다. 선물은 이미 보관함에 있다
var now: Array = []
var step := 0
var photo: Node            # 얼굴을 찍는 작은 화면, 닫으면 지운다
var gift_box: Control
var shown_at := 0         # 선물이 나온 때. 연달아 누르다 못 보고 닫지 않게 잠깐은 안 닫는다
const HOLD := 400

func setup(game) -> void:
	sim = game
	theme = sim.decor.modal.theme
	color = sim.Storefront.DIM
	hide()
	sim.decor.modal.get_parent().add_child(self)
	sim.center_overlay(self)
	gui_input.connect(func(e: InputEvent): if Talk.tapped(e): tap())

func add(animal: String, gift: String, outfit := -1) -> void:
	queue.append([animal,gift,outfit])

func _process(_dt: float) -> void:
	if visible or (newbie.is_empty() and queue.is_empty() and not sim.merchant.wants_call()) or not _quiet(): return
	if not queue.is_empty(): open()
	elif not newbie.is_empty(): greet()
	else: phone()

func _quiet() -> bool:
	var town = sim.get_parent().town
	if get_tree().paused or town.ask_box or town.moving or town.at_home(): return false
	if town.waiting_home():
		var main = town.shop.tutorial
		return not queue.is_empty() and main.rush_step == "" and main.showing == "" and main._calm() and not sim.drop_open
	return sim.goals._quiet()

## 받침에 따라 을/를
static func object(word: String) -> String:
	return word+("을" if (word.unicode_at(word.length()-1)-0xAC00)%28 else "를")

func thanks() -> String:
	var what: String = sim.get_parent().town.Home.Goods.GOODS[now[1]].name
	return "단골이 된 기념으로\n%s 드릴게요!" % object(what)

func open() -> void:
	now = queue.pop_front()
	sim.get_parent().drop_touch()
	step = 0
	gift_box = null
	var shot := Talk.portrait(sim.get_parent(),self,now[0],now[2])
	photo = shot.view
	# 이름표 위 가운데에 세우되, 덩치가 크면 왼쪽 끝을 상자에 맞춘다
	var wide: float = shot.wide*140.0
	chat.build(sim,self,shot.tex,sim.regulars.NAMES[now[0]],maxf(48.0,wide/2)-62.0,18.0)   # 동물은 머리가 커서 입까지 보이게 올린다
	show()
	move_to_front()
	ShopAudio.play("jingle")   # 단골 소리는 말을 걸 때 한 번만 (대표님 2026-12-26)
	chat.enter(HELLO,Callable())

## 처음 뽑은 알바의 인사. 한 번 누르면 닫힌다 (대표님 2026-12-27)
var newbie := {}
func greet() -> void:
	calling = true
	sim.get_parent().drop_touch()
	var shot := Talk.portrait(sim.get_parent(),self,newbie.look)
	photo = shot.view
	chat.build(sim,self,shot.tex,newbie.title,maxf(48.0,shot.wide*70.0)-62.0,18.0)
	chat.tag.get_child(0).set_meta("even_ink",true)
	CornerText.center(chat.tag)
	newbie = {}
	show()
	move_to_front()
	ShopAudio.play("pop")
	chat.enter("오늘부터 열심히 할게요!\n물건이 떨어지면 제가 주문할게요!",_center_greeting)

func _center_greeting() -> void:
	# 타이핑이 끝난 두 줄 전체를 대화 상자 가운데에 맞춘다.
	chat.talk.position = (chat.box.size-chat.talk.size)/2
	chat.talk.set_meta("even_ink",true)
	CornerText.center(chat.box,[chat.talk])

## 장사꾼의 전화. 한 번 누르면 닫힌다
var calling := false
func phone() -> void:
	calling = true
	sim.merchant.ring()
	sim.get_parent().drop_touch()
	var shot := Talk.portrait(sim.get_parent(),self,"merchant_eagle")
	photo = shot.view
	chat.build(sim,self,shot.tex,"장사꾼",maxf(48.0,shot.wide*70.0)-62.0,18.0)
	show()
	move_to_front()
	ShopAudio.play("bell")
	chat.enter(sim.merchant.RING,Callable())

func tap() -> void:
	if not visible or chat.skip(): return
	if calling:
		close()
		return
	if step > 0:
		if gift_box and Time.get_ticks_msec()-shown_at >= HOLD: close()
		return
	step = 1
	chat.say(thanks(),_give)

func _give() -> void:
	if gift_box: return
	shown_at = Time.get_ticks_msec()
	var box := chat.box
	gift_box = Control.new()
	gift_box.name = "Gift"
	gift_box.size = Vector2(122,98)
	gift_box.position = Vector2(box.position.x+box.size.x-122,box.position.y-98-10)
	gift_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chat.root.add_child(gift_box)
	var card := Panel.new()
	card.size = Vector2(122,98)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.texture_filter = UIArt.FILTER
	card.add_theme_stylebox_override("panel",UIArt.card_box())
	gift_box.add_child(card)
	UIArt.fitted(card,"home:"+now[1],sim.decor.preview_texture("home:"+now[1]),Rect2(23,10,76,56))
	sim._catalog_caption(card,sim.get_parent().town.Home.Goods.GOODS[now[1]].name,Rect2(6,70,110,18),13)
	CornerText.center(gift_box)
	chat.slide(gift_box)

func close() -> void:
	hide()
	calling = false
	now = []
	for child in get_children():
		remove_child(child)
		child.queue_free()
	photo = null
	gift_box = null
