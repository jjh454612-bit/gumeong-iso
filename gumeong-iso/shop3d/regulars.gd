extends ColorRect

# 도감 번호 순서. 저장 키는 모습별 ID를 유지한다.
const NAMES := {
	"dog":"초코", "gcat":"보리", "rabbit":"토리", "bear":"곰돌",
	"hamster":"콩알", "sheep":"몽실", "deer":"밤비", "horse":"말랑",
	"lion":"갈기", "tiger":"호야", "cheetah":"점박이", "elephant":"코코",
	"turtle":"꼬북", "pig":"꿀이", "otter":"수리", "seaotter":"해리",
	"penguin":"팽이", "fennec":"모래", "arcticfox":"눈송이", "chick":"삐약이",
	"hen":"꼬꼬", "duck":"꽥이", "mallard":"청이", "wdog":"두부",
	"wcat":"설이", "rabbit_ash":"솜이", "bear_trip":"도토리", "hamster_milk":"크림",
	"sheep_mocha":"모카", "deer_plum":"자두", "horse_ash":"은별", "lion_sky":"하늘",
	"tiger_trip":"범이", "cheetah_run":"번개", "elephant_sun":"햇살", "turtle_tea":"녹차",
	"pig_ink":"먹물", "otter_sea":"파도", "seaotter_rose":"꽃비", "penguin_snow":"빙수",
	"fennec_trip":"노을", "arcticfox_berry":"딸기", "chick_trip":"쫑이", "hen_brown":"계피",
	"duck_rose":"장미", "mallard_sky":"물결", "spotdog":"바둑이", "blackcat":"깜냥",
	"rabbit_cocoa":"밤톨", "bear_snow":"눈곰", "hamster_ash":"깨알", "sheep_ash":"구름",
	"deer_leaf":"단풍", "horse_coal":"까꿍", "lion_mint":"풀잎", "tiger_sun":"한결",
	"cheetah_blue":"바람", "elephant_leaf":"잎새", "turtle_sky":"소라", "pig_cocoa":"약과",
	"otter_berry":"산딸기", "seaotter_leaf":"미역", "penguin_lemon":"레몬", "fennec_berry":"홍시",
	"arcticfox_gold":"유자", "chick_leaf":"새싹", "hen_black":"오골이", "duck_leaf":"연잎",
	"mallard_rose":"동백", "blackdog":"까망이", "ginger":"치즈", "rabbit_ink":"까미",
	"bear_coal":"숯이", "hamster_snow":"쌀알", "sheep_ink":"흑임자", "deer_blue":"이슬",
	"horse_milk":"밀키", "lion_berry":"앵두", "tiger_star":"별이", "cheetah_lime":"라임",
	"elephant_lilac":"라일락", "turtle_rose":"봉봉", "pig_milk":"찹쌀", "otter_sun":"살구",
	"seaotter_night":"달이", "penguin_peach":"복숭아", "fennec_leaf":"솔잎", "arcticfox_lilac":"보라",
	"chick_grape":"포도", "hen_buff":"인절미", "duck_lavender":"꽃잎", "mallard_grape":"머루",
	"dog_chestnut":"밤송이", "creamcat":"귤떡", "dog_honey":"꿀떡", "cat_brown":"호두",
	"squirrel":"다람", "squirrel_ash":"은행", "squirrel_red":"대추", "squirrel_black":"잣이",
	"rhino":"뿔이", "rhino_sand":"누룽지", "rhino_slate":"돌담", "rhino_mud":"진흙이",
	"gibbon":"쭉이", "gibbon_dark":"깜장", "gibbon_gold":"망고", "gibbon_brown":"커피",
	"giraffe":"기리", "giraffe_pale":"바닐라", "giraffe_russet":"캐러멜", "giraffe_dark":"흑설탕",
}

var total: Label
var scroll := ScrollContainer.new()
var grid := GridContainer.new()

func setup(sim) -> void:
	hide()
	theme = sim.mode_btn.theme
	color = Color("31203580")
	size = Vector2(360, sim.SH)
	var height := minf(462, sim.SH - sim.SAFE - 24)
	var board: TextureRect = sim._art(self, "menu_panel", Rect2(13, maxf(sim.SAFE, (sim.SH-height)/2), 334, height))
	total = sim._caption(board, "", Rect2(0, 18, 334, 36), 19)
	var close := Button.new()
	close.flat = true
	close.position = Vector2(278, 18)
	close.size = Vector2(38, 38)
	sim._icon(close, "close", 4, 4, 30)
	close.pressed.connect(hide)
	board.add_child(close)

	scroll.position = Vector2(20, 59)
	scroll.size = Vector2(296, height - 86)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var bar := scroll.get_v_scroll_bar()
	var track: StyleBoxFlat = sim._sbox("efdbb7", "efdbb7", 0, 4)
	track.set_content_margin_all(3)
	bar.add_theme_stylebox_override("scroll", track)
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var style: StyleBoxFlat = sim._sbox("c68b57", "c68b57", 0, 4)
		style.set_content_margin_all(4)
		bar.add_theme_stylebox_override(state, style)
	board.add_child(scroll)
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)

func open(sim) -> void:
	refresh(sim)
	scroll.scroll_vertical = 0
	show()

func refresh(sim) -> void:
	var count := 0
	for i in sim.GUESTS.size():
		var id: String = sim.GUESTS[i]
		var known: bool = sim.members.has(id)
		if known: count += 1
		if i == grid.get_child_count():
			grid.add_child(_card(sim, id, known))
		elif known and not grid.get_child(i).get_meta("known"):
			var locked := grid.get_child(i)
			locked.replace_by(_card(sim, id, true))
			locked.queue_free()
	total.text = "단골 %d / %d" % [count, sim.GUESTS.size()]

func _card(sim, id: String, known: bool) -> Panel:
	var frame := Panel.new()
	frame.set_meta("known", known)
	frame.custom_minimum_size = Vector2(90, 116)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", sim._soft("fffaf0","daa66b",10))
	var photo := Panel.new()
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	photo.position = Vector2(3,3)
	photo.size = Vector2(84,84)
	photo.add_theme_stylebox_override("panel", sim._sbox("ffe6ae" if known else "f1dfc3","e6c699",1,8))
	frame.add_child(photo)
	if known:
		var face := TextureRect.new()
		face.texture = load("res://art/regulars/"+id+".png")
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.position = Vector2(2,3)
		face.size = Vector2(80,80)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		photo.add_child(face)
	else:
		var mark: Label = sim._caption(photo, "?", Rect2(0,0,84,84), 36)
		mark.add_theme_color_override("font_color", Color("ba9166"))
		mark.add_theme_color_override("font_outline_color", Color("ba9166"))
	var label: Label = sim._caption(frame, NAMES[id] if known else "???", Rect2(0,87,90,26), 14)
	if not known: label.modulate.a = 0.65
	return frame
