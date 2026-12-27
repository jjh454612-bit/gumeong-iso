extends RefCounted

const Corner = preload("res://shop3d/corner.gd")
const UI = preload("res://shop3d/storefront.gd")
const CornerText = preload("res://shop3d/corner_text.gd")
const PriceSlider = preload("res://shop3d/price_slider.gd")
const UIArt = preload("res://shop3d/ui_art.gd")
const Upgrade = preload("res://shop3d/upgrade.gd")

# 정보 창에는 강화 버튼을 넣지 않는다 (대표님 2026-12-19, 2026-12-21 다시 강조)
var rows := {}

func build(window, f: Dictionary) -> void:
	var sim = window.sim
	var card: Panel = window.card
	# 제미나이 그림 부품으로 다시 짬 (대표님 2026-12-21): 코너 이름은 창 위 명찰판, 첫 줄은 별과 매력도
	var star_box := UIArt.stars(card,Vector2(12,12),22,26,f.stars,Upgrade.MAX_STARS)
	star_box.accessibility_name = "%d강" % f.stars
	var charm: int = sim.staff.fixture_charm(f)
	var chip: Panel = window._panel(card,Rect2(150,10,104,26),UIArt.info_row())   # X와 떨어지게 왼쪽 묶음 끝에 (제미나이 평가)
	chip.texture_filter = UIArt.FILTER
	window._label(chip,"매력도",Rect2(10,0,50,26),12,UI.MUTED,HORIZONTAL_ALIGNMENT_LEFT)
	window._label(chip,"%d"%charm,Rect2(50,0,44,26),14,UI.TEXT,HORIZONTAL_ALIGNMENT_RIGHT).accessibility_name = "매력도 %d"%charm
	var list: Panel = window._panel(card,Rect2(12,42,256,158),UIArt.info_row())
	list.texture_filter = UIArt.FILTER
	var items: Array = Corner.GOODS[f.kind]
	# 줄 높이를 정수로 맞춰야 글씨 위아래 여백이 픽셀 단위로 똑같다.
	var step := floorf(144.0/items.size())
	var top := 7.0 + floorf((144.0-step*items.size())/2.0)
	for i in items.size():
		var item: Dictionary = items[i]
		var y := top + step*i
		var left := 10
		if ResourceLoader.exists(sim.HUD_ART+item.id+".png"):
			sim._art(list,item.id,Rect2(left,y+step/2-8,16,16)).texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			left += 19
		window._label(list,item.name,Rect2(left,y,94-left,step),13,UI.TEXT,HORIZONTAL_ALIGNMENT_LEFT)
		var bar: ProgressBar = sim.staff.view.meter(list,Rect2(94,y+step/2-5,100,10),0,"87b752")
		var count: Label = window._label(list,"",Rect2(196,y,50,step),14,UI.TEXT,HORIZONTAL_ALIGNMENT_RIGHT)
		count.set_meta("live_text",true)
		rows[item.id] = [bar,count]
	var panel := Control.new()
	panel.position = Vector2(276,42)
	panel.size = Vector2(104,158)
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_child(panel)
	var p: Dictionary = f.employee
	# 알바 사진은 가구 사진과 같은 사진틀 (코드로 그린 동그라미 대신)
	var photo := UIArt.picture(panel,UIArt.PHOTO,Rect2(4,0,96,97))
	if p.is_empty():
		var hire: Button = UIArt.button(sim.decor.action_button(panel,Rect2(8,116,88,32),""))
		hire.name = "Hire"
		window._label(hire,"고용",Rect2(0,0,88,32),14,UI.INK)
		hire.accessibility_name = sim.label_of(f.kind)+" 직원 고용"
		hire.pressed.connect(func(): window.hide(); sim.staff.recruit(f))
		window._label(photo,"빈 자리",Rect2(0,0,96,90),12,UI.MUTED)
	else:
		sim.staff.face(photo,p,Rect2(14,7,68,73))
		window._label(panel,p.title,Rect2(0,101,104,22),16)
		sim.staff.grade_badge(panel,Rect2(18,128,68,26),sim.staff.grade(p.stats))
		var profile := Button.new()
		profile.flat = true
		profile.size = panel.size
		profile.accessibility_name = p.title+" 직원 카드"
		profile.pressed.connect(func(): window.hide(); sim.staff.card(p))
		panel.add_child(profile)
	# 코너 전체 가격 조절 (대표님 2026-12-21): 5%씩 -30~+30%, 옆에 숫자
	var price: Panel = window._panel(card,Rect2(12,206,368,34),UIArt.info_row())
	price.texture_filter = UIArt.FILTER
	window._label(price,"가격",Rect2(12,0,40,34),14,UI.TEXT,HORIZONTAL_ALIGNMENT_LEFT)
	var slider := PriceSlider.new(f.get("price_pct",0))
	slider.position = Vector2(54,5)
	slider.size = Vector2(250,24)
	price.add_child(slider)
	var pct: Label = window._label(price,PriceSlider.text_of(slider.value),Rect2(306,0,50,34),15,UI.TEXT,HORIZONTAL_ALIGNMENT_RIGHT)
	pct.set_meta("live_text",true)
	price.mouse_filter = Control.MOUSE_FILTER_PASS
	slider.changed.connect(func(v: int):
		f.price_pct = v
		pct.text = PriceSlider.text_of(v)
		CornerText.center(price,[pct])
		slider.accessibility_name = "가격 조절 "+pct.text
		sim.decor.save())
	slider.accessibility_name = "가격 조절 "+pct.text
	refresh(sim,f)
	CornerText.center(price,[pct])
	UIArt.dress(card,window.heading,UIArt.PAD_WIDE)

# 재고 막대 색: 많이 남음 초록, 중간 노랑, 적게 남음 빨강 (대표님 2026-12-21)
const STOCK_COLORS := [[0.5,"87b752"],[0.25,"f0c043"],[0.0,"e5675a"]]

func refresh(sim, f: Dictionary) -> void:
	var limit := Corner.capacity(f.stars)
	var changed := []
	for id in rows:
		var count: int = f.stock[id]
		var ratio := float(count)/limit
		rows[id][0].value = ratio
		var text := "%d/%d"%[count,limit]
		if rows[id][1].text != text:
			rows[id][1].text = text
			changed.append(rows[id][1])
		var tint: String = STOCK_COLORS[-1][1]
		for c in STOCK_COLORS:
			if ratio >= c[0]:
				tint = c[1]
				break
		var fill = rows[id][0].get_theme_stylebox("fill")
		if fill.tint != Color(tint):
			fill.tint = Color(tint)
			rows[id][0].queue_redraw()
	# 바뀐 재고 숫자만 글자 외곽 기준으로 다시 맞춘다
	if not changed.is_empty(): CornerText.center(changed[0].get_parent(),changed)

# 얼굴 그림(72칸, 왼쪽 -2·위 1 어긋남) 안에서 사진 동그라미(반지름 34) 밖을 지운다.
static func _round_mask() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = "shader_type canvas_item;\nvoid fragment(){\n\tvec2 p = UV*72.0 - vec2(36.0,33.0);\n\tfloat d = length(p);\n\tCOLOR = texture(TEXTURE,UV);\n\tCOLOR.a *= clamp(34.0-d,0.0,1.0);\n}\n"
	var material := ShaderMaterial.new()
	material.shader = shader
	return material
