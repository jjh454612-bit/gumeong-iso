extends ColorRect
# 최고급 매장 관계자가 부엉이처럼 말을 건다: 공작·홍학·가젤 (대표님 2026-12-23). 한 번 누르면 다음 말, 한 번 더 누르면 닫힘
const Talk = preload("res://shop3d/talk.gd")
const Brands = preload("res://shop3d/dept/brands.gd")
const FACES := ["manager_peacock","manager_flamingo","manager_gazelle"]
var sim
var books
var chat := Talk.new()
var now := ""
var step := 0

func setup(game, book) -> void:
	sim = game
	books = book
	theme = sim.decor.modal.theme
	color = sim.Storefront.DIM
	hide()
	sim.decor.modal.get_parent().add_child(self)
	sim.center_overlay(self)
	gui_input.connect(func(e: InputEvent): if Talk.tapped(e): tap())

func _process(_dt: float) -> void:
	if books == null or books.talks.is_empty() or visible or not sim.regular_talk._quiet(): return
	open()

static func with(word: String) -> String:   # 받침에 따라 이에요/예요
	return word+("이에요" if word.unicode_at(word.length()-1) >= 0xAC00 and (word.unicode_at(word.length()-1)-0xAC00)%28 else "예요")

func open() -> void:
	now = books.talks.pop_front()
	sim.get_parent().drop_touch()
	step = 0
	var face: String = FACES[absi(now.hash())%FACES.size()]
	var shot := Talk.portrait(sim.get_parent(),self,face)
	var wide: float = shot.wide*140.0
	chat.build(sim,self,shot.tex,Brands.name_of(now),maxf(48.0,wide/2)-62.0,18.0)
	show()
	move_to_front()
	ShopAudio.play("jingle")
	chat.enter("안녕하세요, %s.\n백화점이 아주 멋지네요." % with(Brands.name_of(now)),Callable())

func tap() -> void:
	if not visible or chat.skip(): return
	if step == 0:
		step = 1
		chat.say("저희 매장도 들이고 싶으시면\n언제든 연락 주세요.",Callable())
		return
	hide()
	for child in get_children():
		remove_child(child)
		child.queue_free()
