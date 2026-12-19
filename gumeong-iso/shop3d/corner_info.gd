extends RefCounted

const Corner = preload("res://shop3d/corner.gd")
const Upgrade = preload("res://shop3d/upgrade.gd")
const UI = preload("res://shop3d/storefront.gd")

var rows := {}
var actions: Array[Button] = []

func build(window, f: Dictionary) -> void:
	var sim = window.sim
	var card: Panel = window.card
	# 코너 이름이 길면(채소·과일 코너) 별과 매력도를 이름 뒤로 민다.
	var x := 124.0
	for l in card.find_children("*","Label",true,false):
		if l.text == sim.label_of(f.kind):
			var font: Font = l.get_theme_font("font")
			var width: float = font.get_string_size(l.text,HORIZONTAL_ALIGNMENT_LEFT,-1,l.get_theme_font_size("font_size")).x
			x = maxf(x,roundf(l.position.x+width+12))
			break
	window._star_row(card,Vector2(x,15),25,20,f.stars)
	var charm: int = sim.staff.fixture_charm(f)
	var heart: Label = window._label(card,"♥ %d"%charm,Rect2(x+139,17,50,24),14,Color("e46a8a"))
	heart.add_theme_stylebox_override("normal",UI.surface("fdebf0","",8))
	heart.accessibility_name = "매력도 %d"%charm
	var list: Panel = window._panel(card,Rect2(14,56,286,198),UI.surface("fffdf8","ebddc6",14))
	var items: Array = Corner.GOODS[f.kind]
	# 줄 높이를 정수로 맞춰야 글씨 위아래 여백이 픽셀 단위로 똑같다.
	var step := floorf(182.0/items.size())
	var top := 8.0 + floorf((182.0-step*items.size())/2.0)
	for i in items.size():
		var item: Dictionary = items[i]
		var y := top + step*i
		var left := 12
		if ResourceLoader.exists(sim.HUD_ART+item.id+".png"):
			sim._art(list,item.id,Rect2(left,y+step/2-9,18,18)).texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			left += 21
		window._label(list,item.name,Rect2(left,y,104-left,step),14,UI.TEXT,HORIZONTAL_ALIGNMENT_LEFT)
		var bar: ProgressBar = sim.staff.view.meter(list,Rect2(104,y+step/2-6,113,12),0,"87b752")
		var count: Label = window._label(list,"",Rect2(218,y,56,step),16,UI.TEXT,HORIZONTAL_ALIGNMENT_RIGHT)
		count.set_meta("live_text",true)
		rows[item.id] = [bar,count]
	var panel: Panel = window._panel(card,Rect2(310,56,124,198),UI.surface("f4e8d6","",14))
	var p: Dictionary = f.employee
	if p.is_empty():
		var hire: Button = sim.decor.action_button(panel,Rect2(16,80,92,38),"")
		hire.name = "Hire"
		window._label(hire,"고용",Rect2(0,0,92,38),14,UI.INK)
		hire.accessibility_name = sim.label_of(f.kind)+" 직원 고용"
		hire.pressed.connect(func(): window.hide(); sim.staff.recruit(f))
	else:
		# 창 카드 안에서 clip_children를 또 쓰면 얼굴이 안 그려져서, 얼굴 그림 자체를 동그랗게 깎는다.
		var photo: Panel = window._panel(panel,Rect2(22,28,80,80),window._flat(UI.PAPER,40,Color.TRANSPARENT,0))
		sim.staff.face(photo,p,Rect2(-2,1,84,84))
		var pic: TextureRect = photo.get_child(photo.get_child_count()-1)
		pic.material = _round_mask()
		window._panel(photo,Rect2(0,0,80,80),window._flat(Color.TRANSPARENT,40,UI.INK,2))
		window._label(panel,p.title,Rect2(0,116,124,26),18)
		var rank: int = sim.staff.grade(p.stats)
		var grade: Label = window._label(panel,sim.staff.KOREAN_GRADES[rank]+"등급",Rect2(28,148,68,22),14)
		grade.add_theme_stylebox_override("normal",UI.surface(sim.staff.GRADE_COLORS[rank],"",9))
		var profile := Button.new()
		profile.flat = true
		profile.size = panel.size
		profile.accessibility_name = p.title+" 직원 카드"
		profile.pressed.connect(func(): window.hide(); sim.staff.card(p))
		panel.add_child(profile)
	if f.stars == Corner.MAX_LEVEL:
		var done: Panel = window._panel(card,Rect2(14,266,420,46),UI.surface("fff1c4","e8c25a",14))
		window._label(done,"최고 단계 달성",Rect2(0,0,420,46),17)
	else:
		for sure in [false,true]:
			var b: Button = sim.decor.action_button(card,Rect2(229 if sure else 14,266,205,46),"")
			if sure: UI.button(b,"8fe0ff","56b9df")
			var title := "확정 강화" if sure else "강화  %d%%"%Upgrade.chance(f)
			window._label(b,title,Rect2(4,0,96,46),14,UI.INK)
			var amount := Upgrade.gem_price(f) if sure else Upgrade.price(f)
			window._amount(b,Rect2(100,0,101,46),amount,"diamond" if sure else "coin")
			b.accessibility_name = title + b.get_node("Price").accessibility_name
			b.pressed.connect(window._info_attempt.bind(sure))
			actions.append(b)
	refresh(sim,f)

func refresh(sim, f: Dictionary) -> void:
	var limit := Corner.capacity(f.stars)
	for id in rows:
		var count: int = f.stock[id]
		rows[id][0].value = float(count)/limit
		rows[id][1].text = "%d/%d"%[count,limit]
	if not actions.is_empty():
		actions[0].disabled = sim.money < Upgrade.price(f)
		actions[1].disabled = sim.decor.gems < Upgrade.gem_price(f)

# 얼굴 그림(84칸, 왼쪽 -2·위 1 어긋남) 안에서 사진 동그라미(반지름 40) 밖을 지운다.
static func _round_mask() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = "shader_type canvas_item;\nvoid fragment(){\n\tvec2 p = UV*84.0 - vec2(42.0,39.0);\n\tfloat d = length(p);\n\tCOLOR = texture(TEXTURE,UV);\n\tCOLOR.a *= clamp(40.0-d,0.0,1.0);\n}\n"
	var material := ShaderMaterial.new()
	material.shader = shader
	return material
