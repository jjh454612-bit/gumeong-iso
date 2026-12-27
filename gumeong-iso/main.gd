extends Node2D
## 구멍가게 키우기 — 아이소메트릭 시험판
## 내부는 (열 c, 행 r) 칸, 화면에서만 마름모로 바꾼다. 그림은 2배 밀도라 원래 크기 그대로 1배로 보여 준다.
##   c 가 커지면 화면 오른아래, r 이 커지면 화면 왼아래. (0,0) 칸이 맨 위.
##   뒤쪽 두 벽: 왼쪽 벽은 c=0 칸들의 왼위 모서리(/ 모양), 오른쪽 벽은 r=0 칸들의 오른위 모서리(\ 모양).
##   입구는 앞쪽(안 보이는 벽, r=6 가장자리)에 있고, 그 앞으로 인도(r=7·8)와 차도(r=9~11)가 c 방향으로 지나간다.

var COLS := 7   # 편의점 확장 뒤 8 (merchant.EXTRA_COLS)
const ROWS := 7
var first_row := 0
const TW := 64.0          # 바닥 한 칸 가로 (화면 픽셀)
const TH := 32.0          # 바닥 한 칸 세로
var DOOR := Vector2i(3, 7)   # 가게 입구 바로 밖 인도 칸. 안쪽은 바로 위 칸. 백화점은 한가운데로 옮긴다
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
	{"id": "xylophone", "name": "실로폰", "cost": 2400, "price": 4200},
	{"id": "melodica", "name": "멜로디언", "cost": 3000, "price": 5100},
	{"id": "rccar", "name": "RC카", "cost": 4200, "price": 7500},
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
	{"id": "ramen", "name": "봉지라면", "cost": 500, "price": 1000},   # 편의점 신상품 (대표님 2026-12-17)
	{"id": "cupcoffee", "name": "컵커피", "cost": 300, "price": 700},   # 커피 머신에서 팜
	{"id": "slush_cup", "name": "슬러시", "cost": 400, "price": 900},  # 슬러시 기계에서 팜
	{"id": "magazine", "name": "잡지", "cost": 300, "price": 600},     # 잡지대: 발주 없이 저절로 채움
	{"id": "umbrella", "name": "우산", "cost": 1500, "price": 3000},   # 우산꽂이: 비·눈 오는 날만 팔림, 저절로 채움
	# 편의점 신상품 (대표님 2026-12-17): 편의점으로 넓힌 뒤 연구로 연다
	{"id": "riceball", "name": "삼각김밥", "cost": 600, "price": 1200},
	{"id": "sandwich", "name": "샌드위치", "cost": 1200, "price": 2400},
	{"id": "lunchbox", "name": "도시락", "cost": 2000, "price": 4100},
	{"id": "cupramen", "name": "컵라면", "cost": 600, "price": 1200},
	{"id": "bananamilk", "name": "바나나우유", "cost": 700, "price": 1400},
	{"id": "hotbar", "name": "핫바", "cost": 1000, "price": 2100},          # 온장고
	{"id": "warm_coffee", "name": "따뜻한 캔커피", "cost": 600, "price": 1300},  # 온장고
	{"id": "frozen", "name": "냉동만두", "cost": 2500, "price": 5000},
	{"id": "jelly", "name": "젤리", "cost": 500, "price": 1000},
	{"id": "tissue", "name": "휴지", "cost": 2000, "price": 4000},
	{"id": "shampoo", "name": "샴푸", "cost": 3500, "price": 7000},
	{"id": "battery", "name": "건전지", "cost": 1500, "price": 3000},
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

## 발주 목록 순서: 발주 가격이 싼 것부터 (대표님 2026-12-17). 같은 값이면 원래 순서
func items_by_cost() -> Array:
	var order := range(ITEMS.size())
	order.sort_custom(func(a, b): return ITEMS[a].cost < ITEMS[b].cost or (ITEMS[a].cost == ITEMS[b].cost and a < b))
	return order.map(func(i): return ITEMS[i])

func product_level(id: String) -> int:
	var sold: int = units_sold.get(id, 0)
	var level := 1
	for threshold in LEVEL_THRESHOLDS:
		if sold <= threshold: break
		level += 1
	return level

# 물건별 가격 조절 (대표님 2026-12-21): 5%씩 -30~+30%
var price_pct := {}
func sale_price(it: Dictionary) -> int:
	return roundi(it.price * (1.0 + 0.1 * (product_level(it.id) - 1)) * (1.0 + price_pct.get(it.id,0) / 100.0))

## 가격을 1% 올릴 때마다 살 확률 1.5% 감소, 내리면 증가 (1보다 크면 하나 더 살 확률)
func buy_chance(id: String) -> float:
	return 1.0 - 0.015 * price_pct.get(id,0)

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
var counter_cell := Vector2i(1, 6)  # 처음엔 앞벽 왼쪽 구석, 문 옆 (대표님 2026-12-17)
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
		tex["item_" + it.id] = load(path if ResourceLoader.exists(path) else _icon_path(it.id))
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
## 손님 오는 간격 배율 (3D 판은 매력도가 높을수록 짧아짐)
func _spawn_scale() -> float:
	return 1.0

## 지나가던 손님이 들어올 확률
func _enter_chance() -> float:
	return 0.55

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
			if mode == "" and not shelves.is_empty() and randf() < _enter_chance():   # 가게 안 인원 제한 없음 (대표님 2026-12-22)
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
			if not cu.has("want"):   # 살 개수: 1개 70%, 2개 20%, 3개 10% (대표님 2026-12-17)
				var roll := randf()
				cu.want = 1 if roll < 0.7 else (2 if roll < 0.9 else 3)
				cu.bag = []
			cu.state = "pick"; cu.wait = 1.0
		"pick":
			cu.wait -= dt
			if cu.wait <= 0:
				var left := _stocked_slots(cu.shelf)
				if left.is_empty():
					var others := _stocked_shelves()
					if others.is_empty() and not cu.get("bag",[]).is_empty():
						cu.state = "topay"; _go(cu, _stand_cell(_counter()))   # 더 살 게 없으면 집은 것만 계산
					elif others.is_empty():
						_float_text("텅 비었네…", s.position + Vector2(0, -36), Color("c9c4cf"))
						_left_empty(cu)
						cu.state = "exit"; cu.path = _path(cu.cell, DOOR)
						if cu.path.size() > 0: cu.path.remove_at(0)
					else:
						cu.shelf = others[randi() % others.size()]; cu.state = "in"; _go(cu, _stand_cell(cu.shelf))
				else:
					var slot: int = left[randi() % left.size()]
					var wanted: Dictionary = _item(cu.shelf.slots[slot])
					var chance := buy_chance(wanted.id)
					if randf() >= chance:
						# 비싸서 안 집음 (대표님 2026-12-21): +25% 이상이면 그냥 나가고, 아니면 다른 진열대를 한 번 더 봄
						cu.item = wanted
						var others := _stocked_shelves()
						others.erase(cu.shelf)
						if price_pct.get(wanted.id,0) < 25 and cu.get("refused",0) < 1 and not others.is_empty():
							cu.refused = cu.get("refused",0) + 1
							cu.shelf = others[randi() % others.size()]; cu.state = "in"; _go(cu, _stand_cell(cu.shelf))
						elif not cu.get("bag",[]).is_empty():
							cu.state = "topay"; _go(cu, _stand_cell(_counter()))
						else:
							_left_pricey(cu)
							cu.state = "exit"; cu.path = _path(cu.cell, DOOR)
							if cu.path.size() > 0: cu.path.remove_at(0)
						return true
					# 값을 내리면 하나 더 살 수도 있음
					if chance > 1.0 and randf() < chance - 1.0: cu.want = mini(cu.get("want",1) + 1, 4)
					cu.item = wanted
					_take_product(cu, slot)
					_refresh_ui()     # 진열대에서 하나 집어 감
					pass  # 물건 집을 때 물품 이름 안 띄움 (대표님 2026-12-18)
					cu.bag = cu.get("bag",[]) + [cu.item]
					var more := _stocked_shelves()
					if cu.bag.size() < cu.get("want",1) and not more.is_empty():
						# 더 살 손님: 같은 진열대든 다른 진열대든 하나 더 집으러 감
						cu.shelf = more[randi() % more.size()]; cu.state = "in"; _go(cu, _stand_cell(cu.shelf))
					else:
						cu.state = "topay"; _go(cu, _stand_cell(_counter()))
		"topay":
			cu.state = "pay"; cu.wait = 1.5  # 계산 1.5초 (대표님: 민첩 100점이면 최대 1초 단축)
		"pay":
			cu.wait -= dt
			if cu.wait <= 0:
				for it in cu.get("bag",[cu.item]): _complete_sale(it, cu.pos)   # 산 개수만큼 계산
				_refresh_ui()
				cu.state = "exit"; cu.path = _path(cu.cell, DOOR)
				if cu.path.size() > 0: cu.path.remove_at(0)

	return true

## 값이 비싸 아무것도 안 사고 나가는 손님 (3D 판은 말풍선·리뷰)
func _left_pricey(_cu: Dictionary) -> void:
	pass

func _save_stock() -> void:
	pass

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
		if spawn_t <= 0:   # 최대 인원 제한 없음 (대표님 2026-12-17)
			spawn_t = randf_range(1.5, 3.5) * _spawn_scale()
			_spawn_customer()
	var alive: Array = []
	for cu in customers:
		if _update_customer(cu, dt): alive.append(cu)
	customers = alive
	_tick_orders(dt)
	_tick_calendar(dt)
	if order_panel and order_panel.visible and not pending.is_empty(): _refresh_ui()
	if autotest: _autotest_step(dt)

# ---------- 메뉴 바깥을 누르면 메뉴 닫기 (대표님 2026-12-21) ----------
var menu_button: Control
var drop_swallow := 0
func _menu_parts() -> Array:
	return [drop, menu_button]

func _menu_covered() -> bool:
	return false

func _menu_outside(e: InputEvent) -> bool:
	var press: bool = (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.index == 0)
	var now := Time.get_ticks_msec()
	if now < drop_swallow and (press or e is InputEventScreenDrag or (e is InputEventMouseMotion and e.button_mask != 0)):
		if press and not e.pressed: drop_swallow = now + 30   # 뗀 손가락의 짝 입력까지만 막음
		get_viewport().set_input_as_handled()
		return true
	# 다른 창이 메뉴 버튼을 덮고 있어도 메뉴 버튼 자리를 누르면 그 창을 닫고 메뉴를 연다
	if press and e.pressed and not drop_open and _menu_covered() and menu_button and Rect2(Vector2.ZERO,menu_button.size).has_point(menu_button.make_input_local(e).position):
		_toggle_drop()
		drop_swallow = now + 1000
		get_viewport().set_input_as_handled()
		return true
	if not drop_open or not press or not e.pressed: return false
	for c in _menu_parts():
		if c is Control and c.is_visible_in_tree() and Rect2(Vector2.ZERO,c.size).has_point(c.make_input_local(e).position): return false
	_toggle_drop()
	drop_swallow = now + 1000
	get_viewport().set_input_as_handled()
	return true

# ---------- 발주 창 끌어서 스크롤 ----------
func _input(e: InputEvent) -> void:
	if _menu_outside(e): return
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
				var fast := absf(order_speed) > 120.0
				_order_snap(order_scroll.scroll_vertical-(order_speed*0.32 if fast else 0.0),0.55 if fast else 0.18)
			else: _order_snap(order_scroll.scroll_vertical)
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		_order_snap(order_scroll.scroll_vertical+ROW_STEP*(1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1),0.1)
		get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag and e.index == 0 and order_touch:
		if PriceSlider.dragging: return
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
		if selected_product == id: order_scroll.ensure_control_visible(order_rows[id].card); _order_snap(order_scroll.scroll_vertical)

## 목록을 줄 경계에 맞춰 멈춘다 (위아래 어디서도 줄이 어중간하게 잘리지 않게, 대표님 2026-12-22)
func _order_snap(goal: float, time := 0.18) -> void:
	var last := maxf(0.0,order_scroll.get_v_scroll_bar().max_value-order_scroll.size.y)
	goal = clampf(roundf(goal/ROW_STEP)*ROW_STEP,0.0,last)
	if order_fling: order_fling.kill()
	order_fling = create_tween()
	order_fling.tween_property(order_scroll,"scroll_vertical",int(goal),time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _affordable(id: String) -> int:
	return maxi(0,floori(float(money) / _item(id).cost))

func _order_amount(id: String, option: int) -> int:
	var space := maxi(0, _max_count(id) - _stock_count(id))
	return mini(space, _affordable(id) if option == 0 else option)

func _place_order(id: String, option: int) -> void:
	if selected_product != id or pending.has(id) or _max_count(id) == 0: return
	if option not in [10, 0]: return
	var n := _order_amount(id, option)
	var it := _item(id)
	var cost: int = n * it.cost
	if n <= 0 or money < cost: return
	money -= cost
	get("records").order(cost)
	get("notice").spend(cost,"발주")
	get("goals").missions.add("order")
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
	if not pending[id].free:
		money += excess * _item(id).cost
		get("records").order(-excess * _item(id).cost)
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
const Storefront = preload("res://shop3d/storefront.gd")
const PriceSlider = preload("res://shop3d/price_slider.gd")
const CornerText = preload("res://shop3d/corner_text.gd")
const DROP_W := 268.0
const MENU_ENTRIES := [
	["note","연구"], ["menu_staff","직원 고용"], ["menu_upgrade","강화"], ["menu_shop","상점"], ["menu_map","지도"],  # 강화 아이콘은 임시 (대표님 2026-12-18)
	["menu_guest","손님"], ["06_rating","평점"],
	["menu_setting","설정"]  # 배치는 건설 창으로 (대표님 2026-12-19), 기록은 없앰 (대표님 2026-12-25)
]
const DROP_STEP := 44
const DROP_H := 18.0 + DROP_STEP * ceili(len(MENU_ENTRIES)/2.0)
const SAFE_MIN := 28.0  # 폰 카메라·상태줄 자리로 상단에 늘 비워 두는 최소 높이   # 하단 나무 바 높이
var SAFE := 0.0
var safe_top := 0.0   # 실제로 가려지는 높이
var SW := 360.0  # 화면 폭 (가로 화면, 대표님 2026-12-17 확정)

## 창(360 폭으로 짜인 것)을 가로 화면 가운데에 놓고, 양옆도 어둡게 칠한다
var overlays: Array[Control] = []   # 가운데 띄우는 창들. 화면 크기가 바뀌면 다시 가운데로 (대표님 2026-12-27)

func center_overlay(c: Control) -> void:
	if c not in overlays:
		overlays.append(c)
		c.tree_exiting.connect(overlays.erase.bind(c))
		if c is ColorRect:
			c.draw.connect(func():
				c.draw_rect(Rect2(-c.position.x,0,c.position.x,SH), c.color)
				c.draw_rect(Rect2(360,0,c.position.x,SH), c.color))
			# 양옆은 색만 칠해져 있어 뒤의 건설·발주·메뉴가 눌렸다. 투명 판으로 터치를 막는다 (대표님 2026-12-22)
			var guards := []
			for i in 2:
				var guard := Control.new()
				guard.mouse_filter = Control.MOUSE_FILTER_STOP
				c.add_child(guard,false,Node.INTERNAL_MODE_FRONT)   # 창 내용을 비울 때 같이 지워지지 않게
				guards.append(guard)
			c.set_meta("guards",guards)
	var off := floorf((SW-360.0)*0.5)
	c.position.x = off
	c.size = Vector2(360, SH)
	var sides: Array = c.get_meta("guards",[])
	for i in sides.size():
		sides[i].position = Vector2([-off,360.0][i],0)
		sides[i].size = Vector2(off,SH)
	c.queue_redraw()

func _screen_metrics() -> void:
	SH = get_viewport().get_visible_rect().size.y
	SW = maxf(360.0, get_viewport().get_visible_rect().size.x)
	SAFE = 0.0
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var win := DisplayServer.window_get_size()
		if win.y > 0: SAFE = safe.position.y * SH / win.y
	safe_top = SAFE
	SAFE = maxf(SAFE, SAFE_MIN)   # 카메라 높이를 못 읽거나 컴퓨터에서도 늘 이만큼은 비워 둔다
	for a in OS.get_cmdline_user_args():   # 시험용으로 바꿀 때: -- safe=40
		if a.begins_with("safe="): SAFE = float(a.substr(5))

func _build_ui() -> void:
	_screen_metrics()
	var ui := CanvasLayer.new(); add_child(ui)
	var font: Font = load("res://fonts/jua_centered.tres")  # 주아체는 위로 쏠려서 보정본 사용 (대표님 2026-12-18 글씨 정렬 필수)
	var theme := Theme.new(); theme.default_font = font; theme.default_font_size = 16
	for state in ["scroll","grabber","grabber_highlight","grabber_pressed"]:
		var track := StyleBoxFlat.new()
		track.bg_color = Color("d6e6e2") if state=="scroll" else Color("398579")
		track.set_corner_radius_all(4)
		track.set_content_margin_all(4)
		theme.set_stylebox(state,"VScrollBar",track)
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
	get_viewport().size_changed.connect(_on_screen_resized)
	_refresh_ui()

## 화면 길이가 바뀌면(창 크기 변경, 폰 회전 직후) 오른쪽에 붙은 HUD를 새 오른쪽 끝으로 옮긴다 (대표님 2026-12-17)
func _place_order_panel() -> void:
	order_dim.size = Vector2(SW, SH)
	order_panel.position = ((Vector2(SW,SH)-order_panel.size)/2).round()+Vector2(0,3)

func _on_screen_resized() -> void:
	if hud_root == null: return
	var old_w := SW
	var old_h := SH
	_screen_metrics()
	var dw := SW - old_w
	var dh := SH - old_h
	hud_root.size = Vector2(SW, SH)
	for c in overlays: center_overlay(c)
	get("notice").fit()
	_place_order_panel()
	for c in hud_root.get_children():
		if not c is Control: continue
		if c.has_method("reach"):   # 선물상자·펼침·얼굴은 스스로 자리를 다시 잡는다
			c.reach()
			continue
		if c.position.x > old_w * 0.5: c.position.x += dw
		if c.position.y > old_h * 0.5: c.position.y += dh   # 아래쪽 줄(발주·건설)
		if c.position.y > old_h * 0.5 or c.get_child_count() > 0:
			for b in c.get_children():   # 아래 줄 안의 건설 버튼처럼 오른쪽 끝에 붙은 것
				if b is Control and c.position.x < 1.0 and b.position.x > old_w * 0.5: b.position.x += dw
	_place_date()

func _sbox(bg: String, border: String, bw := 2, r := 6) -> StyleBoxFlat:
	var b := StyleBoxFlat.new(); b.bg_color = Color(bg); b.border_color = Color(border)
	b.set_border_width_all(mini(bw,1)); b.set_corner_radius_all(mini(r,6))
	b.content_margin_left = 8; b.content_margin_right = 8; b.content_margin_top = 4; b.content_margin_bottom = 4
	return b

## 발주 창
const C_WOOD := "8a5a34"; const C_WOOD_D := "4a2a16"; const C_CREAM := "f7ead0"; const C_CARD := "fbf2dc"
const C_LINE := "c9a77a"; const C_TEXT := "18354a"; const C_GOLD := "f5c542"; const C_GOLD_D := "a8761c"
var order_dim: ColorRect

func _inset(bg: String, edge: String, pad: Vector4) -> StyleBoxFlat:
	var box := _soft(bg,edge)
	box.content_margin_left = pad.x
	box.content_margin_top = pad.y
	box.content_margin_right = pad.z
	box.content_margin_bottom = pad.w
	return box

func _soft(bg: String, depth: String, radius := 13) -> StyleBoxFlat:
	if depth in ["edc991","daa66b","deb584","c38555"]:
		return Storefront.box(Color.WHITE if bg in ["fffaf0","fffdf6"] else Color(bg),10,0,Color("dce3dd"))
	return Storefront.box(Color(bg),radius)

func _gold_btn(btn: Button) -> void:
	var colors := {"normal":Storefront.SUN,"hover":Color("ffe484"),"pressed":Color("ffae53"),"disabled":Color("dde6e5")}
	for state in colors:
		var fill: Color = colors[state]
		btn.add_theme_stylebox_override(state,Storefront.box(fill,11,1 if state=="pressed" else 2))
	btn.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	for k in ["font_color","font_hover_color","font_pressed_color","font_disabled_color"]:
		btn.add_theme_color_override(k,Storefront.INK)

func _tab_style(btn: Button, selected: bool) -> void:
	for state in ["normal","hover","pressed"]:
		var fill := Storefront.MINT if selected else (Color.WHITE if state=="normal" else Color("e7f5ef"))
		btn.add_theme_stylebox_override(state,Storefront.box(fill,6,0,Color("65ac98" if selected else "d5ddd8")))

func _window_header(panel: Control, title: String, close: Callable, help: Callable, help_name := "Help") -> void:
	var w := panel.size.x
	_caption(panel,title,Rect2(52,14,w-104,36),19)
	for is_help in [true,false]:
		var b := Button.new()
		b.flat = true
		b.position = Vector2(10 if is_help else w-50,12)
		b.size = Vector2(40,40)
		panel.add_child(b)
		b.pressed.connect(help if is_help else close)
		if is_help:
			b.name = help_name
			b.accessibility_name = title+" 도움말"
			b.draw.connect(func():
				b.draw_arc(Vector2(20,20),11,0,TAU,48,Color("46756e"),1.5,true))
			_caption(b,"?",Rect2(0,0,40,40),16).add_theme_color_override("font_color",Color("46756e"))
		else:
			_icon(b,"close",5,5,30)

# 부모의 글꼴을 적용한 뒤 크기를 설정해야 기본 글꼴의 최소 높이가 남지 않는다.
func _catalog_caption(parent: Control, title: String, area: Rect2, px: int) -> Label:
	var label := _hud_label(title,px)
	label.add_theme_color_override("font_color",Storefront.TEXT)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	label.position = area.position
	label.size = area.size
	return label

func _dialog(parent: Control, dimensions: Vector2) -> Panel:
	var panel := Panel.new()
	panel.size = dimensions
	# 부모가 화면 전체 폭(가로 화면)이면 그 가운데, 아니면 360 폭 창의 가운데
	var width := parent.size.x if parent.size.x >= 360.0 else 360.0
	panel.position = ((Vector2(width,SH)-dimensions)/2).round()
	panel.add_theme_stylebox_override("panel",Storefront.surface("fff7ea","ebddc6",22))
	parent.add_child(panel)
	return panel

func _catalog_scroll(parent: Control, top := 57) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(13,top)
	scroll.size = Vector2(310,parent.size.y-top-13)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.add_child(preload("res://shop3d/drag_scroll.gd").new())  # 손가락 끌기 스크롤
	parent.add_child(scroll)
	return scroll

func _catalog_sheet(panel: Control, title: String, close: Callable, help := Callable()) -> Label:
	var top := 8.0 if SW > SH else _hud_top() + 82  # 가로 화면은 높이가 낮아 위까지 씀
	# 가운데 놓인 창 안이 아니라 화면에 바로 붙는 창(발주)은 직접 가운데로
	panel.position = Vector2(12 + (floorf((SW-360.0)*0.5) if panel.get_parent() is CanvasLayer else 0.0),top)
	panel.size = Vector2(336,SH-top-12)
	Storefront.decorate(panel,Storefront.surface("fff7ea","ebddc6",22))
	return _sheet_header(panel,title,close,help)

func _sheet_header(panel: Control, title: String, close: Callable, help := Callable()) -> Label:
	var heading := _catalog_caption(panel,title,Rect2(17,1,panel.size.x-72,56),19)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_close_button(panel,close)
	if not help.is_valid(): return heading
	var info := Button.new()
	info.name = "Help"
	info.accessibility_name = title+" 도움말"
	info.position = Vector2(54,11)
	info.size = Vector2(36,36)
	info.flat = true
	panel.add_child(info)
	info.draw.connect(func(): info.draw_arc(Vector2(18,18),11.5,0,TAU,48,Color("b79e84"),1,true))
	_catalog_caption(info,"?",Rect2(0,0,36,36),13).add_theme_color_override("font_color",Color("b79e84"))
	info.pressed.connect(help)
	return heading

func _close_button(panel: Control, close: Callable) -> void:
	var x := Button.new()
	x.accessibility_name = "닫기"
	x.position = Vector2(panel.size.x-49,11)
	x.size = Vector2(36,36)
	Storefront.button(x)
	panel.add_child(x)
	x.draw.connect(func():
		x.draw_line(Vector2(12,12),Vector2(24,24),Storefront.MUTED,1.6,true)
		x.draw_line(Vector2(24,12),Vector2(12,24),Storefront.MUTED,1.6,true))
	x.pressed.connect(close)

func _order_button(px: int) -> Button:
	var button := Button.new()
	_order_skin(button)   # 제미나이 그림 버튼 판 (2026-12-21)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.add_theme_font_size_override("font_size",px)
	return button

func _build_order_ui(ui: CanvasLayer, theme: Theme) -> void:
	# 창 뒤 가게를 어둡게 (누르면 닫힘)
	order_dim = ColorRect.new(); order_dim.color = Storefront.DIM
	order_dim.position = Vector2.ZERO; order_dim.visible = false
	order_dim.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: _toggle_order())
	ui.add_child(order_dim)
	order_panel = Control.new(); order_panel.theme = theme; order_panel.visible = false
	ui.add_child(order_panel)
	order_panel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var order_heading := _catalog_sheet(order_panel,"발주",_toggle_order,func(): get_parent().tutorial.show_tip("order"))
	# 시안처럼 넓은 창. 나무 간판이 창 위로 나가므로 그만큼 내린다 (2026-12-22)
	order_panel.size = Vector2(384,24+LIST_H+14)   # 줄 다섯 개가 딱 들어가는 높이 (마지막 줄이 잘리지 않게)
	_place_order_panel()
	# 상품 카드 목록
	var sc := ScrollContainer.new(); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	# 카드와 버튼에서 시작한 입력도 목록에 전달해 드래그 시 버튼 누름을 취소한다.
	order_scroll = sc
	sc.scroll_deadzone = 100000   # 기본 끌기는 끄고 _input에서 직접 처리
	sc.position = Vector2(16,24)
	sc.size = Vector2(352,LIST_H)
	order_panel.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	sc.add_child(list)
	for it in items_by_cost():
		# 대표님이 고른 시안(2026-12-22) 배치: 밝은 카드 한 줄 + 펼치면 베이지 칸에 가격 조절과 발주 버튼
		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		var paper = UIArt.card_box()
		paper.set_content_margin_all(5)
		paper.content_margin_top = 0
		paper.content_margin_bottom = 0
		card.texture_filter = UIArt.FILTER
		card.add_theme_stylebox_override("panel",paper)
		list.add_child(card)
		var body := VBoxContainer.new()
		body.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.add_theme_constant_override("separation", 0)
		card.add_child(body)
		var header := Control.new()
		header.mouse_filter = Control.MOUSE_FILTER_PASS
		header.custom_minimum_size.y = 46
		body.add_child(header)
		_art(header,it.id,Rect2(3,4,38,38))
		var title := _catalog_caption(header,it.name,Rect2(NAME_X,5,170,19),15)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var shown := _catalog_caption(header,"진열",Rect2(NAME_X,24,24,17),12)
		shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		shown.add_theme_color_override("font_color",Storefront.MUTED)
		var cnt := _catalog_caption(header,"",Rect2(NAME_X+25,24,60,17),12)
		cnt.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
		cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var sale := _order_column(header,222,60,"판매",sale_price(it))
		# 펼쳤을 때만: 상품 레벨과 매입가
		var detail := Control.new()
		detail.name = "Detail"
		detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		header.add_child(detail)
		var level := _order_column(detail,118,56,"상품 레벨")
		var cost := _order_column(detail,174,48,"매입",it.cost)
		cost.accessibility_name = "매입 동전 " + _comma(it.cost)
		var btn := _order_button(14)
		btn.position = Vector2(284,9)
		btn.size = Vector2(54,28)
		header.add_child(btn)
		btn.pressed.connect(_order_tap.bind(_order.bind(it.id)))
		var hit := Button.new()
		hit.flat = true
		hit.focus_mode = Control.FOCUS_NONE
		hit.mouse_filter = Control.MOUSE_FILTER_PASS
		hit.size = Vector2(282,46)
		header.add_child(hit)
		hit.pressed.connect(_order_tap.bind(_order.bind(it.id)))
		# 베이지 칸: 가격 조절 (5%씩 -30~+30%, 대표님 2026-12-21) + 발주 버튼
		var tune := Panel.new()
		tune.name = "Price"
		tune.mouse_filter = Control.MOUSE_FILTER_PASS
		tune.texture_filter = UIArt.FILTER
		tune.add_theme_stylebox_override("panel",UIArt.info_row())
		tune.custom_minimum_size.y = ROW_STEP*3-4-46-5
		body.add_child(tune)
		var foot := Control.new()   # 베이지 칸 아래 카드 테두리 여백
		foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		foot.custom_minimum_size.y = 5
		body.add_child(foot)
		_catalog_caption(tune,"가격 설정",Rect2(10,17,54,22),12).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var slider := PriceSlider.new(price_pct.get(it.id,0))
		slider.position = Vector2(74,17)
		slider.size = Vector2(252,22)
		tune.add_child(slider)
		var pct := _catalog_caption(tune,_pct_text(slider.value),Rect2(150,3,100,14),12)
		pct.add_theme_constant_override("outline_size",0)
		for mark in [-30,0,30]:
			var end := _catalog_caption(tune,PriceSlider.text_of(mark),Rect2(74+slider.x_of(mark)-20,38,40,13),10)
			end.add_theme_color_override("font_color",Storefront.MUTED)
		slider.accessibility_name = "%s 가격 조절 %s" % [it.name,PriceSlider.text_of(slider.value)]
		slider.changed.connect(func(v: int):
			if v == 0: price_pct.erase(it.id)
			else: price_pct[it.id] = v
			pct.text = _pct_text(v)
			CornerText.center(tune,[pct])
			slider.accessibility_name = "%s 가격 조절 %s" % [it.name,PriceSlider.text_of(v)]
			_refresh_ui()
			_save_stock())
		var choices := Control.new()
		choices.mouse_filter = Control.MOUSE_FILTER_IGNORE
		choices.position = Vector2(8,54)
		tune.add_child(choices)
		var buttons := {}
		for option in [10, 0]:   # 10개와 최대, 둘만 (대표님 2026-12-25)
			var pick := _order_button(13)
			UIArt.button(pick,false,UIArt.BTN_CREAM)
			pick.pressed.connect(_order_tap.bind(_place_order.bind(it.id, option)))
			choices.add_child(pick)
			var amount_text := _catalog_caption(pick,"",Rect2(),12)
			amount_text.name = "Quantity"
			amount_text.set_meta("steady",true)
			_catalog_price(_price_row(pick,Rect2(0,0,10,16),0,"coin","",12),13)
			buttons[option] = pick
			_watch_poor(pick,func(): return money < maxi(1,_order_amount(it.id,option))*it.cost)
		order_rows[it.id] = {"card":card, "cnt":cnt, "btn":btn, "title":title, "header":header,
			"detail":detail, "level":level, "sale":sale,
			"hit":hit, "choices":choices, "buttons":buttons, "tune":tune, "foot":foot}
	UIArt.dress(order_panel,order_heading)
	_order_help_art()

# ---------- 상단·하단 화면 ----------
## 영업일 하나가 달력의 한 달이다. 4분 = 낮 2분 + 밤 2분 (대표님)
const DAY_LEN := 240.0
const OPEN_H := 9.0
const CLOSE_H := 21.0
var year := 0   # 0년 1월부터 시작 (대표님 2026-12-17)
var month := 1
var day_t := 0.0
var day_bar: ProgressBar
var clock_label: Label
const WEATHER_NAMES := {"sun":"맑음", "cloud":"흐림", "rain":"비", "snow":"눈"}
var weather_icon: TextureRect
var weather := "sun":
	set(value):
		weather = value if WEATHER_NAMES.has(value) else "sun"
		if weather_icon:
			_refresh_weather()

func _refresh_weather() -> void:
	weather_icon.texture = load(HUD_ART+"hud_"+weather+".png")
	weather_icon.accessibility_name = "날씨 " + WEATHER_NAMES[weather]
var date_label: Label
var season_label: Label  # 계절 | 시간 바 | 날짜 (가운데 점 대신 바, 대표님 2026-12-17)
var drop: Control
var drop_open := false
var drop_tween: Tween

func _hud(name: String) -> Texture2D:
	return load("res://art/soft/%s.svg" % name)

func _icon(parent: Control, id: String, x: float, y: float, side: float) -> TextureRect:
	var icon := TextureRect.new()
	if id=="close":
		parent.accessibility_name = "닫기"
		Storefront.skin(icon,Color("f5e9d8"),6,0)
		icon.draw.connect(func():
			icon.draw_line(Vector2(9,8),Vector2(21,20),Storefront.INK,2,true)
			icon.draw_line(Vector2(21,8),Vector2(9,20),Storefront.INK,2,true))
	else:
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
	if edge=="b87042" and area.size.y>100:
		panel.add_theme_stylebox_override("panel",Storefront.box(Storefront.PAPER,16,4))

	parent.add_child(panel)
	return panel

func _caption(parent: Control, title: String, area: Rect2, px := 14) -> Label:
	var label := _hud_label(title,px)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)   # 먼저 붙여야 우리 글씨체로 폭을 재서 칸이 멋대로 넓어지지 않는다
	label.position = area.position
	label.size = area.size
	return label

var gem_label: Label

func _hud_label(t: String, size := 15) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_constant_override("outline_size",0); l.add_theme_color_override("font_outline_color",Color(C_TEXT)); l.add_theme_font_size_override("font_size", size)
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

const ArtButton = preload("res://shop3d/art_button.gd")
const HUD_ART := "res://art/blender_ui/"

func _icon_path(id: String) -> String:
	var path := HUD_ART+id+".png"
	if id in ["magazine","slush_cup"] and not ResourceLoader.exists(path):
		return HUD_ART + ("magazine_rack.png" if id=="magazine" else "slush_counter.png")
	return path

var order_alert: TextureRect
var build_alert: TextureRect
var staff_alert: TextureRect
var research_alert: TextureRect
var guest_alert: TextureRect
var menu_alert: TextureRect   # 메뉴 안에 볼 것이 있으면 메뉴 단추에도 (대표님 2026-12-26)
var hud_root: Control

func _art(parent: Control, id: String, area: Rect2) -> TextureRect:
	var art := TextureRect.new()
	match id:
		"menu_panel","contest_paper","staff_card": Storefront.sheet(art)
		"menu_row": Storefront.skin(art,Color.WHITE,10,0)
		"frame": Storefront.skin(art,Storefront.MINT,7,0)
		_: art.texture = load(_icon_path(id))
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.position = area.position
	art.size = area.size
	parent.add_child(art)
	return art

# 모든 비용은 통화 아이콘과 숫자를 함께 표시한다. 변동 금액은 Price/Amount만 갱신한다.
func _price_row(parent: Control, area: Rect2, amount: int, currency := "coin", title := "", px := 14) -> HBoxContainer:
	var row := preload("res://shop3d/price_row.gd").new()
	row.name = "Price"
	row.position = area.position
	row.size = area.size
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation",2)
	parent.add_child(row)
	if title: _caption(row,title,Rect2(),px)
	var icon := _art(row,currency,Rect2())
	icon.name = "Icon"
	icon.custom_minimum_size = Vector2.ONE * minf(area.size.y,px+7)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var value := _caption(row,_comma(amount),Rect2(),px)
	value.name = "Amount"
	row.accessibility_name = title + (" 다이아 " if currency=="diamond" else " 동전 ") + value.text
	value.add_theme_constant_override("outline_size",0)
	row.setup(value,area.size.x == 0)
	return row

func _catalog_price(row: HBoxContainer, side := 15) -> void:
	row.add_theme_constant_override("separation",4)
	row.get_node("Icon").custom_minimum_size = Vector2.ONE * side
	for child in row.get_children():
		if child is Label: child.add_theme_color_override("font_color",Storefront.TEXT)

func _balance(root: Control, area: Rect2, currency: String) -> Label:
	var panel := _plate(root,area)
	panel.add_theme_stylebox_override("panel",Storefront.hud_pill())
	var row := _price_row(panel,Rect2(27,0,area.size.x-37,area.size.y),0,currency,"",15)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	# 동전·다이아 그림은 칸보다 크게, 왼쪽 끝에 걸쳐 삐져나오게
	var coin := row.get_node("Icon") as TextureRect
	row.remove_child(coin)
	panel.add_child(coin)
	# 더하기까지 한 장으로 그린 아이콘 (대표님이 주신 그림 2026-12-22). 동전·다이아 크기와 자리는 예전 그대로
	coin.texture = UIArt.GEM_PLUS if currency == "diamond" else UIArt.COIN_PLUS
	coin.position = Vector2(-8,-1.4) if currency == "diamond" else Vector2(-7,-1.6)
	coin.size = Vector2(32,28.8) if currency == "diamond" else Vector2(31.7,29.2)
	coin.pivot_offset = coin.size/2
	# 누르면 아이콘이 통째로 쏙 들어갔다가 튀어나온다. 나중에 충전 상점으로 이어질 자리
	var tap := Button.new()
	tap.name = "Charge"
	tap.accessibility_name = ("다이아" if currency == "diamond" else "동전")+" 충전"
	tap.position = Vector2(-12,-6)
	tap.size = Vector2(40,38)
	for state in ["normal","hover","pressed","disabled","focus","hover_pressed"]: tap.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	panel.add_child(tap)
	var squeeze := func(to: float, shade: Color, time: float):
		var tw := coin.create_tween().set_parallel().set_ignore_time_scale(true)
		tw.tween_property(coin,"scale",Vector2.ONE*to,time).set_trans(Tween.TRANS_BACK if to == 1.0 else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(coin,"modulate",shade,time)
	tap.button_down.connect(func(): squeeze.call(0.84,Color(0.85,0.85,0.85),0.06))
	tap.button_up.connect(func(): squeeze.call(1.0,Color.WHITE,0.22))
	tap.pressed.connect(func(): get("decor").open_charge(currency))
	var amount := row.get_node("Amount") as Label
	amount.add_theme_color_override("font_color",Color.WHITE)
	amount.add_theme_color_override("font_outline_color",Color("2e2118"))
	amount.add_theme_constant_override("outline_size",4)
	row.get_node("Amount").text = ""  # 첫 갱신 때 칸 너비가 꼭 맞춰지게
	return row.get_node("Amount")

func _update_balance(label: Label, amount: int, currency: String) -> void:
	var formatted := _comma(amount)
	if label.text == formatted: return
	label.text = formatted
	var row := label.get_parent() as HBoxContainer
	row.accessibility_name = currency + " " + formatted
	# 칸 너비를 숫자 길이에 맞춰 줄인다 (여백이 너무 많다, 대표님 2026-12-17). 너무 길면 글씨를 줄임
	var px := 15
	var font := label.get_theme_font("font")
	const MAX_W := 150.0
	while px > 8 and 27+font.get_string_size(formatted,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+11 > MAX_W:
		px -= 1
	label.add_theme_font_size_override("font_size",px)
	var panel := row.get_parent() as Control
	panel.size.x = ceilf(maxf(52.0, 27+font.get_string_size(formatted,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+11)/2.0)*2.0
	row.size.x = panel.size.x-37
	if money_label and gem_label:
		var money_panel := money_label.get_parent().get_parent() as Control
		gem_label.get_parent().get_parent().position.x = money_panel.position.x + money_panel.size.x + 16  # 다이아 그림이 왼쪽으로 삐져나오는 만큼 더 띄움
	_place_date()

## 돈 · 다이아 · 날짜를 윗줄 한 줄에 가로로 (대표님 2026-12-17). 너무 길어 메뉴 버튼에 닿으면 날짜만 아랫줄로
func _place_date() -> void:
	if not (money_label and gem_label and date_label): return
	var gem_panel := gem_label.get_parent().get_parent() as Control
	var date_panel := date_label.get_parent() as Control
	if _landscape():
		var money_panel := money_label.get_parent().get_parent() as Control
		var right := _screen_w() - 40 - 64 - 6   # 메뉴와 그 왼쪽 선물상자, 트로피
		gem_panel.position.x = right - gem_panel.size.x
		money_panel.position.x = gem_panel.position.x - 16 - money_panel.size.x
		date_panel.position = Vector2(22, money_panel.position.y)
		var slip = get("receipt")   # 영수증 버튼은 날짜 칸 바로 옆 (대표님 2026-12-25)
		if slip and slip.button: slip.button.position = Vector2(22+date_panel.size.x+6, money_panel.position.y)
		return
	var x := gem_panel.position.x + gem_panel.size.x + 6
	if x + date_panel.size.x <= 314:
		date_panel.position = Vector2(x, gem_panel.position.y)
	else:
		date_panel.position = Vector2(14, gem_panel.position.y + 31)

func _action(parent: Control, id: String, area: Rect2, title: String, callback: Callable) -> ArtButton:
	var button := ArtButton.new(id,area,HUD_ART)
	if id == "hud_order": button.name = "07_order"
	if id == "hud_build": button.name = "08_build"
	parent.add_child(button)
	button.face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if id == "04_menu":  # 메뉴 버튼은 2D로 깔끔하게 (대표님 2026-12-17)
		button.face.texture = null
		Storefront.menu_icon(button.face)
	if id != "04_menu":
		button.face.size = Vector2(72,72)
		button.face.position.x = (area.size.x-72)/2
		button.face.pivot_offset = Vector2(36,42)
		# 글씨는 그림과 따로 둔다. 누를 때 그림만 줄어야 글씨가 안 떨린다 (대표님 2026-12-25)
		var label := _caption(button,title,Rect2(button.face.position.x,58,72,22),16)
		label.add_theme_color_override("font_color",Color("fffaf0"))
		label.add_theme_color_override("font_outline_color",Storefront.TEXT)
		label.add_theme_font_override("font",preload("res://fonts/jua_centered.tres"))  # 아이콘 글씨는 주아체 (대표님 2026-12-18)
		label.add_theme_constant_override("outline_size",5)
	button.accessibility_name = title
	button.pressed.connect(callback)
	return button

func _menu_row() -> Button:
	var button := Button.new()
	_gold_btn(button)
	return button

func _hud_top() -> float:
	if _landscape(): return maxf(safe_top,6.0)   # 가로 화면은 맨 위까지 붙인다 (대표님 2026-12-25)
	return SAFE if OS.has_feature("mobile") or SAFE > SAFE_MIN else 14.0

## 화면 폭 (세로 화면은 360 고정, 가로 화면이면 넓어짐)
func _screen_w() -> float:
	return SW

## 가로 화면 (대표님 2026-12-17 시험): 날짜 왼쪽 위, 돈·다이아 메뉴 왼쪽, 메뉴 오른쪽 위, 발주 왼쪽 아래, 건설 오른쪽 아래
func _landscape() -> bool:
	return _screen_w() > SH

func _build_hud(ui: CanvasLayer, theme: Theme) -> void:
	var root := Control.new(); root.theme = theme; root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var W := _screen_w()
	root.size = Vector2(W, SH); ui.add_child(root)
	hud_root = root
	root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var st := _hud_top()
	money_label = _balance(root,Rect2(14,st,134,26),"coin")   # 글씨는 그대로, 위아래·양옆 여백만 줄임 (대표님 2026-12-17)
	gem_label = _balance(root,Rect2(156,st,102,26),"diamond")
	var bar := _plate(root,Rect2(14,st+31,140,26))  # 시간 바를 세로로 세워 칸을 줄임 (대표님 2026-12-17)
	bar.add_theme_stylebox_override("panel",Storefront.hud_pill())
	weather_icon = _art(bar,"hud_"+weather,Rect2(-8,-4,34,34))  # 돈·다이아처럼 왼쪽 끝에 삐져나오게
	_refresh_weather()
	season_label = _caption(bar,"",Rect2(29,0,30,26),13)
	season_label.add_theme_color_override("font_color",Color.WHITE)
	season_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	date_label = _caption(bar,"",Rect2(60,0,70,26),13)
	date_label.add_theme_color_override("font_color",Color.WHITE)
	date_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	clock_label = _caption(bar,"",Rect2(),13)
	clock_label.hide()
	day_bar = ProgressBar.new()
	day_bar.position = Vector2(129,6)  # 칸 높이 26 가운데
	day_bar.fill_mode = ProgressBar.FILL_BOTTOM_TO_TOP  # 위에서부터 줄어듦
	day_bar.show_percentage = false
	day_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	day_bar.max_value = DAY_LEN
	day_bar.step = 0.0
	for key in ["background","fill"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("ebddc6" if key=="background" else "5dbfa6")
		style.set_corner_radius_all(2)
		day_bar.add_theme_stylebox_override(key,style)
	bar.add_child(day_bar)
	day_bar.size = Vector2(4,14)
	_refresh_clock()
	menu_button = _action(root,"04_menu",Rect2(W-40,st,26,26),"메뉴",_toggle_drop)  # 돈·다이아 칸과 같은 높이·같은 모양
	menu_alert = _art(menu_button,"09_alert",Rect2(18,-2,10,10))
	menu_alert.hide()
	var dock := Control.new()
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock.position = Vector2(0,SH-94)
	root.add_child(dock)
	# 가로 화면이면 발주·건설을 양쪽 아래 끝까지 붙인다
	var edge := 2.0 if _landscape() else 49.0
	if _landscape(): dock.position.y = SH-86
	var order := _action(dock,"hud_order",Rect2(edge,0,88,82),"발주",_bottom_pick.bind("발주"))
	var build := _action(dock,"hud_build",Rect2(W-88-edge,0,88,82),"건설",_bottom_pick.bind("건설"))
	build_button = build
	order_alert = _art(order.face,"09_alert",Rect2(52,4,16,16))
	build_alert = _art(build.face,"09_alert",Rect2(52,4,16,16))
	order_alert.hide()
	build_alert.hide()
	drop = Control.new()
	drop.clip_contents = true
	drop.position = Vector2(W-14-DROP_W,st+31)
	drop.size = Vector2(DROP_W,0)
	root.add_child(drop)
	if _landscape():
		_build_side_menu(W, st)
		_refresh_hud()
		return
	var menu := _plate(drop,Rect2(0,0,DROP_W,DROP_H))
	menu.texture_filter = UIArt.FILTER
	menu.add_theme_stylebox_override("panel",UIArt.info_row())
	for i in MENU_ENTRIES.size():
		var entry: Array = MENU_ENTRIES[i]
		var last := i==MENU_ENTRIES.size()-1 and i%2==0
		var b := _menu_row()
		b.position = Vector2(10+126*(i%2),11+DROP_STEP*floori(i/2.0))
		b.size = Vector2(248 if last else 122,40)
		b.accessibility_name = entry[1]
		UIArt.card_button(b)
		b.name = entry[0]
		menu.add_child(b)
		var icon_id: String = {"note":"menu_research","06_rating":"menu_rating"}.get(entry[0],entry[0])
		_art(b,icon_id,Rect2(65 if last else 6,3,34,34))
		_catalog_caption(b,entry[1],Rect2(100 if last else 41,0,77,40),14)
		if entry[0] == "menu_staff":
			staff_alert = _art(b,"09_alert",Rect2(100,2,12,12))
			staff_alert.hide()
		if entry[0] == "note":
			research_alert = _art(b,"09_alert",Rect2(100,2,12,12))
			research_alert.hide()
		if entry[0] == "menu_guest":
			guest_alert = _art(b,"09_alert",Rect2(100,2,12,12))
			guest_alert.hide()
		b.pressed.connect(_menu_pick.bind(entry[1]))
	_refresh_hud()

## 가로 화면 메뉴: 오른쪽 벽을 따라 세로 한 줄 (대표님 2026-12-17). 아이콘 + 이름 작은 칸
const SIDE_W := 96.0
const SIDE_STEP := 31.0   # 열 칸이 화면 안에
var build_button: Control
func _build_side_menu(W: float, st: float) -> void:
	drop.position = Vector2(W-14-SIDE_W, st+32)
	drop.size = Vector2(SIDE_W, 0)
	for i in MENU_ENTRIES.size():
		var entry: Array = MENU_ENTRIES[i]
		var b := _menu_row()
		b.position = Vector2(0, SIDE_STEP*i)
		b.size = Vector2(SIDE_W, 28)
		b.accessibility_name = entry[1]
		UIArt.card_button(b)
		b.name = entry[0]
		drop.add_child(b)
		var icon_id: String = {"note":"menu_research","06_rating":"menu_rating"}.get(entry[0],entry[0])
		UIArt.fitted(b,"art:"+icon_id,load(_icon_path(icon_id)),Rect2(7,5,20,18))   # 안쪽 선에 안 닿게 모두 같은 칸
		var cap: Label = _catalog_caption(b,entry[1],Rect2(32,0,SIDE_W-36,28),13)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var dot := _art(b,"09_alert",Rect2(SIDE_W-14,2,10,10))
		dot.hide()
		match entry[0]:
			"menu_staff": staff_alert = dot
			"note": research_alert = dot
			"menu_guest": guest_alert = dot
		b.pressed.connect(_menu_pick.bind(entry[1]))

## 메뉴가 펼쳐지는 높이 (가로 화면은 세로 한 줄)
func _drop_h() -> float:
	return SIDE_STEP*MENU_ENTRIES.size()-4 if _landscape() else DROP_H

func _refresh_hud() -> void:
	season_label.text = _season()
	date_label.text = "%d년 %d월" % [year,month]
	var x := 29.0 + season_label.get_minimum_size().x + 6.0
	day_bar.position.x = x
	date_label.position.x = x + 4.0 + 6.0
	date_label.get_parent().size.x = date_label.position.x + date_label.get_minimum_size().x + 10.0
	_place_date()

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
	date_label.get_parent().tooltip_text = WEATHER_NAMES[weather] + " · " + clock_label.text

func _tick_calendar(dt: float) -> void:
	day_t += dt
	while day_t >= DAY_LEN:
		day_t -= DAY_LEN
		month += 1
		if month > 12: month = 1; year += 1
		_pick_weather()
		_refresh_hud()
	_refresh_clock()

func _toggle_drop() -> void:
	drop_open = not drop_open
	if drop_tween: drop_tween.kill()
	drop_tween = create_tween().set_ignore_time_scale(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	drop_tween.tween_property(drop, "size:y", _drop_h() if drop_open else 0.0, 0.3 if drop_open else 0.15)
	# 가로 화면은 메뉴 줄이 오른쪽 아래 건설 버튼까지 내려와서, 펼친 동안 건설 버튼을 숨긴다
	if _landscape() and build_button: build_button.visible = not drop_open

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
		row.level.text = str(product_level(it.id))
		row.sale.get_node("Amount").text = _comma(price)
		row.sale.accessibility_name = "판매 동전 " + _comma(price)
		row.hit.accessibility_name = "%s 레벨 %d, 발주가 %s원, 판매가 %s원" % [it.name,product_level(it.id),_comma(it.cost),_comma(price)]
		var have := _stock_count(it.id); var mx := _max_count(it.id)
		row.cnt.text = "%d / %d" % [have, mx]
		var low := mx > 0 and have * 4 <= mx
		if row.get("low") != low:
			row.low = low
			row.cnt.add_theme_color_override("font_color",Color("c8583a") if low else Storefront.MUTED)
		var going := pending.has(it.id)
		var btn: Button = row.btn
		btn.add_theme_font_size_override("font_size",13)
		btn.disabled = going or have >= mx
		row.hit.disabled = btn.disabled
		row.choices.visible = selected_product == it.id and not btn.disabled
		row.detail.visible = row.choices.visible
		row.tune.visible = row.choices.visible
		row.foot.visible = row.choices.visible   # 접힌 줄은 위아래 여백이 같게
		if row.tune.visible and not row.get("inked",false):   # 처음 펼칠 때 글자 외곽 기준으로 맞춤
			row.inked = true
			CornerText.center(row.tune,row.tune.find_children("*","Label",false,false))
			CornerText.center(row.detail)
		# 버튼 판: 펼쳤을 때 "접기"는 연회색(보조), 나머지는 주황
		if row.get("open") != row.choices.visible:
			row.open = row.choices.visible
			_order_skin(btn,not row.open)
			for pick in row.buttons.values(): pick.set_meta("spot",[])
		if going:
			var shipment: Dictionary = pending[it.id]
			btn.text = "%d개\n%d초" % [shipment.amount, ceili(shipment.time)]
		elif have >= mx: btn.text = "자리 없음"
		elif row.choices.visible:
			btn.text = "접기"
			var moved := false
			for option in row.buttons:
				var pick: Button = row.buttons[option]
				var n := _order_amount(it.id, option)
				# 최대 개수와 같아지는 10개 버튼은 숨긴다 (같은 값 버튼이 둘 나오지 않게)
				pick.visible = option == 0 or n < _order_amount(it.id, 0)
				var q: Label = pick.get_node("Quantity")
				var amt: Label = pick.get_node("Price/Amount")
				var qt := ("최대 " if option == 0 else "") + "%s개 발주" % _comma(n)
				var at := _comma(n * it.cost)
				if q.text != qt or amt.text != at or not q.has_node("Ink"):   # 바뀔 때만 글자 외곽 기준으로 다시 맞춤
					q.text = qt
					amt.text = at
					moved = true
				pick.get_node("Price").accessibility_name = "동전 " + _comma(n * it.cost)
				pick.accessibility_name = "%s %d개 발주, %s원" % [it.name,n,_comma(n * it.cost)]
				pick.disabled = n == 0 or n * it.cost > money
				pick.modulate.a = 0.6 if pick.disabled else 1.0
			if moved: _ink_picks(row)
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

## 돈이 모자란 단추를 누르면 알린다 (simulation.gd)
func _watch_poor(_button: Control, _short: Callable, _gem := false) -> void:
	pass

func _refresh_money_label() -> void:
	_update_balance(money_label,money,"동전")

func _sale_reward(amount: int, cell: Vector2, _level_up := false) -> void:
	_float_text("+%s" % _comma(amount), cellf_pos(cell) + Vector2(0, -36), Color("ffd447"))

func _float_text(t: String, at: Vector2, col: Color) -> void:
	var l := Label.new(); l.text = t
	l.add_theme_font_override("font", load("res://fonts/jua_centered.tres"))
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

## 동물이 말하는 글은 개구체 (대표님 2026-12-18). 획이 가늘어 14보다 작게 쓰지 않는다
const SPEECH_FONT := preload("res://fonts/Gaegu-Bold.ttf")
func _speech(label: Label, px := 14) -> Label:
	label.add_theme_font_override("font",SPEECH_FONT)
	label.add_theme_font_size_override("font_size",maxi(px,14))
	return label

const UIArt = preload("res://shop3d/ui_art.gd")
const NAME_X := 46.0        # 발주 줄에서 이름이 시작하는 자리
const ROW_STEP := 50.0      # 접힌 줄 46 + 사이 4. 펼친 줄은 딱 세 줄 높이(150)
const LIST_H := ROW_STEP*5-4.0
const CHOICE_W := 326.0     # 발주 버튼 줄 폭

func _pct_text(v: int) -> String:
	return PriceSlider.text_of(v) + (" (기본)" if v == 0 else "")

## 발주 줄 오른쪽 칸 하나: 왼쪽 가는 선, 위에 작은 이름, 아래에 값 (cost가 없으면 글자 값)
func _order_column(parent: Control, x: float, w: float, title: String, amount := -1) -> Control:
	var line := AtlasTexture.new()
	line.atlas = UIArt.PANEL
	line.region = Rect2(40,40,8,40)
	UIArt.picture(parent,line,Rect2(x,9,1,28)).modulate = Color(0.86,0.8,0.72)
	_catalog_caption(parent,title,Rect2(x+1,6,w-1,16),11).add_theme_color_override("font_color",Storefront.MUTED)
	if amount < 0: return _catalog_caption(parent,"",Rect2(x+1,22,w-1,18),13)
	var row := _price_row(parent,Rect2(x+1,22,w-1,18),amount,"coin","",13)
	_catalog_price(row,14)
	return row

## 발주 줄 오른쪽 버튼: 평소 주황에 크림 글씨, 펼치면 연회색 "접기"
func _order_skin(b: Button, folded := true) -> void:
	UIArt.button(b,not folded)
	b.icon = null if folded else UIArt.CARET
	b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.add_theme_constant_override("icon_max_width",9)
	b.add_theme_constant_override("h_separation",3)
	if not folded:
		var box := b.get_theme_stylebox("normal")
		box.content_margin_left = 9
		box.content_margin_right = 9
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_disabled_color"]:
		b.add_theme_color_override(state,Color("fff8e6") if folded else Color("4c6274"))
	b.add_theme_color_override("font_outline_color",Color("9a4f14"))
	b.add_theme_constant_override("outline_size",4 if folded else 0)

## 발주 버튼들: 한 줄에 "10개 발주 ●500". 좁으면 두 줄로
func _layout_picks(row: Dictionary) -> void:
	var shown: Array = row.buttons.values().filter(func(b): return b.visible)
	var w := floorf((CHOICE_W-6.0*(shown.size()-1))/shown.size())
	var need := 0.0
	for pick in shown:
		var q: Label = pick.get_node("Quantity")
		need = maxf(need,_ink_w(q)+_ink_w(pick.get_node("Price/Amount"))+13+4+6+14)
	var two := need > w
	var h := 36.0 if two else 32.0
	row.choices.position.y = 52 if two else 55
	for i in shown.size():
		var pick: Button = shown[i]
		pick.position = Vector2(i*(w+6),0)
		pick.size = Vector2(w,h)
		var q: Label = pick.get_node("Quantity")
		var price: HBoxContainer = pick.get_node("Price")
		# 펼쳐 둔 동안 숫자만 바뀌면 글씨와 동전 자리는 그대로 둔다 (대표님 2026-12-25 글씨 떨림)
		var spot := [two,w,q.text.length(),price.get_node("Amount").text.length()]
		if pick.get_meta("spot",[])==spot: continue
		pick.set_meta("spot",spot)
		price.alignment = BoxContainer.ALIGNMENT_CENTER if two else BoxContainer.ALIGNMENT_BEGIN
		var qw := _ink_w(q); var pw := _ink_w(price.get_node("Amount"))+17
		if two:
			q.position = Vector2(0,1); q.size = Vector2(w,15)
			price.position = Vector2(0,16); price.size = Vector2(w,15)
		else:
			var x := roundf((w-qw-6-pw)/2)
			q.position = Vector2(x,0); q.size = Vector2(qw,h)
			price.position = Vector2(x+qw+6,0); price.size = Vector2(pw,h)
		price.queue_sort()

## 바뀐 발주 버튼의 자리와 글자를 다시 맞춘다. 그리는 사이에 또 바뀌면 끝난 뒤 한 번 더
func _ink_picks(row: Dictionary) -> void:
	if row.get("inking",false):
		row.again = true
		return
	row.inking = true
	_layout_picks(row)
	for pick in row.buttons.values():
		if pick.visible: CornerText.center(pick,[pick.get_node("Quantity")])
	get_tree().create_timer(0.1,true,false,true).timeout.connect(func():
		row.inking = false
		if row.get("again",false):
			row.again = false
			_ink_picks(row))

func _ink_w(l: Label) -> float:
	var text := l.text
	if l.has_meta("steady"):   # 숫자마다 같은 폭 (CornerText와 같게)
		for d in "0123456789": text = text.replace(d,"4")
	return ceilf(l.get_theme_font("font").get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,l.get_theme_font_size("font_size")).x)

## 도움말 "?"는 간판의 "발주" 글씨 바로 옆에 (대표님 2026-12-22)
func _order_help_art() -> void:
	for l in order_panel.get_children():
		if l is Label and l.text == "발주": UIArt.help_beside(order_panel,l)
