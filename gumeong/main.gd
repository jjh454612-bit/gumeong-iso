extends Node2D
## 구멍가게 키우기 — 1단계(구멍가게)
## 화면 전체가 매장. 기준 해상도 360x640 세로. 매장 그림은 180x276 픽셀아트를 2배로 그린다.
## 흐름: 불량식품 하나로 시작 → 팔아서 번 돈으로 다음 매대를 연다 → 재고가 떨어지면 발주 → 택배 기사가 채워 준다.
## 실행 인자 `-- autotest` 를 주면 정해진 순서로 스스로 플레이한다(검증용).

# ================= 상수 =================
const SC := 2
const W := 360
const SCENE_Y := 36
var scene_top := SCENE_Y
const BAR_H := 52
const WALK_SPEED := 58.0
const DAY_LEN := 150.0          # 09:00~21:00 = 150초
const OPEN_H := 9.0
const CLOSE_H := 21.0
const GOAL_MONEY := 60000
const ORDER_N := 20
const MAX_CUSTOMERS := 10
const QUEUE_MAX := 5
const PATIENCE := 16.0
const OFFLINE_CAP := 2 * 3600.0
var active_slot := 0
var SAVE_PATH := "user://save_slot_1.json"
const CELL := 4.0

# 매장 안 위치 (원본 픽셀 좌표 180x276)
var DOOR_N := Vector2(90, 201)         # 출입문 (가게 안쪽 끝) — 단계마다 _configure_layout 에서 바뀜
var SIDE_Y := 219.0                     # 인도 가운데 줄
var TRUCK_Y := 268.0                    # 트럭 바퀴 바닥
var TRUCK_STOP_X := 62.0                # 가게 앞에 설 때 트럭 왼쪽 끝
var OWNER_N := Vector2(146, 44)
var COUNTER_N := Vector2(124, 64)       # 계산대 왼쪽 아래
var STAFF_HOME_N := Vector2(34, 192)
var MAP_W := 180.0                      # 매장 그림 원본 크기 (중형마트는 300x412)
var MAP_H := 276.0
const CV_EXTRA := 48.0                  # 편의점은 구멍가게보다 세로로 이만큼 길다 (문·인도·차도가 그만큼 아래로)
const MART_GOAL := 300000                # 편의점 → 중형마트 승급 비용

## 원하는 상품부터 자유롭게 연다 (unlock = 여는 데 드는 돈)
const ITEMS := [
	# --- 편의점 (cv1: 편의점에서만 / cv: 편의점부터 마트까지). 위에서 아래로 발주비·판매가·오픈비가 커진다 ---
	{"id": "cvpen", "name": "볼펜", "cost": 300, "price": 600, "weight": 2.5, "unlock": 0, "cv1": true},
	{"id": "cvnote", "name": "노트", "cost": 500, "price": 1000, "weight": 2.0, "unlock": 2500, "cv1": true},
	{"id": "energybar", "name": "에너지바", "cost": 600, "price": 1200, "weight": 2.5, "unlock": 4000, "cv1": true},
	{"id": "cvsnack", "name": "과자", "cost": 700, "price": 1400, "weight": 3.0, "unlock": 6000, "cv1": true},
	{"id": "can", "name": "캔음료", "cost": 750, "price": 1500, "weight": 3.0, "unlock": 8000, "cv1": true},
	{"id": "cupramen", "name": "컵라면", "cost": 900, "price": 1800, "weight": 2.5, "unlock": 10000, "cv1": true},
	{"id": "riceball", "name": "삼각김밥", "cost": 1000, "price": 2000, "weight": 3.0, "unlock": 13000, "cv": true},
	{"id": "bottle", "name": "병음료", "cost": 1100, "price": 2200, "weight": 2.5, "unlock": 16000, "cv1": true},
	{"id": "battery", "name": "건전지", "cost": 1300, "price": 2600, "weight": 1.2, "unlock": 20000, "cv": true},
	{"id": "sandwich", "name": "샌드위치", "cost": 1800, "price": 3500, "weight": 2.2, "unlock": 26000, "cv": true},
	{"id": "shampoo", "name": "샴푸", "cost": 2200, "price": 4200, "weight": 1.2, "unlock": 33000, "cv1": true},
	{"id": "frozen", "name": "냉동식품", "cost": 2500, "price": 4800, "weight": 1.5, "unlock": 40000, "cv1": true},
	{"id": "lunchbox", "name": "도시락", "cost": 2800, "price": 5300, "weight": 2.0, "unlock": 48000, "cv": true},
	{"id": "umbrella", "name": "우산", "cost": 3500, "price": 6500, "weight": 0.8, "unlock": 60000, "cv": true},
	# 생활용품: 편의점에서는 빠지고 중형마트부터 (마트 코너에 들어 있음)
	{"id": "household", "name": "생활용품", "cost": 1000, "price": 2000, "weight": 1.3, "unlock": 4000, "skip_cv": true},
	# --- 구멍가게 ---
	{"id": "candy", "name": "불량식품", "cost": 50, "price": 100, "weight": 3.0, "unlock": 0},
	{"id": "pen", "name": "볼펜", "cost": 140, "price": 350, "weight": 2.0, "unlock": 1400},
	{"id": "eraser", "name": "지우개", "cost": 150, "price": 300, "weight": 2.0, "unlock": 2000},
	{"id": "note", "name": "노트", "cost": 400, "price": 800, "weight": 1.5, "unlock": 4500},
	{"id": "snack", "name": "과자", "cost": 600, "price": 1000, "weight": 3.0, "unlock": 9000},
	{"id": "drink", "name": "음료수", "cost": 500, "price": 900, "weight": 3.0, "unlock": 15000},
	{"id": "icecream", "name": "아이스크림", "cost": 400, "price": 800, "weight": 2.5, "unlock": 24000},
	{"id": "ramen", "name": "라면", "cost": 500, "price": 1000, "weight": 2.0, "unlock": 36000},
	# 중형마트 상품 (mart: 중형마트부터 보임)
	{"id": "jelly", "name": "젤리", "cost": 600, "price": 1200, "weight": 2.5, "unlock": 22000, "mart": true},
	{"id": "milk", "name": "우유", "cost": 1300, "price": 2400, "weight": 3.0, "unlock": 45000, "mart": true},
	{"id": "sports", "name": "이온음료", "cost": 900, "price": 1700, "weight": 2.5, "unlock": 30000, "mart": true},
	{"id": "cabbage", "name": "양배추", "cost": 1600, "price": 3200, "weight": 2.0, "unlock": 52000, "mart": true},
	{"id": "carrot", "name": "당근", "cost": 800, "price": 1700, "weight": 2.0, "unlock": 27000, "mart": true},
	{"id": "onion", "name": "양파", "cost": 700, "price": 1500, "weight": 2.5, "unlock": 24000, "mart": true},
	{"id": "apple", "name": "사과", "cost": 1800, "price": 3500, "weight": 2.5, "unlock": 60000, "mart": true},
	{"id": "banana", "name": "바나나", "cost": 1500, "price": 3000, "weight": 2.5, "unlock": 52000, "mart": true},
	{"id": "watermelon", "name": "수박", "cost": 9000, "price": 16000, "weight": 0.8, "unlock": 220000, "mart": true},
	{"id": "pork", "name": "돼지고기", "cost": 6000, "price": 11000, "weight": 1.5, "unlock": 180000, "mart": true},
	{"id": "beef", "name": "소고기", "cost": 15000, "price": 26000, "weight": 0.8, "unlock": 450000, "mart": true},
	{"id": "chicken", "name": "닭고기", "cost": 5000, "price": 9000, "weight": 1.5, "unlock": 150000, "mart": true},
	# --- 대형마트 (해금비 = 첫 재고 20개 원가 수준) ---
	{"id": "mackerel", "name": "고등어", "cost": 3000, "price": 5500, "weight": 2.0, "unlock": 60000, "big": true},
	{"id": "shrimp", "name": "새우", "cost": 7000, "price": 12000, "weight": 1.2, "unlock": 140000, "big": true},
	{"id": "squid", "name": "오징어", "cost": 4000, "price": 7000, "weight": 1.5, "unlock": 80000, "big": true},
	{"id": "salmon", "name": "연어", "cost": 12000, "price": 20000, "weight": 0.9, "unlock": 240000, "big": true},
	{"id": "sushi", "name": "초밥", "cost": 6000, "price": 11000, "weight": 1.8, "unlock": 120000, "big": true},
	{"id": "friedchicken", "name": "치킨", "cost": 9000, "price": 16000, "weight": 1.6, "unlock": 180000, "big": true},
	{"id": "sidedish", "name": "반찬", "cost": 2500, "price": 5000, "weight": 2.0, "unlock": 50000, "big": true},
	{"id": "bread", "name": "식빵", "cost": 1800, "price": 3500, "weight": 2.5, "unlock": 36000, "big": true},
	{"id": "cake", "name": "케이크", "cost": 14000, "price": 25000, "weight": 0.7, "unlock": 280000, "big": true},
	{"id": "croissant", "name": "크루아상", "cost": 1500, "price": 3000, "weight": 2.2, "unlock": 30000, "big": true},
	{"id": "dumpling", "name": "냉동만두", "cost": 4000, "price": 7500, "weight": 2.0, "unlock": 80000, "big": true},
	{"id": "pizza", "name": "냉동피자", "cost": 5000, "price": 9000, "weight": 1.5, "unlock": 100000, "big": true},
	{"id": "egg", "name": "계란", "cost": 4500, "price": 7500, "weight": 2.5, "unlock": 90000, "big": true},
	{"id": "cheese", "name": "치즈", "cost": 3500, "price": 6500, "weight": 1.8, "unlock": 70000, "big": true},
	{"id": "yogurt", "name": "요거트", "cost": 1200, "price": 2400, "weight": 2.5, "unlock": 24000, "big": true},
	{"id": "tuna", "name": "참치캔", "cost": 1500, "price": 2800, "weight": 2.2, "unlock": 30000, "big": true},
	{"id": "coffee", "name": "커피", "cost": 6000, "price": 11000, "weight": 1.5, "unlock": 120000, "big": true},
	{"id": "cereal", "name": "시리얼", "cost": 3000, "price": 5500, "weight": 1.8, "unlock": 60000, "big": true},
]
## 중형마트 코너. cost 0 인 코너는 승급하면 바로 열리고, 나머지는 돈을 내고 연다.
## 코너가 열려야 그 안의 상품을 하나씩 열 수 있다.
const CORNERS := [
	{"id": "drinks", "name": "음료 코너", "cost": 0, "color": "#3d6fd9", "sign": Vector2(46, 7), "bsign": Vector2(62, 78), "items": ["drink", "milk", "sports", "icecream"]},
	{"id": "meat", "name": "정육 코너", "cost": 120000, "color": "#e0453a", "sign": Vector2(236, 7), "bsign": Vector2(60, 7), "clerk": Vector2(60, 42), "items": ["pork", "beef", "chicken"]},
	{"id": "snacks", "name": "간식 코너", "cost": 0, "color": "#f08a32", "sign": Vector2(60, 70), "bsign": Vector2(40, 166), "items": ["candy", "snack", "jelly", "ramen"]},
	{"id": "meal", "name": "간편식 코너", "cost": 0, "color": "#4fae4f", "sign": Vector2(120, 70), "bsign": Vector2(108, 166), "items": ["riceball", "sandwich", "lunchbox"]},
	{"id": "daily", "name": "생필품 코너", "cost": 0, "color": "#9a62c9", "sign": Vector2(196, 70), "bsign": Vector2(176, 166), "items": ["household", "battery", "note", "pen", "eraser", "umbrella"]},
	{"id": "veg", "name": "야채 코너", "cost": 45000, "color": "#2f7a3a", "sign": Vector2(60, 224), "bsign": Vector2(76, 352), "items": ["cabbage", "carrot", "onion"]},
	{"id": "fruit", "name": "과일 코너", "cost": 70000, "color": "#d65f86", "sign": Vector2(60, 268), "bsign": Vector2(76, 396), "items": ["apple", "banana", "watermelon"]},
	# --- 대형마트 코너 (수산·델리·베이커리는 직원이 카운터 뒤에 서 있다) ---
	{"id": "dairy", "name": "유제품 코너", "cost": 100000, "color": "#6a8ad0", "bsign": Vector2(166, 78), "items": ["egg", "cheese", "yogurt"], "big": true},
	{"id": "grocery", "name": "가공식품 코너", "cost": 120000, "color": "#c0603a", "bsign": Vector2(244, 166), "items": ["tuna", "coffee", "cereal"], "big": true},
	{"id": "frozen", "name": "냉동 코너", "cost": 150000, "color": "#3a8ec9", "bsign": Vector2(239, 78), "items": ["dumpling", "pizza"], "big": true},
	{"id": "bakery", "name": "베이커리 코너", "cost": 200000, "color": "#b8763a", "bsign": Vector2(352, 96), "clerk": Vector2(352, 128), "items": ["bread", "cake", "croissant"], "big": true},
	{"id": "seafood", "name": "수산 코너", "cost": 250000, "color": "#2f6f9a", "bsign": Vector2(202, 7), "clerk": Vector2(202, 42), "items": ["mackerel", "shrimp", "squid", "salmon"], "big": true},
	{"id": "deli", "name": "델리 코너", "cost": 300000, "color": "#5a4a3a", "bsign": Vector2(344, 7), "clerk": Vector2(344, 42), "items": ["sushi", "friedchicken", "sidedish"], "big": true},
]
const BIG_GOAL := 1500000                 # 중형마트 → 대형마트 승급 비용
## 대형마트 (420x600) 배치. 뒷벽: 정육·수산·델리 대면 카운터(직원이 뒤에 섬), 그 아래 냉장·냉동 줄,
## 가운데 매대 4x4, 오른쪽 베이커리 카운터, 왼쪽 아래 야채·과일, 오른쪽 아래 계산대, 맨 아래 주차장.
const BIG_LAYOUT := {
	"pork": ["fx_meat", Vector2(8, 64), Vector2(32, 24), Vector2(24, 76)],
	"beef": ["fx_meat", Vector2(44, 64), Vector2(32, 24), Vector2(60, 76)],
	"chicken": ["fx_meat", Vector2(80, 64), Vector2(32, 24), Vector2(96, 76)],
	"mackerel": ["fx_fish", Vector2(132, 64), Vector2(32, 24), Vector2(148, 76)],
	"shrimp": ["fx_fish", Vector2(168, 64), Vector2(32, 24), Vector2(184, 76)],
	"squid": ["fx_fish", Vector2(204, 64), Vector2(32, 24), Vector2(220, 76)],
	"salmon": ["fx_fish", Vector2(240, 64), Vector2(32, 24), Vector2(256, 76)],
	"sushi": ["fx_deli", Vector2(292, 64), Vector2(32, 24), Vector2(308, 76)],
	"friedchicken": ["fx_deli", Vector2(328, 64), Vector2(32, 24), Vector2(344, 76)],
	"sidedish": ["fx_deli", Vector2(364, 64), Vector2(32, 24), Vector2(380, 76)],
	"drink": ["fx_fridge", Vector2(8, 128), Vector2(24, 32), Vector2(20, 140)],
	"milk": ["fx_fridge", Vector2(38, 128), Vector2(24, 32), Vector2(50, 140)],
	"sports": ["fx_fridge", Vector2(68, 128), Vector2(24, 32), Vector2(80, 140)],
	"icecream": ["fx_freezer", Vector2(98, 128), Vector2(18, 34), Vector2(107, 140)],
	"egg": ["fx_fridge", Vector2(124, 128), Vector2(24, 32), Vector2(136, 140)],
	"cheese": ["fx_fridge", Vector2(154, 128), Vector2(24, 32), Vector2(166, 140)],
	"yogurt": ["fx_fridge", Vector2(184, 128), Vector2(24, 32), Vector2(196, 140)],
	"dumpling": ["fx_freezer", Vector2(218, 128), Vector2(18, 34), Vector2(227, 140)],
	"pizza": ["fx_freezer", Vector2(242, 128), Vector2(18, 34), Vector2(251, 140)],
	"bread": ["fx_bakery", Vector2(300, 150), Vector2(32, 24), Vector2(316, 162)],
	"cake": ["fx_bakery", Vector2(336, 150), Vector2(32, 24), Vector2(352, 162)],
	"croissant": ["fx_bakery", Vector2(372, 150), Vector2(32, 24), Vector2(388, 162)],
	"candy": ["fx_table", Vector2(24, 196), Vector2(32, 20), Vector2(40, 202)],
	"snack": ["fx_table", Vector2(24, 236), Vector2(32, 20), Vector2(40, 242)],
	"jelly": ["fx_table", Vector2(24, 276), Vector2(32, 20), Vector2(40, 282)],
	"ramen": ["fx_table", Vector2(24, 316), Vector2(32, 20), Vector2(40, 322)],
	"riceball": ["fx_table", Vector2(92, 196), Vector2(32, 20), Vector2(108, 202)],
	"sandwich": ["fx_table", Vector2(92, 236), Vector2(32, 20), Vector2(108, 242)],
	"lunchbox": ["fx_table", Vector2(92, 276), Vector2(32, 20), Vector2(108, 282)],
	"household": ["fx_table", Vector2(160, 196), Vector2(32, 20), Vector2(176, 202)],
	"battery": ["fx_table", Vector2(160, 236), Vector2(32, 20), Vector2(176, 242)],
	"note": ["fx_table", Vector2(160, 276), Vector2(32, 20), Vector2(176, 282)],
	"pen": ["fx_table", Vector2(160, 316), Vector2(32, 20), Vector2(176, 322)],
	"eraser": ["fx_table", Vector2(92, 316), Vector2(32, 20), Vector2(108, 322)],
	"umbrella": ["fx_shelf_r", Vector2(398, 250), Vector2(18, 34), Vector2(388, 233)],
	"tuna": ["fx_table", Vector2(228, 196), Vector2(32, 20), Vector2(244, 202)],
	"coffee": ["fx_table", Vector2(228, 236), Vector2(32, 20), Vector2(244, 242)],
	"cereal": ["fx_table", Vector2(228, 276), Vector2(32, 20), Vector2(244, 282)],
	"cabbage": ["fx_crate", Vector2(16, 380), Vector2(32, 18), Vector2(32, 388)],
	"carrot": ["fx_crate", Vector2(60, 380), Vector2(32, 18), Vector2(76, 388)],
	"onion": ["fx_crate", Vector2(104, 380), Vector2(32, 18), Vector2(120, 388)],
	"apple": ["fx_crate", Vector2(16, 424), Vector2(32, 18), Vector2(32, 432)],
	"banana": ["fx_crate", Vector2(60, 424), Vector2(32, 18), Vector2(76, 432)],
	"watermelon": ["fx_crate", Vector2(104, 424), Vector2(32, 18), Vector2(120, 432)],
}
## 주차장 칸 (왼쪽 x, 주차장 위쪽 y=458 기준). 주차장 Lv 마다 4칸씩 열린다.
const STALLS := [158, 232, 128, 262, 98, 292, 68, 322, 38, 352, 8, 382]
const STALL_Y := 466.0
## 코너 직원이 하는 말
const T_CLERK := {"meat": ["어서오세요~", "오늘 고기 좋아요!", "한우 들어왔어요~"], "seafood": ["싱싱해요!", "방금 들어온 생선이에요~", "골라 보세요!"],
	"deli": ["시식해 보세요~", "방금 만들었어요!", "따끈따끈해요~"], "bakery": ["갓 구웠어요!", "빵 나왔습니다~", "향 좋죠?"],
	"cashier": ["계산 도와드릴게요~", "다음 손님~", "봉투 필요하세요?"]}
## 중형마트 매대 배치: 상품 -> [그림, 왼쪽 아래 위치, 크기, 손님이 서는 곳]
const MART_LAYOUT := {
	"drink": ["fx_fridge", Vector2(6, 40), Vector2(24, 32), Vector2(18, 54)],
	"milk": ["fx_fridge", Vector2(32, 40), Vector2(24, 32), Vector2(44, 54)],
	"sports": ["fx_fridge", Vector2(58, 40), Vector2(24, 32), Vector2(70, 54)],
	"icecream": ["fx_freezer", Vector2(88, 40), Vector2(18, 34), Vector2(97, 54)],
	"pork": ["fx_meat", Vector2(186, 40), Vector2(32, 24), Vector2(202, 54)],
	"beef": ["fx_meat", Vector2(220, 40), Vector2(32, 24), Vector2(236, 54)],
	"chicken": ["fx_meat", Vector2(254, 40), Vector2(32, 24), Vector2(270, 54)],
	"ramen": ["fx_shelf_l", Vector2(4, 120), Vector2(18, 34), Vector2(30, 103)],
	"candy": ["fx_table", Vector2(44, 104), Vector2(32, 20), Vector2(60, 110)],
	"snack": ["fx_table", Vector2(44, 140), Vector2(32, 20), Vector2(60, 146)],
	"jelly": ["fx_table", Vector2(44, 176), Vector2(32, 20), Vector2(60, 182)],
	"riceball": ["fx_table", Vector2(104, 104), Vector2(32, 20), Vector2(120, 110)],
	"sandwich": ["fx_table", Vector2(104, 140), Vector2(32, 20), Vector2(120, 146)],
	"lunchbox": ["fx_table", Vector2(104, 176), Vector2(32, 20), Vector2(120, 182)],
	"household": ["fx_table", Vector2(164, 104), Vector2(32, 20), Vector2(180, 110)],
	"battery": ["fx_table", Vector2(164, 140), Vector2(32, 20), Vector2(180, 146)],
	"note": ["fx_table", Vector2(164, 176), Vector2(32, 20), Vector2(180, 182)],
	"pen": ["fx_shelf_r", Vector2(278, 124), Vector2(18, 34), Vector2(268, 107)],
	"eraser": ["fx_shelf_r", Vector2(278, 162), Vector2(18, 34), Vector2(268, 145)],
	"umbrella": ["fx_shelf_r", Vector2(278, 200), Vector2(18, 34), Vector2(268, 183)],
	"cabbage": ["fx_crate", Vector2(8, 252), Vector2(32, 18), Vector2(24, 260)],
	"carrot": ["fx_crate", Vector2(44, 252), Vector2(32, 18), Vector2(60, 260)],
	"onion": ["fx_crate", Vector2(80, 252), Vector2(32, 18), Vector2(96, 260)],
	"apple": ["fx_crate", Vector2(8, 296), Vector2(32, 18), Vector2(24, 304)],
	"banana": ["fx_crate", Vector2(44, 296), Vector2(32, 18), Vector2(60, 304)],
	"watermelon": ["fx_crate", Vector2(80, 296), Vector2(32, 18), Vector2(96, 304)],
}
## 상품별 매대: 그림, 놓이는 곳(왼쪽 아래), 크기, 손님이 서는 곳, 상품 아이콘 자리(재고량에 따라 1~3개)
const TABLE_ICONS := [Vector2(8, -22), Vector2(1, -20), Vector2(15, -20)]
const SHELF_ICONS := [Vector2(1, -33), Vector2(1, -23), Vector2(1, -13)]
var FIXTURES := {
	"riceball": {"tex": "fx_fridge", "at": Vector2(68, 36), "size": Vector2(24, 32), "stand": Vector2(80, 48)},
	"lunchbox": {"tex": "fx_fridge", "at": Vector2(94, 36), "size": Vector2(24, 32), "stand": Vector2(106, 48)},
	"sandwich": {"tex": "fx_fridge", "at": Vector2(36, 76), "size": Vector2(24, 32), "stand": Vector2(48, 88)},
	"umbrella": {"tex": "fx_shelf_r", "at": Vector2(158, 176), "size": Vector2(18, 34), "stand": Vector2(32, 158)},
	"battery": {"tex": "fx_shelf_l", "at": Vector2(4, 104), "size": Vector2(18, 34), "stand": Vector2(32, 87)},
	"household": {"tex": "fx_table", "at": Vector2(74, 152), "size": Vector2(32, 20), "stand": Vector2(90, 120)},
	"candy": {"tex": "fx_table", "at": Vector2(74, 106), "size": Vector2(32, 20), "stand": Vector2(90, 118), "icons": TABLE_ICONS},
	"pen": {"tex": "fx_shelf_r", "at": Vector2(158, 124), "size": Vector2(18, 34), "stand": Vector2(148, 107), "icons": SHELF_ICONS},
	"eraser": {"tex": "fx_shelf_r", "at": Vector2(158, 162), "size": Vector2(18, 34), "stand": Vector2(148, 145), "icons": SHELF_ICONS},
	"note": {"tex": "fx_table", "at": Vector2(74, 156), "size": Vector2(32, 20), "stand": Vector2(90, 168), "icons": TABLE_ICONS},
	"snack": {"tex": "fx_shelf_l", "at": Vector2(4, 104), "size": Vector2(18, 34), "stand": Vector2(32, 87), "icons": SHELF_ICONS},
	"drink": {"tex": "fx_fridge", "at": Vector2(6, 36), "size": Vector2(24, 32), "stand": Vector2(18, 48), "icons": [Vector2(3, -28), Vector2(3, -20), Vector2(3, -12)]},
	"icecream": {"tex": "fx_freezer", "at": Vector2(36, 36), "size": Vector2(28, 22), "stand": Vector2(50, 48), "icons": [Vector2(6, -26), Vector2(0, -23), Vector2(12, -23)]},
	"ramen": {"tex": "fx_shelf_l", "at": Vector2(4, 142), "size": Vector2(18, 34), "stand": Vector2(32, 125), "icons": SHELF_ICONS},
	# 편의점 전용 상품 매대 (자리는 _configure_layout 에서 편의점 배치로 옮긴다)
	"cvpen": {"tex": "fx_shelf_r", "at": Vector2(158, 124), "size": Vector2(18, 34), "stand": Vector2(148, 107)},
	"cvnote": {"tex": "fx_table", "at": Vector2(74, 92), "size": Vector2(32, 20), "stand": Vector2(90, 60)},
	"energybar": {"tex": "fx_shelf_l", "at": Vector2(4, 104), "size": Vector2(18, 34), "stand": Vector2(32, 87)},
	"cvsnack": {"tex": "fx_table", "at": Vector2(74, 92), "size": Vector2(32, 20), "stand": Vector2(90, 60)},
	"cupramen": {"tex": "fx_table", "at": Vector2(74, 92), "size": Vector2(32, 20), "stand": Vector2(90, 60)},
	"can": {"tex": "fx_table", "at": Vector2(74, 92), "size": Vector2(32, 20), "stand": Vector2(90, 60)},
	"shampoo": {"tex": "fx_shelf_r", "at": Vector2(158, 124), "size": Vector2(18, 34), "stand": Vector2(148, 107)},
	"bottle": {"tex": "fx_fridge", "at": Vector2(6, 36), "size": Vector2(24, 32), "stand": Vector2(18, 48)},
	"frozen": {"tex": "fx_freezer", "at": Vector2(36, 42), "size": Vector2(18, 34), "stand": Vector2(50, 54)},
}
const UPGRADES := [
	{"id": "delivery", "name": "배송 수단", "desc": "배송 시간 단축", "costs": [1500, 6000, 15000]},
	{"id": "shelf", "name": "매대 넓히기", "desc": "최대 재고 +20", "costs": [2000, 8000, 20000]},
	{"id": "checkout", "name": "계산 도구", "desc": "계산 속도 증가", "costs": [2000, 7000, 16000]},
	{"id": "staff", "name": "알바생 고용", "desc": "자동 발주", "costs": [15000]},
	{"id": "parking", "name": "주차장", "desc": "주차 4칸 · 차 손님 +25%", "costs": [200000, 450000, 900000], "stage": 3},
	{"id": "lane2", "name": "계산대 추가", "desc": "직원 계산대 1개 더", "costs": [300000], "stage": 3},
	{"id": "selfpay", "name": "셀프 계산대", "desc": "기계 2대씩 · 손님이 직접 계산", "costs": [250000, 500000], "stage": 3},
]
## 홍보: 켜 두면 매일 아침 비용이 나가고 손님이 늘어난다
const ADS := [
	{"id": "flyer", "name": "전단지", "icon": "ad_flyer", "daily": 300, "boost": 0.5},
	{"id": "radio", "name": "라디오", "icon": "ad_radio", "daily": 1500, "boost": 1.0},
	{"id": "sns", "name": "SNS 광고", "icon": "ad_sns", "daily": 4000, "boost": 1.6},
	{"id": "tv", "name": "TV 광고", "icon": "ad_tv", "daily": 12000, "boost": 2.6},
]
const CHECKOUT_TIME := [1.7, 1.15, 0.8, 0.5]
const BOX_Y_CAT := -48.0   # 시험: 1배 동물 머리(33칸) 위 상자 자리
const DELIVERY_TIME := [8.0, 5.5, 3.5, 2.0]   # 발주 후 택배 기사가 문에 도착하기까지(초)
## 날씨: 맑음·흐림·비·눈 네 가지뿐 (판매나 손님 수에는 영향 없음)
const EVENTS := [
	{"id": "sunny", "name": "맑음", "icon": "ev_sun"},
	{"id": "cloudy", "name": "흐림", "icon": "ev_cloud"},
	{"id": "rain", "name": "비", "icon": "ev_rain"},
	{"id": "snow", "name": "눈", "icon": "ev_snow"},
]
## 달과 계절: 하루(날짜 칸 빨간 막대 한 번) = 한 달. 1일차는 0년 1월에서 시작해 12일마다 1년이 지난다
const START_MONTH := 1
## 계절마다 날씨가 나올 비중 (눈은 겨울에만, 비는 여름에 자주)
const SEASON_EVENTS := {
	"봄": {"sunny": 5, "cloudy": 3, "rain": 2},
	"여름": {"sunny": 4, "cloudy": 2, "rain": 4},
	"가을": {"sunny": 5, "cloudy": 3, "rain": 2},
	"겨울": {"sunny": 4, "cloudy": 3, "snow": 3},
}


func month_of(d: int) -> int:
	return (START_MONTH - 1 + d - 1) % 12 + 1


func year_of(d: int) -> int:
	return (START_MONTH - 1 + d - 1) / 12


func season_of(d: int) -> String:
	var m := month_of(d)
	if m == 12 or m <= 2:
		return "겨울"
	if m <= 5:
		return "봄"
	if m <= 8:
		return "여름"
	return "가을"


func _pick_event(d: int) -> String:
	var w: Dictionary = SEASON_EVENTS[season_of(d)]
	var total := 0
	for k in w:
		total += int(w[k])
	var r := randi() % total
	for k in w:
		r -= int(w[k])
		if r < 0:
			return String(k)
	return "sunny"


## 사람들이 하는 짧은 말
const T_HELLO := ["안녕하세요~", "계세요?", "안녕하세요!", "여기다!", "오, 가게다"]
const T_FOUND := ["오, 있다!", "좋다!", "이거다!", "오오~", "찾았다!", "맛있겠다"]
const T_SOLDOUT := ["없네...", "어? 다 팔렸네", "에이~", "아 없어..."]
const T_LONGQ := ["줄 길다...", "다음에 올게"]
const T_WAIT := ["언제 해...", "흠...", "빨리요~", "하암~"]
const T_GIVEUP := ["에잇, 간다!", "너무 느려..."]
const T_THANKS := ["감사합니다~", "또 올게요!", "득템!", "잘 먹을게요", "히히"]
const T_OWNER := ["고마워~", "또 와~", "아이고 고마워라"]
const T_OWNER_YOUNG := ["감사합니다~", "또 오세요~", "좋은 하루 되세요!"]
const T_WALK := ["배고프다~", "오늘 덥네", "흠흠~", "어디 가지?", "랄라~", "졸리다...", "심심해"]
## 손님 종류 (걸음걸이를 정함, 사는 물건은 무작위). 택배 기사·알바생은 손님으로 나오지 않는다.
const KINDS := ["kid", "student", "worker", "girl", "grandpa", "office"]
const KINDS_TEST := ["aunt"]     # 시험: 아주머니(토끼). 원하는 물품은 따로 없이 무작위
var cat_test := false

func _animal_image(path: String) -> Image:
	var img := (load(path) as Texture2D).get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img

var gems := 3
var gem_btn: Button
var visits := {}
var expert := false
var last_contest := 0
var refused_day := 0

func research_cost(it: Dictionary) -> int:
	return 1 + ceili(sqrt(float(it["unlock"]) / 1400.0))

func _research(id: String) -> void:
	var it := _item(id)
	if not _corner_open(id):
		_ask_corner(_corner_of(id))
		return
	var cost := research_cost(it)
	var rows := [["발주 단가", fmt(it["cost"]) + "원"], ["판매가", fmt(it["price"]) + "원"], ["보유 다이아", str(gems) + "개"], "첫 물량 %d개는 무료 배송!" % mini(max_stock(), ORDER_N)]
	if gems < cost:
		rows.append("다이아 %d개 부족 · 만족한 손님에게 팁을 받아 보세요." % (cost-gems))
		_popup(it["name"] + " 연구", rows, [["닫기", _noop]])
	else:
		_popup(it["name"] + " 연구", rows, [["다음에", _noop], ["%d개로 연구" % cost, unlock_item.bind(id)]])

func _loyalty(c: Dictionary) -> void:
	if float(c.get("wait", 0)) > patience() * 0.6:
		return
	var key := str(c.get("look", c["kind"]))
	var count := int(visits.get(key, 0)) + 1
	visits[key] = count
	var bonus := 0
	if count == 5:
		bonus = randi_range(2,5)
	elif randf() < 0.12:
		bonus = randi_range(1,5)
	if bonus:
		gems += bonus
		_toast(("단골 선물" if count == 5 else "고마워요! 팁") + " · 다이아 +%d" % bonus)
		_refresh_all()

func _club() -> void:
	if is_instance_valid(popup_dim): return
	var regulars := 0
	for n in visits.values():
		if int(n) >= 5: regulars += 1
	var rows := [["보유 다이아", "%d개" % gems], ["단골", "%d명" % regulars]]
	var keys := visits.keys()
	keys.sort_custom(func(a,b): return int(visits[a]) > int(visits[b]))
	for key in keys.slice(0,3):
		var portrait := TextureRect.new()
		if str(key).begins_with("mall_"):
			portrait.texture = mall.images.get(str(key).trim_prefix("mall_")+"_front0")
		portrait.texture = tex.get("cust_%s_front_0" % key)
		var count := int(visits[key])
		rows.append(["만족 구매 %d회 · %s" % [count, "단골" if count >= 5 else "선물까지 %d회" % (5-count)], portrait])
	rows.append("만족한 손님의 팁 1~5개\n다섯 번째 만족 구매 선물 2~5개")
	rows.append("3개월마다 순이익률 대회 · 30명 이상\n20 / 35 / 50% 달성 시 3 / 6 / 10개")
	_popup("단골 수첩", rows, [["닫기",_noop]] if stage == 4 else [["닫기",_noop],["물품 연구",_open_research]])


func _open_research() -> void:
	if not sheet.visible or sheet_page != "order": _toggle_sheet("order")

func _recruit(uid: String) -> void:
	if uid != "staff":
		buy_upgrade(uid)
		return
	_popup("햄스터 채용", ["고용비 15,000원 · 자동 발주", ["일반 직원", "재고 30% 이하"], ["우수 직원", "재고 50% 이하"], "우수 직원은 두 배 자주 재고를 살펴요."], [["일반 직원 채용", buy_upgrade.bind("staff")], ["우수 직원 면접", _interview], ["닫기", _noop]])

func _interview() -> void:
	if refused_day != day and randf() < 0.35:
		_popup("우수 직원 · 보리", ["같이 일하고 싶어요! 오늘부터 시작할까요?"], [["다음에", _noop], ["채용", _hire_expert.bind(0)]])
	else:
		refused_day = day
		var choices := [["다음에", _noop]]
		if gems >= 5: choices.append(["설득하기", _hire_expert.bind(5)])
		_popup("우수 직원 · 보리", ["아직은 다른 가게도 알아보고 싶어요…", ["설득 비용", "다이아 5개"], ["보유 다이아", "%d개" % gems], "설득하면 바로 입사해요. 다음 달에 다시 면접을 볼 수도 있어요."], choices)

func _hire_expert(cost: int) -> void:
	if gems < cost or int(upg["staff"]) > 0: return
	buy_upgrade("staff")
	if int(upg["staff"]) == 1:
		expert = true
		gems -= cost
		_toast("우수 직원 보리 합류!")
		_refresh_all()
		_save_game()

const LOOK_VARIANTS := 4        # 종류마다 기본 외형 + 변형 4개 (cust_kid1 ~ cust_kid4)

# ================= 게임 상태 (저장됨) =================
var money := 500
var stock := {}
var unlocked := {}
var upg := {"delivery": 0, "shelf": 0, "sign": 0, "checkout": 0, "staff": 0, "parking": 0, "lane2": 0, "selfpay": 0}
var day := 1
var day_t := 0.0
var ds := {}                    # 오늘 통계
var totals := {"served": 0, "sales": 0, "orders": 0, "missed": 0}
var best_day := 0
var promoted := false            # 편의점 이상 (stage >= 1)
var stage := 0                   # 0 구멍가게, 1 편의점, 2 중형마트
var tenants := {}
var market_bar: Panel
var mall := preload("res://mall.gd").new()
const MALL_PRICE := 3000000
var corners_open := {}           # 중형마트에서 돈을 내고 연 코너
var rep := 60.0                  # 평판 0~100 (별 0~5개). 손님을 잘 받으면 오르고, 놓치면 떨어진다
var going_mart := false          # 중형마트 승급 직후, 새 매장을 불러오기 전
var cam: Camera2D
var pan := {"on": false, "moved": false, "start": Vector2.ZERO, "cam0": Vector2.ZERO}
var corner_signs := {}
var store_sprite: Sprite2D
var counter_sprite: Sprite2D
var pending := {}               # 배송 중인 수량 (상품별)
var event_id := "sunny"
var music_vol := 0.8     # 배경음악 크기 0~1 (0 = 꺼짐)
var sfx_vol := 0.8       # 효과음 크기 0~1
var owner_look := ""     # 사장님 모습: "" = 할머니, "man" = 젊은 남자, "woman" = 젊은 여자
var owner_nick := ""     # 오프닝에서 정한 사장님 이름
# 주사위로 추천하는 이름
const OWNER_NAMES := ["민지", "지훈", "서연", "도윤", "하늘", "보람", "다온", "준호", "수아", "태양", "새봄", "한결",
	"김사장", "박사장", "이사장", "최사장", "왕대박", "부자왕", "알뜰이", "동네왕", "콩순이", "달봉이", "복덩이", "꿀벌이"]
var owner_dlg: Control    # 오프닝의 이름·사장님 정하는 창 (테스트에서 씀)

# ================= 런타임 =================
var phase := "title"            # title / open / closing / summary
var autotest := false
var at_t := 0.0
var at_step := 0
var at_sum_t := -1.0
var at_promote_t := -1.0
var tex := {}
var sfx := {}
var sfx_players: Array = []
var bgm_player: AudioStreamPlayer
var title_bgm: AudioStreamPlayer     # 오프닝 화면 전용 음악
var last_bell := -10.0
var font: FontFile
var anim_t := 0.0
var spawn_t := 1.0
var save_t := 0.0
var ui_t := 0.0
var checkout_t := 0.0
var customers: Array = []
var queue: Array = []
var staff := {}
var staff_t := 1.0
var deliveries: Array = []      # 출발 대기 중인 택배 {id, n, t}
var couriers: Array = []        # 매장 안을 걷는 택배 기사
var ready_q: Array = []         # 출발 시간이 된 택배 (트럭에 실을 것)
var truck_spr: Sprite2D
var truck_state := "idle"       # idle / in / park / out
var truck_x := -70.0
var truck_speed := 0.0
var truck_q: Array = []         # 트럭에서 내릴 택배 기사 대기열
var truck_t := 0.0
var talks: Array = []           # 떠 있는 말풍선
var talk_layer: CanvasLayer
var walkers: Array = []         # 인도를 지나가는 행인
var walk_t := 0.5
var disp_money := 0.0
var pending_offline := {}
var popup_dim: Control
var astar: AStarGrid2D

# 월드 노드
var world_mod: CanvasModulate
var ysort: Node2D
var top_layer: Node2D
var fx_layer: Node2D
var fly_layer: CanvasLayer
var owner_spr: Sprite2D
var reg_hd := false     # 시험: 계산기 그림이 2배 촘촘한지
var owner_off := Vector2(-8, -24)    # 사장님 그림 기준점 (고양이 시험이면 원본 크기라 달라짐)
var reg_spr: Sprite2D
var scanner_spr: Sprite2D
var win_night: Sprite2D
var weather_fx: CPUParticles2D
var outdoor: Node2D                 # 가게 앞 바깥 비·눈 (outdoor_fx.gd)
var lamps: Array = []
var night_tubes: Array = []
var fx_sprites := {}            # 상품 id -> 매대 Sprite2D
var fx_icons := {}              # 상품 id -> [아이콘 Sprite2D x3]
var fx_locks := {}
var fx_price := {}
var fx_labels := {}

# UI 노드
var ui_root: Control
var lbl_money: Label
var lbl_day: Label
var lbl_time: Label
var ev_icon: TextureRect
var snd_btn: TextureButton
var banner: Button
var cal_bar: Panel
const CAL_BAR_W := 60.0
var sheet: PanelContainer
var sheet_sc: ScrollContainer
var sheet_drag := {"on": false, "active": false, "y0": 0.0, "s0": 0}
var sheet_title: Label
var sheet_pages := {}
var sheet_page := ""
var item_rows := {}
var upg_rows := {}
var ad_rows := {}
var ads := {"flyer": false, "radio": false, "sns": false, "tv": false}
var promote_btn: Button
var promote_lbl: Label
var stats_lbl: Label
var toast_box: PanelContainer
var toast_lbl: Label
var toast_icon: TextureRect
var toast_tw: Tween
var title_box: Control


func _ready() -> void:
	randomize()
	if OS.get_name() == "Android":
		var screen_size := DisplayServer.screen_get_size()
		var screen_width := screen_size.x
		if screen_width > 0:
			var safe_top_px := DisplayServer.get_display_safe_area().position.y
			for cutout in DisplayServer.get_display_cutouts():
				if cutout.position.y < screen_size.y * 0.25:
					safe_top_px = maxi(safe_top_px, int(cutout.end.y))
			var view_width := get_viewport().get_visible_rect().size.x
			scene_top += maxi(0, roundi(float(safe_top_px) * view_width / float(screen_width)))
	autotest = "autotest" in OS.get_cmdline_user_args()
	font = load("res://fonts/NeoDunggeunmoPro-Regular.ttf")
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.hinting = TextServer.HINTING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	font.generate_mipmaps = false
	_load_textures()
	_load_sounds()
	_init_state()
	active_slot = int(get_tree().root.get_meta("save_slot", 0))
	SAVE_PATH = "user://save_slot_%d.json" % maxi(1, active_slot)
	if not FileAccess.file_exists("user://slots_migrated"):
		if FileAccess.file_exists("user://save.json") and not FileAccess.file_exists("user://save_slot_1.json"):
			DirAccess.copy_absolute("user://save.json", "user://save_slot_1.json")
		var marker := FileAccess.open("user://slots_migrated", FileAccess.WRITE)
		if marker:
			marker.store_string("1")
	if not autotest and active_slot > 0:
		pending_offline = _load_game()
		var nw = get_tree().root.get_meta("new_owner", null)
		if nw is Dictionary:      # 오프닝에서 방금 정한 이름과 사장님
			owner_nick = String(nw["name"])
			owner_look = String(nw["look"])
			get_tree().root.remove_meta("new_owner")
	var at_args := OS.get_cmdline_user_args()
	if autotest and ("mart" in at_args or "tomart" in at_args or "econ" in at_args or bool(get_tree().root.get_meta("at_mart", false))):
		_setup_mart_test()
	if autotest:   # 바깥 날씨 확인용: -- autotest ... rain / snow (wxfull 이면 다 고이고 쌓인 상태로)
		for wx in ["rain", "snow"]:
			if wx in at_args:
				event_id = wx
	if autotest and "winter" in at_args:   # 날짜 칸 확인용: 12월 겨울로
		day = 108      # 8년 12월
	if autotest:   # 사장님 모습 확인용: -- autotest ... man / woman
		for lk in ["man", "woman"]:
			if lk in at_args:
				owner_look = lk
	if "rich" in at_args and money < 1000000:   # 시험: 돈 백만원 넣고 시작
		money = 1000000
	disp_money = money
	_configure_layout()
	_build_nav()
	_build_world()
	if autotest and "wxfull" in at_args:
		outdoor.wet = 1.0 if event_id == "rain" else 0.0
		outdoor.cover = 1.0 if event_id == "snow" else 0.0
	if autotest and "openall" in at_args:   # 진열대 확인용: 이 단계 상품을 전부 열고 꽉 채움
		for it in ITEMS:
			if _available(it) and _corner_open(it["id"]):
				unlocked[it["id"]] = true
				stock[it["id"]] = max_stock()
		_refresh_fixtures()
		_refresh_all()
	if autotest and "wxcam" in at_args:      # 마트 바깥이 보이게 맨 아래로
		_cam_to.call_deferred(Vector2(60, 9999))
	if autotest and "wxhalf" in at_args:
		outdoor.wet = 0.45 if event_id == "rain" else 0.0
		outdoor.cover = 0.55 if event_id == "snow" else 0.0
	_build_ui()
	ui_root.add_child(mall)
	mall.setup(self)
	if autotest and "mall" in at_args and stage == 3:
		gems = 100
		money = 5000000
		tenants = {"0":0,"1":0,"2":0,"6":0,"7":0,"12":0}
		upg["staff"] = 1
		_ensure_staff_for_mall.call_deferred()
	_build_title()
	if autotest and "slotdlg" in OS.get_cmdline_user_args():   # 오프닝 이름·성별 창 확인용
		_test_owner_dlg.call_deferred()
	_refresh_all()
	_update_ambient()
	_play_bgm()
	if active_slot > 0:
		_start_game.call_deferred()


# ================= 상태 =================

func _init_state() -> void:
	for it in ITEMS:
		var id: String = it["id"]
		unlocked[id] = it["unlock"] == 0 and _is_shop_item(it)
		stock[id] = 10 if unlocked[id] else 0
	_reset_day_stats()


func _reset_day_stats() -> void:
	ds = {"sales": 0, "spent": 0, "ad": 0, "served": 0, "missed": 0, "sold": {}}


## 아직 안 연 상품 중 가장 싼 것 (목표 띠에 표시). 다 열었으면 "".
func next_unlock() -> String:
	for it in ITEMS:
		if not _available(it) or not _corner_open(it["id"]):
			continue
		if not unlocked[it["id"]]:
			return it["id"]
	return ""


## 지금 단계에서 매장에 나오는 상품인가 (편의점 상품은 편의점부터, 마트 상품은 중형마트부터)
func _available(it: Dictionary) -> bool:
	if it.get("big", false):
		return stage >= 3
	if it.get("mart", false):
		return stage >= 2
	if it.get("cv1", false):
		return stage == 1                 # 새 편의점 상품은 편의점에서만
	if it.get("skip_cv", false):
		return stage >= 2
	if it.get("cv", false):
		return stage >= 1
	return stage != 1                     # 구멍가게 상품은 편의점에서는 안 판다 (마트에서 다시 나옴)


func _is_shop_item(it: Dictionary) -> bool:     # 구멍가게 상품
	return not (it.get("cv1", false) or it.get("cv", false) or it.get("skip_cv", false) or it.get("mart", false) or it.get("big", false))


func _is_cv_item(it: Dictionary) -> bool:       # 편의점 상품
	return it.get("cv1", false) or it.get("cv", false)


func _corner_of(id: String) -> Dictionary:
	for cn in CORNERS:
		if id in cn["items"]:
			return cn
	return {}


## 상품이 속한 코너가 열려 있나 (중형마트 전에는 코너가 없으니 항상 열림)
func _corner_open(id: String) -> bool:
	if stage < 2:
		return true
	var cn := _corner_of(id)
	return cn.is_empty() or int(cn["cost"]) == 0 or bool(corners_open.get(cn["id"], false))


## 아직 안 연 코너 중 가장 싼 것
func next_corner() -> Dictionary:
	if stage < 2:
		return {}
	var best := {}
	for cn in CORNERS:
		if _available(_item(cn["items"][0])) and not _corner_open(cn["items"][0]) and (best.is_empty() or int(cn["cost"]) < int(best["cost"])):
			best = cn
	return best


func _ask_corner(cn: Dictionary) -> void:
	var names: Array = []
	for id in cn["items"]:
		names.append(_item(id)["name"])
	_popup("%s 열기" % cn["name"], ["%s원을 내고 코너를 열면\n%s를 팔 수 있어요." % [fmt(cn["cost"]), ", ".join(names)]],
		[["다음에", _noop], ["열기", _open_corner.bind(cn["id"])]])


func _open_corner(cid: String) -> void:
	var cn := {}
	for c in CORNERS:
		if c["id"] == cid:
			cn = c
	if cn.is_empty() or _corner_open(cn["items"][0]):
		return
	if money < int(cn["cost"]):
		play("fail")
		_toast("돈 부족 (%s원 필요)" % fmt(cn["cost"]))
		return
	money -= int(cn["cost"])
	corners_open[cid] = true
	play("unlock")
	for id in cn["items"]:
		_sparkle(_fx_center(id), 14)
	_toast("%s 개장! 상품을 하나씩 열어 보세요" % cn["name"], 2.2, "item_" + cn["items"][0])
	_refresh_clerks()
	_save_game()
	_refresh_all()


func _item(id: String) -> Dictionary:
	for it in ITEMS:
		if it["id"] == id:
			return it
	return {}


func _upgrade(uid: String) -> Dictionary:
	for u in UPGRADES:
		if u["id"] == uid:
			return u
	return {}


func _event() -> Dictionary:
	for e in EVENTS:
		if e["id"] == event_id:
			return e
	return EVENTS[0]


func hour() -> float:
	return OPEN_H + (CLOSE_H - OPEN_H) * clampf(day_t / DAY_LEN, 0.0, 1.0)


func max_stock() -> int:
	return 20 + 20 * int(upg["shelf"])


func checkout_time() -> float:
	# 대형마트 계산대는 바코드 스캐너가 좋아서 두 배로 빠르다 (계산대마다 직원은 한 명)
	return CHECKOUT_TIME[int(upg["checkout"])] * (0.5 if stage >= 3 else 1.0)


## 넓은 매장은 걸어오는 데 오래 걸리니 손님이 조금 더 참아 주고, 줄도 더 길게 선다
func patience() -> float:
	return PATIENCE * (1.5 if stage >= 3 else 1.25 if stage >= 2 else 1.0)


func queue_max() -> int:
	return QUEUE_MAX + (5 if stage >= 3 else 2 if stage >= 2 else 0)


func hour_rate() -> float:
	var h := hour()
	if h < 10.0:
		return 0.8
	if h >= 12.0 and h < 13.5:
		return 1.4
	if h >= 15.0 and h < 17.5:
		return 1.5
	if h >= 19.0:
		return 0.85
	return 1.0


func spawn_interval() -> float:
	var mart_mult := 0.42 if stage >= 3 else 0.6 if stage >= 2 else 1.0     # 넓은 매장일수록 손님이 더 자주 온다
	mart_mult /= (1.0 + 0.25 * float(upg.get("parking", 0))) * rep_mult()   # 주차장·평판
	return 6.0 * mart_mult / (1.0 + ad_boost()) / hour_rate()


## 홍보 하루 비용: 매장이 클수록 비싸다 (중형마트 3배)
func ad_cost(a: Dictionary) -> int:
	return int(a["daily"]) * (3 if stage >= 2 else 1)


func ad_boost() -> float:
	var b := 0.0
	for a in ADS:
		if ads[a["id"]]:
			b += float(a["boost"])
	return b


func _ad(id: String) -> Dictionary:
	for a in ADS:
		if a["id"] == id:
			return a
	return {}


## 홍보 켜기/끄기. 켤 때 오늘 비용을 바로 낸다.
func toggle_ad(id: String) -> void:
	var a := _ad(id)
	if ads[id]:
		ads[id] = false
		play("click")
		_toast("%s 중지" % a["name"], 1.2)
	else:
		var cost: int = ad_cost(a)
		if money < cost:
			play("fail")
			_toast("돈 부족")
			return
		money -= cost
		ds["ad"] = int(ds.get("ad", 0)) + cost
		ads[id] = true
		play("unlock")
		_toast("%s 시작!" % a["name"], 1.2, a["icon"])
	_refresh_all()


## 새 날 아침: 켜 둔 홍보 비용을 낸다. 돈이 모자라면 그 홍보는 꺼진다.
func _charge_ads() -> void:
	for a in ADS:
		var id: String = a["id"]
		if not ads[id]:
			continue
		var cost: int = ad_cost(a)
		if money >= cost:
			money -= cost
			ds["ad"] = int(ds["ad"]) + cost
		else:
			ads[id] = false
			_toast("돈 부족: %s 중지" % a["name"], 1.8)


func unlocked_count() -> int:      # 구멍가게 상품 중 연 개수
	var n := 0
	for it in ITEMS:
		if _is_shop_item(it) and unlocked[it["id"]]:
			n += 1
	return n


func can_promote() -> bool:
	if going_mart:
		return false
	if stage == 0:
		return unlocked_count() == 8 and money >= GOAL_MONEY
	if stage == 1:
		return cv_unlocked_count() == cv_total() and money >= MART_GOAL
	if stage == 2:
		return mart_done() and money >= BIG_GOAL
	if stage == 3:
		return not tenants.is_empty() or (money >= MALL_PRICE and next_corner().is_empty() and next_unlock()=="")
	return false


## 중형마트 코너와 상품을 다 열었나 (대형마트 승급 조건)
func mart_done() -> bool:
	return mart_open_count() == mart_total()


func mart_open_count() -> int:
	var n := 0
	for it in ITEMS:
		if it.get("mart", false) and unlocked[it["id"]]:
			n += 1
	for cn in CORNERS:
		if not cn.get("big", false) and int(cn["cost"]) > 0 and bool(corners_open.get(cn["id"], false)):
			n += 1
	return n


func mart_total() -> int:
	var n := 0
	for it in ITEMS:
		if it.get("mart", false):
			n += 1
	for cn in CORNERS:
		if not cn.get("big", false) and int(cn["cost"]) > 0:
			n += 1
	return n


## 편의점 상품 중 연 개수
func cv_unlocked_count() -> int:
	var n := 0
	for it in ITEMS:
		if _is_cv_item(it) and unlocked[it["id"]]:
			n += 1
	return n


func cv_total() -> int:
	var n := 0
	for it in ITEMS:
		if _is_cv_item(it):
			n += 1
	return n


func order_amount(id: String) -> int:
	return mini(ORDER_N, max_stock() - int(stock[id]) - int(pending.get(id, 0)))


## 발주: 돈을 내면 택배가 출발하고, 잠시 뒤 택배 기사가 상자를 들고 와서 채워 준다.
func order_item(id: String, with_sound := true, requested := -1) -> bool:
	var it := _item(id)
	if int(pending.get(id, 0)) > 0:
		if with_sound:
			_toast("배송 중")
		return false
	var n := order_amount(id) if requested < 0 else requested
	if n > max_stock() - int(stock[id]) - int(pending.get(id, 0)):
		return false
	var cost: int = n * int(it["cost"])
	if n <= 0:
		if with_sound:
			_toast("가득 참")
		return false
	if money < cost:
		if with_sound:
			play("fail")
			_toast("돈 부족")
		return false
	money -= cost
	ds["spent"] = int(ds["spent"]) + cost
	pending[id] = n
	deliveries.append({"id": id, "n": n, "t": float(DELIVERY_TIME[int(upg["delivery"])])})
	totals["orders"] = int(totals["orders"]) + 1
	if with_sound:
		play("pop", 0.08)
	_refresh_all()
	return true


func order_all() -> void:
	var ids: Array = []
	for it in ITEMS:
		if unlocked[it["id"]] and _available(it) and order_amount(it["id"]) > 0 and int(pending.get(it["id"], 0)) == 0:
			ids.append(it["id"])
	ids.sort_custom(func(a, b): return int(stock[a]) < int(stock[b]))
	var n := 0
	for id in ids:
		if order_item(id, false):
			n += 1
	if n > 0:
		play("pop")
		pass
	else:
		play("fail")
		pass


func unlock_item(id: String) -> void:
	var it := _item(id)
	if not _available(it):
		return
	if not _corner_open(id):
		_ask_corner(_corner_of(id))
		return
	var cost := research_cost(it)
	if unlocked[id]:
		return
	if gems < cost:
		_toast("다이아 부족")
		return
	gems -= cost
	unlocked[id] = true
	stock[id] = 0
	var starter := mini(max_stock(), ORDER_N)   # 첫 재고는 20개까지만 (매대를 넓혀도 공짜 재고가 늘지 않게)
	pending[id] = starter
	deliveries.append({"id": id, "n": starter, "t": 1.5})
	play("unlock")
	var sp: Sprite2D = fx_sprites[id]
	sp.scale = Vector2(SC * 0.6, SC * 0.6)
	var tw := create_tween()
	tw.tween_property(sp, "scale", Vector2(SC, SC), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_sparkle(_fx_center(id), 30)
	_refresh_all()


func buy_upgrade(uid: String) -> void:
	var u := _upgrade(uid)
	var lv: int = upg[uid]
	var costs: Array = u["costs"]
	if lv >= costs.size() or money < int(costs[lv]):
		play("fail")
		return
	money -= int(costs[lv])
	upg[uid] = lv + 1
	play("unlock")
	match uid:
		"checkout":
			_sparkle(np(COUNTER_N + Vector2(30, -20)), 20)
		"parking":
			_refresh_parking(true)
		"lane2", "selfpay":
			_build_lanes()
			_build_nav()
			_sparkle(np(LANE2_CASHIER if uid == "lane2" else Vector2(318, 270)), 20)
		"staff":
			_ensure_staff()
			_sparkle(np(STAFF_HOME_N + Vector2(0, -12)), 20)
	_toast("%s Lv.%d!" % [u["name"], lv + 1])
	_apply_visual_upgrades()
	_refresh_all()


func promote() -> void:
	if not can_promote():
		play("fail")
		return
	if stage == 3:
		if tenants.is_empty():
			_popup("별빛 백화점 승급", ["승급하면 대형마트 영업이 종료되고 다시 돌아갈 수 없어요. 딸기 제과점이 함께 입점해요.", ["승급 비용",fmt(MALL_PRICE)+"원"]], [["다음에",_noop],["승급하기",_open_mall]])
		else:
			mall.enter()
		return
	if stage == 1:
		_promote_mart()
		return
	if stage == 2:
		_promote_big()
		return
	money -= GOAL_MONEY
	promoted = true
	_reset_upgrades()
	stage = 1
	_reset_items()
	_configure_layout()
	_build_nav()
	_apply_store_style()
	play("jingle")
	_confetti()
	var flash := ColorRect.new()
	flash.color = Color(1, 1, 1, 0.9)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(flash)
	var tw := create_tween()
	tw.tween_property(flash, "color:a", 0.0, 0.8)
	tw.tween_callback(flash.queue_free)
	# 편의점은 구멍가게보다 세로로 길어서, 저장하고 장면을 새로 불러 넓어진 매장으로 짓는다
	var go_cv: Callable = _noop
	if not autotest and active_slot > 0:
		_save_game()
		go_cv = func(): get_tree().reload_current_scene()
	_popup("편의점 개점!", ["%s의 구멍가게가\n드디어 편의점이 되었어요!" % owner_name(), "상품도 업그레이드도 처음부터 다시 시작해요.\n볼펜부터 하나씩 열어 보세요."], [["영업 시작!", go_cv]])
	_refresh_all()


## 편의점 → 중형마트. 매장이 통째로 넓어지므로 저장한 뒤 장면을 새로 불러 넓은 매장으로 다시 짓는다.
## 승급하면 업그레이드는 모두 Lv.0부터 다시 (새 가게는 처음부터 키운다)
func _reset_upgrades() -> void:
	expert = false
	refused_day = 0
	for u in UPGRADES:
		upg[String(u["id"])] = 0
	var cap := max_stock()
	for id in stock:
		stock[id] = mini(int(stock[id]), cap)     # 매대가 다시 작아지니 넘치는 재고는 정리
	if autotest:
		print("AT 승급: 업그레이드 초기화 %s 매대한도=%d" % [upg, cap])


## 승급하면 상품·코너(코너 직원 포함)도 전부 처음부터: 새 단계에서 가장 싼 상품 하나만 열린 채로 시작
func _reset_items() -> void:
	pending.clear()
	corners_open = {}
	for it in ITEMS:
		unlocked[it["id"]] = false
		stock[it["id"]] = 0
	var first := ""
	for it in ITEMS:
		if _available(it) and _corner_open(it["id"]) and (first == "" or int(it["unlock"]) < int(_item(first)["unlock"])):
			first = it["id"]
	if first != "":
		unlocked[first] = true
		stock[first] = 10
	if autotest:
		print("AT 상품 초기화: %d단계 시작 상품=%s 열린 코너=%s" % [stage, first, corners_open])


func _promote_mart() -> void:
	money -= MART_GOAL
	_reset_upgrades()
	stage = 2
	_reset_items()
	_save_game()          # 저장은 중형마트로 해 두고
	stage = 1             # 새 매장으로 넘어가기 전까지 화면은 편의점 그대로
	going_mart = true
	play("jingle")
	_confetti()
	_popup("중형마트 개점!", ["편의점이 넓은 중형마트가 되었어요!",
		"코너별로 상품이 나뉘고, 야채·과일·정육 코너를 새로 열 수 있어요.",
		"매장이 넓어져서 화면을 끌면 둘러볼 수 있어요.",
		"상품·코너·업그레이드는 모두 처음부터 다시 시작해요."], [["새 매장으로!", _enter_mart]])


## 중형마트 → 대형마트. 중형마트 때처럼 저장하고 장면을 새로 불러 더 큰 매장으로 짓는다.
func _promote_big() -> void:
	money -= BIG_GOAL
	_reset_upgrades()
	stage = 3
	_reset_items()
	_save_game()
	stage = 2
	going_mart = true
	play("jingle")
	_confetti()
	_popup("대형마트 개점!", ["중형마트가 드디어 대형마트가 되었어요!",
		"수산·델리·베이커리 코너에는 직원이 서서 손님을 맞아요.",
		"유제품·가공식품·냉동 코너도 새로 열 수 있고, 업그레이드에서 주차장을 지을 수 있어요.",
		"상품·코너·업그레이드는 모두 처음부터 다시 시작해요."], [["새 매장으로!", _enter_mart]])


func _enter_mart() -> void:
	if autotest or active_slot == 0:
		# 저장 없이 도는 자동 테스트: 같은 장면 안에서 다시 짓는다
		get_tree().root.set_meta("at_mart", true)
	get_tree().reload_current_scene()


func _noop() -> void:
	pass


# ================= 메인 루프 =================

func _ensure_staff_for_mall():
	stage = 4
	if title_box: _start_game()
	mall.enter()

func _open_mall():
	if stage != 3 or not tenants.is_empty() or not can_promote(): return
	money -= MALL_PRICE
	stage = 4
	for k in ads: ads[k] = false
	_reset_upgrades()
	day_t = 0
	_reset_day_stats()
	tenants["0"] = 0
	play("jingle")
	_save_game()
	mall.enter()

func _process(delta: float) -> void:
	anim_t += delta
	if autotest and not "mall" in OS.get_cmdline_user_args():
		_autotest(delta)
	if phase == "open" or phase == "closing":
		_tick_world(delta)
	_update_money_display(delta)
	_update_talks(delta)
	_update_ambient()
	_update_title()
	if outdoor != null:
		outdoor.weather = event_id
		outdoor.winter = season_of(day) == "겨울"
		outdoor.tick(delta)
	ui_t -= delta
	if ui_t <= 0.0:
		ui_t = 0.25
		_refresh_all()


func _tick_world(delta: float) -> void:
	if stage == 4:
		day_t += delta
		mall.tick(delta)
		if day_t >= DAY_LEN and not is_instance_valid(popup_dim):
			_show_summary()
		save_t += delta
		if save_t >= 5:
			save_t = 0
			_save_game()
		return
	if phase == "open":
		day_t += delta
		if day_t >= DAY_LEN:
			day_t = DAY_LEN
			phase = "closing"
			_toast("영업 종료", 1.5)
		spawn_t -= delta
		if spawn_t <= 0.0 and phase == "open":
			spawn_t = spawn_interval() * randf_range(0.7, 1.3)
			_spawn_customer()

	# 계산: 줄 맨 앞 손님이 도착해 있으면 할머니가 계산
	if queue.size() > 0:
		var front: Dictionary = queue[0]
		# 맨 앞 손님이 아직 걸어오는 중이면, 줄에 먼저 도착한 손님을 앞으로 보낸다 (넓은 매장에서 줄이 멈추지 않게)
		if front["state"] == "to_counter":   # 매대에서 아직 걸어오는 중일 때만 (이미 줄에서 자리 옮기는 중이면 그대로 둔다)
			for j in range(1, queue.size()):
				var q: Dictionary = queue[j]
				if q["state"] == "queue" and (q["path"] as Array).is_empty():
					queue.remove_at(j)
					queue.insert(0, q)
					_reflow_queue()
					break
			front = queue[0]
		if front["state"] == "queue" and (front["path"] as Array).is_empty():
			checkout_t += delta
			if checkout_t >= checkout_time():
				checkout_t = 0.0
				_pay(front)
	_update_lanes(delta)

	_update_customers(delta)
	_update_couriers(delta)
	_update_walkers(delta)
	_update_staff(delta)
	_update_clerks(delta)
	_update_parking(delta)

	if phase == "closing" and customers.is_empty() and couriers.is_empty() and deliveries.is_empty() \
			and ready_q.is_empty() and truck_state == "idle":
		_show_summary()

	save_t += delta
	if save_t > 5.0:
		save_t = 0.0
		_save_game()


# ================= 길찾기 =================

func _build_nav() -> void:
	astar = AStarGrid2D.new()
	astar.region = Rect2i(0, 0, int(ceil(MAP_W / CELL)) + 1, int(ceil(MAP_H / CELL)) + 1)
	astar.cell_size = Vector2(CELL, CELL)
	astar.offset = Vector2(CELL / 2, CELL / 2)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	if stage >= 3:
		_solid(Rect2(0, 0, MAP_W, 40))          # 뒷벽 + 대면 카운터 뒤 직원 자리
		_solid(Rect2(0, 0, 5, 458))             # 옆벽
		_solid(Rect2(MAP_W - 5, 0, 5, 458))
		_solid(Rect2(0, 446, 194, 12))          # 앞벽 (자동문 196~224 빼고)
		_solid(Rect2(226, 446, MAP_W - 226, 12))
		_solid(Rect2(0, 556, MAP_W, 44))        # 차도
		_solid(Rect2(286, 374, 60, 42))         # 계산대 + 뒤쪽
		_solid(Rect2(296, 100, 112, 28))        # 베이커리 직원 자리
		_solid(Rect2(8, 462, 182, 44))          # 주차칸 (차 사이로는 못 지나감)
		_solid(Rect2(232, 462, 182, 44))
		if int(upg["lane2"]) > 0:
			_solid(Rect2(286, 300, 60, 42))     # 추가 계산대 + 뒤쪽 (할머니 계산대 위)
		_solid(Rect2(158, 418, 16, 24))         # 화분
		for i in 2 * int(upg["selfpay"]):
			_solid(Rect2(SELF_AT[i].x, SELF_AT[i].y - 20, 16, 20))   # 셀프 계산대 기계
		_solid(Rect2(400, 418, 16, 24))
	elif stage >= 2:
		_solid(Rect2(0, 0, MAP_W, 26))          # 뒷벽
		_solid(Rect2(0, 0, 5, 340))             # 옆벽
		_solid(Rect2(MAP_W - 5, 0, 5, 340))
		_solid(Rect2(0, 328, 134, 12))          # 앞벽 (자동문 136~164 빼고)
		_solid(Rect2(166, 328, 134, 12))
		_solid(Rect2(0, 364, MAP_W, 48))        # 차도
		_solid(Rect2(200, 262, 56, 42))         # 계산대 + 뒤쪽
		_solid(Rect2(110, 300, 16, 24))         # 화분
		_solid(Rect2(268, 300, 16, 24))
	else:
		var e := CV_EXTRA if promoted else 0.0   # 편의점은 세로로 더 길다
		_solid(Rect2(0, 0, 180, 26))            # 뒷벽
		_solid(Rect2(0, 0, 5, 206 + e))         # 옆벽
		_solid(Rect2(175, 0, 5, 206 + e))
		_solid(Rect2(0, 196 + e, 76, 12))       # 앞벽 (문 빼고)
		_solid(Rect2(104, 196 + e, 76, 12))
		_solid(Rect2(0, 232 + e, 180, 48))      # 차도
		_solid(Rect2(120, 0, 60, 68))           # 계산대 + 뒤쪽
		if not promoted:
			_solid(Rect2(6, 178, 18, 18))       # 우유 상자
			_solid(Rect2(156, 164, 20, 26))     # 화분
	for id in FIXTURES:
		if not _available(_item(id)):
			continue
		var f: Dictionary = FIXTURES[id]
		var at: Vector2 = f["at"]
		var size: Vector2 = f["size"]
		_solid(Rect2(at.x - 2, at.y - size.y - 2, size.x + 4, size.y + 4))


func _solid(r: Rect2) -> void:
	for cx in range(int(floor(r.position.x / CELL)), int(ceil(r.end.x / CELL))):
		for cy in range(int(floor(r.position.y / CELL)), int(ceil(r.end.y / CELL))):
			var c := Vector2i(cx, cy)
			if astar.is_in_boundsv(c):
				astar.set_point_solid(c, true)


func _cell(v: Vector2) -> Vector2i:
	var c := Vector2i(clampi(int(v.x / CELL), 0, astar.region.size.x - 1), clampi(int(v.y / CELL), 0, astar.region.size.y - 1))
	if not astar.is_point_solid(c):
		return c
	for r in range(1, 6):
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				var n := c + Vector2i(dx, dy)
				if astar.is_in_boundsv(n) and not astar.is_point_solid(n):
					return n
	return c


## 화면 좌표(from) → 매장 좌표(to_n) 까지의 경로 (화면 좌표 배열)
func route(from: Vector2, to_n: Vector2) -> Array:
	var from_n := Vector2(from.x / SC, (from.y - scene_top) / SC)
	var pts := astar.get_point_path(_cell(from_n), _cell(to_n))
	var out: Array = []
	var last_dir := Vector2.ZERO
	for i in range(1, pts.size()):
		var dir := (pts[i] - pts[i - 1]).normalized()
		if i < pts.size() - 1 and dir.is_equal_approx(last_dir) and out.size() > 0:
			out[out.size() - 1] = np(pts[i])
		else:
			out.append(np(pts[i]))
		last_dir = dir
	out.append(np(to_n))
	return out


# ================= 손님 =================

func _pick_kind() -> String:
	var h := hour()
	var w := {"kid": 1.0, "student": 1.0, "worker": 1.0, "girl": 1.0, "grandpa": 1.0, "office": 1.0}
	if h < 12.0:
		w["grandpa"] = 2.5
		w["worker"] = 1.5
		w["kid"] = 0.4
		w["student"] = 0.4
	elif h < 14.0:
		w["worker"] = 3.0
		w["office"] = 3.0
	elif h < 18.0:
		w["kid"] = 3.5
		w["student"] = 3.0
		w["girl"] = 2.0
	else:
		w["worker"] = 2.5
		w["office"] = 2.0
		w["student"] = 1.5
		w["kid"] = 0.3
	if cat_test:
		w["aunt"] = 2.0 if h < 12.0 else 1.0     # 아침 장보기
	var total := 0.0
	for k in w:
		total += float(w[k])
	var r := randf() * total
	for k in w:
		r -= float(w[k])
		if r <= 0.0:
			return k
	return "worker"


## 같은 종류 안에서 외형을 고른다. 지금 화면(가게 안 + 인도)에 있는 외형은 되도록 피한다.
func _pick_look(kind: String) -> String:
	var used := {}
	for a in customers + walkers:
		used[a.get("look", a["kind"])] = true
	var all: Array = [kind]
	for i in LOOK_VARIANTS:
		all.append("%s%d" % [kind, i + 1])
	var free: Array = all.filter(func(l): return not used.has(l))
	return (free if not free.is_empty() else all).pick_random()


# ================= 대형마트: 코너 직원 · 주차장 · 평판 =================
var clerks := {}                 # 코너 id -> {"spr", "kind", "t", "say_t", "frame"}
var cars := {}                   # 주차칸 번호 -> Sprite2D (차가 서 있으면)
var lot_cover: Sprite2D
var car_t := 4.0


func _exit_path_c(c: Dictionary, from: Vector2) -> Array:
	if c.has("car"):
		return route(from, DOOR_N) + route(np(DOOR_N), c["car"])   # 타고 온 차로 돌아간다
	return _exit_path(from)


## 코너 직원: 코너가 열려 있으면 카운터 뒤에 서서 가끔 손을 들고 말을 건다
func _refresh_clerks() -> void:
	if stage < 3:
		return
	for cn in CORNERS:
		if not cn.has("clerk") or clerks.has(cn["id"]) or not _corner_open(cn["items"][0]):
			continue
		var kind: String = {"meat": "meat", "seafood": "fish", "deli": "deli", "bakery": "bake"}[cn["id"]]
		var s := _new_actor_sprite(np(cn["clerk"]))
		s.texture = tex["clerk_%s_0" % kind]
		clerks[cn["id"]] = {"spr": s, "kind": kind, "t": randf_range(1.0, 4.0), "say_t": randf_range(3.0, 9.0), "frame": 0, "bubble": null, "bubble_t": 0.0}


func _update_clerks(delta: float) -> void:
	for cid in clerks:
		var k: Dictionary = clerks[cid]
		_tick_bubble(k, delta)
		k["t"] = float(k["t"]) - delta
		if float(k["t"]) <= 0.0:
			k["frame"] = 1 - int(k["frame"])
			k["t"] = 0.7 if int(k["frame"]) == 1 else randf_range(2.5, 6.0)
			(k["spr"] as Sprite2D).texture = tex["clerk_%s_%d" % [k["kind"], k["frame"]]]
		k["say_t"] = float(k["say_t"]) - delta
		if float(k["say_t"]) <= 0.0 and phase == "open":
			k["say_t"] = randf_range(7.0, 15.0)
			var lines: Array = T_CLERK.get(cid, T_CLERK["cashier"])
			_say(k, lines[randi() % lines.size()], 1.8)


## 주차장: Lv 0 이면 공사 가림막, Lv 마다 4칸씩 열리고 차가 들락날락한다
func _build_parking() -> void:
	if stage < 3:
		return
	lot_cover = Sprite2D.new()
	lot_cover.texture = tex["lot_closed"]
	lot_cover.centered = false
	lot_cover.position = Vector2(0, 458)
	store_sprite.add_child(lot_cover)
	_refresh_parking(false)


func _stall_open(i: int) -> bool:
	return i < int(upg.get("parking", 0)) * 4


func _refresh_parking(fresh: bool) -> void:
	if lot_cover == null:
		return
	lot_cover.visible = int(upg.get("parking", 0)) == 0
	for i in STALLS.size():
		if _stall_open(i) and not cars.has(i) and (fresh or randf() < 0.7):
			_park_car(i)
	if fresh:
		_sparkle(np(Vector2(210, 492)), 24)


const CAR_PARK_Y := 488.0      # 주차칸에 선 차의 가운데 y (앞범퍼가 바퀴 멈춤턱 바로 아래)
const CAR_LANE_E := 586.0     # 차도 아래 차로: 오른쪽(동쪽)으로 가는 차
const CAR_LANE_W := 566.0     # 차도 위 차로: 왼쪽(서쪽)으로 가는 차
const CAR_SPEED := 90.0       # 차도 달리는 속도 (칸/초)


## drive = true 면 차도에서 달려와 주차칸으로 들어간다. false 면 처음부터 서 있다 (가게 열 때·주차장 살 때)
func _park_car(i: int, drive := false) -> void:
	var s := Sprite2D.new()
	s.texture = tex["car_%d" % (randi() % 6)]
	s.centered = false
	s.scale = Vector2(SC, SC)
	s.offset = Vector2(-12, -18)    # 가운데 기준 (돌릴 때 제자리에서 돌도록)
	var park := np(Vector2(float(STALLS[i]) + 15.0, CAR_PARK_Y))
	ysort.add_child(s)
	cars[i] = s
	if not drive:
		s.position = park
		s.set_meta("parked", true)
		s.modulate.a = 0.0
		create_tween().tween_property(s, "modulate:a", 1.0, 0.4)
		return
	s.set_meta("parked", false)
	var from_left := randf() < 0.5
	var lane_y: float = np(Vector2(0, CAR_LANE_E if from_left else CAR_LANE_W)).y
	s.position = Vector2(-40.0 if from_left else MAP_W * SC + 40.0, lane_y)
	s.rotation = PI / 2.0 if from_left else -PI / 2.0      # 앞이 가는 쪽을 보게
	var tw := create_tween()
	tw.tween_property(s, "position:x", park.x, absf(park.x - s.position.x) / (CAR_SPEED * SC))
	tw.tween_property(s, "rotation", 0.0, 0.35)              # 매장 쪽으로 핸들을 꺾고
	tw.tween_property(s, "position:y", park.y, absf(park.y - lane_y) / (CAR_SPEED * 0.6 * SC)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): s.set_meta("parked", true))


## 후진으로 차도까지 나와서 방향을 틀고 떠난다
func _leave_car(i: int) -> void:
	var s: Sprite2D = cars[i]
	cars.erase(i)
	var to_left := randf() < 0.5
	var lane_y: float = np(Vector2(0, CAR_LANE_W if to_left else CAR_LANE_E)).y
	var tw := create_tween()
	tw.tween_property(s, "position:y", lane_y, absf(lane_y - s.position.y) / (CAR_SPEED * 0.5 * SC)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(s, "rotation", -PI / 2.0 if to_left else PI / 2.0, 0.35)
	var end_x: float = -40.0 if to_left else MAP_W * SC + 40.0
	tw.tween_property(s, "position:x", end_x, absf(end_x - s.position.x) / (CAR_SPEED * SC)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(s.queue_free)


func _update_parking(delta: float) -> void:
	if lot_cover == null or int(upg.get("parking", 0)) == 0:
		return
	car_t -= delta
	if car_t > 0.0:
		return
	car_t = randf_range(4.0, 9.0)
	var i := randi() % (int(upg["parking"]) * 4)
	if cars.has(i):
		if not bool((cars[i] as Node).get_meta("parked", false)):
			return
		# 이 차를 타고 온 손님이 아직 매장에 있으면 떠나지 않는다
		var spot := Vector2(float(STALLS[i]) + 15.0, 513.0)
		for cu in customers:
			if cu.has("car") and (cu["car"] as Vector2).is_equal_approx(spot):
				return
		_leave_car(i)
	else:
		_park_car(i, true)


## 손님이 내릴 자리 (차 바로 아래, 매장 쪽 통로)
func _parked_cars() -> Array:
	var out: Array = []
	for i in cars:
		if bool((cars[i] as Node).get_meta("parked", false)):   # 아직 들어오는 중인 차에서는 안 내린다
			out.append(Vector2(float(STALLS[i]) + 15.0, 513.0))
	return out


func rep_mult() -> float:
	return 0.8 + rep / 100.0 * 0.4      # 평판 0 → 손님 0.8배, 100 → 1.2배


func rep_text() -> String:
	if reviews.is_empty():
		return "평판 ☆☆☆☆☆ -"
	var a := rep_avg()
	var stars := int(roundf(a))
	return "평판 " + "★".repeat(stars) + "☆".repeat(5 - stars) + " %.1f" % a


# ================= 손님 리뷰 =================
# 손님이 계산하거나 그냥 돌아갈 때 가끔 별점과 한 줄 리뷰를 남긴다.
# 평판 = 최근 리뷰 REVIEW_AVG_N개의 평균 별점 (잘하면 회복되고, 못하면 바로 티가 난다)
var reviews: Array = []          # 새 리뷰가 앞. {"s": 별, "t": 글, "n": 닉네임, "d": 일차, "look": 손님 그림}
var reviews_list: VBoxContainer
var reviews_total := 0          # 지금까지 받은 리뷰 수 (목록은 최근 것만 남긴다)
const REVIEW_KEEP := 60
const REVIEW_AVG_N := 40
const NICKS := {
	"kid": ["꼬마손님", "용돈모으는중", "초딩입맛"], "student": ["자취생", "시험기간", "학식탈출"],
	"worker": ["퇴근길", "현장반장", "야근러"], "girl": ["장보는엄마", "요리초보", "동네언니"],
	"grandpa": ["동네어르신", "산책하는할배", "단골영감"], "office": ["직장인", "점심시간", "칼퇴원해"],
	"aunt": ["장바구니", "동네이모", "알뜰살뜰"]}
const RV_GOOD := ["%s 사러 왔는데 바로 샀어요", "%s 가격 괜찮네요", "계산이 빨라서 좋아요", "사장님 친절하세요",
	"자주 올게요~", "필요한 거 다 있어요", "가게가 깔끔해요", "집 앞에 있어서 좋아요"]
const RV_STAGE := {
	1: ["편의점치고 넓어요", "물건 정리가 잘 돼 있어요"],
	2: ["고기가 신선해요", "과일이 싱싱해요", "장보기 딱 좋은 크기"],
	3: ["시식 맛있었어요!", "코너 직원분들 친절해요", "없는 게 없네요", "빵 냄새 최고"]}
const RV_OK := ["계산 줄이 좀 길었어요", "기다리다 지칠 뻔", "물건은 좋은데 계산이 느려요"]
const RV_SOLDOUT := ["%s 사러 갔는데 다 팔렸어요...", "%s 없어서 그냥 나왔어요", "%s 좀 넉넉히 갖다 놓으세요"]
const RV_LONGQ := ["줄이 너무 길어요", "계산대 줄 보고 그냥 돌아감", "계산하는 사람 좀 늘려주세요"]
const RV_GIVEUP := ["계산 기다리다 그냥 나왔어요", "너무 오래 기다렸어요", "시간 아까워요"]


func rep_avg() -> float:
	if reviews.is_empty():
		return 1.0 + rep / 100.0 * 4.0
	var n := mini(reviews.size(), REVIEW_AVG_N)
	var sum := 0.0
	for i in n:
		sum += float(reviews[i]["s"])
	return sum / float(n)


func _review(c: Dictionary, stars: int, text: String) -> void:
	var kind: String = c.get("kind", "office")
	var nick: String = (NICKS.get(kind, NICKS["office"]) as Array).pick_random() + str(randi_range(1, 99))
	reviews_total += 1
	reviews.push_front({"s": stars, "t": text, "n": nick, "d": day, "look": c.get("look", kind)})
	if reviews.size() > REVIEW_KEEP:
		reviews.resize(REVIEW_KEEP)
	ds["rv_n"] = int(ds.get("rv_n", 0)) + 1
	ds["rv_sum"] = int(ds.get("rv_sum", 0)) + stars
	rep = clampf((rep_avg() - 1.0) / 4.0 * 100.0, 0.0, 100.0)   # 손님 수 배율(rep_mult)에 쓰인다
	if sheet_page == "reviews":
		_refresh_reviews()


## 계산을 마친 손님: 다섯 명 중 한 명 꼴로 좋은 리뷰, 오래 기다렸으면 가끔 3점
func _review_paid(c: Dictionary) -> void:
	var w: float = float(c.get("wait", 0.0))
	var r := randf()
	var name: String = c["item"]["name"]
	if w > patience() * 0.6 and r < 0.35:
		_review(c, 3, RV_OK.pick_random())
	elif r < 0.2:
		var pool: Array = RV_GOOD.duplicate()
		pool.append_array(RV_STAGE.get(stage, []))
		if c.has("car"):
			pool.append("주차하기 편해요")
		var t: String = pool.pick_random()
		_review(c, 5 if w < patience() * 0.3 and randf() < 0.7 else 4, t % name if "%s" in t else t)


## 그냥 돌아간 손님: 열에 여섯은 나쁜 리뷰를 남긴다
func _review_missed(c: Dictionary, why: String) -> void:
	if randf() > 0.6:
		return
	var name: String = c["item"]["name"]
	var t: String
	match why:
		"품절": t = RV_SOLDOUT.pick_random() % name
		"줄": t = RV_LONGQ.pick_random()
		_: t = RV_GIVEUP.pick_random()
	_review(c, 1 if randf() < 0.55 else 2, t)


## 픽셀 별 n개 (채운 별 + 흐린 별) + 숫자. 글꼴에 없는 ★ 글자를 쓰면 줄 높이가 달라져서 그림으로 그린다
func _star_row(avg: float, px: int, with_num: bool) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 1)
	var full := int(roundf(avg))
	for i in 5:
		var t := TextureRect.new()
		t.texture = tex["mi_review"]
		t.custom_minimum_size = Vector2(px, px)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if i >= full:
			t.modulate = Color(0.55, 0.5, 0.42, 0.45)
		hb.add_child(t)
	if with_num:
		var l := Label.new()
		l.text = " %.1f" % avg
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hb.add_child(l)
	return hb


func _refresh_reviews() -> void:
	if reviews_list == null:
		return
	for ch in reviews_list.get_children():
		ch.queue_free()
	var head := _label("", 16, Color("#b0611a"), 0)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if reviews.is_empty():
		head.text = "아직 리뷰가 없어요"
		reviews_list.add_child(head)
		return
	var a := rep_avg()
	head.queue_free()
	var hc := CenterContainer.new()
	reviews_list.add_child(hc)
	var sr := _star_row(a, 18, false)
	sr.add_theme_constant_override("separation", 2)
	var num := _label("  %.1f (%d)" % [a, maxi(reviews_total, reviews.size())], 16, Color("#b0611a"), 0)
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sr.add_child(num)
	hc.add_child(sr)
	for rv in reviews:
		var card := PanelContainer.new()
		var bad := int(rv["s"]) <= 2
		card.add_theme_stylebox_override("panel", _sb("#fff0ec" if bad else "#fffbe9", "#e0b0a0" if bad else "#d8c8a0", 1, 4, 0, 4))
		reviews_list.add_child(card)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		card.add_child(hb)
		var face := TextureRect.new()
		var key := "cust_%s_front_0" % rv["look"]
		if tex.has(key):
			var at := AtlasTexture.new()
			at.atlas = tex[key]
			at.region = Rect2(0, 0, 16, 16)
			face.texture = at
		face.custom_minimum_size = Vector2(32, 32)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		hb.add_child(face)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 0)
		hb.add_child(vb)
		var top := HBoxContainer.new()
		vb.add_child(top)
		var nm := _label(str(rv["n"]), 16, Color(UI_TEXT), 0)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(nm)
		top.add_child(_label("%d일차" % int(rv["d"]), 16, Color("#9a8a6a"), 0))
		var s := int(rv["s"])
		var stars := _star_row(float(s), 11, false)
		stars.custom_minimum_size = Vector2(0, 14)
		vb.add_child(stars)
		var tx := _label(str(rv["t"]), 16, Color(UI_TEXT), 0)
		tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(tx)


func _new_actor_sprite(pos: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.centered = false
	s.offset = Vector2(-15, -36) if cat_test else Vector2(-8, -24)
	s.scale = Vector2(1, 1) if cat_test else Vector2(SC, SC)   # 고양이·강아지는 원본 크기 그대로
	s.position = pos
	var shadow := Sprite2D.new()
	shadow.texture = tex["shadow"]
	shadow.centered = false
	shadow.offset = Vector2(-6, -2)
	if cat_test:
		shadow.scale = Vector2(2, 2)
	shadow.show_behind_parent = true
	s.add_child(shadow)
	ysort.add_child(s)
	return s


func _spawn_customer() -> void:
	if customers.size() >= MAX_CUSTOMERS + (16 if stage >= 3 else 8 if stage >= 2 else 0):
		return
	var kind := _pick_kind()
	var weights := {}
	var total := 0.0
	for it in ITEMS:
		var id: String = it["id"]
		if unlocked[id] and _available(it):     # 지난 단계 상품은 열려 있어도 안 판다
			var wgt: float = float(it["weight"])     # 손님 종류와 상관없이 무작위로 고른다
			weights[id] = wgt
			total += wgt
	if total <= 0.0:
		return
	var r := randf() * total
	var want := ""
	for id in weights:
		want = id
		r -= float(weights[id])
		if r <= 0.0:
			break
	var it := _item(want)
	var qty := 1 + int(randf() < 0.35) + int(randf() < 0.08)

	var s := _new_actor_sprite(np(Vector2(_side_x(), SIDE_Y + randf_range(-5, 5))))
	var stand: Vector2 = FIXTURES[want]["stand"] + Vector2(randf_range(-4, 4), randf_range(-1, 2))
	var spd: float = WALK_SPEED * randf_range(0.85, 1.15)
	if kind == "kid":
		spd *= 1.15
	elif kind == "grandpa":
		spd *= 0.8
	var c := {"spr": s, "kind": kind, "look": _pick_look(kind), "item": it, "qty": qty, "state": "enter", "path": _enter_path(stand),
		"t": 0.0, "frame": 0, "ft": 0.0, "dir": "back", "wait": 0.0, "bubble": null, "bubble_t": 0.0,
		"speed": spd, "sweat": false}
	var cars := _parked_cars()
	if not cars.is_empty() and randf() < 0.55:
		# 주차장에 세운 차에서 내려 매장으로 들어온다
		var car: Vector2 = cars[randi() % cars.size()]
		s.position = np(car)
		c["car"] = car
		c["path"] = route(np(car), DOOR_N) + route(np(DOOR_N), stand)
	# 마트에서는 카트를 끌고 오는 손님도 있다 (차 타고 온 손님은 더 자주, 아이는 안 끈다)
	if stage >= 2 and kind != "kid" and randf() < (0.7 if c.has("car") else 0.4 if stage >= 3 else 0.25):
		_give_cart(c)
	_set_pose(c)
	customers.append(c)
	_bubble(c, "item_" + want, 1.8, true)
	if anim_t - last_bell > 0.6:
		last_bell = anim_t
		play("bell", 0.05, -6.0)


func _set_pose(a: Dictionary) -> void:
	var s: Sprite2D = a["spr"]
	s.texture = tex["cust_%s_%s_%d" % [a.get("look", a["kind"]), a["dir"], a["frame"]]]
	s.flip_h = a["dir"] == "side" and bool(a.get("left", false))
	var walking: bool = not a.get("path", []).is_empty()
	s.offset.y = (-36.0 if cat_test else -24.0) - (1 if walking and int(a["frame"]) == 1 and a["kind"] != "grandpa" else 0)
	var cart: Sprite2D = s.get_node_or_null("Cart")
	if cart != null:
		_pose_cart(cart, a["dir"], s.flip_h)
	var bag: Sprite2D = s.get_node_or_null("ShoppingBag")
	if bag != null:
		bag.position = Vector2(-11 if s.flip_h else 5, -9 + int(a["frame"]))


## 경로를 따라 걷기. 마지막 지점에 도착한 프레임에 true.
func _walk(a: Dictionary, delta: float) -> bool:
	var s: Sprite2D = a["spr"]
	var path: Array = a["path"]
	if path.is_empty():
		return false
	var target: Vector2 = path[0]
	var d := target - s.position
	var exit_boost := 2.0 if phase == "closing" and a.get("state", "") == "leave" else 1.0
	var mart_boost := 1.8 if stage >= 3 else 1.4 if stage >= 2 else 1.0     # 넓은 매장은 조금 빨리 걷는다
	var step: float = float(a.get("speed", WALK_SPEED)) * delta * exit_boost * mart_boost
	# 옆으로 가는 성분이 조금이라도 크면(대각선 포함) 옆모습. 거의 위/아래로만 갈 때만 뒷/앞모습.
	if absf(d.x) > absf(d.y) * 0.5:
		a["dir"] = "side"
		a["left"] = d.x < 0.0
	elif d.y < 0.0:
		a["dir"] = "back"
	else:
		a["dir"] = "front"
	a["ft"] = float(a["ft"]) + delta * exit_boost
	var cadence: float = 0.12 if a["kind"] == "kid" else (0.24 if a["kind"] == "grandpa" else 0.17)
	if float(a["ft"]) > cadence:
		a["ft"] = 0.0
		a["frame"] = 1 - int(a["frame"])
		if outdoor != null and outdoor.cover > 0.2:     # 눈 위에 발자국
			outdoor.add_step(Vector2(s.position.x / SC, (s.position.y - scene_top) / SC), d, int(a["frame"]) == 1)
	var arrived := false
	if d.length() <= step:
		s.position = target
		path.pop_front()
		if path.is_empty():
			a["frame"] = 0
			arrived = true
	else:
		s.position += d.normalized() * step
	_set_pose(a)
	return arrived


func _tick_bubble(a: Dictionary, delta: float) -> void:
	if a["bubble"] != null:
		a["bubble_t"] = float(a["bubble_t"]) - delta
		if float(a["bubble_t"]) <= 0.0:
			(a["bubble"] as Node).queue_free()
			a["bubble"] = null


# ================= 대형마트: 계산대 여러 개 =================
# 0번 = 할머니 계산대(queue), 1번 = 추가 직원 계산대(할머니 계산대 바로 위), 2번 = 셀프 계산대(추가 계산대 위, 아래 줄부터 위로 쌓는다)
const LANE2_COUNTER := Vector2(290, 340)    # 추가 계산대 그림 왼쪽 아래
const LANE2_CASHIER := Vector2(312, 322)
const SELF_AT := [Vector2(294, 282), Vector2(324, 282), Vector2(294, 234), Vector2(324, 234)]   # 기계 왼쪽 아래 (2대씩, 아래 줄 → 윗줄)
const T_SELF := ["삑!", "삑, 삑!", "봉투는 됐고요", "셀프가 편하지"]
var lanes: Array = []      # [0]은 자리만, [1] {"q","t","spr"}, [2] {"q","machines": [{"pos","c","t"}]}
var lane_nodes: Array = []


func _lane_of(c: Dictionary) -> int:
	return int(c.get("lane", 0))


func _lane_q(li: int) -> Array:
	if li == 0 or lanes.size() <= li:
		return queue
	return lanes[li]["q"]


func _lane_spot(li: int, i: int) -> Vector2:
	match li:
		1:
			return Vector2(LANE2_CASHIER.x - i * 12, LANE2_COUNTER.y + 14)   # 두 계산대 사이 통로에 왼쪽으로 한 줄
		2:
			return Vector2(278 - i * 12, 298)   # 기계 왼쪽 아래에서 왼쪽으로 한 줄
	return _queue_spot_n(i)


func _reflow_lane(li: int) -> void:
	if li == 0:
		_reflow_queue()
		return
	var q := _lane_q(li)
	for i in q.size():
		var c: Dictionary = q[i]
		c["path"] = route((c["spr"] as Sprite2D).position, _lane_spot(li, i))


func lane_max(li: int) -> int:
	match li:
		0:
			return queue_max()
		1:
			return 5
		2:
			return 4
	return 0


## 셀프 계산대는 손님이 직접 찍어서 직원보다 느리다 (대신 여러 대가 한꺼번에 돌아간다)
func self_time() -> float:
	return CHECKOUT_TIME[int(upg["checkout"])] * 0.9


## 줄이 가장 짧은(빨리 빠지는) 계산대를 고른다. 할아버지는 셀프 계산대를 안 쓴다. 다 꽉 차면 -1
func _pick_lane(c: Dictionary) -> int:
	var best := -1
	var best_score := 0.0
	var cand: Array = [0]
	if stage >= 3 and lanes.size() == 3:
		if int(upg["lane2"]) > 0:
			cand.append(1)
		if int(upg["selfpay"]) > 0 and c.get("kind", "") != "grandpa":
			cand.append(2)
	for li in cand:
		var q := _lane_q(li)
		if q.size() >= lane_max(li):
			continue
		var score := float(q.size()) + randf() * 0.5
		if li == 2:
			var ms: Array = lanes[2]["machines"]
			var busy := ms.filter(func(m): return m["c"] != null).size()
			score = (float(q.size()) + float(busy)) * 0.9 / float(ms.size()) * 2.0 + randf() * 0.5
		if best < 0 or score < best_score:
			best = li
			best_score = score
	return best


func _pay_point(c: Dictionary) -> Vector2:
	match _lane_of(c):
		1:
			return LANE2_CASHIER
		2:
			return c.get("machine_pos", Vector2(318, 294)) + Vector2(0, -10)
	return OWNER_N


## 맨 앞 손님이 아직 걸어오는 중이면 먼저 도착한 손님을 앞으로 (할머니 계산대와 같은 규칙)
func _lane_front(li: int) -> Dictionary:
	var q := _lane_q(li)
	if q.is_empty():
		return {}
	var front: Dictionary = q[0]
	if front["state"] == "to_counter":
		for j in range(1, q.size()):
			var o: Dictionary = q[j]
			if o["state"] == "queue" and (o["path"] as Array).is_empty():
				q.remove_at(j)
				q.insert(0, o)
				_reflow_lane(li)
				break
		front = q[0]
	if front["state"] == "queue" and (front["path"] as Array).is_empty():
		return front
	return {}


func _update_lanes(delta: float) -> void:
	if lanes.size() < 3:
		return
	if int(upg["lane2"]) > 0:
		var L: Dictionary = lanes[1]
		var f := _lane_front(1)
		if not f.is_empty():
			L["t"] = float(L["t"]) + delta
			if float(L["t"]) >= checkout_time():
				L["t"] = 0.0
				_pay(f)
	var q2: Array = lanes[2]["q"]
	for m in lanes[2]["machines"]:
		if m["c"] == null:
			# 줄에서 먼저 와 있는 손님을 빈 기계로 보낸다
			for o in q2:
				if o["state"] == "queue" and (o["path"] as Array).is_empty():
					q2.erase(o)
					o["state"] = "self"
					o["machine_pos"] = m["pos"]
					o["path"] = route((o["spr"] as Sprite2D).position, m["pos"])
					m["c"] = o
					m["t"] = 0.0
					_reflow_lane(2)
					break
		else:
			var mc: Dictionary = m["c"]
			if mc["state"] != "self":
				m["c"] = null
			elif (mc["path"] as Array).is_empty():
				m["t"] = float(m["t"]) + delta
				if float(m["t"]) >= self_time():
					m["c"] = null
					_pay(mc)


## 추가 계산대·셀프 계산대 그리기. 업그레이드를 살 때마다 다시 그린다
func _build_lanes() -> void:
	if lanes.is_empty():
		lanes = [{}, {"q": [], "t": 0.0}, {"q": [], "machines": []}]
	for n in lane_nodes:
		if is_instance_valid(n):
			(n as Node).queue_free()
	lane_nodes.clear()
	clerks.erase("cashier2")
	if stage < 3:
		return
	if int(upg["lane2"]) > 0:
		var ct := _spr("fx_counter", np(LANE2_COUNTER))
		ct.texture = _convenience_texture("fx_counter")   # 마트용 흰 계산대 (할머니 계산대와 같은 그림)
		ct.offset = Vector2(0, -26)
		_add_furniture_shadow(ct, Vector2(44, 26))
		var rg := Sprite2D.new()
		rg.centered = false
		rg.position = Vector2(24, -32)
		rg.texture = tex["reg_3"]
		ct.add_child(rg)
		ysort.add_child(ct)
		lane_nodes.append(ct)
		var cs := _new_actor_sprite(np(LANE2_CASHIER))
		cs.texture = tex["cust_staff_front_0"]
		lane_nodes.append(cs)
		clerks["cashier2"] = {"spr": cs, "kind": "cashier", "t": 9999.0, "say_t": randf_range(5.0, 12.0), "frame": 0, "bubble": null, "bubble_t": 0.0}
	var old: Array = lanes[2]["machines"]
	var ms: Array = []
	for i in 2 * int(upg["selfpay"]):
		var k := _spr("fx_kiosk", np(SELF_AT[i]))
		k.offset = Vector2(0, -26)
		_add_furniture_shadow(k, Vector2(11, 12))   # 받침 아래쪽만 (기둥이 가늘어서 큰 그림자는 어색하다)
		ysort.add_child(k)
		lane_nodes.append(k)
		ms.append(old[i] if i < old.size() else {"pos": SELF_AT[i] + Vector2(8, 12), "c": null, "t": 0.0})
	lanes[2]["machines"] = ms


func _queue_spot_n(i: int) -> Vector2:
	if stage >= 2:
		return Vector2(OWNER_N.x - i * 12, COUNTER_N.y + 14)
	return Vector2(146 - i * 12, 76)


func _reflow_queue() -> void:
	for i in queue.size():
		var c: Dictionary = queue[i]
		c["path"] = route((c["spr"] as Sprite2D).position, _queue_spot_n(i))


func _update_customers(delta: float) -> void:
	for c in customers.duplicate():
		var s: Sprite2D = c["spr"]
		var state: String = c["state"]
		if state == "gone":
			continue
		if state != "leave":
			s.modulate.a = minf(1.0, s.modulate.a + delta * 4.0)
		_tick_bubble(c, delta)
		# 줄 서서 기다리는 인내심
		if state == "to_counter" or state == "queue":
			c["wait"] = float(c["wait"]) + delta
			var lq := _lane_q(_lane_of(c))
			var is_front: bool = not lq.is_empty() and lq[0] == c
			if float(c["wait"]) > patience() * 0.6 and not bool(c["sweat"]):
				c["sweat"] = true
				if randf() < 0.6:
					_say(c, T_WAIT.pick_random(), 1.8)
				else:
					_bubble(c, "emo_dots", 2.5)
			if float(c["wait"]) > patience() and not is_front:
				_give_up(c)
				continue
		if state == "enter" and not c.get("greeted", false) and s.position.y < np(DOOR_N).y - 4.0:
			c["greeted"] = true
			if randf() < 0.45:
				_say(c, T_HELLO.pick_random())
		if not (c["path"] as Array).is_empty():
			if _walk(c, delta):
				_advance(c)
		elif state == "browse":
			c["t"] = float(c["t"]) - delta
			if float(c["t"]) <= 0.0:
				_advance(c)


func _advance(c: Dictionary) -> void:
	var s: Sprite2D = c["spr"]
	var it: Dictionary = c["item"]
	var id: String = it["id"]
	match c["state"]:
		"enter":
			c["state"] = "browse"
			c["t"] = randf_range(0.6, 1.1)
			c["dir"] = "back"
			_set_pose(c)
		"browse":
			if int(stock[id]) <= 0:
				_miss(c, T_SOLDOUT.pick_random())
				c["path"] = _exit_path_c(c, s.position)
				return
			var li := _pick_lane(c)
			if li < 0:
				_miss(c, T_LONGQ.pick_random())
				c["path"] = _exit_path_c(c, s.position)
				return
			var q: int = mini(int(c["qty"]), int(stock[id]))
			c["qty"] = q
			stock[id] = int(stock[id]) - q
			_fx_bounce(id)
			if c.has("cart"):
				_cart_put(c, "item_" + id, Vector2(5, -4))
			if randf() < 0.4:
				_say(c, T_FOUND.pick_random())
			c["state"] = "to_counter"
			c["wait"] = 0.0
			c["lane"] = li
			var lq: Array = _lane_q(li)
			lq.append(c)
			c["path"] = route(s.position, _lane_spot(li, lq.size() - 1))
			_refresh_fixtures()
		"self":
			c["dir"] = "back"
			_set_pose(c)
			if randf() < 0.3:
				_say(c, T_SELF.pick_random())
		"to_counter", "queue":
			c["state"] = "queue"
			c["dir"] = "back"
			_set_pose(c)
		"leave":
			c["state"] = "gone"
			var tw := create_tween()
			tw.tween_property(s, "modulate:a", 0.0, 0.3)
			tw.tween_callback(s.queue_free)
			customers.erase(c)


func _miss(c: Dictionary, msg: String) -> void:
	var why := "품절" if msg in T_SOLDOUT else ("줄" if msg in T_LONGQ else ("기다림" if msg in T_GIVEUP else "기타"))
	var mk: Dictionary = ds.get("miss_why", {})
	mk[why] = int(mk.get(why, 0)) + 1
	ds["miss_why"] = mk
	_review_missed(c, why)
	ds["missed"] = int(ds["missed"]) + 1
	totals["missed"] = int(totals["missed"]) + 1
	_say(c, msg, 1.8, true)
	play("fail", 0.1, -8.0)
	c["state"] = "leave"


func _give_up(c: Dictionary) -> void:
	var it: Dictionary = c["item"]
	var id: String = it["id"]
	var li := _lane_of(c)
	_lane_q(li).erase(c)
	_reflow_lane(li)
	stock[id] = int(stock[id]) + int(c["qty"])
	for ch in (c["spr"] as Node).get_children():
		if ch is Sprite2D and (ch as Sprite2D).texture == tex["item_" + id]:
			ch.queue_free()
	_miss(c, T_GIVEUP.pick_random())
	c["path"] = _exit_path_c(c, (c["spr"] as Sprite2D).position)
	_refresh_fixtures()


func _pay(c: Dictionary) -> void:
	var it: Dictionary = c["item"]
	var id: String = it["id"]
	var qty: int = c["qty"]
	var amount: int = int(it["price"]) * qty
	var li := _lane_of(c)
	_lane_q(li).erase(c)
	_reflow_lane(li)
	money += amount
	ds["sales"] = int(ds["sales"]) + amount
	ds["served"] = int(ds["served"]) + 1
	_review_paid(c)
	_loyalty(c)
	var sold: Dictionary = ds["sold"]
	sold[id] = int(sold.get(id, 0)) + qty
	totals["served"] = int(totals["served"]) + 1
	totals["sales"] = int(totals["sales"]) + amount
	best_day = maxi(best_day, int(ds["sales"]))
	play("register", 0.06, -2.0)
	var at_n := _pay_point(c)
	_float_text("+%s원" % fmt(amount), np(at_n) + Vector2(0, -56), Color("#ffe27a"))
	_coin_fly(np(at_n + Vector2(0, -14)), 2 if amount < 1000 else 3)
	if li == 0:
		_owner_hop()
	_give_shopping_bag(c)
	if randf() < 0.5:
		_say(c, T_THANKS.pick_random())
	else:
		_bubble(c, "emo_heart", 1.4)
	if li == 0 and randf() < 0.25:
		_say({"spr": owner_spr}, (T_OWNER if owner_look == "" else T_OWNER_YOUNG).pick_random(), 1.4)
	c["state"] = "leave"
	c["path"] = _exit_path_c(c, (c["spr"] as Sprite2D).position)
	_refresh_all()


func _give_shopping_bag(c: Dictionary) -> void:
	var s: Sprite2D = c["spr"]
	for child in s.get_children():
		if child is Sprite2D and child.texture == tex["item_" + c["item"]["id"]]:
			child.queue_free()
	if not tex.has("shopping_bag"):
		var img := Image.create(7, 9, false, Image.FORMAT_RGBA8)
		img.fill(Color.TRANSPARENT)
		img.fill_rect(Rect2i(2, 0, 3, 4), Color("#7a4a2a"))
		img.set_pixel(3, 1, Color.TRANSPARENT)
		img.fill_rect(Rect2i(0, 3, 7, 6), Color("#7a4a2a"))
		img.fill_rect(Rect2i(1, 3, 5, 5), Color("#f3d9a4"))
		img.fill_rect(Rect2i(2, 5, 3, 2), Color("#4fae4f"))
		tex["shopping_bag"] = ImageTexture.create_from_image(img)
	if c.has("cart"):
		_cart_put(c, "shopping_bag", Vector2(1, -5))   # 카트 손님은 봉투도 카트에 싣는다
		return
	var bag := Sprite2D.new()
	bag.name = "ShoppingBag"
	bag.centered = false
	bag.texture = tex["shopping_bag"]
	bag.position = Vector2(5, -9)
	s.add_child(bag)


## 장보기 카트: 손님 그림의 자식으로 붙어서 방향마다 앞/뒤/옆 그림과 위치가 바뀐다
func _give_cart(c: Dictionary) -> void:
	var cart := Sprite2D.new()
	cart.name = "Cart"
	cart.centered = false
	(c["spr"] as Sprite2D).add_child(cart)
	c["cart"] = true


func _pose_cart(cart: Sprite2D, dir: String, left: bool) -> void:
	match dir:
		"side":   # 사람 앞쪽(가는 방향)에서 민다
			cart.texture = tex["cart_side"]
			cart.flip_h = left
			cart.position = Vector2(-21 if left else 5, -12)
			cart.show_behind_parent = false
		"front":  # 이쪽으로 걸어올 때: 카트가 사람 앞(화면 아래쪽)에 겹친다
			cart.texture = tex["cart_front"]
			cart.flip_h = false
			cart.position = Vector2(-6, -9)
			cart.show_behind_parent = false
		_:        # 멀어질 때·계산할 때: 몸 뒤로 숨기면 카트가 안 보여서, 손 높이에 빨간 손잡이가 오게 앞에 그린다
			cart.texture = tex["cart_back"]
			cart.flip_h = false
			cart.position = Vector2(-6, -12)
			cart.show_behind_parent = false
	for ch in cart.get_children():   # 실은 물건은 바구니 위로 살짝 보이게
		var base: Vector2 = ch.get_meta("base")
		ch.position = Vector2(base.x + (2 if dir == "side" and not left else 0) - (4 if dir != "side" else 0), base.y)


func _cart_put(c: Dictionary, tname: String, at: Vector2) -> void:
	var cart: Sprite2D = (c["spr"] as Sprite2D).get_node_or_null("Cart")
	if cart == null:
		return
	var it := Sprite2D.new()
	it.centered = false
	it.texture = tex[tname]
	if tname.begins_with("item_"):
		it.scale = _item_scale(it.texture)
	it.set_meta("base", at)
	it.position = at
	it.show_behind_parent = true   # 바구니 철망 뒤에 놓인 것처럼
	cart.add_child(it)


func _bubble(c: Dictionary, icon: String, secs: float, is_item := false) -> void:
	if c["bubble"] != null:
		(c["bubble"] as Node).queue_free()
	var s: Sprite2D = c["spr"]
	var b := Sprite2D.new()
	b.texture = tex["bubble"]
	b.centered = false
	b.position = Vector2(2, -40)
	var ic := Sprite2D.new()
	ic.texture = tex[icon]
	ic.centered = false
	ic.position = Vector2(2, 1)
	if is_item:
		ic.scale = _item_scale(ic.texture)
	b.add_child(ic)
	s.add_child(b)
	b.scale = Vector2(0.2, 0.2)
	var tw := create_tween()
	tw.tween_property(b, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	c["bubble"] = b
	c["bubble_t"] = secs


func _owner_hop() -> void:
	var y0 := np(OWNER_N).y
	owner_spr.texture = _owner_tex(1)
	owner_spr.offset.y = owner_off.y
	var tw := create_tween()
	tw.tween_property(owner_spr, "position:y", y0 - 6, 0.08)
	tw.tween_property(owner_spr, "position:y", y0, 0.12)
	tw.tween_interval(0.3)
	tw.tween_callback(_owner_rest)


func _owner_rest() -> void:
	owner_spr.texture = _owner_tex(0)


func _owner_tex(f: int) -> Texture2D:
	return tex["owner_%d" % f] if owner_look == "" else tex["owner_%s_%d" % [owner_look, f]]


## 사장님이 누구인지 글에 넣을 때 ("할머니가 가게를 지켰어요" / "사장님이 …")
func owner_name() -> String:
	if owner_look == "":
		return "할머니"     # 이름을 정하기 전 옛 저장
	return (owner_nick + " 사장님") if owner_nick != "" else "사장님"



func _tap_owner() -> void:
	if queue.is_empty():
		_float_text("어서 오세요~", np(OWNER_N) + Vector2(0, -58), Color("#fff3dc"))
		play("pop")
	else:
		checkout_t += 0.45
		play("click", 0.15)
		if randf() < 0.3:
			_float_text("빨리빨리!", np(OWNER_N) + Vector2(0, -58), Color("#ffd447"))
	_owner_hop()


# ================= 택배 =================

func _spawn_courier(id: String, n: int) -> void:
	var s := _new_actor_sprite(np(Vector2(TRUCK_STOP_X + 22, SIDE_Y + 17)))
	s.modulate.a = 0.0
	# 주문량만큼 상자를 쌓아 들고, 맨 위 상자에 상품 그림을 붙인다
	var box := Node2D.new()
	box.position = Vector2(-6, -30)
	if cat_test:   # 동물은 1배라 상자를 2배로 키워 머리 위에
		box.scale = Vector2(SC, SC)
		box.position = Vector2(-12, BOX_Y_CAT)
	s.add_child(box)
	var nbox := clampi(int(ceil(n / 5.0)), 1, 3)
	for k in nbox:
		var b := Sprite2D.new()
		b.texture = tex["box"]
		b.centered = false
		b.position = Vector2(0, -7 * k)
		box.add_child(b)
	var tag := Sprite2D.new()
	tag.texture = tex["item_" + id]
	tag.scale = _item_scale(tag.texture)
	tag.position = Vector2(6, -7 * (nbox - 1) - 3)
	box.add_child(tag)
	var stand: Vector2 = FIXTURES[id]["stand"]
	var c := {"spr": s, "kind": "courier", "state": "in", "id": id, "n": n, "box": box,
		"path": [np(Vector2(TRUCK_STOP_X + 22, SIDE_Y + 4)), np(Vector2(DOOR_N.x, SIDE_Y)), np(DOOR_N)] + route(np(DOOR_N), stand + Vector2(6, 0)),
		"frame": 0, "ft": 0.0, "dir": "back", "speed": WALK_SPEED * 1.3, "bubble": null, "bubble_t": 0.0}
	_set_pose(c)
	couriers.append(c)
	play("bell", 0.05, -6.0)



func _update_couriers(delta: float) -> void:
	_update_truck(delta)
	for c in couriers.duplicate():
		var s: Sprite2D = c["spr"]
		if c["state"] != "gone":
			s.modulate.a = minf(1.0, s.modulate.a + delta * 4.0)
		if c["state"] == "in":
			# 걸을 때 상자가 들썩인다
			(c["box"] as Node2D).position.y = (BOX_Y_CAT if cat_test else -30.0) - (1.0 if int(c["frame"]) == 1 else 0.0)
		if c["state"] == "unload":
			continue
		if not _walk(c, delta):
			continue
		var id: String = c["id"]
		if c["state"] == "in":
			c["state"] = "unload"
			c["dir"] = "back"
			_set_pose(c)
			play("box", 0.08)
			_unload(c)
		elif c["state"] == "out":
			c["state"] = "gone"
			couriers.erase(c)
			var tw := create_tween()
			tw.tween_property(s, "modulate:a", 0.0, 0.3)
			tw.tween_callback(s.queue_free)


## 택배 상자에서 상품이 하나씩 매대로 날아가 진열된다
func _unload(c: Dictionary) -> void:
	var id: String = c["id"]
	var n: int = c["n"]
	var s: Sprite2D = c["spr"]
	var from: Vector2 = s.position + Vector2(0, -36)
	var to: Vector2 = _fx_top(id) + Vector2(0, 4)
	var gap := clampf(1.2 / n, 0.05, 0.14)
	var tw := create_tween()
	for k in n:
		tw.tween_callback(_fly_one.bind(id, from, to))
		tw.tween_interval(gap)
	tw.tween_interval(0.35)
	tw.tween_callback(_unload_done.bind(c))


func _fly_one(id: String, from: Vector2, to: Vector2) -> void:
	var ic := Sprite2D.new()
	ic.texture = tex["item_" + id]
	ic.position = from
	ic.scale = _item_scale(ic.texture) * 1.6
	fx_layer.add_child(ic)
	var mid := (from + to) * 0.5 + Vector2(0, -26)
	var tw := create_tween()
	tw.tween_method(_arc_move.bind(ic, from, mid, to), 0.0, 1.0, 0.32)
	tw.tween_callback(_land_one.bind(id, ic))


func _arc_move(t: float, ic: Sprite2D, from: Vector2, mid: Vector2, to: Vector2) -> void:
	ic.position = from.lerp(mid, t).lerp(mid.lerp(to, t), t)


func _land_one(id: String, ic: Sprite2D) -> void:
	ic.queue_free()
	stock[id] = mini(max_stock(), int(stock[id]) + 1)
	play("pop", 0.15, -10.0)
	_fx_bounce(id)
	_refresh_fixtures()


func _unload_done(c: Dictionary) -> void:
	var id: String = c["id"]
	pending.erase(id)
	if is_instance_valid(c["box"]):
		(c["box"] as Node).queue_free()
	_box_pop(id)
	_float_text("+%d개 입고" % int(c["n"]), _fx_top(id) + Vector2(0, -6), Color("#5fd18a"))
	_refresh_all()
	var s: Sprite2D = c["spr"]
	c["state"] = "out"
	c["path"] = route(s.position, DOOR_N) + [np(Vector2(DOOR_N.x, SIDE_Y)), np(Vector2(TRUCK_STOP_X + 22, SIDE_Y + 17))]


# ================= 말풍선 =================

## 사람 머리 위에 짧은 말을 잠깐 띄운다. must=true면 개수 제한 무시
func _say(a: Dictionary, text: String, secs := 1.5, must := false) -> void:
	if talk_layer == null:
		return
	if not must and talks.size() >= 5:
		return
	if a.has("talk") and is_instance_valid(a["talk"]):
		(a["talk"] as Node).queue_free()
	if a.get("bubble") != null:
		(a["bubble"] as Node).queue_free()
		a["bubble"] = null
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	talk_layer.add_child(root)
	var p := PanelContainer.new()
	var st := _sb("#ffffff", UI_NAVY, 1, 0, 0, 3)
	st.content_margin_left = 3
	st.content_margin_right = 3
	st.content_margin_top = 2
	st.content_margin_bottom = 1
	p.add_theme_stylebox_override("panel", st)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(p)
	var l := _label(text, 16, Color(UI_TEXT), 0)
	p.add_child(l)
	var tail := TextureRect.new()
	tail.texture = tex["talk_tail"]
	tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tail)
	var sz := p.get_combined_minimum_size()
	p.size = sz
	a["talk"] = root
	talks.append({"root": root, "spr": a["spr"], "t": secs, "sz": sz, "tail": tail})
	_place_talk(talks[talks.size() - 1])


func _place_talk(t: Dictionary) -> void:
	var s: Node2D = t["spr"]
	var sz: Vector2 = t["sz"]
	var head := _to_screen(s.position + Vector2(0, -50))
	# 화면 밖에 있는 사람의 말풍선은 숨긴다 (넓은 매장에서 가장자리에 붙어 보이지 않게)
	(t["root"] as Control).visible = Rect2(Vector2.ZERO, get_viewport_rect().size).grow(10).has_point(head)
	var x := clampf(roundf(head.x - sz.x / 2.0), 2.0, W - sz.x - 2.0)
	var root: Control = t["root"]
	root.position = Vector2(x, roundf(head.y - sz.y - 2.0))
	(t["tail"] as Control).position = Vector2(clampf(roundf(head.x - x - 3.0), 2.0, sz.x - 8.0), sz.y - 1.0)


func _update_talks(delta: float) -> void:
	for t in talks.duplicate():
		t["t"] = float(t["t"]) - delta
		# 말풍선이나 말한 사람이 이미 지워졌으면 타입 있는 변수에 담기 전에 정리한다
		if not is_instance_valid(t["root"]) or not is_instance_valid(t["spr"]) or float(t["t"]) <= 0.0:
			if is_instance_valid(t["root"]):
				(t["root"] as Node).queue_free()
			talks.erase(t)
			continue
		var root: Control = t["root"]
		_place_talk(t)
		root.modulate.a = clampf(float(t["t"]) / 0.25, 0.0, 1.0)


# ================= 거리: 인도와 차도 =================

func _side_x() -> float:
	return -12.0 if randf() < 0.5 else MAP_W + 12.0


## 인도 → 문 → 매대
func _enter_path(stand: Vector2) -> Array:
	return [np(Vector2(DOOR_N.x + randf_range(-5, 5), SIDE_Y + randf_range(-3, 3))), np(DOOR_N)] + route(np(DOOR_N), stand)


## 매장 안 → 문 → 인도 → 화면 밖
func _exit_path(from: Vector2) -> Array:
	return route(from, DOOR_N) + [np(Vector2(DOOR_N.x + randf_range(-5, 5), SIDE_Y + randf_range(-4, 4))),
		np(Vector2(_side_x(), SIDE_Y + randf_range(-5, 5)))]


## 인도를 지나가기만 하는 행인
func _update_walkers(delta: float) -> void:
	walk_t -= delta
	if walk_t <= 0.0:
		walk_t = randf_range(1.0, 3.0) * (1.8 if hour() >= 19.0 else 1.0)
		if walkers.size() < 6:
			var from := _side_x()
			var to := MAP_W + 12.0 if from < 0.0 else -12.0
			var y := SIDE_Y + randf_range(-6, 6)
			var s := _new_actor_sprite(np(Vector2(from, y)))
			var wk: String = (KINDS + (KINDS_TEST if cat_test else [])).pick_random()
			# 인도는 옆으로만 걷는다: 같은 높이로 가로질러 간다
			var w := {"spr": s, "kind": wk, "look": _pick_look(wk), "path": [np(Vector2(to, y))],
				"frame": 0, "ft": 0.0, "dir": "side", "left": to < from, "speed": WALK_SPEED * randf_range(0.7, 1.0),
				"say_t": randf_range(0.8, 2.5) if randf() < 0.3 else -1.0}
			_set_pose(w)
			walkers.append(w)
	for w in walkers.duplicate():
		if float(w["say_t"]) > 0.0:
			w["say_t"] = float(w["say_t"]) - delta
			if float(w["say_t"]) <= 0.0:
				_say(w, T_WALK.pick_random())
		if _walk(w, delta):
			walkers.erase(w)
			(w["spr"] as Node).queue_free()


## 택배 트럭: 출발 시간이 된 택배를 싣고 와서 가게 앞에 서고, 기사를 내려보낸 뒤 떠난다
func _update_truck(delta: float) -> void:
	for i in range(deliveries.size() - 1, -1, -1):
		var d: Dictionary = deliveries[i]
		d["t"] = float(d["t"]) - delta
		if float(d["t"]) <= 0.0:
			deliveries.remove_at(i)
			ready_q.append(d)
	match truck_state:
		"idle":
			if not ready_q.is_empty():
				play("truck_in", 0.03, -2.0)
				truck_state = "in"
				truck_x = -60.0
				truck_q = ready_q.duplicate()
				ready_q.clear()
				truck_spr.visible = true
		"in":
			var v := clampf((TRUCK_STOP_X - truck_x) * 2.5, 20.0, 170.0)
			truck_x = move_toward(truck_x, TRUCK_STOP_X, v * delta)
			if absf(truck_x - TRUCK_STOP_X) < 0.3:
				truck_x = TRUCK_STOP_X
				truck_state = "park"
				truck_t = 0.35
				play("box", 0.05, -6.0)
		"park":
			if not ready_q.is_empty():
				truck_q.append_array(ready_q)
				ready_q.clear()
			truck_t -= delta
			if not truck_q.is_empty():
				if truck_t <= 0.0:
					var d: Dictionary = truck_q.pop_front()
					_spawn_courier(d["id"], int(d["n"]))
					truck_t = 0.6
			elif couriers.is_empty() and truck_t <= -0.5:
				play("truck_out", 0.05, -2.0)
				truck_state = "out"
				truck_speed = 10.0
		"out":
			truck_speed = minf(truck_speed + 220.0 * delta, 190.0)
			truck_x += truck_speed * delta
			if truck_x > MAP_W + 20.0:
				truck_state = "idle"
				truck_spr.visible = false
	var moving := truck_state == "in" or truck_state == "out"
	var bob := 1.0 if moving and int(anim_t * 12.0) % 2 == 0 else 0.0
	truck_spr.position = np(Vector2(truck_x, TRUCK_Y)) + Vector2(0, -bob)


# ================= 알바생 (자동 발주) =================

func _ensure_staff() -> void:
	if int(upg["staff"]) <= 0 or not staff.is_empty():
		return
	var s := _new_actor_sprite(np(STAFF_HOME_N))
	staff = {"spr": s, "kind": "staff", "frame": 0, "ft": 0.0, "dir": "front", "bubble": null, "bubble_t": 0.0}
	_set_pose(staff)


func _update_staff(delta: float) -> void:
	if staff.is_empty():
		return
	_tick_bubble(staff, delta)
	staff_t -= delta
	if staff_t > 0.0 or phase != "open":
		return
	staff_t = 0.5 if expert else 1.0
	var best := ""
	var best_ratio := 0.5 if expert else 0.3
	for it in ITEMS:
		var id: String = it["id"]
		if not unlocked[id] or not _available(it) or int(pending.get(id, 0)) > 0:
			continue
		var ratio := float(stock[id]) / max_stock()
		if ratio <= best_ratio and order_amount(id) > 0 and money >= order_amount(id) * int(it["cost"]):
			best = id
			best_ratio = ratio
	if best == "":
		return
	if order_item(best, false):
		_bubble(staff, "item_" + best, 1.6, true)
		play("pop", 0.1, -6.0)


# ================= 월드 (매장 그림) =================

func np(v: Vector2) -> Vector2:
	return Vector2(v.x * SC, scene_top + v.y * SC)


func _load_textures() -> void:
	var names := ["store", "fx_table", "fx_shelf_l", "fx_shelf_r", "fx_fridge", "fx_freezer", "fx_counter",
		"owner_0", "owner_1", "owner_man_0", "owner_man_1", "owner_woman_0", "owner_woman_1", "shadow", "lock", "coin", "icon", "bubble", "emo_heart", "emo_angry", "emo_dots",
		"emo_sweat", "box", "ev_sun", "ev_cloud", "ev_rain", "ev_snow", "spk_on", "spk_off", "reg_0", "reg_1", "reg_2",
		"reg_3", "scanner", "window_night", "truck", "store_mart", "fx_meat", "fx_crate", "mi_order", "mi_upgrade", "mi_stats", "mi_review", "mi_dice", "mi_arrow", "title_street", "title_cloud0", "title_cloud1", "mi_settings", "talk_tail", "mi_ad", "ad_flyer", "ad_radio", "ad_sns", "ad_tv"]
	for it in ITEMS:
		names.append("item_" + it["id"])
	for sid in ["drinks", "meat", "snacks", "meal", "daily", "veg", "fruit", "seafood", "deli", "bakery", "frozen", "dairy", "grocery"]:
		names.append("sign_" + sid)
	for n2 in ["store_big", "fx_fish", "fx_deli", "fx_bakery", "lot_closed", "fx_kiosk", "cart_side", "cart_front", "cart_back"]:
		names.append(n2)
	for i in 6:
		names.append("car_%d" % i)
	for k in ["meat", "fish", "deli", "bake"]:
		for fr in 2:
			names.append("clerk_%s_%d" % [k, fr])
	for sid in []:
		names.append("sign_" + sid)
	var looks: Array = ["staff", "courier"]
	for k in KINDS:
		looks.append(k)
		for i in LOOK_VARIANTS:
			looks.append("%s%d" % [k, i + 1])
	for k in looks:
		for d in ["front", "back", "side"]:
			for f in 2:
				names.append("cust_%s_%s_%d" % [k, d, f])
	for n in names:
		tex[n] = load("res://art/%s.png" % n)
	if not "classic" in OS.get_cmdline_user_args():
		_test_cat_textures(looks)


## 시험용: 고양이 37x37 그림을 바깥 폴더에서 읽어 손님 그림 자리에 끼운다 (걷기 = 1칸 들썩임)
func _test_cat_textures(looks: Array) -> void:
	var dir := "res://art_hd/cat/"
	var sets := {
		"cat": {"front": "m_cat_front.png", "side": "m_cat_side.png", "back": "m_cat_back.png"},
		"dog": {"front": "m_dog_front.png", "side": "m_dog_side.png", "back": "m_dog_back.png"},
		"chick": {"front": "m_chick_front.png", "side": "m_chick_side.png", "back": "m_chick_back.png"},
		"bear": {"front": "m_bear_front.png", "side": "m_bear_side.png", "back": "m_bear_back.png"},
		"raccoon": {"front": "m_raccoon_front.png", "side": "m_raccoon_side.png", "back": "m_raccoon_back.png"},
		"wdog": {"front": "m_wdog_front.png", "side": "m_wdog_side.png", "back": "m_wdog_back.png"},
		"gcat": {"front": "m_gcat_front.png", "side": "m_gcat_side.png", "back": "m_gcat_back.png"},
		"turtle": {"front": "m_turtle_front.png", "side": "m_turtle_side.png", "back": "m_turtle_back.png"},
		"penguin": {"front": "m_penguin_front.png", "side": "m_penguin_side.png", "back": "m_penguin_back.png"},
		"hamster": {"front": "m_hamster_front.png", "side": "m_hamster_side.png", "back": "m_hamster_back.png"},
		"rabbit": {"front": "m_rabbit_front.png", "side": "m_rabbit_side.png", "back": "m_rabbit_back.png"}}
	looks = looks.duplicate()
	for k in KINDS_TEST:
		looks.append(k)
		for i in LOOK_VARIANTS:
			looks.append("%s%d" % [k, i + 1])
	var made := {}
	for sn in sets:
		for d in sets[sn]:
			var src := _animal_image(dir + String(sets[sn][d]))
			var walk := "res://art_hd/anim/%s_%s_w0.png" % [sn, d]     # 걷기 그림이 있으면 그걸로 (들썩임 없이)
			for f in 2:
				var fr := src
				var lift := f
				if ResourceLoader.exists(walk):
					fr = _animal_image(walk.replace("_w0", "_w%d" % f))
					lift = 0
				var img := Image.create(30, 36, false, Image.FORMAT_RGBA8)   # 원본 크기 그대로, 발끝 맞춤 (귀 긴 토끼 35칸까지)
				img.blit_rect(fr, Rect2i(Vector2i.ZERO, fr.get_size()), Vector2i((30 - fr.get_width()) / 2, 36 - fr.get_height() - lift))
				made["%s_%s_%d" % [sn, d, f]] = ImageTexture.create_from_image(img)
	for k in looks:
		var n: int = String(k).hash()     # 종류·변형마다 고양이 아니면 강아지
		var sn := "cat" if n % 2 == 0 else "dog"
		if String(k).begins_with("kid"):   # 아이 손님 = 병아리
			sn = "chick"
		elif String(k).begins_with("worker"):   # 직장인 손님 = 곰
			sn = "bear"
		elif String(k).begins_with("courier"):   # 택배기사 = 너구리
			sn = "raccoon"
		elif String(k).begins_with("student"):   # 학생 손님 = 흰 강아지
			sn = "wdog"
		elif String(k).begins_with("girl"):   # 여성 손님 = 회색 고양이
			sn = "gcat"
		elif String(k).begins_with("grandpa"):   # 할아버지 = 거북이
			sn = "turtle"
		elif String(k).begins_with("office"):   # 회사원 = 펭귄
			sn = "penguin"
		elif String(k).begins_with("staff"):   # 알바생 = 햄스터
			sn = "hamster"
		elif String(k).begins_with("aunt"):   # 아주머니 = 토끼
			sn = "rabbit"
		for d in ["front", "side", "back"]:
			for f in 2:
				tex["cust_%s_%s_%d" % [k, d, f]] = made["%s_%s_%d" % [sn, d, f]]
	cat_test = true
	# 사장님(할머니·남자·여자 모두) = 빨간 앞치마 흰 고양이: 쉴 때 = 원본, 인사할 때 = 걷기 그림
	var cd := "res://art_hd/"
	var ot := [ImageTexture.create_from_image(_animal_image(cd + "cat/m_wcat_front.png")), ImageTexture.create_from_image(_animal_image(cd + "anim/wcat_front_w0.png"))]
	for f in 2:
		tex["owner_%d" % f] = ot[f]
		for lk in ["man", "woman"]:
			tex["owner_%s_%d" % [lk, f]] = ot[f]
	owner_off = Vector2(-13, -37)    # 계산대 위로 몸이 조금 보이게
	# 새 상품 아이콘 32칸 (구멍가게 8개)
	for id in ["candy", "pen", "eraser", "note", "snack", "drink", "icecream", "ramen", "energybar", "can", "cupramen", "riceball", "bottle", "battery", "sandwich", "shampoo", "frozen", "lunchbox", "umbrella", "household"]:   # + 편의점 상품
		tex["item_" + id] = ImageTexture.create_from_image(_animal_image("res://art_hd/items32/%s.png" % id))
	tex["item_cvsnack"] = tex["item_snack"]   # 편의점 과자도 구멍가게 과자 그림 그대로
	# 냉장고·냉동고·계산기: 기존 그림을 2배로 늘리고 테두리만 1칸으로 얇게 (제미나이 그림은 fx/fx_fridge.png 등에 보관)
	for fxn in ["crate", "meat", "fish", "deli", "bakery"]:   # 마트 진열대도 기존 그림 테두리만 얇게
		tex["hd_fx_" + fxn] = ImageTexture.create_from_image(_animal_image("res://art_hd/fx/thin_%s.png" % fxn))
	tex["hd_cv_freezer"] = ImageTexture.create_from_image(_animal_image("res://art_hd/fx/thin_cv_freezer.png"))   # 편의점 세로 냉동고, 테두리 얇게
	tex["hd_fx_fridge"] = ImageTexture.create_from_image(_animal_image("res://art_hd/fx/thin_fridge.png"))
	tex["hd_fx_freezer"] = ImageTexture.create_from_image(_animal_image("res://art_hd/fx/thin_freezer.png"))
	for lv in 4:
		tex["reg_%d" % lv] = ImageTexture.create_from_image(_animal_image("res://art_hd/fx/thin_reg_%d.png" % lv))
	reg_hd = true
	# 계산기도 기존 그림이 더 어울려서 새 그림을 쓰지 않음 (fx/reg_new.png 보관)
	# 화분: 가게 배경에 그려진 기존 화분은 바닥 무늬로 덮고, 새 화분(1배)은 계산대 위에 올림
	var st_img: Image = tex["store"].get_image()
	st_img.convert(Image.FORMAT_RGBA8)
	st_img.blit_rect(st_img.duplicate(), Rect2i(126, 163, 16, 26), Vector2i(158, 163))
	tex["store"] = ImageTexture.create_from_image(st_img)
	tex["hd_plant"] = ImageTexture.create_from_image(_animal_image("res://art_hd/fx/plant_raw.png"))   # 1배 (18x28)
	tex["hd_fx_counter"] = ImageTexture.create_from_image(_animal_image("res://art_hd/fx/fx_counter.png"))
	for side in ["l", "r"]:     # 벽에 붙은 선반판 한 장 (왼벽·오른벽)
		tex["hd_fx_shelf_" + side] = ImageTexture.create_from_image(_animal_image("res://art_hd/fx/fx_shelf_%s.png" % side))
	tex["hd_fx_table"] = ImageTexture.create_from_image(_animal_image("res://art_hd/fx/fx_table.png"))
	tex["truck"] = ImageTexture.create_from_image(_animal_image("res://art_hd/items32/truck.png"))


func _load_sounds() -> void:
	for n in ["bell", "coin", "register", "box", "click", "unlock", "fail", "jingle", "pop", "truck_in", "truck_out"]:
		sfx[n] = load("res://audio/%s.wav" % n)
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		sfx_players.append(p)
	bgm_player = AudioStreamPlayer.new()
	var s: AudioStreamWAV = load("res://audio/bgm.wav")
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = int(s.get_length() * s.mix_rate)
	bgm_player.stream = s
	bgm_player.volume_db = -14.0
	add_child(bgm_player)
	title_bgm = AudioStreamPlayer.new()
	var ts: AudioStreamWAV = load("res://audio/bgm_title.wav")
	ts.loop_mode = AudioStreamWAV.LOOP_FORWARD
	ts.loop_begin = 0
	ts.loop_end = int(ts.get_length() * ts.mix_rate)
	title_bgm.stream = ts
	title_bgm.volume_db = -12.0
	add_child(title_bgm)


func play(n: String, pitch_var := 0.0, vol := 0.0) -> void:
	if sfx_vol <= 0.01:
		return
	for p in sfx_players:
		var pl: AudioStreamPlayer = p
		if not pl.playing:
			pl.stream = sfx[n]
			pl.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
			pl.volume_db = -5.0 + vol + linear_to_db(sfx_vol)
			pl.play()
			return


## 오프닝 화면이면 오프닝 음악, 게임 중이면 게임 음악
func _play_bgm() -> void:
	bgm_player.volume_db = -14.0 + linear_to_db(maxf(music_vol, 0.01))
	if not title_bgm.has_meta("fading"):
		title_bgm.volume_db = -12.0 + linear_to_db(maxf(music_vol, 0.01))
	if music_vol <= 0.01:
		bgm_player.stop()
		title_bgm.stop()
		return
	if title_box != null:
		bgm_player.stop()
		if not title_bgm.playing:
			title_bgm.play()
	else:
		if title_bgm.playing:      # 오프닝 음악은 살짝 줄이며 끝낸다
			title_bgm.set_meta("fading", true)
			var tw := create_tween()
			tw.tween_property(title_bgm, "volume_db", -40.0, 0.4)
			tw.tween_callback(title_bgm.stop)
			tw.tween_callback(func(): title_bgm.remove_meta("fading"))
		if not bgm_player.playing:
			bgm_player.play()


func _spr(tname: String, pos: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex[tname]
	s.centered = false
	s.scale = Vector2(SC, SC)
	s.position = pos
	return s


func _label(text: String, size: int, col: Color, outline_px := 3) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if outline_px > 0:
		l.add_theme_color_override("font_shadow_color", Color("#2a1f2d"))
		l.add_theme_constant_override("shadow_offset_x", 1)
		l.add_theme_constant_override("shadow_offset_y", 1)
		l.add_theme_constant_override("shadow_outline_size", 0)
	return l


func _light_texture() -> GradientTexture2D:
	var gt := GradientTexture2D.new()
	gt.width = 128
	gt.height = 128
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	gt.gradient = g
	return gt


func _build_world() -> void:
	world_mod = CanvasModulate.new()
	add_child(world_mod)
	store_sprite = _spr("store", Vector2(0, scene_top))
	store_sprite.z_index = -2     # 가구 그림자(z -1)가 바닥 위·손님 아래에 오게
	add_child(store_sprite)
	var tube_xs: Array = [40, 100, 160, 220, 260] if stage == 2 else [38, 90, 142]
	if stage >= 3:
		tube_xs = [40, 100, 160, 220, 280, 340, 380]
	for x in tube_xs:
		var housing := ColorRect.new()
		housing.color = Color("#557088")
		housing.position = np(Vector2(x - 11, 13))
		housing.size = Vector2(44, 8)
		add_child(housing)
		var tube := ColorRect.new()
		tube.color = Color("#e4faff")
		tube.position = Vector2(3, 2)
		tube.size = Vector2(38, 4)
		tube.material = CanvasItemMaterial.new()
		(tube.material as CanvasItemMaterial).light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		housing.add_child(tube)
		night_tubes.append(housing)
	win_night = _spr("window_night", np(Vector2(68, 6)))
	win_night.modulate.a = 0.0
	add_child(win_night)

	# 가게 앞 바깥 날씨: 바닥(웅덩이·눈·발자국)은 사람들 아래, 빗줄기·눈송이는 사람들 위
	outdoor = Node2D.new()
	outdoor.set_script(load("res://outdoor_fx.gd"))
	outdoor.position = Vector2(0, scene_top)
	outdoor.scale = Vector2(SC, SC)
	var out_top := 458.0 if stage >= 3 else 338.0 if stage >= 2 else (206.0 + CV_EXTRA if promoted else 206.0)
	outdoor.setup(MAP_W, out_top, MAP_H, [Rect2(DOOR_N.x - 16, out_top - 2, 32, 12)], 7 + stage)
	add_child(outdoor)

	weather_fx = CPUParticles2D.new()
	weather_fx.position = np(Vector2(83, 6))
	weather_fx.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	weather_fx.emission_rect_extents = Vector2(30, 1)
	weather_fx.amount = 16
	weather_fx.lifetime = 0.2
	weather_fx.direction = Vector2(0.25, 1)
	weather_fx.spread = 4
	weather_fx.gravity = Vector2.ZERO
	weather_fx.initial_velocity_min = 90
	weather_fx.initial_velocity_max = 110
	weather_fx.scale_amount_min = 2
	weather_fx.scale_amount_max = 2
	weather_fx.emitting = false
	add_child(weather_fx)

	ysort = Node2D.new()
	ysort.y_sort_enabled = true
	add_child(ysort)
	var sky := Node2D.new()
	sky.position = outdoor.position
	sky.scale = outdoor.scale
	sky.draw.connect(func(): outdoor.draw_sky(sky))
	add_child(sky)
	outdoor.sky = sky
	top_layer = Node2D.new()
	truck_spr = _spr("truck", np(Vector2(-70, TRUCK_Y)))
	if cat_test:
		truck_spr.scale = Vector2.ONE * (SC * 56.0 / float(truck_spr.texture.get_width()))   # 새 트럭(112칸)은 1배
	truck_spr.offset = Vector2(0, -34)
	truck_spr.visible = false
	ysort.add_child(truck_spr)

	# 계산대 + 할머니
	owner_spr = _spr("owner_0", np(OWNER_N))
	owner_spr.texture = _owner_tex(0)
	owner_spr.offset = owner_off
	if cat_test:
		owner_spr.scale = Vector2.ONE
	ysort.add_child(owner_spr)
	var counter := _spr("fx_counter", np(COUNTER_N))
	counter_sprite = counter
	counter.offset = Vector2(0, -26)
	_add_furniture_shadow(counter, Vector2(44, 26))
	if tex.has("hd_fx_counter"):   # 시험: 새 계산대 그림을 1배로
		counter.self_modulate.a = 0.0
		var cart := Sprite2D.new()
		cart.name = "HdArt"
		cart.texture = tex["hd_fx_counter"]
		cart.centered = false
		cart.scale = Vector2.ONE / SC
		cart.position = Vector2(0, -26)
		counter.add_child(cart)
	ysort.add_child(counter)
	if tex.has("hd_plant"):   # 시험: 계산대 왼쪽 끝 화분
		var plant := Sprite2D.new()
		plant.name = "HdPlant"
		plant.texture = tex["hd_plant"]
		plant.centered = false
		plant.scale = Vector2.ONE / SC
		plant.position = Vector2(1, -16 - 14)
		counter.add_child(plant)
	reg_spr = Sprite2D.new()
	reg_spr.centered = false
	reg_spr.position = Vector2(24, -32)
	if reg_hd:
		reg_spr.scale = Vector2.ONE / SC
	counter.add_child(reg_spr)
	scanner_spr = Sprite2D.new()
	scanner_spr.texture = tex["scanner"]
	scanner_spr.centered = false
	scanner_spr.position = Vector2(15, -28)
	counter.add_child(scanner_spr)

	# 상품별 매대
	for id in FIXTURES:
		var f: Dictionary = FIXTURES[id]
		var at: Vector2 = f["at"]
		var size: Vector2 = f["size"]
		var sp := _spr(f["tex"], np(at))
		sp.offset = Vector2(0, -size.y)
		if tex.has("hd_" + String(f["tex"])):   # 시험: 두 배 촘촘한 새 진열대 그림을 1배로
			sp.self_modulate.a = 0.0
			var art := Sprite2D.new()
			art.name = "HdArt"
			art.texture = tex["hd_" + String(f["tex"])]
			art.centered = false
			art.scale = Vector2.ONE / SC
			var hs := art.texture.get_size() / SC
			art.position = Vector2(roundf((size.x - hs.x) / 2.0), -hs.y)   # 가운데·바닥 맞춤
			sp.add_child(art)
		_add_furniture_shadow(sp, size)
		if sp.has_node("HdArt"):   # 그림자 위에 새 그림이 오게
			sp.move_child(sp.get_node("HdArt"), -1)
		ysort.add_child(sp)
		fx_sprites[id] = sp
		var holder := Node2D.new()
		holder.name = "items"
		var clip := Control.new()
		clip.name = "ProductClip"
		clip.clip_contents = true
		clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sp.add_child(clip)
		clip.add_child(holder)
		var icons: Array = []
		for p in _item_slots(f["tex"]):
			var ic := Sprite2D.new()
			ic.texture = tex["item_" + id]
			ic.centered = false
			ic.scale = _item_scale(ic.texture)
			ic.position = p
			# 약한 포장색 차이와 빈 진열 칸으로 반복 패턴을 줄인다.
			ic.modulate = [Color.WHITE, Color(1.0, 0.94, 0.9), Color(0.9, 0.96, 1.0)][icons.size() % 3]
			holder.add_child(ic)
			icons.append(ic)
		fx_icons[id] = icons
		var center := _fx_center(id)
		var lk := _spr("lock", center - Vector2(16, 22))
		top_layer.add_child(lk)
		fx_locks[id] = lk
		var pl := _label("", 16, Color("#ffe27a"))
		pl.size = Vector2(90, 14)
		pl.position = center + Vector2(-45, 10)
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		top_layer.add_child(pl)
		fx_price[id] = pl
		var sl := _label("", 16, Color.WHITE)
		sl.size = Vector2(28, 12)
		sl.position = np(at + Vector2(size.x, 0)) + Vector2(-26, -14)
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		top_layer.add_child(sl)
		fx_labels[id] = sl

	add_child(top_layer)
	talk_layer = CanvasLayer.new()
	add_child(talk_layer)
	var lt := _light_texture()
	var lamp_ps: Array = [Vector2(40, 70), Vector2(140, 80), Vector2(90, 150), Vector2(50, 180), Vector2(140, 180)]
	if stage >= 2:
		lamp_ps = []
		var lys: Array = [70, 160, 250, 310] if stage == 2 else [70, 160, 250, 340, 420]
		var lxs: Array = [50, 150, 250] if stage == 2 else [50, 150, 250, 350]
		for ly in lys:
			for lx in lxs:
				lamp_ps.append(Vector2(lx, ly))
	for p in lamp_ps:
		var l := PointLight2D.new()
		l.texture = lt
		l.position = np(p)
		l.texture_scale = 1.7
		l.color = Color(0.78, 0.91, 1.0)
		l.energy = 0.0
		add_child(l)
		lamps.append(l)

	fx_layer = Node2D.new()
	add_child(fx_layer)
	_apply_visual_upgrades()
	_ensure_staff()
	_refresh_clerks()
	_build_parking()
	_build_lanes()
	_build_corner_signs()

	# 카메라: 중형마트처럼 매장이 화면보다 크면 끌어서 둘러본다. 처음엔 문과 계산대 쪽을 보여 준다.
	cam = Camera2D.new()
	cam.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	cam.enabled = stage >= 2 or (stage == 1 and promoted)   # 편의점도 세로로 길어져 위아래로 끌어 본다
	if autotest and "half" in OS.get_cmdline_user_args():   # 시험: 그림 1칸 = 화면 1칸으로 보면 어떤지
		cam.enabled = true
		cam.zoom = Vector2(0.5, 0.5)
	add_child(cam)
	if cam.enabled:
		cam.make_current()
		if stage == 1:
			_cam_to(Vector2.ZERO)     # 편의점: 계산대가 있는 위쪽부터
		else:
			_cam_to(Vector2(COUNTER_N.x * SC + 110.0 - W, scene_top + COUNTER_N.y * SC - get_viewport_rect().size.y * 0.45))   # 문과 계산대가 함께 보이게


## 화면에 보이는 영역의 왼쪽 위를 옮긴다 (매장 밖으로는 못 나감)
func _cam_to(p: Vector2) -> void:
	if cam == null:
		return
	var view := get_viewport_rect().size / cam.zoom
	var max_x := maxf(0.0, MAP_W * SC - view.x)
	var max_y := maxf(0.0, scene_top + MAP_H * SC + BAR_H - view.y)
	cam.position = Vector2(clampf(p.x, 0.0, max_x), clampf(p.y, 0.0, max_y))
	if MAP_W * SC < view.x:     # 매장이 화면보다 좁으면 가운데에
		cam.position.x = (MAP_W * SC - view.x) * 0.5
	if scene_top + MAP_H * SC + BAR_H < view.y:
		cam.position.y = (scene_top + MAP_H * SC + BAR_H - view.y) * 0.5


## 매장 좌표 → 화면 좌표 (카메라가 움직여도 말풍선·동전이 제자리에 뜨게)
func _to_screen(p: Vector2) -> Vector2:
	if not is_inside_tree():
		return p      # 장면을 새로 불러오는 중 (중형마트 승급)
	return get_viewport().get_canvas_transform() * p


## 중형마트 코너 간판 (픽셀아트 판 + 대표 상품 그림 + 이름). 닫힌 코너는 자물쇠와 여는 값이 나온다.
func _build_corner_signs() -> void:
	if stage < 2:
		return
	for cn in CORNERS:
		var id: String = cn["id"]
		if not _available(_item(cn["items"][0])):
			continue
		var at: Vector2 = cn["bsign"] if stage >= 3 else cn["sign"]
		var t: Texture2D = tex["sign_" + id]
		var hang := t.get_height() > 20          # 천장에 매단 간판은 사슬만큼 더 길다
		var top := 8.0 if hang else 0.0
		var board := _spr("sign_" + id, np(at) - Vector2(t.get_width() / 2.0, top + 8.0) * SC)
		board.z_index = 5
		var icon := Sprite2D.new()
		icon.centered = false
		icon.position = Vector2(3, top + 2)
		board.add_child(icon)
		var name := _label(String(cn["name"]).replace(" 코너", ""), 16, Color.WHITE, 3)
		name.scale = Vector2(0.5, 0.5)            # 간판이 2배로 커지므로 글자는 반으로 줄여 화면 기준 16px (이 픽셀 글꼴은 16px에서만 획이 또렷하다)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name.size = Vector2((t.get_width() - 20) * 2, 0)
		# 판에서 아래 그늘 2칸을 뺀 13칸의 세로 가운데에 글자 상자를 놓는다
		name.position = Vector2(18, top + 10.5 - name.get_combined_minimum_size().y * 0.25)   # 이 글꼴은 글자가 상자 위쪽에 붙어 그려져서 3.5칸 더 내림
		board.add_child(name)
		var price := _label("", 16, Color("#ffe066"), 3)
		price.position = Vector2(2, top + 17)
		price.scale = Vector2(0.5, 0.5)
		board.add_child(price)
		top_layer.add_child(board)
		corner_signs[id] = {"board": board, "icon": icon, "price": price, "w": t.get_width()}
	_refresh_corner_signs()


## 간판 그림 창(12x12)에 들어갈 작은 그림. 16칸 그림을 줄여 한 번만 만들어 둔다.
## 매장 안 상품 아이콘은 그림 크기와 상관없이 매장 8칸 크기로 (16칸 → 0.5, 32칸 → 0.25)
func _item_scale(t: Texture2D) -> Vector2:
	return Vector2.ONE * (8.0 / float(t.get_width()))


func _small_icon(n: String) -> Texture2D:
	var key := "s12_" + n
	if not tex.has(key):
		var img: Image = (tex[n] as Texture2D).get_image()
		img.convert(Image.FORMAT_RGBA8)
		img.resize(12, 12, Image.INTERPOLATE_NEAREST)
		tex[key] = ImageTexture.create_from_image(img)
	return tex[key]


func _refresh_corner_signs() -> void:
	for cn in CORNERS:
		if not corner_signs.has(cn["id"]):
			continue
		var sg: Dictionary = corner_signs[cn["id"]]
		var open := _corner_open(cn["items"][0])
		(sg["icon"] as Sprite2D).texture = _small_icon("item_" + cn["items"][0] if open else "lock")
		var price: Label = sg["price"]
		price.visible = not open
		price.text = "%s원" % fmt(cn["cost"])
		price.size = Vector2.ZERO
		price.position.x = (float(sg["w"]) - price.get_combined_minimum_size().x * 0.5) / 2.0
		(sg["board"] as Sprite2D).modulate = Color.WHITE if open else Color(0.78, 0.78, 0.82)


## 매대 종류별 작은 상품(8x8) 자리. 좌표는 매대 그림의 왼쪽 아래 기준.
func _item_slots(tname: String) -> Array:
	var out: Array = []
	match tname:
		"fx_table":
			if tex.has("hd_fx_table"):   # 새 매대: 안쪽 칸(가로 5~27, 세로 -13~-6)에 앞뒤 두 줄
				for y in [-17, -14]:
					for x in [4, 8, 12, 16, 20]:     # 맨 왼쪽·오른쪽 상품이 안쪽 칸 양 끝에 닿게
						out.append(Vector2(x, y))
				return out
			for y in [-19, -15]:
				for x in [1, 6, 11, 16, 21]:
					out.append(Vector2(x, y))
		"fx_shelf_l", "fx_shelf_r":
			if tex.has("hd_" + tname):   # 새 선반: 벽에 붙은 판 한 장, 판을 따라 한 줄
				var x0 := 1.5 if tname == "fx_shelf_l" else 5.5
				for top in [-33, -27, -21, -15, -9]:   # 5줄 × 2개 = 10개 (안쪽 줄은 1픽셀 위로 겹치게)
					out.append(Vector2(x0, top - 1))
					out.append(Vector2(x0 + 4, top))
				return out
			var xs := [2, 5] if tname == "fx_shelf_l" else [5, 8]
			for top in [-32, -22, -12]:
				for row in 2:
					for x in xs:
						out.append(Vector2(x + row, top + row * 2))
		"fx_fridge":
			if tex.has("gem_fx_fridge"):   # 새 냉장고: 유리문 안 3단, 단마다 2개
				for top in [-25, -19, -13]:
					for x in [6, 10]:
						out.append(Vector2(x, top))
				return out
			for top in [-28, -20, -12]:
				for x in [3, 8, 13]:
					out.append(Vector2(x, top))
		"fx_meat", "fx_fish", "fx_deli", "fx_bakery":
			for y in [-17, -13]:
				for x in [2, 7, 12, 17, 22]:
					out.append(Vector2(x, y))
		"fx_crate":
			for y in [-17, -14]:
				for x in [2, 5, 12, 15, 22, 25]:
					out.append(Vector2(x, y))
		"fx_freezer":
			for y in [-19, -15]:
				for x in [3, 8, 13, 17]:
					out.append(Vector2(x, y))
	return out


func _fx_rect(id: String) -> Rect2:
	var f: Dictionary = FIXTURES[id]
	var at: Vector2 = f["at"]
	var size: Vector2 = f["size"]
	return Rect2(np(at - Vector2(0, size.y)), size * SC)


func _fx_center(id: String) -> Vector2:
	return _fx_rect(id).get_center()


func _fx_top(id: String) -> Vector2:
	var r := _fx_rect(id)
	return Vector2(r.get_center().x, r.position.y)


func _apply_visual_upgrades() -> void:
	var lv: int = upg["checkout"]
	reg_spr.texture = tex["reg_%d" % mini(lv, 3)]
	scanner_spr.visible = lv >= 3


func _add_furniture_shadow(sprite: Sprite2D, size: Vector2) -> void:
	var shadow := Polygon2D.new()
	shadow.name = "FurnitureShadow"
	shadow.polygon = PackedVector2Array([Vector2(2, -size.y + 4), Vector2(size.x + 3, -size.y + 4), Vector2(size.x + 3, 3), Vector2(2, 3)])
	shadow.color = Color(0.15, 0.12, 0.18, 0.20)
	# 손님·물건(Y 정렬) 전부보다 아래, 가게 바닥보다는 위에 그린다 (가게 바닥 z = -2)
	shadow.z_index = -1
	sprite.add_child(shadow)


func _convenience_texture(key: String) -> Texture2D:
	var cache_key := "cv_" + key
	if tex.has(cache_key):
		return tex[cache_key]
	var img: Image = tex[key].get_image()
	img.convert(Image.FORMAT_RGBA8)
	if key == "fx_freezer":
		# 벽면 매대와 폭을 맞춘 세로형 유리 냉동고.
		img = Image.create(18, 34, false, Image.FORMAT_RGBA8)
		img.fill(Color("#2a1f2d"))
		img.fill_rect(Rect2i(1, 1, 16, 32), Color("#e8eef7"))
		img.fill_rect(Rect2i(2, 3, 13, 25), Color("#8ecbff"))
		img.fill_rect(Rect2i(3, 4, 2, 23), Color("#bfe6ff"))
		for y in [10, 18, 26]:
			img.fill_rect(Rect2i(2, y, 13, 1), Color("#c9d6e8"))
		img.fill_rect(Rect2i(15, 12, 1, 9), Color("#6c6775"))
		img.fill_rect(Rect2i(2, 29, 14, 3), Color("#3d6fd9"))
		tex[cache_key] = ImageTexture.create_from_image(img)
		return tex[cache_key]
	# 원본의 1픽셀 윤곽선, 크기와 투명 영역을 보존한다.
	var metal := {"#d39a63": "#e8eef7", "#f0c08a": "#fff8ec", "#c58a55": "#c9d6e8", "#9a5f34": "#a8b6cc", "#7a4426": "#6c6775", "#a86a3c": "#c9d6e8", "#c98d5a": "#e8eef7"}
	if key == "store":
		# 세로로 CV_EXTRA 만큼 늘린다: 앞벽 아래(인도·차도)는 그대로 아래로 옮긴다.
		var e := int(CV_EXTRA)
		var tall := Image.create(img.get_width(), img.get_height() + e, false, Image.FORMAT_RGBA8)
		tall.blit_rect(img, Rect2i(0, 0, img.get_width(), 198), Vector2i(0, 0))
		tall.blit_rect(img, Rect2i(0, 198, img.get_width(), img.get_height() - 198), Vector2i(0, 198 + e))
		img = tall
		# 타일과 벽만 교체하고 인도, 차도와 출입구 좌표는 유지한다.
		for y in range(22, 198 + e):
			for x in range(4, 176):
				var tile := (int((x - 4) / 12) + int((y - 22) / 12)) % 2
				var color := Color("#eee9dc" if tile == 0 else "#e8e3d6")
				if (x - 4) % 12 == 11 or (y - 22) % 12 == 11:
					color = Color("#dbd5c7")
				img.set_pixel(x, y, color)
		img.fill_rect(Rect2i(4, 0, 172, 22), Color("#fff8ec"))
		img.fill_rect(Rect2i(4, 0, 172, 3), Color("#2f7a3a"))
		img.fill_rect(Rect2i(4, 18, 172, 4), Color("#4fae4f"))
		img.fill_rect(Rect2i(4, 20, 172, 1), Color("#ffd447"))
		# 기존 낮/밤 창문과 날씨 효과가 같은 위치에 겹쳐진다.
		img.fill_rect(Rect2i(66, 4, 34, 14), Color("#6c6775"))
		img.fill_rect(Rect2i(68, 6, 30, 10), Color("#8ecbff"))
		img.fill_rect(Rect2i(68, 6, 30, 2), Color("#fff8ec"))
		img.fill_rect(Rect2i(82, 6, 2, 10), Color("#6c6775"))
		# 형광등, 할인 포스터.
		for x in [12, 130]:
			img.fill_rect(Rect2i(x, 7, 32, 5), Color("#a8a3b0"))
			img.fill_rect(Rect2i(x + 1, 8, 30, 2), Color("#fff8ec"))
		img.fill_rect(Rect2i(105, 5, 12, 12), Color("#e0453a"))
		img.fill_rect(Rect2i(107, 7, 8, 3), Color("#ffd447"))
		img.fill_rect(Rect2i(107, 12, 6, 1), Color("#fff8ec"))
		# 냉장고 뒤의 창문·포스터·띠 장식을 지워 쇼케이스만 보이게 한다.
		img.fill_rect(Rect2i(4, 3, 114, 19), Color("#e8eef7"))
		for x in [0, 176]:
			img.fill_rect(Rect2i(x, 0, 4, 206 + e), Color("#6c6775"))
		for x in [0, 106]:
			var width := 74 if x == 0 else 74
			img.fill_rect(Rect2i(x, 198 + e, width, 8), Color("#2f7a3a"))
			img.fill_rect(Rect2i(x + 4, 200 + e, width - 8, 4), Color("#8ecbff"))
			img.fill_rect(Rect2i(x + 6, 200 + e, 12, 1), Color("#fff8ec"))
		img.fill_rect(Rect2i(78, 186 + e, 24, 10), Color("#2f7a3a"))
		img.fill_rect(Rect2i(80, 188 + e, 20, 1), Color("#4fae4f"))
		img.fill_rect(Rect2i(70, 206 + e, 40, 6), Color("#2f7a3a"))
		img.fill_rect(Rect2i(70, 207 + e, 40, 2), Color("#fff8ec"))
		img.fill_rect(Rect2i(70, 210 + e, 40, 1), Color("#ffd447"))
	else:
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				var hex := "#" + c.to_html(false)
				if c.a > 0.0 and metal.has(hex):
					img.set_pixel(x, y, Color(metal[hex]))
		if key == "fx_counter":
			img.fill_rect(Rect2i(1, 14, 42, 3), Color("#4fae4f"))
			img.fill_rect(Rect2i(1, 17, 42, 1), Color("#ffd447"))
		elif key == "fx_table":
			# 철제 등판, 두 단의 돌출 선반, 가격표 레일, 양끝 기둥.
			img.fill(Color("#2a1f2d"))
			img.fill_rect(Rect2i(2, 1, 27, 17), Color("#85818b"))
			img.fill_rect(Rect2i(29, 1, 2, 18), Color("#4a4652"))
			for x in range(4, 29, 4):
				for y in [3, 6, 12, 15]:
					img.set_pixel(x, y, Color("#4a4652"))
			for y in [8, 17]:
				img.fill_rect(Rect2i(1, y - 2, 28, 2), Color("#c9c4cf"))
				img.fill_rect(Rect2i(1, y, 30, 2), Color("#e8eef7"))
				for x in [5, 14, 23]:
					img.fill_rect(Rect2i(x, y, 3, 1), Color("#ffd447"))
			img.fill_rect(Rect2i(0, 0, 2, 19), Color("#a8a3b0"))
			img.fill_rect(Rect2i(30, 0, 2, 19), Color("#a8a3b0"))
	tex[cache_key] = ImageTexture.create_from_image(img)
	return tex[cache_key]


func _configure_layout() -> void:
	# 마트 상품 매대: 중형마트 전에는 숨겨 두지만 노드는 미리 만들어 둔다
	for id in MART_LAYOUT:
		if not FIXTURES.has(id):
			var m: Array = MART_LAYOUT[id]
			FIXTURES[id] = {"tex": m[0], "at": m[1], "size": m[2], "stand": m[3]}
	for id in BIG_LAYOUT:
		if not FIXTURES.has(id):
			var b: Array = BIG_LAYOUT[id]
			FIXTURES[id] = {"tex": b[0], "at": b[1], "size": b[2], "stand": b[3]}
	if stage >= 3:
		_configure_big()
		return
	if stage >= 2:
		_configure_mart()
		return
	if not promoted:
		return
	# 편의점은 구멍가게보다 세로로 CV_EXTRA 만큼 길다: 문·인도·차도·트럭이 그만큼 아래로
	MAP_H = 276.0 + CV_EXTRA
	DOOR_N = Vector2(90, 201 + CV_EXTRA)
	SIDE_Y = 219.0 + CV_EXTRA
	TRUCK_Y = 268.0 + CV_EXTRA
	STAFF_HOME_N = Vector2(34, 192 + CV_EXTRA)
	# 뒷벽 냉장고 한 줄, 가운데 철제 매대 두 줄, 좌우 벽면 선반 3칸씩.
	# (계산대 줄은 y=76 에 왼쪽으로 늘어서므로 가운데 섬은 그 아래에 둔다)
	var layout := {
		# 뒷벽 냉장고 4칸
		"bottle": [Vector2(6, 36), Vector2(18, 52)],
		"riceball": [Vector2(34, 36), Vector2(46, 52)],
		"sandwich": [Vector2(62, 36), Vector2(74, 52)],
		"lunchbox": [Vector2(90, 36), Vector2(102, 52)],
		# 가운데: 철제 매대 두 줄 (줄마다 2개, 손님은 매대 위쪽에 서서 고른다)
		"cupramen": [Vector2(46, 124), Vector2(62, 92)],
		"can": [Vector2(102, 124), Vector2(118, 92)],
		"cvsnack": [Vector2(46, 180), Vector2(62, 148)],
		"cvnote": [Vector2(102, 180), Vector2(118, 148)],
		# 왼쪽 벽: 선반 2칸 + 냉동고
		"energybar": [Vector2(4, 116), Vector2(36, 98)],
		"battery": [Vector2(4, 160), Vector2(36, 142)],
		"frozen": [Vector2(4, 204), Vector2(36, 186)],
		# 오른쪽 벽 선반 3칸 (계산대 아래부터)
		"cvpen": [Vector2(158, 124), Vector2(144, 106)],
		"shampoo": [Vector2(158, 168), Vector2(144, 150)],
		"umbrella": [Vector2(158, 212), Vector2(144, 194)],
	}
	FIXTURES["icecream"]["size"] = Vector2(18, 34)
	for id in layout:
		FIXTURES[id]["at"] = layout[id][0]
		FIXTURES[id]["stand"] = layout[id][1]
		if fx_sprites.has(id):
			fx_sprites[id].position = np(layout[id][0])
			var shadow: Polygon2D = fx_sprites[id].get_node("FurnitureShadow")
			var sz: Vector2 = FIXTURES[id]["size"]
			shadow.polygon = PackedVector2Array([Vector2(2, -sz.y + 4), Vector2(sz.x + 3, -sz.y + 4), Vector2(sz.x + 3, 3), Vector2(2, 3)])
			fx_locks[id].position = _fx_center(id) - Vector2(16, 22)


## 중형마트 (300x412): 뒷벽 음료·정육, 가운데 매대 세 줄(간식·간편식·생필품), 왼쪽 아래 야채·과일,
## 오른쪽 아래 계산대, 아래 가운데 자동문.
func _configure_mart() -> void:
	MAP_W = 300.0
	MAP_H = 412.0
	DOOR_N = Vector2(150, 326)
	SIDE_Y = 350.0
	TRUCK_Y = 404.0
	TRUCK_STOP_X = 122.0
	OWNER_N = Vector2(226, 282)
	COUNTER_N = Vector2(204, 300)
	STAFF_HOME_N = Vector2(150, 214)
	for id in MART_LAYOUT:
		var m: Array = MART_LAYOUT[id]
		FIXTURES[id] = {"tex": m[0], "at": m[1], "size": m[2], "stand": m[3]}


## 대형마트 (420x600): 위 사진처럼 뒷벽에 직원이 서 있는 대면 카운터, 아래에 주차장.
func _configure_big() -> void:
	MAP_W = 420.0
	MAP_H = 600.0
	DOOR_N = Vector2(210, 442)
	SIDE_Y = 540.0
	TRUCK_Y = 592.0
	TRUCK_STOP_X = 182.0
	OWNER_N = Vector2(312, 394)
	COUNTER_N = Vector2(290, 412)
	STAFF_HOME_N = Vector2(260, 330)
	for id in BIG_LAYOUT:
		var b: Array = BIG_LAYOUT[id]
		FIXTURES[id] = {"tex": b[0], "at": b[1], "size": b[2], "stand": b[3]}


func _apply_store_style() -> void:
	if store_sprite == null or counter_sprite == null:
		return
	store_sprite.texture = tex["store_big"] if stage >= 3 else tex["store_mart"] if stage >= 2 else (_convenience_texture("store") if promoted else tex["store"])
	counter_sprite.texture = _convenience_texture("fx_counter") if promoted else tex["fx_counter"]
	win_night.visible = not promoted
	weather_fx.visible = not promoted
	for id in fx_sprites:
		var key: String = FIXTURES[id]["tex"]
		var own_art: bool = key in ["fx_meat", "fx_crate", "fx_fish", "fx_deli", "fx_bakery"]     # 마트 전용 매대는 원래 그림 그대로
		fx_sprites[id].texture = _convenience_texture(key) if promoted and not own_art else tex[key]
		if key == "fx_freezer" and fx_sprites[id].has_node("HdArt") and tex.has("hd_cv_freezer"):   # 시험: 편의점에선 세로로 선 유리 냉동고
			var fart: Sprite2D = fx_sprites[id].get_node("HdArt")
			fart.texture = tex["hd_cv_freezer"] if promoted else tex["hd_fx_freezer"]
			var fhs: Vector2 = fart.texture.get_size() / SC
			var fsz: Vector2 = FIXTURES[id]["size"]
			fart.position = Vector2(roundf((fsz.x - fhs.x) / 2.0), -fhs.y)
		if key == "fx_table" and fx_sprites[id].has_node("HdArt"):   # 나무 매대는 구멍가게만, 편의점은 철제 매대
			fx_sprites[id].get_node("HdArt").visible = not promoted
			fx_sprites[id].self_modulate.a = 1.0 if promoted else 0.0
		var bounds := Rect2(1, -FIXTURES[id]["size"].y + 1, FIXTURES[id]["size"].x - 2, FIXTURES[id]["size"].y - 3)
		if key == "fx_table" and promoted:
			pass   # 철제 매대: 기본 칸 그대로
		elif key == "fx_freezer" and tex.has("gem_fx_freezer") and not promoted:
			bounds = Rect2(4, -18, 20, 9)      # 새 냉동고: 유리 뚜껑 안쪽
		elif key == "fx_freezer":
			bounds = Rect2(2, -31, 13, 25) if promoted else Rect2(3, -19, 22, 8)
		elif key == "fx_fridge" and tex.has("gem_fx_fridge") and not promoted:
			bounds = Rect2(6, -24, 12, 18)     # 새 냉장고: 유리문 안쪽
		elif key == "fx_fridge":
			bounds = Rect2(2, -28, 19, 23)
		elif key in ["fx_shelf_l", "fx_shelf_r"] and tex.has("hd_" + key):
			bounds = Rect2(0, -34, 18, 34)
		elif key == "fx_table" and tex.has("hd_fx_table"):
			bounds = Rect2(5, -19, 22, 13)     # 새 매대: 안쪽 칸 앞 테두리까지
		elif key == "fx_table" and not promoted:
			bounds = Rect2(2, -19, 26, 11)
		elif key in ["fx_meat", "fx_fish", "fx_deli", "fx_bakery"]:
			bounds = Rect2(2, -17, 28, 10)
		elif key == "fx_crate":
			bounds = Rect2(1, -17, 30, 9)
		var clip: Control = fx_sprites[id].get_node("ProductClip")
		clip.position = bounds.position
		clip.size = bounds.size
		clip.get_node("items").position = -bounds.position
		if promoted and id == "frozen" and tex.has("hd_cv_freezer"):   # 시험: 세로 냉동고 유리문 안에 칸칸이
			for i in fx_icons[id].size():
				fx_icons[id][i].position = Vector2(3 + (i % 2) * 4, -33 + int(i / 2) * 7)
		if promoted and id == "icecream":
			fx_sprites[id].offset = Vector2(0, -34)
			for i in fx_icons[id].size():
				fx_icons[id][i].position = Vector2(2 + (i % 2) * 6, -31 + int(i / 2) * 6)
		if id == "icecream" and tex.has("gem_fx_freezer") and not promoted:
			pass   # 시험: 새 냉동고 그림은 테두리를 따로 덮지 않음
		elif id == "icecream":
			# 상품보다 테두리를 나중에 그려 유리 밖 픽셀이 절대 테두리를 덮지 않게 한다.
			var rim_hd: bool = tex.has("hd_fx_freezer") and not promoted
			var rim_key := "freezer_rim_cv" if promoted else ("freezer_rim_hd" if rim_hd else "freezer_rim_corner")
			if not tex.has(rim_key):
				var rim_image: Image = (tex["hd_fx_freezer"] if rim_hd else fx_sprites[id].texture).get_image()
				rim_image.convert(Image.FORMAT_RGBA8)
				var glass := Rect2i(2, 3, 13, 25) if promoted else (Rect2i(6, 6, 44, 16) if rim_hd else Rect2i(3, 3, 22, 8))
				rim_image.fill_rect(glass, Color.TRANSPARENT)
				tex[rim_key] = ImageTexture.create_from_image(rim_image)
			var rim: Sprite2D = fx_sprites[id].get_node_or_null("FreezerRim")
			if rim == null:
				rim = Sprite2D.new()
				rim.name = "FreezerRim"
				rim.centered = false
				fx_sprites[id].add_child(rim)
				# 같은 Z에서 상품 뒤에 추가된 자식 순서로 테두리를 덮는다.
				# Z를 올리면 Y 정렬을 무시해 매대 앞 손님까지 가리게 된다.
				rim.z_index = 0
			rim.texture = tex[rim_key]
			rim.scale = Vector2.ONE / SC if rim_key == "freezer_rim_hd" else Vector2.ONE
			rim.position = fx_sprites[id].offset
		if promoted and id == "umbrella":
			for i in fx_icons[id].size():
				fx_icons[id][i].scale = Vector2.ONE
				fx_icons[id][i].position = Vector2(1 + i * 5, -32)
				if tex.has("hd_fx_shelf_r"):   # 새 우산 그림(32칸 가운데 세로로 긴 그림): 선반 안에 세 자루 나란히
					fx_icons[id][i].position = Vector2(8 + i * 3 - 16, -33)
		if promoted and id == "sandwich":   # 샌드위치가 냉장고 오른쪽에 붙어 보여 1칸 왼쪽으로
			for i in fx_icons[id].size():
				fx_icons[id][i].position = Vector2(2 + (i % 3) * 5, -28 + int(i / 3) * 8)
		if promoted and key == "fx_table":
			for i in fx_icons[id].size():
				fx_icons[id][i].position = Vector2(2 + (i % 5) * 5, -19 + int(i / 5) * 9)


func _refresh_fixtures() -> void:
	_apply_store_style()
	_refresh_corner_signs()
	for it in ITEMS:
		var id: String = it["id"]
		var on: bool = unlocked[id]
		var n: int = stock[id]
		var sp: Sprite2D = fx_sprites[id]
		var available: bool = _available(it)
		sp.visible = available
		# 아직 안 연 코너의 매대는 흐리게
		sp.modulate = Color.WHITE if _corner_open(id) else Color(0.62, 0.62, 0.68)
		var icons: Array = fx_icons[id]
		var shown := 0 if not on else mini(n, icons.size())   # 재고 1개 = 그림 1개
		if id == "umbrella":
			shown = mini(shown, 3)
		for k in icons.size():
			(icons[k] as Sprite2D).visible = k < shown
		var lk: Sprite2D = fx_locks[id]
		lk.visible = available and not on
		var pl: Label = fx_price[id]
		pl.visible = false
		if pl.visible:
			pl.text = "D%d" % research_cost(it)
			pl.add_theme_color_override("font_color", Color("#76faff") if gems >= research_cost(it) else Color("#e8d8ee"))
		var l: Label = fx_labels[id]
		l.visible = false
		var pend := int(pending.get(id, 0))
		l.text = str(n) + ("+" if pend > 0 else "")
		l.add_theme_color_override("font_color", Color("#ff6b6b") if n == 0 else (Color("#ffd447") if n <= 3 else Color.WHITE))


func _update_ambient() -> void:
	var h := hour()
	var dusk := clampf((h - 16.0) / 2.0, 0.0, 1.0)
	var night := clampf((h - 18.0) / 2.0, 0.0, 1.0)
	if phase == "summary":
		night = 1.0
		dusk = 1.0
	var col := Color.WHITE.lerp(Color(1.0, 0.86, 0.72), dusk)
	col = col.lerp(Color(0.72, 0.76, 0.88), night)
	world_mod.color = col
	win_night.modulate = Color(1, 0.75 + 0.25 * night, 0.6 + 0.4 * night, maxf(night, dusk * 0.35))
	for tube in night_tubes:
		(tube as CanvasItem).modulate.a = night
	for l in lamps:
		(l as PointLight2D).energy = night * 0.55
	# 돈이 모인 잠긴 매대는 자물쇠가 통통 튄다
	for it in ITEMS:
		var lid: String = it["id"]
		if unlocked[lid]:
			continue
		var lk: Sprite2D = fx_locks[lid]
		var base := _fx_center(lid) - Vector2(16, 22)
		lk.position.y = base.y
	if owner_spr.texture == _owner_tex(0):
		owner_spr.offset.y = owner_off.y + (1 if fmod(anim_t, 1.2) > 0.6 else 0)


func _set_weather() -> void:
	var e := _event()
	weather_fx.emitting = false
	if e["id"] == "rain":
		weather_fx.color = Color(0.75, 0.85, 1.0, 0.8)
		weather_fx.initial_velocity_min = 90
		weather_fx.initial_velocity_max = 110
		weather_fx.lifetime = 0.2
		weather_fx.emitting = true
	elif e["id"] == "snow":
		weather_fx.color = Color(1, 1, 1, 0.9)
		weather_fx.initial_velocity_min = 14
		weather_fx.initial_velocity_max = 20
		weather_fx.lifetime = 1.1
		weather_fx.emitting = true


# ================= 연출 =================

func _float_text(txt: String, pos: Vector2, col: Color) -> void:
	var l := _label(txt, 16, col)
	l.size = Vector2(140, 14)
	l.position = Vector2(clampf(pos.x - 70, 0, W - 140), pos.y)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fx_layer.add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", l.position.y - 24, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.6)
	tw.tween_callback(l.queue_free)


func _fx_bounce(id: String) -> void:
	# 상품 묶음은 잘라내기 상자 기준으로 -clip.position 만큼 밀려 있다. 그 자리에서 살짝 튀었다 돌아온다.
	# (예전엔 0으로 돌아가서 상품이 상자 밖으로 밀려 사라졌다가 다음 갱신 때 다시 나타났다)
	var clip: Control = (fx_sprites[id] as Node).get_node("ProductClip")
	var holder: Node2D = clip.get_node("items")
	var base_y := -clip.position.y
	if holder.has_meta("bounce"):
		(holder.get_meta("bounce") as Tween).kill()
	holder.position.y = base_y
	var tw := create_tween()
	tw.tween_property(holder, "position:y", base_y - 1.0, 0.06)
	tw.tween_property(holder, "position:y", base_y, 0.1)
	holder.set_meta("bounce", tw)


func _box_pop(id: String) -> void:
	var c := _fx_top(id)
	var b := _spr("box", c + Vector2(-12, 0))
	fx_layer.add_child(b)
	var tw := create_tween()
	tw.tween_property(b, "position:y", c.y - 20, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(b, "modulate:a", 0.0, 0.25)
	tw.tween_callback(b.queue_free)
	_fx_bounce(id)
	_sparkle(_fx_center(id), 10)


func _sparkle(pos: Vector2, amount: int, col := Color("#fff3b0")) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = amount
	p.lifetime = 0.6
	p.direction = Vector2(0, -1)
	p.spread = 180
	p.gravity = Vector2(0, 60)
	p.initial_velocity_min = 30
	p.initial_velocity_max = 80
	p.scale_amount_min = 2
	p.scale_amount_max = 3
	p.color = col
	fx_layer.add_child(p)
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)


func _coin_fly(from: Vector2, count: int) -> void:
	var target := lbl_money.position + Vector2(-10, 10)
	from = _to_screen(from)
	for i in count:
		var c := Sprite2D.new()
		c.texture = tex["coin"]
		c.scale = Vector2(SC, SC)
		c.position = from + Vector2(randf_range(-8, 8), randf_range(-4, 4))
		fly_layer.add_child(c)
		var mid := c.position + Vector2(randf_range(-20, 20), -30)
		var tw := create_tween()
		tw.tween_interval(i * 0.07)
		tw.tween_property(c, "position", mid, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "position", target, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(c, "scale", Vector2(1.2, 1.2), 0.35)
		tw.tween_callback(c.queue_free)
		if i == 0:
			tw.tween_callback(_coin_arrive)


func _coin_arrive() -> void:
	play("coin", 0.1, -10.0)
	lbl_money.pivot_offset = Vector2(0, 10)
	lbl_money.scale = Vector2(1.15, 1.15)
	var tw := create_tween()
	tw.tween_property(lbl_money, "scale", Vector2.ONE, 0.2)


func _confetti() -> void:
	var p := CPUParticles2D.new()
	p.position = Vector2(W / 2.0, -10)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(W / 2.0, 4)
	p.one_shot = true
	p.explosiveness = 0.7
	p.amount = 180
	p.lifetime = 3.4
	p.direction = Vector2(0, 1)
	p.spread = 35
	p.gravity = Vector2(0, 110)
	p.initial_velocity_min = 40
	p.initial_velocity_max = 150
	p.scale_amount_min = 3
	p.scale_amount_max = 5
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8])
	g.colors = PackedColorArray([Color("#e0453a"), Color("#ffd447"), Color("#4fae4f"), Color("#3d6fd9"), Color("#ff8fb1")])
	p.color_initial_ramp = g
	fly_layer.add_child(p)
	p.emitting = true
	get_tree().create_timer(4.0).timeout.connect(p.queue_free)


func _update_money_display(delta: float) -> void:
	if lbl_money == null:
		return
	disp_money = lerpf(disp_money, float(money), minf(1.0, delta * 8.0))
	if absf(disp_money - money) < 1.0:
		disp_money = money
	lbl_money.text = fmt(int(round(disp_money))) + "원"
	if cal_bar != null:
		var bw := roundf(CAL_BAR_W * clampf(1.0 - day_t / DAY_LEN, 0.0, 1.0))
		cal_bar.size.x = bw
		cal_bar.position.x = 2 + CAL_BAR_W - bw


# ================= 입력 =================

func _unhandled_input(event: InputEvent) -> void:
	if mall.visible: return
	if not (phase == "open" or phase == "closing"):
		return
	# 누르고 8px 넘게 끌면 매장을 움직이고(넓은 매장일 때), 끌지 않고 떼면 그 자리를 누른 것으로 본다
	if event is InputEventScreenTouch:
		if event.is_pressed():
			if sheet.visible:
				_close_sheet()
				pan["on"] = false
				return
			pan = {"on": true, "moved": false, "start": event.position, "cam0": cam.position if cam != null else Vector2.ZERO}
		elif bool(pan["on"]):
			pan["on"] = false
			if not bool(pan["moved"]):
				var ev = make_input_local(event)
				_tap_world(ev.position)
	elif event is InputEventScreenDrag and bool(pan["on"]):
		var d: Vector2 = event.position - pan["start"]
		if not bool(pan["moved"]) and d.length() > 8.0:
			pan["moved"] = true
		if bool(pan["moved"]) and cam != null and cam.enabled:
			_cam_to(pan["cam0"] - d)


func _tap_world(p: Vector2) -> void:
	var owner_rect := Rect2(np(COUNTER_N + Vector2(-4, -50)), Vector2(52 * SC, 54 * SC))
	if owner_rect.has_point(p):
		_tap_owner()
		return
	for id in FIXTURES:
		if not _available(_item(id)):
			continue
		if _fx_rect(id).grow(6).has_point(p):
			_tap_fixture(id)
			return


func _tap_fixture(id: String) -> void:
	if unlocked[id]:
		_open_order_popup(id)
	elif not _corner_open(id):
		_ask_corner(_corner_of(id))
	else:
		_research(id)


func _open_order_popup(id: String) -> void:
	if int(pending.get(id, 0)) > 0:
		_toast("배송 중")
		return
	var space := max_stock() - int(stock[id])
	if space <= 0:
		_toast("가득 참")
		return
	var it := _item(id)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.08, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_root.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(cc)
	var wp := _window("상품 발주")
	var panel: PanelContainer = wp[0]
	panel.custom_minimum_size = Vector2(320, 0)
	cc.add_child(panel)
	var close := Button.new()
	close.text = "×"
	close.custom_minimum_size = Vector2(28, 26)
	close.add_theme_font_size_override("font_size", 16)
	close.add_theme_stylebox_override("normal", _sb("#e76a6a", UI_NAVY, 1, 1, 0, 3))
	close.pressed.connect(_popup_pressed.bind(dim, _noop))
	_juice(close)
	(wp[3] as HBoxContainer).add_child(close)
	var body: VBoxContainer = wp[2]
	var product := HBoxContainer.new()
	product.add_theme_constant_override("separation", 10)
	body.add_child(product)
	var icon := TextureRect.new()
	icon.texture = tex["item_" + id]
	icon.custom_minimum_size = Vector2(64, 64)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	product.add_child(icon)
	var details := VBoxContainer.new()
	details.add_theme_constant_override("separation", 2)
	product.add_child(details)
	details.add_child(_label(str(it["name"]), 16, Color(UI_TEXT), 1))
	details.add_child(_label("판매가  %s원" % fmt(it["price"]), 16, Color(UI_SUB), 0))
	details.add_child(_label("발주 원가  1개 %s원" % fmt(it["cost"]), 16, Color(UI_SUB), 0))
	var stock_label := _label("현재 재고 %d / %d개" % [stock[id], max_stock()], 15, Color(UI_SUB), 0)
	body.add_child(stock_label)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 5)
	body.add_child(buttons)
	for option in [["10개", 10], ["20개", 20], ["최대 %d개" % space, space]]:
		var n: int = option[1]
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 46)
		btn.add_theme_font_size_override("font_size", 16)
		btn.text = str(option[0]) + "\n%s원" % fmt(n * int(it["cost"]))
		btn.disabled = n > space or money < n * int(it["cost"])
		btn.pressed.connect(_popup_pressed.bind(dim, _confirm_order.bind(id, n)))
		_juice(btn)
		buttons.add_child(btn)
	popup_dim = dim


func _confirm_order(id: String, n: int) -> void:
	order_item(id, true, n)


# ================= UI =================

## UI 색 (밝은 크림 창 + 남색 테두리 + 파란 제목띠)
const UI_CREAM := "#fff6dc"
const UI_ROW := "#fffdf3"
const UI_LINE := "#d9c79e"
const UI_NAVY := "#23306b"
const UI_BLUE := "#4a7fe0"
const UI_TEXT := "#4a3426"
const UI_SUB := "#8a7356"


func _sb(bg: String, border: String, bw := 2, pad := 4, shadow := 0, radius := 5) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(bg)
	s.border_color = Color(border)
	s.set_border_width_all(bw)
	if shadow > 0:
		s.border_width_bottom = bw + shadow
	s.set_content_margin_all(pad)
	s.set_corner_radius_all(radius)
	s.anti_aliasing = false
	return s


## 크림색 창 + 파란 제목띠. 반환: [창, 제목 Label, 내용 VBox, 제목띠 HBox]
func _window(title: String, title_size := 16) -> Array:
	var win := PanelContainer.new()
	var st := _sb(UI_CREAM, UI_NAVY, 2, 0, 0, 6)
	win.add_theme_stylebox_override("panel", st)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	win.add_child(v)
	var bar := PanelContainer.new()
	var bs := _sb(UI_BLUE, UI_BLUE, 0, 5, 0, 5)
	bs.corner_radius_bottom_left = 0
	bs.corner_radius_bottom_right = 0
	bs.border_width_bottom = 2
	bs.border_color = Color(UI_NAVY)
	bar.add_theme_stylebox_override("panel", bs)
	v.add_child(bar)
	var bh := HBoxContainer.new()
	bar.add_child(bh)
	var t := _label(title, title_size, Color.WHITE, 3)
	t.add_theme_color_override("font_shadow_color", Color(UI_NAVY))
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bh.add_child(t)
	var body := MarginContainer.new()
	for k in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		body.add_theme_constant_override(k, 8)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	var inner := VBoxContainer.new()
	inner.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 6)
	body.add_child(inner)
	return [win, t, inner, bh]


func _make_theme() -> Theme:
	var th := Theme.new()
	th.default_font = font
	th.default_font_size = 16
	th.set_stylebox("panel", "PanelContainer", _sb(UI_CREAM, UI_NAVY))
	th.set_stylebox("normal", "Button", _sb("#5b8ef0", UI_NAVY, 2, 4))
	th.set_stylebox("hover", "Button", _sb("#6d9cf5", UI_NAVY, 2, 4))
	th.set_stylebox("pressed", "Button", _sb("#3f6fd0", UI_NAVY, 2, 4))
	th.set_stylebox("disabled", "Button", _sb("#d8d2c2", "#a8a090", 2, 4))
	for k in ["normal", "hover", "pressed", "disabled"]:
		var bs: StyleBoxFlat = th.get_stylebox(k, "Button")
		bs.content_margin_left = 8
		bs.content_margin_right = 8
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		th.set_color(k, "Button", Color.WHITE)
	th.set_color("font_outline_color", "Button", Color(UI_NAVY))
	th.set_constant("outline_size", "Button", 0)
	th.set_color("font_disabled_color", "Button", Color("#7a7366"))
	th.set_color("font_color", "Label", Color(UI_TEXT))
	th.set_stylebox("background", "ProgressBar", _sb("#e6dcc4", "#c4b48e", 1, 0, 0, 2))
	th.set_stylebox("fill", "ProgressBar", _sb("#5fd18a", "#3a9a5a", 1, 0, 0, 2))
	th.set_stylebox("separator", "HSeparator", _sb(UI_LINE, UI_LINE, 0, 0, 0, 0))
	return th


func _juice(b: BaseButton) -> void:
	b.button_down.connect(_btn_down.bind(b))
	b.button_up.connect(_btn_up.bind(b))
	b.pressed.connect(_btn_click)


func _btn_down(b: Control) -> void:
	b.pivot_offset = b.size / 2
	b.scale = Vector2(0.94, 0.94)


func _btn_up(b: Control) -> void:
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _btn_click() -> void:
	play("click", 0.1, -6.0)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	fly_layer = CanvasLayer.new()
	fly_layer.layer = 5
	add_child(fly_layer)
	ui_root = Control.new()
	ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.theme = _make_theme()
	layer.add_child(ui_root)

	# --- 상단 HUD: 날짜 · 시간 · 돈 ---
	var hud := Panel.new()
	var hs := _sb(UI_BLUE, UI_NAVY, 0, 0, 0, 0)
	hs.border_width_bottom = 3
	hud.add_theme_stylebox_override("panel", hs)
	hud.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud.offset_bottom = scene_top
	ui_root.add_child(hud)
	# 달력 모양 날짜 칸 (빨간 윗단 + 흰 종이)
	var cal := Panel.new()
	cal.position = Vector2(32, scene_top - SCENE_Y + 3)
	cal.size = Vector2(64, 30)
	cal.add_theme_stylebox_override("panel", _sb("#ffffff", UI_NAVY, 2, 0, 0, 4))
	hud.add_child(cal)
	# 빨간 막대: 테두리 안쪽 윗단에 딱 맞게, 하루가 지날수록 왼쪽부터 줄어든다
	cal_bar = Panel.new()
	cal_bar.position = Vector2(2, 2)
	cal_bar.size = Vector2(CAL_BAR_W, 5)
	var cts := _sb("#e0453a", "#e0453a", 0, 0, 0, 0)
	cts.corner_radius_top_right = 2
	cal_bar.add_theme_stylebox_override("panel", cts)
	cal.add_child(cal_bar)
	ev_icon = TextureRect.new()
	ev_icon.position = Vector2(4, 8)
	ev_icon.size = Vector2(20, 20)
	ev_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cal.add_child(ev_icon)
	lbl_day = _label("", 16, Color(UI_TEXT), 0)
	lbl_day.position = Vector2(22, 9)
	lbl_day.size = Vector2(38, 18)
	lbl_day.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cal.add_child(lbl_day)
	lbl_time = _label("", 16, Color.WHITE, 1)
	lbl_time.add_theme_color_override("font_shadow_color", Color(UI_NAVY))
	lbl_time.position = Vector2(98, scene_top - SCENE_Y + 10)     # 시계 자리에 날짜 (몇 년 몇 월)
	lbl_time.size = Vector2(78,18)
	lbl_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(lbl_time)
	gem_btn = Button.new()
	gem_btn.position = Vector2(176, scene_top - SCENE_Y + 5)
	gem_btn.size = Vector2(58,26)
	gem_btn.add_theme_font_size_override("font_size",14)
	gem_btn.add_theme_stylebox_override("normal", _sb("#164e91", UI_NAVY, 2, 2, 0, 7))
	gem_btn.icon = load("res://diamond.svg")
	gem_btn.add_theme_color_override("font_color",Color.WHITE)
	gem_btn.pressed.connect(_club)
	hud.add_child(gem_btn)
	# 돈 칸 (작은 크림색 알약)
	var purse := Panel.new()
	purse.position = Vector2(W - 6 - 118, scene_top - SCENE_Y + 5)
	purse.size = Vector2(118, 26)
	purse.add_theme_stylebox_override("panel", _sb(UI_CREAM, UI_NAVY, 2, 0, 0, 8))
	hud.add_child(purse)
	var coin := TextureRect.new()
	coin.texture = tex["coin"]
	coin.size = tex["coin"].get_size() * 2
	coin.position = Vector2(5, roundf((26 - coin.size.y) / 2))
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	purse.add_child(coin)
	lbl_money = _label(fmt(money) + "원", 16, Color("#b0611a"), 0)
	lbl_money.position = Vector2(24, 4)
	lbl_money.size = Vector2(88, 18)
	lbl_money.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	purse.add_child(lbl_money)
	# 설정 버튼 (톱니바퀴)
	snd_btn = TextureButton.new()
	snd_btn.texture_normal = tex["mi_settings"]
	snd_btn.position = Vector2(4, scene_top - SCENE_Y + 6)     # 설정은 왼쪽 위
	snd_btn.pressed.connect(_open_settings)
	_juice(snd_btn)
	hud.add_child(snd_btn)

	# --- 다음 목표 띠 (매장 위에 겹침) ---
	banner = Button.new()
	banner.position = Vector2(8, scene_top + 4)
	banner.size = Vector2(W - 16, 24)
	banner.add_theme_font_size_override("font_size", 16)
	banner.clip_text = true
	banner.expand_icon = false
	banner.pressed.connect(_on_banner)
	banner.visible = false   # 상단 안내 띠는 쓰지 않는다
	ui_root.add_child(banner)
	# --- 하단 버튼 ---
	var bar := Panel.new()
	market_bar = bar
	var bas := _sb(UI_NAVY, UI_NAVY, 0, 0, 0, 0)
	bar.add_theme_stylebox_override("panel", bas)
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -BAR_H
	ui_root.add_child(bar)
	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 6
	hb.offset_right = -6
	hb.offset_top = 6
	hb.offset_bottom = -6
	hb.add_theme_constant_override("separation", 6)
	bar.add_child(hb)
	for b in [["발주", "order", "mi_order"], ["홍보", "ad", "mi_ad"], ["확장", "upgrade", "mi_upgrade"], ["평점", "reviews", "mi_review"]]:
		var btn := Button.new()
		btn.text = b[0]
		btn.icon = tex[b[2]]
		btn.expand_icon = false
		btn.add_theme_constant_override("h_separation", 6)
		btn.add_theme_stylebox_override("normal", _sb(UI_CREAM, "#8fb0f5", 2, 4, 0, 6))
		btn.add_theme_stylebox_override("hover", _sb("#fffbe9", "#8fb0f5", 2, 4, 0, 6))
		btn.add_theme_stylebox_override("pressed", _sb("#f0e4c0", "#8fb0f5", 2, 4, 0, 6))
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			btn.add_theme_color_override(k, Color(UI_TEXT))
		btn.add_theme_constant_override("outline_size", 0)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 16)
		btn.pressed.connect(_toggle_sheet.bind(b[1]))
		_juice(btn)
		hb.add_child(btn)

	# --- 아래에서 올라오는 시트 ---
	var wparts := _window("")
	sheet = wparts[0]
	sheet.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	sheet.offset_left = 4
	sheet.offset_right = -4
	sheet.offset_top = -BAR_H - 334
	sheet.offset_bottom = -BAR_H - 4
	sheet.visible = false
	ui_root.add_child(sheet)
	sheet_title = wparts[1]
	var sv: VBoxContainer = wparts[2]
	var sh: HBoxContainer = wparts[3]
	var close := Button.new()
	close.text = "닫기"
	close.add_theme_font_size_override("font_size", 16)
	close.add_theme_stylebox_override("normal", _sb("#e0453a", "#7a1f1a", 2, 3, 0, 4))
	close.add_theme_stylebox_override("hover", _sb("#ee5a4e", "#7a1f1a", 2, 3, 0, 4))
	close.add_theme_stylebox_override("pressed", _sb("#c0352c", "#7a1f1a", 2, 3, 0, 4))
	close.add_theme_color_override("font_outline_color", Color("#7a1f1a"))
	close.custom_minimum_size = Vector2(48, 22)
	close.pressed.connect(_close_sheet)
	_juice(close)
	sh.add_child(close)
	# 스크롤 막대 없이, 목록 아무 데나(버튼 위 포함) 끌어서 위아래로 움직인다 → _input 참고
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sv.add_child(sc)
	sheet_sc = sc
	var pages := VBoxContainer.new()
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(pages)

	var order_list := _page(pages, "order")
	for it in ITEMS:
		_build_item_row(order_list, it)
	var ad_list := _page(pages, "ad")
	for a in ADS:
		_build_ad_row(ad_list, a)
	var up_list := _page(pages, "upgrade")
	for u in UPGRADES:
		_build_upgrade_row(up_list, u)
	up_list.add_child(HSeparator.new())
	promote_lbl = _label("", 16, Color(UI_TEXT), 0)
	promote_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	up_list.add_child(promote_lbl)
	promote_btn = Button.new()
	promote_btn.text = "편의점으로 승급하기"
	promote_btn.custom_minimum_size = Vector2(0, 36)
	promote_btn.pressed.connect(_sheet_tap.bind(promote))
	_juice(promote_btn)
	up_list.add_child(promote_btn)
	reviews_list = _page(pages, "reviews")
	var st_list := _page(pages, "stats")
	stats_lbl = Label.new()
	stats_lbl.add_theme_font_size_override("font_size", 16)
	stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	st_list.add_child(stats_lbl)
	var reset := Button.new()
	reset.text = "처음부터 다시"
	reset.visible = false
	reset.pressed.connect(_ask_reset)
	_juice(reset)
	st_list.add_child(reset)

	# --- 토스트 ---
	toast_box = PanelContainer.new()
	var tst := _sb(UI_CREAM, UI_NAVY, 2, 0, 0, 4)
	tst.content_margin_left = 6
	tst.content_margin_right = 6
	tst.content_margin_top = 5
	tst.content_margin_bottom = 2
	toast_box.add_theme_stylebox_override("panel", tst)
	toast_box.position = Vector2(30, scene_top + 110)
	toast_box.visible = false
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(toast_box)
	var th := HBoxContainer.new()
	th.alignment = BoxContainer.ALIGNMENT_CENTER
	th.add_theme_constant_override("separation", 6)
	toast_box.add_child(th)
	toast_icon = TextureRect.new()
	toast_icon.custom_minimum_size = Vector2(16, 16)
	toast_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	toast_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	th.add_child(toast_icon)
	toast_lbl = _label("", 16, Color(UI_TEXT), 0)
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	th.add_child(toast_lbl)


func _page(parent: VBoxContainer, key: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	v.visible = false
	parent.add_child(v)
	sheet_pages[key] = v
	return v


func _toggle_sheet(key: String) -> void:
	if stage == 4 and key != "stats": return
	if sheet.visible and sheet_page == key:
		_close_sheet()
		return
	sheet_page = key
	sheet_sc.scroll_vertical = 0
	for k in sheet_pages:
		(sheet_pages[k] as Control).visible = k == key
	if key == "reviews":
		_refresh_reviews()
	sheet_title.text = {"order": "물품 연구 · 발주", "ad": "홍보", "upgrade": "가게 확장", "stats": "장사 기록", "reviews": "손님 리뷰"}[key]
	if not sheet.visible:
		sheet.visible = true
		sheet.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(sheet, "modulate:a", 1.0, 0.15)
	_refresh_all()


func _close_sheet() -> void:
	sheet.visible = false
	sheet_page = ""
	sheet_drag["on"] = false


## 발주·확장 목록 끌어서 움직이기. 손가락이 8px 넘게 움직이면 끌기로 보고, 그때 뗀 버튼은 눌리지 않는다.
func _input(event: InputEvent) -> void:
	if sheet == null or not sheet.visible or sheet_sc == null:
		return
	if event is InputEventScreenTouch:
		var p: Vector2 = event.position
		if event.is_pressed():
			sheet_drag = {"on": sheet_sc.get_global_rect().has_point(p), "active": false, "y0": p.y, "s0": sheet_sc.scroll_vertical}
		else:
			sheet_drag["on"] = false
	elif event is InputEventScreenDrag and bool(sheet_drag.get("on", false)):
		var dy: float = event.position.y - float(sheet_drag["y0"])
		if not bool(sheet_drag["active"]) and absf(dy) > 8.0:
			sheet_drag["active"] = true
			sheet_drag["y0"] = event.position.y
			sheet_drag["s0"] = sheet_sc.scroll_vertical
			dy = 0.0
		if bool(sheet_drag["active"]):
			sheet_sc.scroll_vertical = int(float(sheet_drag["s0"]) - dy)


## 목록 안 버튼: 방금 끌어서 움직인 거면 누른 걸로 치지 않는다
func _sheet_tap(cb: Callable) -> void:
	if bool(sheet_drag.get("active", false)):
		return
	cb.call()


func _row_box(parent: VBoxContainer) -> HBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _sb(UI_ROW, UI_LINE, 2, 4, 0, 5))
	parent.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	p.add_child(h)
	return h


func _build_item_row(parent: VBoxContainer, it: Dictionary) -> void:
	var h := _row_box(parent)
	var icon := TextureRect.new()
	icon.texture = tex["item_" + it["id"]]
	icon.custom_minimum_size = Vector2(32, 32)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(icon)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER   # 버튼이 두 줄이라 줄이 높아져도 글씨는 가운데
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	var nh := HBoxContainer.new()
	v.add_child(nh)
	var name_l := Label.new()
	name_l.text = it["name"]
	name_l.clip_text = true
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nh.add_child(name_l)
	var info := Label.new()
	info.clip_text = true
	info.add_theme_font_size_override("font_size", 16)
	info.add_theme_color_override("font_color", Color(UI_SUB))
	v.add_child(info)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 4)
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.01
	v.add_child(bar)
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(88, 36)
	btn.add_theme_font_size_override("font_size", 16)
	var id: String = it["id"]
	btn.pressed.connect(_sheet_tap.bind(_tap_fixture.bind(id)))
	_juice(btn)
	h.add_child(btn)
	item_rows[id] = {"info": info, "btn": btn, "icon": icon, "bar": bar, "row": h.get_parent()}


func _build_ad_row(parent: VBoxContainer, a: Dictionary) -> void:
	var h := _row_box(parent)
	var icon := TextureRect.new()
	icon.texture = tex[a["icon"]]
	icon.custom_minimum_size = Vector2(32, 32)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(icon)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER   # 버튼이 두 줄이라 줄이 높아져도 글씨는 가운데
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	var top_pad := Control.new()
	top_pad.custom_minimum_size = Vector2(0, 4)
	v.add_child(top_pad)
	var name_l := Label.new()
	name_l.text = a["name"]
	name_l.clip_text = true
	v.add_child(name_l)
	var info := Label.new()
	info.clip_text = true
	info.text = "하루 %s원 · 손님 +%d%%" % [fmt(ad_cost(a)), int(float(a["boost"]) * 100)]
	info.add_theme_color_override("font_color", Color(UI_SUB))
	v.add_child(info)
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(88, 36)
	var id: String = a["id"]
	btn.pressed.connect(_sheet_tap.bind(toggle_ad.bind(id)))
	_juice(btn)
	h.add_child(btn)
	ad_rows[id] = {"name": name_l, "btn": btn}


func _build_upgrade_row(parent: VBoxContainer, u: Dictionary) -> void:
	var h := _row_box(parent)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER   # 버튼이 두 줄이라 줄이 높아져도 글씨는 가운데
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	var top_pad := Control.new()
	top_pad.custom_minimum_size = Vector2(0, 4)
	v.add_child(top_pad)
	var name_l := Label.new()
	name_l.clip_text = true
	v.add_child(name_l)
	var desc := Label.new()
	desc.text = u["desc"]
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 16)
	desc.add_theme_color_override("font_color", Color(UI_SUB))
	v.add_child(desc)
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(88, 36)
	btn.add_theme_font_size_override("font_size", 16)
	var uid: String = u["id"]
	btn.pressed.connect(_sheet_tap.bind(_recruit.bind(uid)))
	_juice(btn)
	h.add_child(btn)
	upg_rows[uid] = {"name": name_l, "btn": btn, "box": h.get_parent()}   # 줄 테두리 상자째로 숨겨야 빈 흰 칸이 안 남는다


func _on_banner() -> void:
	var nx := next_unlock()
	if nx != "":
		pass
	elif can_promote():
		promote()
	elif stage < 2:
		_toast("돈 부족")
	elif not next_corner().is_empty():
		_ask_corner(next_corner())


func _refresh_all() -> void:
	if lbl_money == null:
		return
	_refresh_fixtures()
	lbl_day.text = season_of(day)      # 날씨 아이콘 옆은 계절
	gem_btn.text = str(gems)
	gem_btn.add_theme_font_size_override("font_size", 12 if gems >= 1000 else 14)
	lbl_time.text = "%d년 %d월" % [year_of(day), month_of(day)]
	ev_icon.texture = tex[_event()["icon"]]

	# 다음 목표 띠
	var nx := next_unlock()
	var ready := false
	if nx != "":
		var it := _item(nx)
		var cost := research_cost(it)
		banner.icon = tex["item_" + nx]
		ready = gems >= cost
		banner.text = "%s 연구 · 다이아 %d / %d" % [it["name"], gems, cost]
	elif stage < 2:
		banner.icon = tex["coin"]
		ready = can_promote()
		var goal_name := "편의점" if stage == 0 else "중형마트"
		var goal: int = GOAL_MONEY if stage == 0 else MART_GOAL
		banner.text = ("%s 승급 가능! 눌러서 승급" % goal_name if ready else "%s 승급까지   %s / %s원" % [goal_name, fmt(money), fmt(goal)])
	elif not next_corner().is_empty():
		var cn := next_corner()
		banner.icon = tex["item_" + cn["items"][0]]
		ready = money >= int(cn["cost"])
		banner.text = ("%s 열 수 있어요! 눌러서 열기" % cn["name"] if ready else "다음 코너: %s   %s / %s원" % [cn["name"], fmt(money), fmt(cn["cost"])])
	else:
		banner.icon = tex["coin"]
		banner.text = "우리 동네 중형마트 · 오늘도 영업 중!"
	if ready:
		var blink := (int(anim_t * 3) % 2) == 0
		banner.add_theme_stylebox_override("normal", _sb("#ffd447" if blink else "#f2b54a", "#5a3418", 2, 3))
		banner.add_theme_color_override("font_color", Color("#3a1f0e"))
	else:
		banner.add_theme_stylebox_override("normal", _sb("#2a1f2dcc", "#1c1420", 1, 3))
		banner.add_theme_color_override("font_color", Color("#fff3dc"))

	if not sheet.visible:
		return
	for it in ITEMS:
		var id: String = it["id"]
		var row: Dictionary = item_rows[id]
		var info: Label = row["info"]
		var btn: Button = row["btn"]
		var bar: ProgressBar = row["bar"]
		var on: bool = unlocked[id]
		(row["row"] as Control).visible = _available(it) and _corner_open(id)
		(row["icon"] as TextureRect).modulate = Color.WHITE if on else Color(0.3, 0.3, 0.35)
		bar.visible = on
		if on:
			var ratio := float(stock[id]) / max_stock()
			bar.value = ratio
			bar.add_theme_stylebox_override("fill", _sb("#ff6b6b" if ratio < 0.2 else ("#ffd447" if ratio < 0.5 else "#5fd18a"), "#1c1420", 0, 0))
			var pend := int(pending.get(id, 0))
			info.text = "재고 %d/%d · %s원" % [stock[id], max_stock(), fmt(it["price"])]
			var n := order_amount(id)
			if pend > 0:
				btn.text = "배송 중"
				btn.disabled = true
			elif n <= 0:
				btn.text = "가득 참"
				btn.disabled = true
			else:
				var cost: int = n * int(it["cost"])
				btn.text = "발주 선택"
				btn.disabled = money < int(it["cost"]) * mini(10, n) and money < int(it["cost"]) * n
		else:
			info.text = "판매 %s원" % fmt(it["price"])
			btn.text = "연구\n다이아 %d" % research_cost(it)
			btn.disabled = false

	for a in ADS:
		var aid: String = a["id"]
		var ar: Dictionary = ad_rows[aid]
		var ab: Button = ar["btn"]
		var on: bool = ads[aid]
		(ar["name"] as Label).text = a["name"] + (" · 진행 중" if on else "")
		(ar["name"] as Label).add_theme_color_override("font_color", Color("#2f9a55") if on else Color(UI_TEXT))
		if on:
			ab.text = "중지"
			ab.disabled = false
			ab.add_theme_stylebox_override("normal", _sb("#e0453a", "#7a1f1a", 2, 4))
			ab.add_theme_stylebox_override("hover", _sb("#ee5a4e", "#7a1f1a", 2, 4))
		else:
			ab.text = "시작\n%s원" % fmt(ad_cost(a))
			ab.disabled = money < ad_cost(a)
			ab.remove_theme_stylebox_override("normal")
			ab.remove_theme_stylebox_override("hover")
	for u in UPGRADES:
		var uid: String = u["id"]
		var lv: int = upg[uid]
		var costs: Array = u["costs"]
		var row: Dictionary = upg_rows[uid]
		(row["box"] as Control).visible = stage >= int(u.get("stage", 0))
		(row["name"] as Label).text = "%s  Lv.%d/%d" % [u["name"], lv, costs.size()]
		var b: Button = row["btn"]
		if lv >= costs.size():
			b.text = "최대"
			b.disabled = true
		else:
			b.text = "구매\n%s원" % fmt(costs[lv])
			b.disabled = money < int(costs[lv])
		if uid == "staff":
			b.text = ("보리 · 우수" if expert else "일반 직원") if lv > 0 else "면접\n15,000원"

	if stage >= 3:
		promote_lbl.text = "백화점 승급 조건\n대형마트 모든 코너와 상품 열기\n승급 비용 3,000,000원"
		promote_btn.text = "별빛 백화점으로 승급"
		promote_btn.disabled = not can_promote()
	elif stage == 2:
		promote_lbl.text = "대형마트 승급 조건
· 중형마트 코너·상품 모두 열기 (%d/%d)
· %s원 보유 (현재 %s원)" % [mart_open_count(), mart_total(), fmt(BIG_GOAL), fmt(money)]
		promote_btn.text = "대형마트로 승급하기"
		promote_btn.disabled = not can_promote()
	elif stage == 1:
		promote_lbl.text = "중형마트 승급 조건\n· 편의점 상품 모두 열기 (%d/%d)\n· %s원 보유 (현재 %s원)" % [cv_unlocked_count(), cv_total(), fmt(MART_GOAL), fmt(money)]
		promote_btn.text = "중형마트로 승급하기"
		promote_btn.disabled = not can_promote()
	else:
		promote_lbl.text = "편의점 승급 조건\n· 8개 상품 모두 열기 (%d/8)\n· %s원 보유 (현재 %s원)" % [unlocked_count(), fmt(GOAL_MONEY), fmt(money)]
		promote_btn.disabled = not can_promote()

	var e := _event()
	stats_lbl.text = "%d일차 · %s\n오늘 매출 %s원\n오늘 손님 %d명 · 돌아간 손님 %d명\n\n누적 매출 %s원\n누적 손님 %s명 · 돌아간 손님 %s명\n최고 매출 %s원\n발주 %s회\n\n계산 %.1f초 · 손님 간격 %.1f초\n배송 %.0f초 · 최대 재고 %d개" % [
		day, e["name"], fmt(ds["sales"]), ds["served"], ds["missed"],
		fmt(totals["sales"]), fmt(totals["served"]), fmt(totals["missed"]), fmt(best_day), fmt(totals["orders"]),
		checkout_time(), spawn_interval(), DELIVERY_TIME[int(upg["delivery"])], max_stock()]


func _toast(msg: String, secs := 2.0, icon := "") -> void:
	if toast_lbl == null:
		return
	toast_lbl.text = msg
	toast_icon.visible = icon != ""
	if icon != "":
		toast_icon.texture = tex[icon]
	toast_box.visible = true
	toast_box.modulate.a = 1.0
	toast_box.size = Vector2.ZERO
	toast_box.size = toast_box.get_combined_minimum_size()
	toast_box.position.x = roundf((W - toast_box.size.x) / 2.0)
	toast_box.position.y = scene_top + 118
	if toast_tw:
		toast_tw.kill()
	toast_tw = create_tween()
	toast_tw.tween_property(toast_box, "position:y", scene_top + 110, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	toast_tw.tween_interval(secs)
	toast_tw.tween_property(toast_box, "modulate:a", 0.0, 0.4)
	toast_tw.tween_callback(toast_box.hide)


## 모달 팝업. rows: 문자열 또는 [왼쪽, 오른쪽, (색)]. buttons: [[글자, Callable], ...]
func _popup(title: String, rows: Array, buttons: Array) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.08, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_root.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(cc)
	var wp := _window(title)
	var panel: PanelContainer = wp[0]
	panel.custom_minimum_size = Vector2(290, 0)
	cc.add_child(panel)
	var v: VBoxContainer = wp[2]
	(wp[1] as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for r in rows:
		if r is Array:
			var h := HBoxContainer.new()
			var a := Label.new()
			a.text = str(r[0])
			a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			a.add_theme_color_override("font_color", Color(UI_SUB))
			h.add_child(a)
			a.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			if r[1] is Control:
				(r[1] as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
				h.add_child(r[1])
				v.add_child(h)
				continue
			var b := Label.new()
			b.text = str(r[1])
			b.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			if r.size() > 2:
				b.add_theme_color_override("font_color", r[2])
			h.add_child(b)
			v.add_child(h)
		elif r is Dictionary:
			var sl := _label(r["text"], int(r["size"]), r["color"], 1)
			sl.add_theme_color_override("font_shadow_color", Color("#b07a10"))
			sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(sl)
		else:
			var l := Label.new()
			l.text = str(r)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(250, 0)
			v.add_child(l)
	var bh: BoxContainer = VBoxContainer.new() if buttons.size() > 2 else HBoxContainer.new()
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.add_theme_constant_override("separation", 8)
	v.add_child(bh)
	for bt in buttons:
		var btn := Button.new()
		btn.text = bt[0]
		btn.custom_minimum_size = Vector2(110, 38)
		btn.pressed.connect(_popup_pressed.bind(dim, bt[1]))
		_juice(btn)
		bh.add_child(btn)
	popup_dim = dim
	dim.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(dim, "modulate:a", 1.0, 0.2)


func _popup_pressed(dim: Control, cb: Callable) -> void:
	dim.queue_free()
	if popup_dim == dim:
		popup_dim = null
	cb.call()


## 설정: 왼쪽 벽에 붙어 위에서 내려오는 작은 메뉴. 바깥을 누르면 닫힌다
var settings_menu: Control
var sound_panel: Control


func _open_settings() -> void:
	_close_sheet()
	if settings_menu != null and not is_instance_valid(settings_menu):
		settings_menu = null
	if settings_menu != null:
		_close_settings()
		return
	play("click")
	var catcher := Control.new()        # 바깥을 누르면 닫기
	catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
	catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	catcher.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			_close_settings())
	ui_root.add_child(catcher)
	settings_menu = catcher
	popup_dim = catcher              # 자동 테스트와 다른 창 닫기 처리가 같은 방식으로 다루게
	var clip := Control.new()        # 위에서 아래로 펼쳐지게 잘라 보이는 틀
	clip.clip_contents = true
	clip.position = Vector2(0, scene_top)
	catcher.add_child(clip)
	var panel := PanelContainer.new()
	var st := _sb(UI_CREAM, UI_NAVY, 2, 0, 0, 6)
	st.corner_radius_top_left = 0
	st.corner_radius_top_right = 0
	st.corner_radius_bottom_left = 0
	st.border_width_left = 0
	st.border_width_top = 0
	st.content_margin_left = 4
	st.content_margin_right = 4
	st.content_margin_top = 4
	st.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", st)
	clip.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	panel.add_child(v)
	for it in [["장사 기록", func(): _close_settings(); _toggle_sheet("stats")],
			["소리 설정  ▸", _toggle_sound_panel],
			["처음부터 다시", func(): _close_settings(); _ask_reset()],
			["저장 슬롯 선택", func(): _close_settings(); _return_to_slots()]]:
		var b := Button.new()
		b.text = String(it[0])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(150, 34)
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_color_override("font_color", Color(UI_NAVY))
		b.add_theme_color_override("font_hover_color", Color(UI_NAVY))
		b.add_theme_color_override("font_pressed_color", Color(UI_NAVY))
		for sn in [["normal", UI_CREAM], ["hover", "#f3e6c8"], ["pressed", "#ecd9b0"]]:
			var bs := _sb(String(sn[1]), String(sn[1]), 0, 4, 0, 4)
			bs.content_margin_left = 10      # 글자는 왼쪽 정렬, 벽에서 살짝 띄움
			b.add_theme_stylebox_override(String(sn[0]), bs)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.pressed.connect(it[1])
		v.add_child(b)
		if b.text.begins_with("소리"):
			b.set_meta("sound_btn", true)
	var sz := panel.get_combined_minimum_size()
	clip.size = Vector2(sz.x, 0)
	panel.size = sz
	var tw := create_tween()
	tw.tween_property(clip, "size:y", sz.y, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	catcher.set_meta("menu_w", sz.x)
	catcher.set_meta("menu_v", v)


func _close_settings() -> void:
	if settings_menu == null or not is_instance_valid(settings_menu):
		settings_menu = null
		return
	if popup_dim == settings_menu:
		popup_dim = null
	settings_menu.queue_free()
	settings_menu = null
	sound_panel = null
	_save_game()


## 소리 설정을 누르면 메뉴 오른쪽으로 삐죽 나오는 슬라이더 판
func _toggle_sound_panel() -> void:
	play("click")
	if sound_panel != null:
		sound_panel.queue_free()
		sound_panel = null
		return
	var v: VBoxContainer = settings_menu.get_meta("menu_v")
	var sbtn: Button
	for b in v.get_children():
		if b.has_meta("sound_btn"):
			sbtn = b
	var panel := PanelContainer.new()
	var st := _sb(UI_CREAM, UI_NAVY, 2, 0, 0, 6)
	st.corner_radius_top_left = 0
	st.corner_radius_bottom_left = 0
	st.border_width_left = 0
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", st)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	settings_menu.add_child(panel)
	sound_panel = panel
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 6)
	panel.add_child(g)
	for row in [["배경음악", "music"], ["효과음", "sfx"]]:
		var l := Label.new()
		l.text = String(row[0])
		l.add_theme_color_override("font_color", Color(UI_NAVY))
		g.add_child(l)
		var sl := HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		sl.value = music_vol if row[1] == "music" else sfx_vol
		sl.custom_minimum_size = Vector2(96, 24)
		sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_style_slider(sl)
		var which: String = row[1]
		sl.value_changed.connect(func(val: float):
			if which == "music":
				music_vol = val
				_play_bgm()
			else:
				sfx_vol = val)
		sl.drag_ended.connect(func(_c: bool):
			if which == "sfx":
				play("coin"))           # 효과음 크기를 들어 볼 수 있게
		g.add_child(sl)
	var x0: float = float(settings_menu.get_meta("menu_w"))
	panel.position = Vector2(x0 - 2, scene_top + sbtn.position.y - 4)
	panel.scale = Vector2(0.0, 1.0)
	var tw := create_tween()
	tw.tween_property(panel, "scale:x", 1.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _style_slider(sl: HSlider) -> void:
	var track := _sb("#e6d6b4", UI_NAVY, 2, 0, 0, 4)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	sl.add_theme_stylebox_override("slider", track)
	var fill := _sb("#5fb0f0", UI_NAVY, 2, 0, 0, 4)
	fill.content_margin_top = 4
	fill.content_margin_bottom = 4
	sl.add_theme_stylebox_override("grabber_area", fill)
	sl.add_theme_stylebox_override("grabber_area_highlight", fill)
	var dot := _dot_tex(Color("#ffd447"))
	sl.add_theme_icon_override("grabber", dot)
	sl.add_theme_icon_override("grabber_highlight", dot)


## 슬라이더 점: 노란 동그라미에 진한 테두리 (16×16)
func _dot_tex(col: Color) -> Texture2D:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var d := Vector2(x + 0.5 - 8.0, y + 0.5 - 8.0).length()
			if d <= 7.0:
				img.set_pixel(x, y, Color(UI_NAVY) if d > 5.2 else (col.lightened(0.4) if (x < 7 and y < 7) else col))
	return ImageTexture.create_from_image(img)


func _return_to_slots() -> void:
	_save_game()
	get_tree().root.set_meta("save_slot", 0)
	get_tree().reload_current_scene()


func _ask_reset() -> void:
	_popup("처음부터 다시?", ["슬롯 %d의 진행만 초기화됩니다.\n다른 슬롯은 유지됩니다." % active_slot], [["취소", _noop], ["처음부터", _do_reset]])


func _do_reset() -> void:
	if active_slot == 0:
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	if owner_nick != "":     # 처음부터 다시 해도 이름과 사장님은 그대로
		get_tree().root.set_meta("new_owner", {"name": owner_nick, "look": owner_look})
	get_tree().reload_current_scene()


## 슬롯을 누르면: 이름을 정한 슬롯은 바로 시작, 아니면 이름과 사장님(남자·여자)부터 정한다
func _press_slot(slot: int) -> void:
	var path := "user://save_slot_%d.json" % slot
	if FileAccess.file_exists(path):
		var data = JSON.parse_string(FileAccess.get_file_as_string(path))
		if data is Dictionary and String(data.get("owner_nick", "")) != "":
			_select_slot(slot)
			return
	_ask_owner(slot)


func _ask_owner(slot: int) -> void:
	play("click")
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.08, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_root.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(cc)
	var wp := _window("슬롯 %d · 새 가게" % slot)
	var panel: PanelContainer = wp[0]
	panel.custom_minimum_size = Vector2(290, 0)
	cc.add_child(panel)
	(wp[1] as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var v: VBoxContainer = wp[2]
	v.add_theme_constant_override("separation", 10)
	v.add_theme_constant_override("separation", 12)
	# 성별: 흰 네모 안에 사장님 그림, 양옆 화살표로 남자 ↔ 여자
	var pick := {"look": "man"}
	var sel := HBoxContainer.new()
	sel.alignment = BoxContainer.ALIGNMENT_CENTER
	sel.add_theme_constant_override("separation", 10)
	v.add_child(sel)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _sb("#fffdf6", UI_NAVY, 2, 6, 0, 4))
	box.custom_minimum_size = Vector2(96, 112)
	var bv := VBoxContainer.new()
	bv.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(bv)
	var face := TextureRect.new()
	face.texture = tex["owner_man_0"]
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.custom_minimum_size = Vector2(48, 72)
	bv.add_child(face)
	var gl := Label.new()
	gl.text = "남자"
	gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gl.add_theme_color_override("font_color", Color(UI_NAVY))
	bv.add_child(gl)
	var flip := func():
		pick["look"] = "woman" if pick["look"] == "man" else "man"
		face.texture = tex["owner_%s_0" % pick["look"]]
		gl.text = "남자" if pick["look"] == "man" else "여자"
		play("click")
	for side in [true, false]:      # 왼쪽 화살표, 오른쪽 화살표
		var ab := TextureButton.new()
		ab.texture_normal = tex["mi_arrow"]
		ab.flip_h = side
		ab.ignore_texture_size = true
		ab.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		ab.custom_minimum_size = Vector2(30, 42)
		ab.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ab.pressed.connect(flip)
		_juice(ab)
		sel.add_child(ab)
		if side:
			sel.add_child(box)
	# 이름: "사장님 이름 [    ] 🎲"
	var nh := HBoxContainer.new()
	nh.alignment = BoxContainer.ALIGNMENT_CENTER
	nh.add_theme_constant_override("separation", 6)
	v.add_child(nh)
	var l1 := Label.new()
	l1.text = "사장님 이름"
	l1.add_theme_color_override("font_color", Color(UI_NAVY))
	nh.add_child(l1)
	var le := LineEdit.new()
	le.max_length = 6
	le.custom_minimum_size = Vector2(104, 30)
	le.alignment = HORIZONTAL_ALIGNMENT_CENTER
	le.add_theme_font_size_override("font_size", 16)
	le.add_theme_color_override("font_color", Color(UI_NAVY))
	le.add_theme_stylebox_override("normal", _sb("#fffdf6", UI_NAVY, 2, 3, 0, 3))
	le.add_theme_stylebox_override("focus", _sb("#fffdf6", UI_BLUE, 2, 3, 0, 3))
	nh.add_child(le)
	var dice := TextureButton.new()
	dice.texture_normal = tex["mi_dice"]
	dice.ignore_texture_size = true
	dice.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	dice.custom_minimum_size = Vector2(30, 30)
	dice.pressed.connect(func():
		var nm: String = le.text
		while nm == le.text:
			nm = OWNER_NAMES.pick_random()
		le.text = nm
		play("pop"))
	_juice(dice)
	nh.add_child(dice)
	var warn := Label.new()
	warn.text = " "
	warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warn.add_theme_color_override("font_color", Color("#e0453a"))
	v.add_child(warn)
	var bh := HBoxContainer.new()
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.add_theme_constant_override("separation", 8)
	v.add_child(bh)
	var cancel := Button.new()
	cancel.text = "취소"
	cancel.custom_minimum_size = Vector2(110, 38)
	cancel.pressed.connect(func():
		play("click")
		dim.queue_free())
	_juice(cancel)
	bh.add_child(cancel)
	var ok := Button.new()
	ok.text = "시작!"
	ok.custom_minimum_size = Vector2(110, 38)
	var go := func():
		var nm := le.text.strip_edges()
		if nm == "":
			warn.text = "이름을 적어 주세요"
			play("fail")
			le.grab_focus()
			return
		get_tree().root.set_meta("new_owner", {"name": nm, "look": pick["look"]})
		_select_slot(slot)
	ok.pressed.connect(go)
	le.text_submitted.connect(func(_t): go.call())
	_juice(ok)
	bh.add_child(ok)
	dim.set_meta("owner_edit", le)
	dim.modulate.a = 0.0
	create_tween().tween_property(dim, "modulate:a", 1.0, 0.2)
	owner_dlg = dim


func _test_owner_dlg() -> void:
	await get_tree().create_timer(0.8).timeout
	_ask_owner(1)
	await get_tree().create_timer(0.8).timeout
	var btns := owner_dlg.find_children("*", "TextureButton", true, false)
	(btns[1] as TextureButton).pressed.emit()       # 오른쪽 화살표 → 여자
	await get_tree().create_timer(0.6).timeout
	(btns[2] as TextureButton).pressed.emit()       # 주사위
	var le: LineEdit = owner_dlg.get_meta("owner_edit")
	print("AT 이름창 이름=%s" % le.text)
	print("AT 이름창: 열림=%s 오프닝음악=%s 게임음악=%s" % [is_instance_valid(owner_dlg), title_bgm.playing, bgm_player.playing])


func _select_slot(slot: int) -> void:
	get_tree().root.set_meta("save_slot", slot)
	get_tree().reload_current_scene()


func _slot_text(slot: int) -> String:
	var path := "user://save_slot_%d.json" % slot
	if not FileAccess.file_exists(path):
		return "슬롯 %d · 처음부터" % slot
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		return "슬롯 %d · 저장 오류" % slot
	var nk := String(data.get("owner_nick", ""))
	return "슬롯 %d · %s%d일차 · %s원" % [slot, (nk + " 사장님 · ") if nk != "" else "", int(data.get("day", 1)), fmt(int(data.get("money", 500)))]


# ================= 타이틀 / 하루 흐름 =================

# 오프닝: 하늘 아래 구멍가게 → 편의점 → 중형마트 → 대형마트 → 백화점 거리를 사람이 계속 걸어간다 (옆에서 본 2D)
const TITLE_STREET_Y := 150.0     # 거리 그림 맨 위 (화면 y)
const TITLE_STREET_W := 1404.0    # 거리 그림 한 바퀴 너비 (702칸 × 2배)
const TITLE_SPEED := 32.0         # 거리가 흘러가는 속도 (화면 칸/초)
# 간판 글자: [글자, 가운데 x, 가운데 y, 크기, 색] (그림 좌표 = 화면의 절반)
const TITLE_SIGNS := [["구멍가게", 52, 79, 16, "#7a4426"], ["편의점", 157, 62, 16, "#3d8a3d"], ["중형마트", 285, 53, 16, "#ffffff"],
	["대형마트", 449, 42, 32, "#ffffff"], ["백화점", 623, 26.5, 16, "#ffd447"]]
var title_street: Control
var title_walkers: Array = []     # [TextureRect, 그림 이름 앞부분, 걸음 박자 어긋남]
var title_clouds: Array = []


func _build_title() -> void:
	var bgc := Control.new()
	bgc.set_anchors_preset(Control.PRESET_FULL_RECT)
	bgc.mouse_filter = Control.MOUSE_FILTER_STOP
	bgc.clip_contents = true
	ui_root.add_child(bgc)
	title_box = bgc
	# 하늘 (위는 진한 하늘색, 아래로 갈수록 연하게)
	var sky := TextureRect.new()
	var gt := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color("#6fb4ee"))
	gr.set_color(1, Color("#cfe9fb"))
	gt.gradient = gr
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 64
	sky.texture = gt
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.stretch_mode = TextureRect.STRETCH_SCALE
	sky.position = Vector2.ZERO
	sky.size = Vector2(W, TITLE_STREET_Y + 240)
	bgc.add_child(sky)
	title_clouds.clear()
	for k in 4:
		var cl := TextureRect.new()
		cl.texture = tex["title_cloud%d" % (k % 2)]
		cl.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		cl.size = cl.texture.get_size() * 2.0
		cl.position = Vector2(k * 110.0 + 20.0, 24.0 + float((k * 53) % 120))
		cl.modulate.a = 0.9
		bgc.add_child(cl)
		title_clouds.append(cl)
	# 거리 (같은 그림 두 장을 이어 붙여 끝없이 흘린다)
	title_street = Control.new()
	title_street.position = Vector2(0, TITLE_STREET_Y)
	title_street.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bgc.add_child(title_street)
	for k in 2:
		var st := TextureRect.new()
		st.texture = tex["title_street"]
		st.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		st.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		st.size = st.texture.get_size() * 2.0
		st.position = Vector2(k * TITLE_STREET_W, 0)
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_street.add_child(st)
		for sg in TITLE_SIGNS:
			var l := _label(String(sg[0]), int(sg[3]), Color(String(sg[4])), 0)
			l.size = Vector2(160, float(sg[3]) + 4.0)
			l.position = Vector2(float(sg[1]) * 2.0 - 80.0, float(sg[2]) * 2.0 - l.size.y / 2.0)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			st.add_child(l)
	# 걸어가는 사람들 (거리가 왼쪽으로 흐르니 오른쪽으로 걷는 것처럼 보인다)
	title_walkers.clear()
	for wk in [["cust_student1", 120.0, 0.0], ["cust_kid2", 160.0, 0.5], ["cust_girl1", 58.0, 0.25]]:
		var wr := TextureRect.new()
		wr.texture = tex[String(wk[0]) + "_side_0"]
		wr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		wr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		wr.size = Vector2(32, 48)
		wr.position = Vector2(float(wk[1]), TITLE_STREET_Y + 2.0 * 125.0 - 48.0)
		wr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bgc.add_child(wr)
		title_walkers.append([wr, String(wk[0]), float(wk[2])])
	# 제목
	var t1 := _label("구멍가게", 48, Color("#ffe27a"), 10)
	t1.position = Vector2(0, 30)
	t1.size = Vector2(W, 56)
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bgc.add_child(t1)
	var t2 := _label("키 우 기", 32, Color("#ff8fb1"), 7)
	t2.position = Vector2(0, 86)
	t2.size = Vector2(W, 38)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bgc.add_child(t2)
	# 아래: 슬롯 버튼 자리 (차도 아래 어두운 바닥)
	var floor_r := ColorRect.new()
	floor_r.color = Color("#2a2438")
	floor_r.position = Vector2(0, TITLE_STREET_Y + 300.0)
	floor_r.size = Vector2(W, 640.0 - TITLE_STREET_Y - 300.0 + 40.0)
	floor_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bgc.add_child(floor_r)
	var sub := _label("불량식품 하나로 시작해서 백화점까지!", 16, Color("#fff3dc"), 3)
	sub.position = Vector2(0, TITLE_STREET_Y + 306.0)
	sub.size = Vector2(W, 18)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bgc.add_child(sub)
	for slot in [1, 2]:
		var btn := Button.new()
		btn.text = _slot_text(slot)
		btn.add_theme_font_size_override("font_size", 16)
		btn.position = Vector2(20, TITLE_STREET_Y + 332.0 + (slot - 1) * 52)
		btn.size = Vector2(320, 46)
		btn.pressed.connect(_press_slot.bind(slot))
		_juice(btn)
		bgc.add_child(btn)
	var off := _label("오프라인 판매 보상 · 최대 2시간", 16, Color("#cdb8d6"), 0)
	off.position = Vector2(0, 590)
	off.size = Vector2(W, 16)
	off.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bgc.add_child(off)
	var ver := _label("프로토타입 v0.4", 16, Color("#8d8291"), 0)
	ver.position = Vector2(0, 614)
	ver.size = Vector2(W, 16)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bgc.add_child(ver)


func _update_title() -> void:
	if title_box == null or title_street == null:
		return
	title_street.position.x = -fmod(anim_t * TITLE_SPEED, TITLE_STREET_W)
	for wk in title_walkers:
		var wr: TextureRect = wk[0]
		var f := int((anim_t + float(wk[2])) * 5.0) % 2
		wr.texture = tex[String(wk[1]) + "_side_%d" % f]
		wr.position.y = TITLE_STREET_Y + 2.0 * 125.0 - 48.0 - (2.0 if f == 1 else 0.0)
	for k in title_clouds.size():
		var cl: TextureRect = title_clouds[k]
		cl.position.x -= get_process_delta_time() * (6.0 + k * 2.0)
		if cl.position.x < -cl.size.x:
			cl.position.x = W + 10.0


func _start_game() -> void:
	if title_box:
		var tb := title_box
		title_box = null
		title_street = null
		_play_bgm()     # 오프닝 음악 → 게임 음악
		var tw := create_tween()
		tw.tween_property(tb, "modulate:a", 0.0, 0.3)
		tw.tween_callback(tb.queue_free)
	if not pending_offline.is_empty():
		var o := pending_offline
		pending_offline = {}
		play("jingle")
		_popup("어서 와요!", [
			"자리를 비운 %s 동안\n%s이 가게를 지켰어요." % [_dur_text(float(o["secs"])), owner_name()] if owner_look != "" else "자리를 비운 %s 동안\n할머니가 가게를 지켰어요." % _dur_text(float(o["secs"])),
			["판매한 상품", "%d개" % int(o["sold"])],
			["번 돈", "+%s원" % fmt(o["earned"]), Color("#c07a10")]],
			[["고마워요 %s!" % owner_name(), _begin_day]])
	else:
		_begin_day()


func _begin_day() -> void:
	phase = "open"
	if stage == 4: mall.enter()
	_set_weather()
	if outdoor != null:
		outdoor.weather = event_id
		if day_t > 1.0:      # 하루 중간에 불러왔으면 웅덩이·눈을 그만큼 채워 둔다
			outdoor.warm_up(day_t)
	var e := _event()
	if day_t < 1.0:
		play("bell")
		if day > 1:
			_toast("%d일차 · %s" % [day, e["name"]], 1.8, e["icon"])
	_refresh_all()


func _show_summary() -> void:

	phase = "summary"
	_close_sheet()
	play("jingle")
	_save_game()
	var sold: Dictionary = ds["sold"]
	var best_id := ""
	for id in sold:
		if best_id == "" or int(sold[id]) > int(sold[best_id]):
			best_id = id
	var served: int = ds["served"]
	var missed: int = ds["missed"]
	var miss_rate := float(missed) / maxf(1.0, float(served + missed))
	var stars := 3 if miss_rate < 0.05 else (2 if miss_rate < 0.15 else 1)
	var star_txt := "★".repeat(stars) + "☆".repeat(3 - stars)
	var profit: int = int(ds["sales"]) - int(ds["spent"]) - int(ds.get("ad", 0))
	var rv_n: int = int(ds.get("rv_n", 0))
	var rv_avg: float = float(ds.get("rv_sum", 0)) / maxf(1.0, float(rv_n)) if rv_n > 0 else 5.0
	var best_name: String = _item(best_id)["name"] if best_id != "" else "-"
	var margin := 100.0 * profit / maxf(1.0,float(ds["sales"]))
	var contest := "다음 대회까지 %d개월" % (3-day%3)
	if day % 3 == 0:
		var rank := 0 if served < 30 else (1 if margin >= 50 else (2 if margin >= 35 else (3 if margin >= 20 else 0)))
		var award := int([0,10,6,3][rank])
		if last_contest < day:
			last_contest = day
			gems += award
			_save_game()
		contest = "%d등 · 다이아 +%d" % [rank,award] if rank else "순위 밖"
	_popup("%d일차 장사 끝!" % day, [
		["순이익률 %.1f%%" % margin, contest],
		{"text": star_txt, "size": 32, "color": Color("#ffc21a")},
		["매출", "%s원" % fmt(ds["sales"]), Color("#c07a10")],
		["발주 비용", "-%s원" % fmt(ds["spent"])],
		["홍보비", ("-%s원" % fmt(ds.get("ad", 0))) if int(ds.get("ad", 0)) > 0 else "0원"],
		["순이익", "%s원" % fmt(profit), Color("#2f9a55") if profit >= 0 else Color("#d8453a")],
		["받은 손님", "%d명" % served],
		["돌아간 손님", "%d명" % missed, Color("#d8453a") if missed > 0 else Color(UI_TEXT)],
		["평판", _star_row(rep_avg(), 12, true)],
		["오늘 리뷰", "%d개 · 평균 %.1f점" % [rv_n, rv_avg] if rv_n > 0 else "없음", Color("#2f9a55") if rv_avg >= 3.5 else Color("#d8453a")],
		["가장 많이 팔린 상품", best_name]],
		[["다음 날 장사 시작", _next_day]])


func _next_day() -> void:
	day += 1
	day_t = 0.0
	_reset_day_stats()
	if stage != 4: _charge_ads()
	event_id = _pick_event(day)      # 계절에 맞는 날씨만
	if autotest:
		for wx in ["rain", "snow"]:
			if wx in OS.get_cmdline_user_args():
				event_id = wx
	if autotest:
		print("AT 날짜 %d일차 = %d년 %d월 %s, 날씨 %s" % [day, year_of(day), month_of(day), season_of(day), event_id])
	spawn_t = 0.5
	_save_game()
	_begin_day()


func _dur_text(secs: float) -> String:
	var m := int(secs / 60.0)
	if m >= 60:
		return "%d시간 %d분" % [m / 60, m % 60]
	return "%d분" % maxi(1, m)


# ================= 저장 =================

static func fmt(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	var c := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		c += 1
		if c % 3 == 0 and i > 0:
			out = "," + out
	return ("-" if n < 0 else "") + out


func _save_game() -> void:
	if autotest or active_slot == 0:
		return
	# 배송 중인 상품은 도착한 것으로 저장
	var st := stock.duplicate()
	for id in pending:
		st[id] = mini(max_stock(), int(st[id]) + int(pending[id]))
	var data := {"money": money, "stock": st, "unlocked": unlocked, "upg": upg, "day": day, "day_t": day_t,
		"tenants": tenants, "mall_level": mall.level,
		"brands":mall.brands, "declined":mall.declined,
		"gems": gems, "visits": visits, "expert": expert, "last_contest": last_contest, "refused_day": refused_day,
		"ds": ds, "totals": totals, "best_day": best_day, "promoted": promoted, "stage": stage + 1 if going_mart else stage, "corners": corners_open, "rep": rep, "reviews": reviews, "reviews_total": reviews_total, "owner_look": owner_look, "owner_nick": owner_nick,
		"event_id": event_id, "music_vol": music_vol, "sfx_vol": sfx_vol, "ads": ads, "ts": Time.get_unix_time_from_system(), "ver": 4}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


## 불러오기. 자리를 비운 동안의 판매 결과를 돌려준다.
func _load_game() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(data) != TYPE_DICTIONARY or int(data.get("ver", 0)) < 4:
		return {}   # 예전 버전 저장은 새 구조와 맞지 않아 새로 시작
	money = int(data.get("money", money))
	tenants = data.get("tenants",{})
	mall.brands = data.get("brands",{})
	mall.declined = data.get("declined",{})
	if not data.has("brands"):
		var old := tenants
		tenants = {}
		for k in old:
			tenants[str(int(k)/4*6+int(k)%4)] = old[k]
	gems = int(data.get("gems",3))
	visits = data.get("visits",{})
	expert = bool(data.get("expert",false))
	last_contest = int(data.get("last_contest",0))
	refused_day = int(data.get("refused_day",0))
	day = int(data.get("day", 1))
	day_t = float(data.get("day_t", 0.0))
	promoted = bool(data.get("promoted", false))
	stage = int(data.get("stage", 1 if promoted else 0))
	if stage == 3 and not tenants.is_empty(): stage = 4
	mall.level = clampi(int(data.get("mall_level",0)),0,2)
	rep = float(data.get("rep", 60.0))
	reviews = []
	reviews_total = int(data.get("reviews_total", 0))
	owner_look = String(data.get("owner_look", ""))
	owner_nick = String(data.get("owner_nick", ""))
	for rv in data.get("reviews", []):
		if rv is Dictionary:
			reviews.append({"s": int(rv.get("s", 3)), "t": str(rv.get("t", "")), "n": str(rv.get("n", "손님")), "d": int(rv.get("d", 1)), "look": str(rv.get("look", "office"))})
	promoted = stage >= 1
	var cs: Dictionary = data.get("corners", {})
	for k in cs:
		corners_open[k] = bool(cs[k])
	best_day = int(data.get("best_day", 0))
	event_id = str(data.get("event_id", "sunny"))
	if not event_id in ["sunny", "cloudy", "rain", "snow"]:
		event_id = "snow" if event_id == "cold" else "sunny"     # 예전 저장의 행사(무더위·개학날 등)는 맑음으로
	var old_on := bool(data.get("sound_on", true))   # 예전 저장은 소리 설정이 하나였다
	var dv := 0.8 if old_on else 0.0
	music_vol = clampf(float(data.get("music_vol", dv if bool(data.get("music_on", old_on)) else 0.0)), 0.0, 1.0)
	sfx_vol = clampf(float(data.get("sfx_vol", dv if bool(data.get("sfx_on", old_on)) else 0.0)), 0.0, 1.0)
	for k in data.get("stock", {}):
		if stock.has(k):
			stock[k] = int(data["stock"][k])
	for k in data.get("unlocked", {}):
		if unlocked.has(k):
			unlocked[k] = bool(data["unlocked"][k])
	if stage == 1 and not unlocked["cvpen"]:
		unlocked["cvpen"] = true          # 편의점 상품이 바뀌기 전 저장: 새 편의점 시작 상품
		stock["cvpen"] = 10
	for k in data.get("upg", {}):
		if upg.has(k):
			upg[k] = int(data["upg"][k])
	for k in data.get("ads", {}):
		if ads.has(k):
			ads[k] = bool(data["ads"][k])
	for k in data.get("totals", {}):
		if totals.has(k):
			totals[k] = int(data["totals"][k])
	var d: Dictionary = data.get("ds", {})
	for k in ["sales", "spent", "ad", "served", "missed"]:
		ds[k] = int(d.get(k, 0))
	var sold: Dictionary = d.get("sold", {})
	for k in sold:
		(ds["sold"] as Dictionary)[k] = int(sold[k])
	if day_t >= DAY_LEN:
		day_t = DAY_LEN - 1.0

	if stage == 4:
		ds["mall"] = int(d.get("mall",0))
		for k in ads: ads[k] = false
		return {}
	# 자리를 비운 동안: 평소의 30% 속도로 재고가 팔린다 (최대 2시간)
	var ts := float(data.get("ts", 0.0))
	var secs := minf(OFFLINE_CAP, Time.get_unix_time_from_system() - ts)
	if ts <= 0.0 or secs < 60.0:
		return {}
	var n := int(secs / spawn_interval() * 0.3)
	var sold_n := 0
	var earned := 0
	for i in mini(n, 3000):
		var total := 0.0
		for it in ITEMS:
			if unlocked[it["id"]] and _available(it) and int(stock[it["id"]]) > 0:
				total += float(it["weight"])
		if total <= 0.0:
			break
		var r := randf() * total
		for it in ITEMS:
			var id: String = it["id"]
			if unlocked[id] and _available(it) and int(stock[id]) > 0:
				r -= float(it["weight"])
				if r <= 0.0:
					stock[id] = int(stock[id]) - 1
					earned += int(it["price"])
					sold_n += 1
					break
	if sold_n == 0:
		return {}
	money += earned
	totals["sales"] = int(totals["sales"]) + earned
	_save_game() # 보상 즉시 기록: 재실행해 같은 시간을 중복 수령하지 않도록 한다.
	return {"secs": secs, "sold": sold_n, "earned": earned}


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		_save_game()


# ================= 자동 플레이 테스트 =================
# 0.6s 시작 → 불량식품이 팔림 → 4s 재고 2개로 줄이고 발주(택배 확인)
# → 12s 돈 지급 후 상품을 하나씩 열고 업그레이드 → 저녁/밤 → 마감 정산 → 승급

const AT_TIMES := [0.6, 4.0, 12.0, 13.0, 24.0, 25.0, 26.0, 27.0, 28.0, 30.0, 36.0, 38.0]


## `-- autotest mart`: 중형마트에서 바로 시작 / `-- autotest tomart`: 편의점에서 승급해 넘어가는 과정까지
var at_mode := ""
const AT_MART_TIMES := [0.6, 3.0, 6.0, 9.0, 9.2, 9.4, 9.6, 13.0, 17.0, 20.0, 22.0, 28.0, 45.0, 50.0, 53.0, 56.0, 59.0, 62.0, 65.0, 68.0, 71.0]
const AT_TOMART_TIMES := [0.6, 3.0, 5.5]


func _setup_mart_test() -> void:
	var args := OS.get_cmdline_user_args()
	at_mode = "tomart" if "tomart" in args and not bool(get_tree().root.get_meta("at_mart", false)) else "mart"
	stage = 2 if at_mode == "mart" else 1
	if "big" in args:
		stage = 3
		upg["parking"] = 2
		upg["lane2"] = 1
		upg["selfpay"] = 2
		for cn in CORNERS:
			corners_open[cn["id"]] = true
	promoted = true
	for it in ITEMS:
		if not it.get("mart", false) or "big" in args:
			unlocked[it["id"]] = true
			stock[it["id"]] = 14
	money = 400000
	upg["delivery"] = 2
	upg["checkout"] = 2
	# 돈 흐름 측정: `-- autotest econ` (중형마트, 모든 코너·상품 열림) / `-- autotest econ cv` (편의점)
	if "econ" in args:
		at_mode = "econ"
		stage = 1 if "cv" in args else (3 if "big" in args else 2)
		money = 50000
		for it in ITEMS:
			if _available(it):
				unlocked[it["id"]] = true
				stock[it["id"]] = 20
		if stage >= 2:
			for cn in CORNERS:
				corners_open[cn["id"]] = true
		if "full" in args:
			# 막 승급한 중형마트: 승급비를 내고 남은 돈만 있고, 마트 상품·유료 코너는 닫힌 상태
			money = 20000
			corners_open = {}
			upg["parking"] = 0
			upg["lane2"] = 0
			upg["selfpay"] = 0
			if stage == 1:   # 막 승급한 편의점: 볼펜만 열림, 업그레이드 없음
				money = 5000
				_reset_items()
				for u in UPGRADES:
					upg[String(u["id"])] = 0
			if stage >= 3:   # 막 승급한 대형마트: 중형마트 것은 다 열려 있고 대형마트 것만 닫힘
				for cn in CORNERS:
					if not cn.get("big", false):
						corners_open[cn["id"]] = true
			for it in ITEMS:
				if it.get("big" if stage >= 3 else "mart", false):
					unlocked[it["id"]] = false
					stock[it["id"]] = 0
func _autotest_mart_step(i: int) -> void:
	if at_mode == "tomart":
		match i:
			0:
				_start_game()
			1:
				print("AT 승급 가능=%s" % can_promote())
				promote()
			2:
				if popup_dim != null:
					popup_dim.queue_free()
					popup_dim = null
				_enter_mart()
		return
	match i:
		0:
			_start_game()
			print("AT 마트 시작: 단계=%d 지도=%sx%s 카메라=%s" % [stage, MAP_W, MAP_H, cam.position])
		1:
			_open_corner("veg")
			for id in ["cabbage", "carrot", "jelly", "milk"]:
				unlock_item(id)
		2:
			_open_corner("meat")
			unlock_item("pork")
			order_all()
		3:
			# 손가락으로 매장을 아래로 끌어 위쪽(음료·정육)을 본다
			at_cam0 = cam.position
			_at_pan(0)
		4:
			_at_pan(1)
		5:
			_at_pan(2)
		6:
			_at_pan(3)
			get_tree().create_timer(0.3).timeout.connect(func(): print("AT 화면 끌기: %s -> %s" % [at_cam0, cam.position]))
		7:
			_cam_to(Vector2(9999, 0))
		8:
			_toggle_sheet("order")
		9:
			_close_sheet()
			_cam_to(Vector2(9999, 9999) if stage >= 3 else Vector2(0, 9999))   # 대형마트: 계산대 아래 주차장까지
			if "cars" in OS.get_cmdline_user_args():   # 차 들고 나는 장면 확인용: 한 대는 나가고 빈 칸 두 곳에 들어온다
				for k in cars.keys():
					if STALLS[k] >= 232:
						_leave_car(k)
						break
				var n := 0
				for k in 8:
					if not cars.has(k) and n < 2:
						_park_car(k, true)
						n += 1
				at_step = 99   # 카메라를 그대로 두고 지켜본다
			day_t = DAY_LEN * 0.86
		10:
			_cam_to(Vector2(9999, 420) if stage >= 3 else Vector2(0, 300))   # 대형마트: 계산대 위 셀프 계산대
			if "overview" in OS.get_cmdline_user_args():   # 매장 전체를 한 화면에 (배치 확인용)
				cam.zoom = Vector2(0.42, 0.42)
				cam.position = Vector2(-60, -120)
		11:
			print("AT 손님=%d 열린코너=%s 매출=%s" % [customers.size(), corners_open, ds["sales"]])
			print("AT 주차장 줄 보임=%s 차=%d 직원=%s %s" % [(upg_rows["parking"]["box"] as Control).visible, cars.size(), clerks.keys(), rep_text()])
		12:
			# 목록이 길어지도록 테스트 리뷰를 더 넣고(나쁜 리뷰 포함), 열어서 손가락으로 끌어 본다
			for k in 10:
				_review({"kind": KINDS[k % KINDS.size()], "item": _item("milk")}, [5, 1, 4, 2, 5][k % 5], (RV_SOLDOUT[0] % "우유") if k % 5 == 1 else RV_GOOD[k % RV_GOOD.size()].replace("%s", "우유"))
			_toggle_sheet("reviews")
			for k in 6:
				get_tree().create_timer(0.2 + k * 0.08).timeout.connect(_at_drag.bind(k))
			get_tree().create_timer(0.75).timeout.connect(func(): print("AT 리뷰 끌기: scroll=%d 최대=%s" % [sheet_sc.scroll_vertical, sheet_sc.get_v_scroll_bar().max_value]))
		13:
			_open_settings()
			get_tree().create_timer(0.8).timeout.connect(_toggle_sound_panel)   # 소리 슬라이더까지 열어 본다
		14:
			# 설정 창의 "장사 기록" 버튼을 눌러 본다
			for b in popup_dim.find_children("*", "Button", true, false):
				if (b as Button).text == "장사 기록":
					(b as Button).pressed.emit()
			print("AT 설정→기록: 시트=%s 보임=%s" % [sheet_page, sheet.visible])
			print("AT 리뷰 %d개 %s" % [reviews.size(), rep_text()])
		15:
			_toggle_sheet("upgrade")
		16:
			_toggle_sheet("ad")
		17:
			_toggle_sheet("order")
		18:
			_close_sheet()
			_show_summary()
		19:
			if popup_dim != null:
				popup_dim.queue_free()
				popup_dim = null
			_open_order_popup("milk")
		20:
			if popup_dim != null:
				popup_dim.queue_free()
				popup_dim = null
			_toast("돈 부족")
			for cu in customers:
				print("AT  손님 상태=%s 위치=%s 남은경로=%d 원함=%s 줄=%d" % [cu["state"], (cu["spr"] as Node2D).position, (cu["path"] as Array).size(), cu["item"]["id"], queue.find(cu)])


var at_cam0 := Vector2.ZERO


## 끝까지 플레이하는 봇: 5초마다 발주, 발주비 2만 원을 남기고 가장 싼 코너/상품부터 연다, 하루 끝 결산은 바로 넘긴다
var bot_t := 0.0
var bot_log := []


func _econ_bot(delta: float) -> void:
	bot_t += delta
	if phase == "summary":
		var opened := 0
		for it in ITEMS:
			if it.get("big" if stage >= 3 else "mart", false) and unlocked[it["id"]]:
				opened += 1
		print("AT %2d일차 끝: 돈=%7d 매출=%6d 발주비=%6d 손님=%d 놓침=%d 연상품=%d 코너=%d 주차장=%d %s" % [day, money, ds["sales"], ds["spent"], ds["served"], ds["missed"], opened, corners_open.size(), int(upg["parking"]), rep_text()] + " " + str(ds.get("miss_why", {})))
		if popup_dim != null:
			popup_dim.queue_free()
			popup_dim = null
		_next_day()
		return
	if fmod(bot_t, 5.0) < delta:
		order_all()
	if fmod(bot_t, 1.0) >= delta:
		return
	var best_cost := -1
	var best_id := ""
	var best_corner := false
	var cn := next_corner()
	if not cn.is_empty():
		best_cost = int(cn["cost"])
		best_id = cn["id"]
		best_corner = true
	for it in ITEMS:
		if _available(it) and _corner_open(it["id"]) and not unlocked[it["id"]] and (best_cost < 0 or int(it["unlock"]) < best_cost):
			best_cost = int(it["unlock"])
			best_id = it["id"]
			best_corner = false
	for uid in ["parking", "lane2", "selfpay"]:
		var costs: Array = _upgrade(uid)["costs"]
		if stage >= 3 and int(upg[uid]) < costs.size():
			var pc: int = costs[int(upg[uid])]
			if best_cost < 0 or pc < best_cost:
				best_cost = pc
				best_id = uid
				best_corner = false
	if best_id == "":
		print("AT 완료: %d일차 %.0f초에 전부 열림 (실제 시간 약 %.0f분)" % [day, day_t, bot_t / 60.0])
		for l in bot_log:
			print(l)
		get_tree().quit()
		return
	if money >= best_cost + 20000:
		if best_corner:
			_open_corner(best_id)
		elif best_id in ["parking", "lane2", "selfpay"]:
			buy_upgrade(best_id)
		else:
			unlock_item(best_id)
		bot_log.append("AT   %d일차 %3.0f초: %s 열기 (%s원)" % [day, day_t, best_id, fmt(best_cost)])


func _at_pan(k: int) -> void:
	var ys := [200.0, 260.0, 360.0, 460.0]
	if k == 0 or k == 3:
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_LEFT
		m.pressed = k == 0
		m.button_mask = MOUSE_BUTTON_MASK_LEFT if k == 0 else 0
		m.position = Vector2(180, ys[k])
		m.global_position = m.position
		Input.parse_input_event(m)
	else:
		var mm := InputEventMouseMotion.new()
		mm.button_mask = MOUSE_BUTTON_MASK_LEFT
		mm.position = Vector2(180, ys[k])
		mm.global_position = mm.position
		mm.relative = Vector2(0, ys[k] - ys[k - 1])
		Input.parse_input_event(mm)


func _autotest(delta: float) -> void:
	at_t += delta
	if "title" in OS.get_cmdline_user_args():   # 오프닝 화면 확인용: 게임을 시작하지 않는다
		return
	if "upgsheet" in OS.get_cmdline_user_args() and at_t >= 2.0 and not has_meta("at_upg"):   # 구멍가게 확장 창 확인용
		set_meta("at_upg", true)
		_toggle_sheet("upgrade")
		print("AT 소리 배경음악=%.1f 효과음=%.1f" % [music_vol, sfx_vol])
	if at_mode == "econ":
		if at_step == 0 and at_t >= 0.6:
			_start_game()
			at_step = 1
		elif at_step > 0 and "full" in OS.get_cmdline_user_args():
			_econ_bot(delta)
		elif at_step > 0:
			if fmod(at_t, 5.0) < delta:
				order_all()                      # 부지런한 사람처럼 5초마다 발주
			if at_t >= 0.6 + DAY_LEN * at_step - 1.0:
				print("AT 경제 %d일차: 돈=%d 매출=%d 발주비=%d 손님=%d 놓침=%d" % [at_step, money, ds["sales"], ds["spent"], ds["served"], ds["missed"]])
				at_step += 1
		return
	if at_mode != "":
		var times: Array = AT_MART_TIMES if at_mode == "mart" else AT_TOMART_TIMES
		if at_step < times.size() and at_t >= float(times[at_step]):
			_autotest_mart_step(at_step)
			at_step += 1
		return
	if at_step < AT_TIMES.size() and at_t >= float(AT_TIMES[at_step]):
		_autotest_step(at_step)
		at_step += 1
	if phase == "summary" and popup_dim != null:
		if at_sum_t < 0.0:
			at_sum_t = at_t
		elif at_t - at_sum_t > 2.5:
			at_sum_t = -1.0
			popup_dim.queue_free()
			popup_dim = null
			_next_day()
			event_id = "rain"
			_set_weather()
			at_promote_t = at_t + 6.0
	if at_promote_t > 0.0 and at_t >= at_promote_t:
		at_promote_t = -1.0
		money += 120000
		promote()


func _at_drag(k: int) -> void:
	var r := sheet_sc.get_global_rect()
	var x := r.position.x + r.size.x - 40.0          # 오른쪽 발주 버튼 위
	var ys := [r.end.y - 30, r.end.y - 60, r.end.y - 110, r.end.y - 160, r.end.y - 200]
	if k == 0 or k == 5:
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_LEFT
		m.pressed = k == 0
		m.button_mask = MOUSE_BUTTON_MASK_LEFT if k == 0 else 0
		m.position = Vector2(x, ys[0 if k == 0 else 4])
		m.global_position = m.position
		Input.parse_input_event(m)
	else:
		var mm := InputEventMouseMotion.new()
		mm.button_mask = MOUSE_BUTTON_MASK_LEFT
		mm.position = Vector2(x, ys[k])
		mm.global_position = mm.position
		mm.relative = Vector2(0, ys[k] - ys[k - 1])
		Input.parse_input_event(mm)


func _autotest_step(i: int) -> void:
	match i:
		0:
			_start_game()
		1:
			stock["candy"] = 2
			money += 1000
			order_item("candy")
		2:
			money += 200000
			for uid in ["ramen", "drink", "pen", "icecream", "snack", "note", "eraser"]:
				_tap_fixture(uid)
		3:
			for uid in ["delivery", "delivery", "shelf", "checkout", "checkout", "staff"]:
				buy_upgrade(uid)
			order_all()
		4:
			_toggle_sheet("order")
			# 목록을 손가락으로 위로 끌어 본다 (버튼 위에서 시작)
			var at_money := money
			for k in 6:
				get_tree().create_timer(0.2 + k * 0.08).timeout.connect(_at_drag.bind(k))
			get_tree().create_timer(0.75).timeout.connect(func(): print("AT drag: scroll=%d active=%s money_same=%s max=%s page=%s s0=%s" % [sheet_sc.scroll_vertical, sheet_drag["active"], money == at_money, sheet_sc.get_v_scroll_bar().max_value, sheet_sc.get_v_scroll_bar().page, sheet_drag["s0"]]))
		5:
			_toggle_sheet("upgrade")
		6:
			toggle_ad("flyer")
			toggle_ad("sns")
			_toggle_sheet("ad")
		7:
			_open_settings()
		8:
			if popup_dim != null:
				popup_dim.queue_free()
				popup_dim = null
			day_t = DAY_LEN * 0.62
		9:
			day_t = DAY_LEN * 0.84
		10:
			day_t = DAY_LEN - 0.5
		11:
			if phase != "summary":
				_show_summary()


