extends RefCounted

const Art = preload("res://shop3d/ui_art.gd")
var shop
var sim
var panel := Control.new()
var title: Label
var up: Button
var down: Button
var motion: Tween

func setup(game) -> void:
	shop=game
	sim=game.sim
	game.get_node("HUD").add_child(panel)
	panel.size=Vector2(50,136)
	panel.clip_contents=true
	var bg := Panel.new()
	bg.size=Vector2(64,136)
	bg.add_theme_stylebox_override("panel",Art.track())
	bg.modulate=Color(0,0,0,0.68)
	panel.add_child(bg)
	up=Art.picture_button(panel,Art.UP,Rect2(11,11,28,28),"위층",11)
	down=Art.picture_button(panel,Art.DOWN,Rect2(11,97,28,28),"아래층",11)
	for b in [up,down]:
		b.pressed.connect(change.bind(1 if b==up else -1))
	title=sim._catalog_caption(panel,"1층",Rect2(0,50,50,36),19)
	title.add_theme_font_override("font",preload("res://fonts/jua_centered.tres"))
	title.add_theme_color_override("font_color",Color.WHITE)
	refresh()

func change(direction: int) -> void:
	var next := clampi(sim.current_floor+direction,lowest(),sim.merchant.floors)
	if next==sim.current_floor: return
	if sim.edit_mode:
		if not shop.layout.error.is_empty(): return
		shop.layout.reset_selection()
	go(next)

## 지하 1층은 주차장이 생긴 가게에만
func lowest() -> int: return 0 if shop.front.underground and not sim.edit_mode else 1

func go(next: int) -> void:
	var under: bool=next==0 or sim.current_floor==0
	sim.current_floor=next
	if under:
		if motion: motion.kill()
		var before: float=shop.camera_lift
		shop.camera_lift=shop.floor_height()
		shop.free_pan=Vector3.ZERO
		shop.pan=Vector3.ZERO
		shop.camera.position.y+=shop.camera_lift-before
		shop.front.underground.basement.show_level(next==0)
		if next>0:
			for f in sim.furniture: f.model.visible=sim.occupies(f,next)
		shop.front.update_levels()
		refresh()
		return
	shop.front.wanted_up=false
	shop.front.update_levels()
	if motion: motion.kill()
	if sim.edit_mode:
		shop.camera_lift=shop.floor_height()
		shop.layout.apply_edit_cam()
		shop.layout.refresh_grid()
		shop.layout.show_spaces()
	else:
		motion=shop.create_tween().set_ignore_time_scale(true)
		motion.tween_property(shop,"camera_lift",shop.floor_height(),0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	refresh()

func refresh() -> void:
	panel.visible=shop.town.dept==null and (sim.merchant.floors>1 or lowest()==0) and not shop.layout.upgrade.visible and not shop.layout.upgrade.other_window_open() and not sim.records.visible
	if not panel.visible: return
	var size: Vector2=shop.get_viewport().get_visible_rect().size
	panel.position=Vector2(size.x-panel.size.x,(size.y-panel.size.y)*0.5).round()
	var off: Button = shop.town.off_button
	if off and off.visible:
		panel.position.y = minf(panel.position.y,off.get_global_rect().position.y-panel.size.y-4)
	title.text="%d층" % sim.current_floor if sim.current_floor>0 else "지하"
	up.disabled=sim.current_floor==sim.merchant.floors
	down.disabled=sim.current_floor==lowest()
	for b in [up,down]: b.modulate.a=0.28 if b.disabled else 1.0
