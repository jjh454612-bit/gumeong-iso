extends RefCounted

# 확인용 단계 바꾸기 (대표님 2026-12-22). 치트로 띄웠을 때만 보이고 실제 게임에는 나오지 않는다.
const Art = preload("res://shop3d/ui_art.gd")
const STAGES := [["small","구멍가게"],["cvs","편의점"],["mart","중형마트"],["three","대형마트"]]   # 백화점은 지도에서 2호점으로 간다 (2026-12-26)
const KEYS := ["small","cvs","mart","bigmart","two","three","department","five"]
static var picked := ""

## 시작 명령에 적힌 단계 대신 버튼으로 고른 단계를 쓴다.
static func args() -> PackedStringArray:
	var list := OS.get_cmdline_user_args()
	if picked.is_empty(): return list
	var kept := PackedStringArray()
	for arg in list:
		if arg not in KEYS: kept.append(arg)
	kept.append(picked)
	return kept

static func install(shop) -> void:
	var now: int = mini(shop.sim.merchant.stage(),STAGES.size()-1)
	var b := Button.new()
	b.name = "TestStage"
	b.position = Vector2(16,46)
	b.size = Vector2(88,30)
	b.text = STAGES[now][1]
	b.accessibility_name = "가게 단계 바꾸기, 지금 " + b.text
	b.add_theme_font_override("font",preload("res://fonts/jua_centered.tres"))
	b.add_theme_font_size_override("font_size",15)
	Art.button(b)
	Art.orange_text(b)
	shop.get_node("HUD").add_child(b)
	b.pressed.connect(func():
		b.disabled = true
		shop.sim.decor.save()
		picked = STAGES[(now+1)%STAGES.size()][0]
		shop.get_tree().reload_current_scene())
