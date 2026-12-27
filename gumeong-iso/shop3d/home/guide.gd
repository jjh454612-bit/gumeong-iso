extends "res://shop3d/tutorial.gd"
var town
var running := false

func begin(owner_town) -> void:
	town = owner_town
	sim = town.sim
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = sim.mode_btn.theme
	size = Vector2(sim.SW,sim.SH)
	sim.hud_root.resized.connect(func(): size = Vector2(sim.SW,sim.SH))
	town.add_child(self)
	_build_bubble()

func finished() -> bool: return sim.decor.guide.done.has("home")

func _quiet_down() -> void:
	bubble.hide()
	arrow.hide()
	_unlock()

func _named(root_node: Node, title: String) -> Control:
	for b in root_node.find_children("*","BaseButton",true,false): if b.accessibility_name == title or str(b.name) == title: return b
	return null

func _step() -> void:
	_quiet_down()
	if town.moving: return
	running = town.waiting_home()
	if not running: return
	if get_index() < town.get_child_count()-1: move_to_front()
	if not town.at_home():
		var main = town.shop.tutorial
		if main.rush_step != "" or main.showing != "" or not main._calm() or sim.drop_open: return
		if town.ask_box:
			_say("퇴근하고 집에 가 볼까요?",true)
			_force([_named(town.ask_box,"퇴근하기")],Vector2.UP)
		elif town.off_button.visible:
			_say("오늘도 고생했어요!\n이제 집에 가요",false)
			_force([town.off_button],Vector2.RIGHT)
			_shift(52.0)
		return
	if town.edit:
		if town.edit.chosen != null and town.edit.from_box >= 0:
			_say("끌어서 자리를 잡고\n✓를 눌러 놓아요")
			bubble.position.y = sim.SH-bubble.size.y-8.0
			_placing([town.edit.accept,_named(town.edit.panel,"회전")],[town.edit.stash,town.edit.sell])
			_point(town.edit.accept,Vector2.DOWN)
		# 빈자리가 없으면 기존 가구를 옮기거나 보관할 수 있게 둔다.
		return
	if town.state.first_home == "placed":
		_say("이제 출근해요",true)
		_force([_named(town.home_hud,"출근하기")],Vector2.RIGHT)
	elif town.store and town.store.visible:
		var card: Control = town.store.find_child("bedding",true,false)
		if card:
			(card.get_parent().get_parent().get_parent() as ScrollContainer).ensure_control_visible(card)
			_say("선물 받은 이불을 깔아 볼까요?",true)
			_force([card],Vector2.DOWN)
	else:
		_say("가구를 눌러요",true)
		_force([_named(town.home_hud,"가구")],Vector2.DOWN)

func left_home() -> void:
	if not town.waiting_home() or town.state.first_home != "placed": return
	running = false
	town.state.first_home = ""
	sim.decor.guide.done.home = true
	_quiet_down()

# 창이 바뀐 직후 연달아 누를 때도 새 단계의 버튼만 허용한다.
func _input(e: InputEvent) -> void:
	if not town or not town.waiting_home(): return
	if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed: _step()
	super(e)

func _process(dt: float) -> void:
	if finished():
		if bubble.visible: _quiet_down()
		return
	clock += dt
	tick -= dt
	if tick <= 0.0:
		tick = 0.15
		_step()
	elif arrow.visible: _bob()
