extends Node2D
## 구멍가게 키우기 — 아이소메트릭 시험판
## 내부는 (열 c, 행 r) 칸, 화면에서만 마름모로 바꾼다. 그림은 2배 밀도라 원래 크기 그대로 1배로 보여 준다.
##   c 가 커지면 화면 오른아래, r 이 커지면 화면 왼아래. (0,0) 칸이 맨 위.
##   뒤쪽 두 벽: 왼쪽 벽은 c=0 칸들의 왼위 모서리(/ 모양), 오른쪽 벽은 r=0 칸들의 오른위 모서리(\ 모양).
##   입구는 앞쪽(안 보이는 벽, r=6 가장자리)에 있고, 그 앞으로 인도(r=7·8)와 차도(r=9~11)가 c 방향으로 지나간다.

var COLS := 7   # 편의점 확장 뒤 9 (merchant.EXTRA_COLS)
const ROWS := 7
var first_row := 0
const TW := 64.0          # 바닥 한 칸 가로 (화면 픽셀)
const TH := 32.0          # 바닥 한 칸 세로
const DOOR := Vector2i(3, 7)   # 가게 입구 바로 밖 인도 칸 (안쪽은 (3, 6))
const WALK_R := 7.6            # 지나가는 동물이 걷는 인도 줄
const TRUCK_R := 9.6           # 택배 차가 달리는 차선
const STREET_C := [-9, 15]     # 인도·차도의 양 끝 (화면 밖)
const SPEED := 1.7        # 손님 걸음 (칸/초)

## 구멍가게 물건 (기존 게임 값 그대로)
const ITEMS := [
	{"id": "candy", "name": "사탕", "cost": 50, "price": 100},
	{"id": "pen", "name": "볼펜", "cost": 140, "price": 350},
	{"id": "eraser", "name": "지우개", "cost": 150, "price": 300},
	{"id": "note", "name": "노트", "cost": 400, "price": 800},
	{"id": "drink", "name": "음료수", "cost": 500, "price": 900},
	{"id": "icecream", "name": "아이스크림", "cost": 400, "price": 800},
	{"id": "mechpencil", "name": "샤프", "cost": 240, "price": 400},
	{"id": "snack", "name": "과자", "cost": 600, "price": 1000},
	{"id": "top", "name": "팽이", "cost": 720, "price": 1200},
	{"id": "cardpack", "name": "장난감 카드팩", "cost": 1200, "price": 2000},
	{"id": "recorder", "name": "리코더", "cost": 1500, "price": 2500},
	{"id": "soccerball", "name": "축구공", "cost": 1800, "price": 3000},
	{"id": "boardgame", "name": "보드게임", "cost": 2100, "price": 3500},
	{"id": "xylophone", "name": "실로폰", "cost": 2400, "price": 4000},
	{"id": "melodica", "name": "멜로디언", "cost": 3000, "price": 5000},
	{"id": "rccar", "name": "RC카", "cost": 4200, "price": 7000},
	{"id": "jjondeugi", "name": "쫀드기", "cost": 60, "price": 120},
	{"id": "dalgona", "name": "달고나", "cost": 60, "price": 120},
	{"id": "apollo", "name": "아폴로", "cost": 80, "price": 160},
	{"id": "ppopai", "name": "뽀빠이", "cost": 100, "price": 200},
	{"id": "ttakji", "name": "딱지", "cost": 100, "price": 200},
	{"id": "marbles", "name": "구슬", "cost": 150, "price": 300},
	{"id": "gonggi", "name": "공기놀이", "cost": 200, "price": 400},
	{"id": "paperdoll", "name": "종이인형", "cost": 250, "price": 500},
	{"id": "yoyo", "name": "요요", "cost": 300, "price": 600},
	{"id": "bubbles", "name": "비눗방울", "cost": 150, "price": 300},
	{"id": "gum", "name": "껌", "cost": 60, "price": 120},
	{"id": "ramen", "name": "라면", "cost": 500, "price": 1000},
]
## 빈 매대(shelf_empty.png 88x114) 위 진열 칸 9개: 아이콘 바닥 가운데 좌표 (코덱스 측정). 0번부터 그린다(뒤 → 앞)
## 완전 꽉꽉: 층마다 앞뒤 두 줄 × 8개, 층 3개 = 48칸
## 매대 하나에 두 가지 상품을 10개씩 (그림은 늘 가득 찬 매대, 재고는 하단 발주 창에서 본다)
const SHELF_CAP := 20
const ANIMALS := ["cat", "bear", "rabbit", "dog", "hamster", "penguin"]

## 그림 기준점 (저장 그림 픽셀 기준, 코덱스 규격 × 2)
const ANCHOR := {
	"floor": Vector2(32, 16), "wall_left": Vector2(16, 88), "wall_right": Vector2(16, 88),
	"wall_door": Vector2(16, 88), "shelf": Vector2(22, 45), "counter": Vector2(21, 35), "fridge": Vector2(28, 101),
}

## 바깥 그림 (art/out, 코덱스 규격) 기준점
const OUT_ANCHOR := {
	"grass": Vector2(32, 16), "walk": Vector2(32, 16), "curb": Vector2(32, 16), "road": Vector2(32, 16), "road_line": Vector2(32, 16),
	"tree": Vector2(52, 126), "bush": Vector2(20, 26), "flower": Vector2(12, 28), "bench": Vector2(36, 30),
	"parasol": Vector2(35, 61), "freezer": Vector2(26, 41), "lamp": Vector2(31, 115), "mailbox": Vector2(16, 52),
	"truck_front": Vector2(48, 56), "truck_back": Vector2(48, 57), "mat": Vector2(20, 10), "aboard": Vector2(14, 29),
}
var tex := {}
var world: Node2D           # Y 정렬되는 물건·손님
var floor_layer: Node2D
var cam: Camera2D
var astar := AStarGrid2D.new()
var money := 1500  # 시작 돈: 진열대 500원 + 사탕 20개(50원×20) (대표님)
var mode := ""               # "" 영업 / "edit" 배치
## pending은 아직 도착하지 않은 물량
const FIRST_LOAD := 10
var selected_product := ""
var order_scroll: ScrollContainer
# 발주 창 어디서든 위아래로 끌면 목록이 움직인다 (대표님: 스크롤 잘 안 됨)
var order_touch := false
var order_dragged := false
var order_from := Vector2.ZERO
var order_speed := 0.0
var order_fling: Tween
var order_block_until := 0
const DELIVERY_TIME := 5.0
var pending := {}
var order_panel: Control
var order_rows := {}
const LEVEL_THRESHOLDS := [50, 150, 400, 1000, 2500]
var units_sold := {}

func product_level(id: String) -> int:
	var sold: int = units_sold.get(id, 0)
	var level := 1
	for threshold in LEVEL_THRESHOLDS:
		if sold <= threshold: break
		level += 1
	return level

func sale_price(it: Dictionary) -> int:
	return roundi(it.price * (1.0 + 0.1 * (product_level(it.id) - 1)))

func _complete_sale(it: Dictionary, cell: Vector2) -> void:
	var amount := sale_price(it)
	money += amount
	var sold: int = units_sold.get(it.id, 0)
	units_sold[it.id] = sold + 1
	_sale_reward(amount, cell, sold in LEVEL_THRESHOLDS)
var money_label: Label
var mode_btn: Button
var hint_label: Label

## 가구: {kind, cell, node}
var furniture: Array = []
var counter_cell := Vector2i(1, 4)
## 가구가 차지하는 칸 (뒤집지 않았을 때). 뒤집으면 가로세로가 바뀐다 (= 90도 회전)
const SIZE := {"shelf": Vector2i(1, 1), "counter": Vector2i(1, 1), "fridge": Vector2i(1, 1)}
## 손님이 서는 앞쪽 방향 (뒤집지 않았을 때): 매대는 물건이 오른아래(c+), 계산대는 왼아래(r+)를 본다
const FRONT := {"shelf": Vector2i(1, 0), "counter": Vector2i(0, 1), "fridge": Vector2i(1, 0)}
var customers: Array = []
var spawn_t := 1.0

var edit_mode := false
var picked = null            # 배치에서 들어 올린 가구
var dragging := false
var drag_from := Vector2.ZERO
var drag_moved := 0.0

var autotest := false

func _ready() -> void:
	autotest = "autotest" in OS.get_cmdline_user_args()
	randomize()
	_load_textures()
	RenderingServer.set_default_clear_color(Color("2b2635"))
	floor_layer = Node2D.new(); floor_layer.z_index = -10; add_child(floor_layer)
	world = Node2D.new(); world.y_sort_enabled = true; add_child(world)
	cam = Camera2D.new(); add_child(cam)
	cam.position = cellf_pos(Vector2(4.0, 5.5))   # 가게와 앞 인도·차도가 함께 보이게
	_build_room()
	_initial_furniture()
	_add_owner()
	_rebuild_nav()
	_pick_weather()
	_build_ui()

func _initial_furniture() -> void:
	# 매대 4개: 칸 좌표, 놓을 상품 두 가지 (처음엔 가득)
	for sh in [[Vector2i(2, 1), "candy", "pen"], [Vector2i(2, 2), "eraser", "note"],
			[Vector2i(5, 3), "snack", "drink"], [Vector2i(5, 4), "ramen", "icecream"]]:
		var f := _add_furniture("shelf", sh[0])
		for i in SHELF_CAP: f.slots[i] = sh[1] if i < SHELF_CAP / 2 else sh[2]
		f.want = f.slots.duplicate()
	_add_furniture("fridge", Vector2i(0, 0))   # 안쪽 구석, 왼쪽 벽에 붙임
	_add_furniture("counter", counter_cell)

func _load_textures() -> void:
	for k in ["floor", "wall_left", "wall_right", "wall_door", "fridge"]:
		tex[k] = load("res://art/%s.png" % k)
	tex["shelf"] = load("res://art/shelf_full.png")      # 제미나이가 처음 그린 가득 찬 매대 (1칸)
	tex["counter"] = load("res://art/counter_small.png")
	for k in OUT_ANCHOR: tex[k] = load("res://art/out/%s.png" % k)
	for it in ITEMS:
		var path := "res://art/items_iso/%s.png" % it.id
		tex["item_" + it.id] = load(path if ResourceLoader.exists(path) else "res://art/blender_ui/%s.png" % it.id)
	for a in ANIMALS:
		for d in ["front", "back", "side"]:
			for f in 2:
				var p := "res://art/chars/%s_%s_w%d.png" % [a, d, f]
				if ResourceLoader.exists(p): tex["%s_%s_%d" % [a, d, f]] = load(p)

# ---------- 좌표 ----------
func cell_pos(c: Vector2i) -> Vector2:
	return Vector2((c.x - c.y) * TW * 0.5, (c.x + c.y) * TH * 0.5)

func cellf_pos(c: Vector2) -> Vector2:
	return Vector2((c.x - c.y) * TW * 0.5, (c.x + c.y) * TH * 0.5)

func pos_cell(p: Vector2) -> Vector2i:
	var a := p.x / (TW * 0.5); var b := p.y / (TH * 0.5)
	return Vector2i(roundi((a + b) * 0.5), roundi((b - a) * 0.5))

func in_room(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= first_row and c.x < COLS and c.y < ROWS

func _sprite(key: String, at: Vector2, parent: Node) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex[key]; s.centered = false; s.offset = -(ANCHOR[key] if ANCHOR.has(key) else OUT_ANCHOR[key])
	s.position = at
	parent.add_child(s)
	return s

# ---------- 방 ----------
func _build_room() -> void:
	for r in ROWS:
		for c in COLS:
			_sprite("floor", cell_pos(Vector2i(c, r)), floor_layer)
	# 벽은 바닥 바로 위 층에 (늘 물건·손님보다 뒤)
	var walls := Node2D.new(); walls.z_index = -5; add_child(walls)
	for r in ROWS:   # 왼쪽 벽: c=0 칸의 왼위 모서리 가운데
		_sprite("wall_left", cell_pos(Vector2i(0, r)) + Vector2(-TW * 0.25, -TH * 0.25), walls)
	for c in COLS:   # 오른쪽 벽: r=0 칸의 오른위 모서리 가운데
		_sprite("wall_right", cell_pos(Vector2i(c, 0)) + Vector2(TW * 0.25, -TH * 0.25), walls)
	_build_outside()

## 가게 바깥: 잔디, 인도(r=7·8), 차도(r=9~11, 가운데 점선), 그 너머 잔디
func _build_outside() -> void:
	var ground := Node2D.new(); ground.z_index = -11; add_child(ground)
	for sum in range(-14, 30):     # 뒤(위)에서 앞(아래) 순서로 깔아야 두께가 겹치지 않는다
		for c in range(-9, 16):
			var r := sum - c
			if r < -6 or r > 15: continue
			if in_room(Vector2i(c, r)): continue
			var k := "grass"
			if r == 7: k = "walk"
			elif r == 8: k = "curb"
			elif r == 10: k = "road_line"
			elif r == 9 or r == 11: k = "road"
			_sprite(k, cell_pos(Vector2i(c, r)), ground)
	var back := Node2D.new(); back.z_index = -6; back.y_sort_enabled = true; add_child(back)   # 벽 뒤 소품
	for p in [["tree", -2, 1], ["bush", -1, 4], ["flower", -1, 6], ["tree", 3, -2], ["bush", 6, -1], ["lamp", -1, 2]]:
		_sprite(p[0], cell_pos(Vector2i(p[1], p[2])), back)
	# 가게 앞 인도와 길 건너 (손님·차와 함께 Y 정렬)
	for p in [["mat", 3, 7], ["aboard", 4, 7], ["freezer", 1, 7], ["bench", 6, 7], ["flower", 0, 7], ["mailbox", -2, 7],
			["lamp", 8, 7], ["tree", 9, 3], ["parasol", 8, 5], ["bush", 8, 1], ["tree", -3, 13], ["flower", 4, 13],
			["bush", 1, 12], ["flower", 7, 12], ["bush", 10, 12], ["bush", -1, 12]]:
		var sp := _sprite(p[0], cell_pos(Vector2i(p[1], p[2])), world)
		if p[0] == "mat": sp.z_index = -1

func _add_furniture(kind: String, cell: Vector2i, flip := false) -> Dictionary:
	var f := {"kind": kind, "cell": cell, "flip": flip}
	f.node = _sprite(kind, Vector2.ZERO, world)
	if kind == "shelf":
		f.slots = []
		for i in SHELF_CAP: f.slots.append("")
	_place_node(f)
	furniture.append(f)
	return f

func _fsize(f) -> Vector2i:
	var s: Vector2i = SIZE[f.kind]
	return Vector2i(s.y, s.x) if f.flip else s

func _ffront(f) -> Vector2i:
	var d: Vector2i = FRONT[f.kind]
	return Vector2i(d.y, d.x) if f.flip else d

func _fcells(f, at = null, flip = null) -> Array:
	var keep: bool = f.flip
	if flip != null: f.flip = flip
	var sz := _fsize(f)
	f.flip = keep
	var base: Vector2i = f.cell if at == null else at
	var out: Array = []
	for i in sz.x:
		for j in sz.y: out.append(base + Vector2i(i, j))
	return out

## 그림 기준점 = 차지한 칸들 가운데. 뒤집기는 좌우 반전.
func _place_node(f) -> void:
	var sz := _fsize(f)
	f.node.position = cellf_pos(Vector2(f.cell) + Vector2(sz - Vector2i.ONE) * 0.5)
	f.node.flip_h = f.flip

## 그림은 늘 가득 찬 매대. 완전히 비면 살짝 어둡게만 한다
func _refresh_shelf(f) -> void:
	f.node.modulate = Color(0.55, 0.55, 0.6) if _stocked_slots(f).is_empty() else Color.WHITE

func _item(id: String) -> Dictionary:
	for it in ITEMS:
		if it.id == id: return it
	return {}

func _stocked_slots(f) -> Array:
	var out: Array = []
	for i in f.slots.size():
		if f.slots[i] != "": out.append(i)
	return out

func _stocked_shelves() -> Array:
	return furniture.filter(func(f): return f.has("slots") and _stocked_slots(f).size() > 0)

func _add_owner() -> void:
	# 주인 고양이는 계산대 뒤(왼위) 칸에 서 있다
	var s := Sprite2D.new()
	s.texture = tex.get("cat_front_0"); s.centered = false
	s.offset = Vector2(-13, -29)
	s.position = cell_pos(_owner_cell())
	s.name = "Owner"
	world.add_child(s)

func _furn_at(c: Vector2i, skip = null):
	for f in furniture:
		if f != skip and c in _fcells(f): return f
	return null

## 손님이 서서 고르는 칸: 가구 앞(오른아래 또는 왼아래) 중 빈 칸
func _stand_cell(f) -> Vector2i:
	var fr := _ffront(f)
	var cells := _fcells(f)
	for c0 in cells:   # 앞쪽 칸 먼저
		var c: Vector2i = c0 + fr
		if in_room(c) and not astar.is_point_solid(c): return c
	if f.kind == "counter": return Vector2i(-99, -99)
	for c0 in cells:   # 매대는 앞이 막혔으면 옆에서라도
		for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]:
			var c: Vector2i = c0 + d
			if in_room(c) and not astar.is_point_solid(c): return c
	return Vector2i(-99, -99)

func _owner_cell() -> Vector2i:
	return counter_cell - FRONT["counter"]    # 계산대 뒤쪽 칸

# ---------- 길 찾기 ----------
func _rebuild_nav() -> void:
	astar.region = Rect2i(0, first_row, COLS, ROWS + 1 - first_row)    # r = 7 줄은 가게 밖 인도 (입구 앞 한 칸만 통함)
	astar.cell_size = Vector2.ONE
	# 가구 모서리를 대각선으로 비집고 지나가지 않도록, 양쪽 인접 칸이
	# 모두 비어 있을 때만 대각선 길을 허용한다.
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	# 격자 크기가 같으면 update()가 이전 배치의 장애물을 지우지 않는다.
	astar.fill_solid_region(astar.region, false)
	for c in COLS:
		if c != DOOR.x: astar.set_point_solid(Vector2i(c, ROWS), true)
	for f in furniture:
		for c in _fcells(f): astar.set_point_solid(c, true)
	astar.set_point_solid(_owner_cell(), true)

func _path(a: Vector2i, b: Vector2i) -> Array:
	if astar.is_point_solid(b): return []
	return Array(astar.get_id_path(a, b))

## 문에서 계산대와 모든 매대까지 갈 수 있는지
func _layout_ok() -> bool:
	var door := DOOR
	for f in furniture:
		var s := _stand_cell(f)
		if s.x < -50 or _path(door, s).is_empty(): return false
	return true

# ---------- 손님 ----------
## 인도 한쪽 끝에서 동물이 나타나 지나간다. 입구 앞에서 일부는 가게로 들어온다
func _spawn_customer() -> void:
	var a: String = ANIMALS[randi() % ANIMALS.size()]
	var s := Sprite2D.new(); s.centered = false; s.offset = Vector2(-13, -29)
	world.add_child(s)
	var from_left := randf() < 0.5
	var c0: float = STREET_C[0] if from_left else STREET_C[1]
	var c1: float = STREET_C[1] if from_left else STREET_C[0]
	var cu := {"animal": a, "node": s, "cell": Vector2i(int(c0), 8), "pos": Vector2(c0, WALK_R),
		"path": [Vector2(DOOR.x, WALK_R)], "state": "pass", "end": c1, "wait": 0.0, "shelf": null, "item": null, "t": 0.0}
	customers.append(cu)

func _inside_count() -> int:
	return customers.filter(func(cu): return not cu.state in ["pass", "away", "to_seat", "rest", "return_walk"]).size()

func _go(cu: Dictionary, target: Vector2i) -> void:
	var p := _path(cu.cell, target)
	if p.size() > 0: p.remove_at(0)
	cu.path = p
	if p.is_empty() and cu.cell != target: cu.state = "exit"; cu.path = _path(cu.cell, DOOR)

func _walk_step(_cu: Dictionary, to: Vector2, step: float) -> Vector2:
	return to.limit_length(step)

func _update_customer(cu: Dictionary, dt: float) -> bool:
	cu.t += dt
	var s: Sprite2D = cu.node
	var moving := false
	if cu.path.size() > 0:
		var nxt: Vector2 = Vector2(cu.path[0])
		var cur: Vector2 = cu.pos
		var to: Vector2 = Vector2(nxt) - cur
		var step := SPEED * dt
		var dir: Vector2 = to.sign()
		var motion := _walk_step(cu, to, step)
		if motion.is_equal_approx(to):
			cu.pos = nxt; cu.cell = Vector2i(roundi(nxt.x), roundi(nxt.y)); cu.path.remove_at(0)
		else:
			cu.pos += motion
		moving = true
		# 방향: c+ 오른아래·r+ 왼아래 = 앞모습, c- 왼위·r- 오른위 = 뒷모습 (좌우는 뒤집기로)
		if dir.x > 0: cu.face = ["front", false]
		elif dir.y > 0: cu.face = ["front", true]
		elif dir.x < 0: cu.face = ["back", true]
		elif dir.y < 0: cu.face = ["back", false]
	var face: Array = cu.get("face", ["front", false])
	var fr := (int(cu.t * 6.0) % 2) if moving else 0
	s.texture = tex.get("%s_%s_%d" % [cu.animal, face[0], fr], tex.get("%s_front_0" % cu.animal))
	s.flip_h = face[1]
	s.position = cellf_pos(cu.pos)
	if moving: return true
	# 도착했을 때 할 일
	match cu.state:
		"pass":   # 입구 앞에 왔다: 들어갈까 그냥 지나갈까
			var shelves := _stocked_shelves()
			if mode == "" and not shelves.is_empty() and _inside_count() < 4 and randf() < 0.55:
				cu.shelf = shelves[randi() % shelves.size()]
				cu.state = "enter"; cu.path = [Vector2(DOOR)]
			else:
				cu.state = "away"; cu.path = [Vector2(cu.end, WALK_R)]
		"enter":
			cu.state = "in"; _go(cu, _stand_cell(cu.shelf))
		"away":
			s.queue_free(); return false
		"exit":   # 입구 밖으로 나와서 인도를 따라 떠남
			cu.state = "away"; cu.path = [Vector2(DOOR.x, WALK_R), Vector2(cu.end, WALK_R)]
		"in":
			cu.state = "pick"; cu.wait = 1.0
		"pick":
			cu.wait -= dt
			if cu.wait <= 0:
				var left := _stocked_slots(cu.shelf)
				if left.is_empty():
					var others := _stocked_shelves()
					if others.is_empty():
						_float_text("텅 비었네…", s.position + Vector2(0, -36), Color("c9c4cf"))
						_left_empty(cu)
						cu.state = "exit"; cu.path = _path(cu.cell, DOOR)
						if cu.path.size() > 0: cu.path.remove_at(0)
					else:
						cu.shelf = others[randi() % others.size()]; cu.state = "in"; _go(cu, _stand_cell(cu.shelf))
				else:
					var slot: int = left[randi() % left.size()]
					cu.item = _item(cu.shelf.slots[slot])
					_take_product(cu, slot)
					_refresh_ui()     # 진열대에서 하나 집어 감
					_float_text(cu.item.name, s.position + Vector2(0, -36), Color("fff3c4"))
					cu.state = "topay"; _go(cu, _stand_cell(_counter()))
		"topay":
			cu.state = "pay"; cu.wait = 1.5  # 계산 1.5초 (대표님: 민첩 100점이면 최대 1초 단축)
		"pay":
			cu.wait -= dt
			if cu.wait <= 0:
				_complete_sale(cu.item, cu.pos)
				_refresh_ui()
				cu.state = "exit"; cu.path = _path(cu.cell, DOOR)
				if cu.path.size() > 0: cu.path.remove_at(0)

	return true

## 물건이 하나도 없어 빈손으로 나가는 손님 (3D 판은 기록·평점에 남김)
func _left_empty(_cu: Dictionary) -> void:
	pass

func _take_product(cu: Dictionary, slot: int) -> void:
	cu.shelf.slots[slot] = ""
	_refresh_shelf(cu.shelf)

func _counter():
	for f in furniture:
		if f.kind == "counter": return f
	return null

func _process(dt: float) -> void:
	if mode == "":
		spawn_t -= dt
		if spawn_t <= 0 and customers.size() < 9:
			spawn_t = randf_range(1.5, 3.5)
			_spawn_customer()
	var alive: Array = []
	for cu in customers:
		if _update_customer(cu, dt): alive.append(cu)
	customers = alive
	_tick_orders(dt)
	_tick_calendar(dt)
	if order_panel and order_panel.visible and not pending.is_empty(): _refresh_ui()
	if autotest: _autotest_step(dt)

# ---------- 발주 창 끌어서 스크롤 ----------
func _input(e: InputEvent) -> void:
	if order_panel == null or not order_panel.visible: return
	if e is InputEventScreenTouch and e.index == 0:
		if e.pressed:
			var local: Vector2 = order_panel.make_input_local(e).position
			order_touch = Rect2(Vector2.ZERO, order_panel.size).has_point(local)
			order_dragged = false
			order_from = local
			order_speed = 0.0
			if order_touch and order_fling: order_fling.kill()
		elif order_touch:
			order_touch = false
			if order_dragged:
				# 끌다가 뗀 손가락으로 버튼이 눌리지 않게
				order_block_until = Time.get_ticks_msec() + 120
				if absf(order_speed) > 120.0:
					var goal := order_scroll.scroll_vertical - order_speed*0.32
					order_fling = create_tween()
					order_fling.tween_property(order_scroll,"scroll_vertical",int(goal),0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	elif e is InputEventScreenDrag and e.index == 0 and order_touch:
		var local: InputEventScreenDrag = order_panel.make_input_local(e)
		if not order_dragged and absf(local.position.y - order_from.y) > 9.0:
			order_dragged = true
		if order_dragged:
			order_scroll.scroll_vertical -= int(round(local.relative.y))
			var ratio: float = local.relative.y/e.relative.y if absf(e.relative.y) > 0.01 else 1.0
			order_speed = e.velocity.y*ratio

func _order_tap(action: Callable) -> void:
	if order_dragged or Time.get_ticks_msec() < order_block_until: return
	action.call()

# ---------- 배치 (매대 옮기기) ----------
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			dragging = true; drag_from = e.position; drag_moved = 0.0
		else:
			dragging = false
			if drag_moved < 8.0: _tap(get_canvas_transform().affine_inverse() * e.position)
	elif e is InputEventScreenDrag and dragging:
		drag_moved += e.relative.length()
		cam.position -= e.relative / cam.zoom
		cam.position = cam.position.clamp(Vector2(-380, -60), Vector2(380, 420))

func _tap(world_pos: Vector2) -> void:
	var c := pos_cell(world_pos)
	if mode != "edit": return
	if picked == null:
		var f = _furn_at(c)
		if f and f.kind == "shelf":
			picked = f; f.node.modulate = Color(1, 1, 1, 0.55)
			_hint("놓을 바닥을 누르세요 (매대를 다시 누르면 회전)")
		return
	# 들어 올린 매대를 다시 누르면 제자리에서 회전
	if c in _fcells(picked):
		if _try_place(picked, picked.cell, not picked.flip): _hint("돌렸어요! 놓을 바닥을 누르거나 나가기")
		return
	if _try_place(picked, c, picked.flip):
		picked.node.modulate = Color.WHITE
		picked = null
		_hint("옮겼어요! 다른 매대를 누르세요")

## 가구를 at 칸에(flip 방향으로) 놓아 본다. 안 되면 원래대로 두고 false
func _try_place(f, at: Vector2i, flip: bool) -> bool:
	for c in _fcells(f, at, flip):
		if not in_room(c) or _furn_at(c, f) != null or c == _owner_cell():
			_hint("거기는 놓을 수 없어요"); return false
	var old_cell: Vector2i = f.cell; var old_flip: bool = f.flip
	f.cell = at; f.flip = flip
	_rebuild_nav()
	if not _layout_ok():
		f.cell = old_cell; f.flip = old_flip; _rebuild_nav()
		_hint("손님 길이 막혀요"); return false
	_place_node(f)
	return true

func _toggle_edit() -> void:
	_set_mode("" if mode == "edit" else "edit")

func _set_mode(m: String) -> void:
	mode = m
	edit_mode = m == "edit"
	if picked: picked.node.modulate = Color.WHITE; picked = null
	if m == "edit":
		for cu in customers: cu.node.queue_free()
		customers.clear()
	mode_btn.visible = m == "edit"
	_hint({"edit": "옮길 매대를 누르세요"}.get(m, ""))

## 그 상품이 놓일 수 있는 칸 수 (매대마다 정해진 자리)
func _max_count(id: String) -> int:
	var n := 0
	for f in furniture:
		if f.has("want"):
			for x in f.want: if x == id: n += 1
	return n

func _order(id: String) -> void:
	if pending.has(id) or _max_count(id) == 0: return
	selected_product = "" if selected_product == id else id
	_refresh_ui()
	if selected_product != "":
		await get_tree().process_frame
		if selected_product == id: order_scroll.ensure_control_visible(order_rows[id].card)

func _affordable(id: String) -> int:
	return maxi(0,floori(float(money) / _item(id).cost))

func _order_amount(id: String, option: int) -> int:
	var space := maxi(0, _max_count(id) - _stock_count(id))
	return mini(space, _affordable(id) if option == 0 else option)

func _place_order(id: String, option: int) -> void:
	if selected_product != id or pending.has(id) or _max_count(id) == 0: return
	if option not in [10, 20, 0]: return
	var n := _order_amount(id, option)
	var it := _item(id)
	var cost: int = n * it.cost
	if n <= 0 or money < cost: return
	money -= cost
	pending[id] = {"amount":n, "remaining":n, "time":DELIVERY_TIME, "free":false}
	selected_product = ""
	_send_truck()
	_price_hint("%s %d개 발주!" % [it.name, n], -cost)
	_refresh_ui()

func _put_stock(id: String, count: int) -> int:
	for f in furniture:
		if count <= 0: break
		if not f.has("slots"): continue
		var changed := false
		for j in f.slots.size():
			if f.want[j] == id and f.slots[j] == "":
				f.slots[j] = id
				changed = true
				count -= 1
				if count == 0: break
		if changed: _refresh_shelf(f)
	return count

func _receive(id: String) -> void:
	var excess := _put_stock(id, pending[id].remaining)
	if not pending[id].free: money += excess * _item(id).cost
	pending.erase(id)
	_refresh_ui()

var trucks: Array = []
const TRUCK_WAIT := 1.4
func _send_truck() -> void:
	var sp := _sprite("truck_front", Vector2.ZERO, world)
	var dist: float = DOOR.x - STREET_C[0]
	trucks.append({"node": sp, "c": float(STREET_C[0]), "speed": dist / DELIVERY_TIME, "wait": TRUCK_WAIT})
	sp.position = cellf_pos(Vector2(STREET_C[0], TRUCK_R))

func _tick_trucks(dt: float) -> void:
	for t in trucks.duplicate():
		if t.c < DOOR.x or t.wait <= 0:
			t.c += t.speed * dt * (1.0 if t.c < DOOR.x else 1.6)
			if t.c >= DOOR.x and t.wait > 0: t.c = float(DOOR.x)
		else:
			t.wait -= dt
		t.node.position = cellf_pos(Vector2(t.c, TRUCK_R))
		if t.c > STREET_C[1]:
			t.node.queue_free(); trucks.erase(t)

func _tick_orders(dt: float) -> void:
	_tick_trucks(dt)
	for id in pending.keys():
		pending[id].time -= dt
		if pending[id].time <= 0: _receive(id)

# ---------- 화면 글자 ----------
## 화면 높이(폰마다 다름: 가로 360 고정, 세로는 늘어남)와 상단 안전 영역(카메라·상태줄) 높이
var SH := 640.0
const BOT_H := 90.0
const DROP_W := 132.0
const MENU_ENTRIES := [
	["note","물품 연구"], ["06_rating","평점"], ["menu_guest","손님"],
	["menu_record","기록"], ["menu_setting","설정"], ["menu_staff","직원 고용"],
	["menu_decor","배치"]
]
const DROP_STEP := 33
const DROP_H := 18.0 + DROP_STEP * len(MENU_ENTRIES)
const SAFE_MIN := 28.0  # 폰 카메라·상태줄 자리로 상단에 늘 비워 두는 최소 높이   # 하단 나무 바 높이
var SAFE := 0.0

func _screen_metrics() -> void:
	SH = get_viewport().get_visible_rect().size.y
	SAFE = 0.0
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var win := DisplayServer.window_get_size()
		if win.x > 0: SAFE = safe.position.y * 360.0 / win.x
	SAFE = maxf(SAFE, SAFE_MIN)   # 카메라 높이를 못 읽거나 컴퓨터에서도 늘 이만큼은 비워 둔다
	for a in OS.get_cmdline_user_args():   # 시험용으로 바꿀 때: -- safe=40
		if a.begins_with("safe="): SAFE = float(a.substr(5))

func _build_ui() -> void:
	_screen_metrics()
	var ui := CanvasLayer.new(); add_child(ui)
	var font: FontFile = load("res://fonts/NanumGothicBold.ttf")
	var theme := Theme.new(); theme.default_font = font; theme.default_font_size = 16
	_build_hud(ui, theme)
	_build_order_ui(ui, theme)
	# 배치 중에만 보이는 '나가기' 버튼 (배치는 메뉴에서 시작)
	mode_btn = Button.new(); mode_btn.theme = theme; mode_btn.text = "나가기"; mode_btn.focus_mode = Control.FOCUS_NONE
	mode_btn.position = Vector2(120, SH - 120); mode_btn.size = Vector2(120, 44); _gold_btn(mode_btn)
	mode_btn.pressed.connect(_toggle_edit); mode_btn.visible = false
	ui.add_child(mode_btn)
	hint_label = Label.new(); hint_label.theme = theme
	hint_label.position = Vector2(52, SAFE + 78); hint_label.size = Vector2(308, 30)
	hint_label.add_theme_font_size_override("font_size",14)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.add_theme_color_override("font_outline_color", Color.BLACK)
	hint_label.add_theme_constant_override("outline_size", 4)
	ui.add_child(hint_label)
	_refresh_ui()

func _sbox(bg: String, border: String, bw := 2, r := 6) -> StyleBoxFlat:
	var b := StyleBoxFlat.new(); b.bg_color = Color(bg); b.border_color = Color(border)
	b.set_border_width_all(bw); b.set_corner_radius_all(r)
	b.content_margin_left = 8; b.content_margin_right = 8; b.content_margin_top = 4; b.content_margin_bottom = 4
	return b

## 발주 창
const C_WOOD := "8a5a34"; const C_WOOD_D := "4a2a16"; const C_CREAM := "f7ead0"; const C_CARD := "fbf2dc"
const C_LINE := "c9a77a"; const C_TEXT := "4a2a16"; const C_GOLD := "f5c542"; const C_GOLD_D := "a8761c"
var order_dim: ColorRect

func _inset(bg: String, edge: String, pad: Vector4) -> StyleBoxFlat:
	var box := _soft(bg,edge)
	box.content_margin_left = pad.x
	box.content_margin_top = pad.y
	box.content_margin_right = pad.z
	box.content_margin_bottom = pad.w
	return box

func _soft(bg: String, depth: String, radius := 13) -> StyleBoxFlat:
	var box := _sbox(bg,depth,0,radius)
	box.set_content_margin_all(0)
	box.border_width_bottom = 3
	box.shadow_color = Color("56250f30")
	box.shadow_size = 3
	box.shadow_offset = Vector2(0,2)
	return box

func _gold_btn(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal",_soft("ffda78","d68b3e"))
	btn.add_theme_stylebox_override("hover",_soft("ffe495","da9340"))
	btn.add_theme_stylebox_override("pressed",_soft("f6bd5e","c37d38"))
	btn.add_theme_stylebox_override("disabled",_soft("e6dbc7","c7b59e"))
	btn.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	for k in ["font_color","font_hover_color","font_pressed_color","font_disabled_color"]:
		btn.add_theme_color_override(k,Color(C_TEXT))

func _order_button(px: int, face: Texture2D) -> Button:
	var button := _menu_row()
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_font_size_override("font_size",px)
	for state in ["normal","hover","pressed","disabled"]:
		var style := button.get_theme_stylebox(state) as StyleBoxTexture
		style.texture = face
		style.set_content_margin_all(0)
		style.content_margin_bottom = 2
	return button

func _build_order_ui(ui: CanvasLayer, theme: Theme) -> void:
	# 창 뒤 가게를 어둡게 (누르면 닫힘)
	order_dim = ColorRect.new(); order_dim.color = Color(0.05, 0.03, 0.08, 0.55)
	order_dim.position = Vector2.ZERO; order_dim.size = Vector2(360, SH); order_dim.visible = false
	order_dim.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: _toggle_order())
	ui.add_child(order_dim)
	var height := minf(468, SH - SAFE - 96)
	order_panel = Control.new(); order_panel.theme = theme; order_panel.visible = false
	order_panel.position = Vector2(10, SH - 90 - height)
	order_panel.size = Vector2(340, height)
	ui.add_child(order_panel)
	order_panel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_art(order_panel,"menu_panel",Rect2(Vector2.ZERO,order_panel.size))
	_caption(order_panel,"발주",Rect2(0,14,340,36),20)
	var close := Button.new()
	close.flat = true
	close.position = Vector2(284,14)
	close.size = Vector2(38,38)
	_icon(close,"close",4,4,30)
	close.pressed.connect(_toggle_order)
	order_panel.add_child(close)
	# 상품 카드 목록
	var sc := ScrollContainer.new(); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	# 카드와 버튼에서 시작한 입력도 목록에 전달해 드래그 시 버튼 누름을 취소한다.
	order_scroll = sc
	sc.scroll_deadzone = 100000   # 기본 끌기는 끄고 _input에서 직접 처리
	sc.position = Vector2(20,52)
	sc.size = Vector2(300,height-78)
	order_panel.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	sc.add_child(list)
	# 메뉴용 아이콘 구분선이 가운데 정렬한 글자와 겹치지 않게 한다.
	var surface := preload("res://art/blender_ui/menu_row.png").get_image()
	surface.blit_rect(surface,Rect2i(202,0,16,surface.get_height()),Vector2i(185,0))
	surface.generate_mipmaps()
	var face := ImageTexture.create_from_image(surface)
	for it in ITEMS:
		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		card.add_theme_stylebox_override("panel", _inset("fffaf0","edc991", Vector4(8, 6, 8, 8)))
		list.add_child(card)
		var body := VBoxContainer.new()
		body.add_theme_constant_override("separation", 6)
		card.add_child(body)
		var header := Control.new()
		header.custom_minimum_size.y = 46
		body.add_child(header)
		_art(header,it.id,Rect2(3,-3,38,38))
		var badge := _art(header,"frame",Rect2(2,30,40,17))
		var level := _caption(badge,"",Rect2(0,-2,40,17),11)
		level.add_theme_constant_override("outline_size",0)
		level.add_theme_color_override("font_color",Color("704221"))
		_caption(header,it.name,Rect2(44,0,90,22),14)
		var cnt := _caption(header,"",Rect2(132,0,86,22),13)
		cnt.add_theme_constant_override("outline_size",0)
		cnt.add_theme_color_override("font_color",Color("89603b"))
		_price_row(header,Rect2(44,23,86,22),it.cost,"coin","1개",12)
		var sale := _price_row(header,Rect2(130,23,90,22),sale_price(it),"coin","판매",12)
		sale.get_node("Amount").add_theme_color_override("font_color",Color("28735c"))
		var btn := _order_button(14,face)
		btn.position = Vector2(222,2)
		btn.size = Vector2(62,42)
		header.add_child(btn)
		btn.pressed.connect(_order_tap.bind(_order.bind(it.id)))
		var hit := Button.new()
		hit.flat = true
		hit.focus_mode = Control.FOCUS_NONE
		hit.mouse_filter = Control.MOUSE_FILTER_PASS
		hit.size = Vector2(218,46)
		header.add_child(hit)
		hit.pressed.connect(_order_tap.bind(_order.bind(it.id)))
		var choices := HBoxContainer.new()
		choices.add_theme_constant_override("separation", 6)
		body.add_child(choices)
		var buttons := {}
		for option in [10, 20, 0]:
			var pick := _order_button(13,face)
			pick.custom_minimum_size = Vector2(0, 48)
			pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pick.pressed.connect(_order_tap.bind(_place_order.bind(it.id, option)))
			choices.add_child(pick)
			_caption(pick,"",Rect2(0,3,0,20),13).name = "Quantity"
			pick.get_node("Quantity").set_anchor(SIDE_RIGHT,1.0,true)
			_price_row(pick,Rect2(0,23,0,21),0,"coin","",12).set_anchor(SIDE_RIGHT,1.0,true)
			buttons[option] = pick
		order_rows[it.id] = {"card":card, "cnt":cnt, "btn":btn,
			"level":level, "sale":sale,
			"hit":hit, "choices":choices, "buttons":buttons}

# ---------- 상단·하단 화면 ----------
## 영업일 하나가 달력의 한 달이다. 4분 = 낮 2분 + 밤 2분 (대표님)
const DAY_LEN := 240.0
const OPEN_H := 9.0
const CLOSE_H := 21.0
var year := 1
var month := 3
var day_t := 0.0
var day_bar: ProgressBar
var clock_label: Label
var weather := "sun":
	set(value):
		weather = value
		if weather_icon: _refresh_hud()
var weather_icon: TextureRect
var season_label: Label
var date_label: Label
var drop: Control
var drop_open := false

func _hud(name: String) -> Texture2D:
	return load("res://art/soft/%s.svg" % name)

func _icon(parent: Control, id: String, x: float, y: float, side: float) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = _hud(id)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.position = Vector2(x,y)
	icon.size = Vector2.ONE*side
	parent.add_child(icon)
	return icon

func _plate(parent: Control, area: Rect2, bg := "fff6dc", edge := "e4b880") -> Panel:
	var panel := Panel.new()
	panel.position = area.position
	panel.size = area.size
	panel.add_theme_stylebox_override("panel",_soft(bg,edge,16))
	parent.add_child(panel)
	return panel

func _caption(parent: Control, title: String, area: Rect2, px := 14) -> Label:
	var label := _hud_label(title,px)
	label.position = area.position
	label.size = area.size
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

var gem_label: Label

func _hud_label(t: String, size := 15) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_constant_override("outline_size",1); l.add_theme_color_override("font_outline_color",Color(C_TEXT)); l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(C_TEXT))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l

func _season() -> String:
	if month >= 3 and month <= 5: return "봄"
	if month >= 6 and month <= 8: return "여름"
	if month >= 9 and month <= 11: return "가을"
	return "겨울"

func _pick_weather() -> void:
	var pool: Array = {"봄": ["sun", "sun", "cloud", "rain"], "여름": ["sun", "sun", "rain", "rain", "cloud"],
		"가을": ["sun", "cloud", "cloud", "rain"], "겨울": ["snow", "snow", "cloud", "sun"]}[_season()]
	weather = pool[randi() % pool.size()]

func _money_short(v: int) -> String:
	if v < 0: return "-" + _money_short(-v)
	if v >= 100000000: return "%.1f억" % (v / 100000000.0)
	if v >= 1000000: return "%s만" % _comma(v / 10000)
	return _comma(v)

const ArtButton = preload("res://shop3d/art_button.gd")
const HUD_ART := "res://art/blender_ui/"
var order_alert: TextureRect
var build_alert: TextureRect
var menu_alert: TextureRect
var research_alert: TextureRect
var guest_alert: TextureRect
var hud_root: Control

func _art(parent: Control, id: String, area: Rect2) -> TextureRect:
	var art := TextureRect.new()
	art.texture = load(HUD_ART+id+".png")
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.position = area.position
	art.size = area.size
	parent.add_child(art)
	return art

# 모든 비용은 통화 아이콘과 숫자를 함께 표시한다. 변동 금액은 Price/Amount만 갱신한다.
func _price_row(parent: Control, area: Rect2, amount: int, currency := "coin", title := "", px := 14) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "Price"
	row.position = area.position
	row.size = area.size
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation",2)
	parent.add_child(row)
	if title: _caption(row,title,Rect2(),px)
	var icon := _art(row,currency,Rect2())
	icon.custom_minimum_size = Vector2.ONE * minf(area.size.y,px+7)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var value := _caption(row,_comma(amount),Rect2(),px)
	value.name = "Amount"
	value.add_theme_constant_override("outline_size",0)
	return row

func _hud_slot(parent: Control, area: Rect2, icon: String, side: float) -> Control:
	var slot := Control.new()
	slot.position = area.position
	slot.size = area.size
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(slot)
	var inset := roundf(side / 2)
	_art(slot,"frame",Rect2(inset,2,area.size.x-inset,area.size.y-4))
	_art(slot,icon,Rect2(0,(area.size.y-side)/2,side,side)).name = "Icon"
	return slot

func _action(parent: Control, id: String, area: Rect2, title: String, callback: Callable) -> ArtButton:
	var button := ArtButton.new(id,area,HUD_ART)
	parent.add_child(button)
	var wide := area.size.x > area.size.y
	var text_area := Rect2(68,0,82,57) if wide else Rect2(0,area.size.y*0.60,area.size.x,area.size.y*0.36)
	var label := _caption(button.face,title,text_area,27 if wide else (9 if id=="04_menu" or area.size.x < 50 else 11))
	label.add_theme_color_override("font_color",Color("fff4d6"))
	label.add_theme_color_override("font_outline_color",Color("79401e"))
	label.add_theme_constant_override("outline_size",3 if wide else 2)
	button.pressed.connect(callback)
	return button

func _menu_row() -> Button:
	var button := Button.new()
	_gold_btn(button)
	# 기존 금색 버튼의 상태별 색 변화만 블렌더 그림에 적용한다.
	var base: Color = button.get_theme_stylebox("normal").bg_color
	for state in ["normal","hover","pressed","disabled"]:
		var tint: Color = button.get_theme_stylebox(state).bg_color
		var style := StyleBoxTexture.new()
		style.texture = preload("res://art/blender_ui/menu_row.png")
		style.modulate_color = tint / base
		button.add_theme_stylebox_override(state,style)
	return button

func _build_hud(ui: CanvasLayer, theme: Theme) -> void:
	var root := Control.new(); root.theme = theme; root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.size = Vector2(360, SH); ui.add_child(root)
	hud_root = root
	root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var st := SAFE
	var cash := _hud_slot(root,Rect2(10,st,126,33),"coin",37)
	money_label = _caption(cash,"",Rect2(36,0,85,33),14)
	var gems := _hud_slot(root,Rect2(142,st,99,33),"diamond",35)
	gem_label = _caption(gems,"0",Rect2(35,0,59,33),15)
	var bar := _hud_slot(root,Rect2(10,st+39,205,37),"03_calendar",39)
	weather_icon = _icon(bar,"w_sun",64,8,21)
	season_label = _caption(bar,"봄",Rect2(89,0,20,37),13)
	date_label = _caption(bar,"",Rect2(111,0,74,37),13)
	clock_label = _caption(bar,"",Rect2(0,0,1,1),12)
	clock_label.visible = false
	day_bar = ProgressBar.new()
	day_bar.fill_mode = ProgressBar.FILL_BOTTOM_TO_TOP
	day_bar.position = Vector2(54,10)
	day_bar.show_percentage = false
	day_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	day_bar.max_value = DAY_LEN
	day_bar.step = 0.0
	for key in ["background","fill"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("e9cfac" if key=="background" else "ed5146")
		style.set_corner_radius_all(2)
		day_bar.add_theme_stylebox_override(key,style)
	bar.add_child(day_bar)
	day_bar.size = Vector2(5,17)
	_refresh_clock()
	var menu_button := _action(root,"04_menu",Rect2(300,st,50,50),"메뉴",_toggle_drop)
	menu_alert = _art(menu_button.face,"09_alert",Rect2(37,-2,16,16))
	menu_alert.hide()
	var dock := _plate(root,Rect2(-3,SH-BOT_H+6,366,104),"b97a44","804724")
	var order := _action(dock,"07_order",Rect2(15,11,163,59),"발주",_bottom_pick.bind("발주"))
	var build := _action(dock,"08_build",Rect2(188,11,163,59),"건설",_bottom_pick.bind("건설"))
	order_alert = _art(order.face,"09_alert",Rect2(145,-6,24,24))
	build_alert = _art(build.face,"09_alert",Rect2(145,-6,24,24))
	order_alert.hide()
	build_alert.hide()
	drop = Control.new()
	drop.clip_contents = true
	drop.position = Vector2(350-DROP_W,st+55)
	drop.size = Vector2(DROP_W,0)
	root.add_child(drop)
	var menu := _art(drop,"menu_panel",Rect2(0,0,DROP_W,DROP_H))
	var y := 9
	for entry in MENU_ENTRIES:
		var b := _menu_row()
		b.position = Vector2(8,y)
		b.size = Vector2(DROP_W-16,32)
		b.name = entry[0]
		menu.add_child(b)
		# 아래쪽 두 픽셀은 버튼 두께이므로 앞면 높이 30을 기준으로 정렬한다.
		_art(b,entry[0],Rect2(4,2,26,26))
		_caption(b,entry[1],Rect2(33,0,78,30),13)
		if entry[0] == "note":
			research_alert = _art(b,"09_alert",Rect2(100,2,12,12))
			research_alert.hide()
		if entry[0] == "menu_guest":
			guest_alert = _art(b,"09_alert",Rect2(100,2,12,12))
			guest_alert.hide()
		b.pressed.connect(_menu_pick.bind(entry[1]))
		y += DROP_STEP
	_refresh_hud()

func _refresh_hud() -> void:
	weather_icon.texture = _hud("w_" + weather)
	season_label.text = _season()
	date_label.text = "%d년 %d월" % [year, month]

func hour() -> float:
	# 한 달(4분)에 아침·저녁 2번 (대표님): 2분마다 낮 1분(9시→16시) + 밤 1분(16→20시 해 짐, 20→24시 깜깜)
	var f := clampf(day_t / DAY_LEN,0.0,1.0)
	var c := 1.0 if f >= 1.0 else fmod(f*2.0,1.0)
	if c < 0.5:
		return lerpf(OPEN_H,16.0,c*2.0)
	var g := (c-0.5)*2.0
	return 16.0 + 4.0*minf(g/0.25,1.0) + 4.0*maxf(g-0.25,0.0)/0.75

func _refresh_clock() -> void:
	day_bar.value = DAY_LEN - day_t
	var minutes := floori(hour()*60.0)
	clock_label.text = "%02d:%02d" % [minutes / 60,minutes % 60]

func _tick_calendar(dt: float) -> void:
	day_t += dt
	while day_t >= DAY_LEN:
		day_t -= DAY_LEN
		month += 1
		if month > 12: month = 1; year += 1
		_pick_weather()
	_refresh_clock()

func _toggle_drop() -> void:
	drop_open = not drop_open
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(drop, "size:y", DROP_H if drop_open else 0.0, 0.3 if drop_open else 0.15)

func _menu_pick(what: String) -> void:
	if drop_open: _toggle_drop()
	if what == "배치": _set_mode("edit"); return
	_hint("%s: 준비 중이에요" % what)

func _bottom_pick(what: String) -> void:
	if drop_open: _toggle_drop()
	if what == "발주": _toggle_order(); return
	_hint("%s: 준비 중이에요" % what)

func _toggle_order() -> void:
	selected_product = ""
	order_panel.visible = not order_panel.visible
	order_dim.visible = order_panel.visible
	if order_panel.visible: _refresh_ui()

func _refresh_ui() -> void:
	_refresh_money_label()
	if order_panel == null or not order_panel.visible: return
	for it in ITEMS:
		var row: Dictionary = order_rows[it.id]
		var price := sale_price(it)
		row.level.text = "Lv.%d" % product_level(it.id)
		row.sale.get_node("Amount").text = _comma(price)
		row.hit.accessibility_name = "%s 레벨 %d, 발주가 %s원, 판매가 %s원" % [it.name,product_level(it.id),_comma(it.cost),_comma(price)]
		var have := _stock_count(it.id); var mx := _max_count(it.id)
		row.cnt.text = "진열 %d/%d" % [have, mx]
		var going := pending.has(it.id)
		var btn: Button = row.btn
		btn.disabled = going or have >= mx
		row.hit.disabled = btn.disabled
		row.choices.visible = selected_product == it.id and not btn.disabled
		if going:
			var shipment: Dictionary = pending[it.id]
			btn.text = "%d개\n%d초" % [shipment.amount, ceili(shipment.time)]
		elif have >= mx: btn.text = "자리 없음"
		elif row.choices.visible:
			btn.text = "접기"
			for option in row.buttons:
				var pick: Button = row.buttons[option]
				var n := _order_amount(it.id, option)
				pick.get_node("Quantity").text = ("최대 " if option == 0 else "") + "%s개" % _comma(n)
				pick.get_node("Price/Amount").text = _comma(n * it.cost)
				pick.accessibility_name = "%s %d개 발주, %s원" % [it.name,n,_comma(n * it.cost)]
				pick.disabled = n == 0 or n * it.cost > money
				pick.modulate.a = 0.6 if pick.disabled else 1.0
		else:
			btn.text = "발주"

## 매대 전체에 진열된 그 물건 개수
func _stock_count(id: String) -> int:
	var n := 0
	for f in furniture:
		if f.has("slots"):
			for x in f.slots: if x == id: n += 1
	return n

func _price_hint(title: String, amount: int) -> void:
	_hint("")
	var row := _price_row(hint_label,Rect2(Vector2.ZERO,hint_label.size),amount,"coin",title)
	for child in row.get_children():
		if child is Label:
			child.add_theme_color_override("font_color",Color.WHITE)
			child.add_theme_color_override("font_outline_color",Color.BLACK)
			child.add_theme_constant_override("outline_size",4)

func _hint(t: String) -> void:
	var old := hint_label.get_node_or_null("Price")
	if old:
		hint_label.remove_child(old)
		old.queue_free()
	hint_label.text = t

func _refresh_money_label() -> void:
	money_label.text = _money_short(money)

func _sale_reward(amount: int, cell: Vector2, _level_up := false) -> void:
	_float_text("+%s" % _comma(amount), cellf_pos(cell) + Vector2(0, -36), Color("ffd447"))

func _float_text(t: String, at: Vector2, col: Color) -> void:
	var l := Label.new(); l.text = t
	l.add_theme_font_override("font", load("res://fonts/NanumGothicBold.ttf"))
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	l.position = at - Vector2(40, 0); l.size = Vector2(80, 20)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.z_index = 50
	add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", at.y - 24, 0.9)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.4)
	tw.tween_callback(l.queue_free)

func _comma(n: int) -> String:
	if n < 0: return "-" + _comma(-n)
	var s := str(n); var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out; s = s.substr(0, s.length() - 3)
	return s + out

# ---------- 자동 시험 ----------
var _at_t := 0.0
var _at_step := 0
func _autotest_step(dt: float) -> void:
	_at_t += dt
	if _at_step == 0 and _at_t > 12.0:
		_at_step = 1
		print("자동시험: 12초 동안 번 돈 ", money, "원, 손님 ", customers.size(), "명")
		# 배치: 매대를 길 막는 곳에 놓으면 거절, 빈 곳이면 성공해야 함
		_toggle_edit()
		var sh = furniture[0]
		picked = sh
		_tap(cell_pos(Vector2i(3, 4)))
		print("자동시험: 매대 옮김 → ", sh.cell, " 힌트=", hint_label.text, " 길 정상=", _layout_ok())
		picked = sh
		_tap(cell_pos(sh.cell))
		print("자동시험: 매대 회전 → 뒤집힘=", sh.flip, " 칸=", _fcells(sh), " 힌트=", hint_label.text)
		picked = null
		_toggle_edit()
		money += 5000
		var before := _stock_count("snack")
		_toggle_order(); _order("snack"); _place_order("snack", 10)
		print("자동시험: 발주 → 과자 재고 ", before, "/", _max_count("snack"), " 배송 중=", pending.has("snack"), " 힌트=", hint_label.text, " 버튼=", order_rows.snack.btn.text.replace("\n", " "))
		_tick_orders(DELIVERY_TIME + 0.1)
		print("자동시험: 도착 → 과자 재고 ", _stock_count("snack"), "/", _max_count("snack"), " 버튼=", order_rows.snack.btn.text)
	if _at_step == 1 and _at_t > 14.0:
		_at_step = 2
		print("자동시험 끝, 오류 없음")
		get_tree().quit()
