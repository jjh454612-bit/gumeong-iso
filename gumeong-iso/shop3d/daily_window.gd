extends ColorRect
# 일일보상 창 (대표님 2026-12-25: 도전과제와 따로). 메뉴 버튼 왼쪽 선물상자를 누르면 열린다. 내용은 daily.gd
const UIArt = preload("res://shop3d/ui_art.gd")
var sim
var board: Control
var body: Control

func setup(game) -> void:
	sim = game
	hide()
	theme = sim.mode_btn.theme
	color = sim.Storefront.DIM
	sim.center_overlay(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	board = Control.new()
	add_child(board)
	UIArt.place(board,sim.SH,194)
	var heading: Label = sim._sheet_header(board,"일일보상",hide)
	body = Control.new()
	body.position = Vector2(16,24)
	body.size = Vector2(352,194)
	board.add_child(body)
	UIArt.dress(board,heading)

func open() -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	sim.goals.daily.draw(body,func():
		open()
		sim.goals.refresh_alert())
	show()
	move_to_front()
	UIArt.CornerText.center(body)
