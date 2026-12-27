extends RefCounted

const TABS := ["침실", "거실", "주방·욕실", "장식"]
const WINTER := [12,1,2]   # winter 가구는 이 달에만 판다

# GLB의 POSITION 경계에 노드 변환을 적용한 크기와 원점 기준 XZ 중심.
const BASE := {
	"bedding": {"name": "이불과 베개", "tab": 0, "price": 6000, "size": Vector3(3.1, 1.74, 2.3), "kind": "floor", "lift": 0.0},
	"nightstand": {"name": "협탁", "tab": 0, "price": 6000, "size": Vector3(1.35, 2.14, 1.33), "kind": "floor", "lift": 0.0, "off": Vector2(0, 0.065)},
	"desk": {"name": "책상", "tab": 0, "price": 24000, "size": Vector3(3.3, 2.35, 2.79), "kind": "floor", "lift": 0.0, "off": Vector2(0, -0.155)},
	"najang": {"name": "자개장", "tab": 0, "price": 27000, "size": Vector3(3.16, 3.92, 1.75), "kind": "floor", "lift": 0.0, "off": Vector2(0, 0.085)},
	"bookcase": {"name": "책장", "tab": 0, "price": 27000, "size": Vector3(2.4, 3.9, 1.08598), "kind": "floor", "lift": 0.0, "off": Vector2(0, 0.04299)},
	"wardrobe": {"name": "옷장", "tab": 0, "price": 50000, "size": Vector3(2.84, 3.98, 1.62), "kind": "floor", "lift": 0.0, "off": Vector2(0, 0.035)},
	"bed_single": {"name": "나무 침대", "tab": 0, "price": 50000, "size": Vector3(2.8, 2.4, 4.61), "kind": "floor", "lift": 0.0, "off": Vector2(0, -0.005)},
	"vanity": {"name": "화장대", "tab": 0, "price": 70000, "size": Vector3(2.6, 3.3, 2.475), "kind": "floor", "lift": 0.0, "off": Vector2(0, -0.0125)},
	"bed_double": {"name": "더블 침대", "tab": 0, "price": 100000, "size": Vector3(4.3, 2.4, 4.81), "kind": "floor", "lift": 0.0, "off": Vector2(0, -0.005)},
	"wardrobe_big": {"name": "대형 옷장", "tab": 0, "price": 140000, "size": Vector3(5.14, 4.28, 1.77), "kind": "floor", "lift": 0.0, "off": Vector2(0, 0.035)},
	"wardrobe_open": {"name": "오픈형 옷장", "tab": 0, "price": 160000, "size": Vector3(4.2, 4.1, 1.5), "kind": "floor", "lift": 0.0},
	"bed_navy": {"name": "남색 침대", "tab": 0, "price": 325000, "size": Vector3(3.1, 2.6, 4.81), "kind": "floor", "lift": 0.0, "off": Vector2(0, -0.005)},
	"bed_king": {"name": "킹 침대", "tab": 0, "price": 375000, "size": Vector3(5.2, 2.95, 5.41), "kind": "floor", "lift": 0.0, "off": Vector2(0, -0.005)},
	"bed_round": {"name": "원형 침대", "tab": 0, "price": 3000000, "size": Vector3(5.8, 2.55, 5.92), "kind": "floor", "lift": 0.0, "low": 0.1, "off": Vector2(0, -0.06)},

	"cushion": {"name": "방석", "tab": 1, "price": 600, "size": Vector3(1.5, 0.27, 1.5), "kind": "floor", "lift": 0.0},
	"stool": {"name": "스툴", "tab": 1, "price": 3000, "size": Vector3(1, 1.5, 1), "kind": "floor", "lift": 0.0},
	"fan": {"name": "선풍기", "tab": 1, "price": 5000, "size": Vector3(1.51, 2.355, 1), "kind": "floor", "lift": 0.0},
	"coffee_round": {"name": "원형 탁자", "tab": 1, "price": 15000, "size": Vector3(2.2, 0.8, 2.2), "kind": "floor", "lift": 0.0},
	"coffee_rect": {"name": "사각 탁자", "tab": 1, "price": 18000, "size": Vector3(3, 0.8, 1.6), "kind": "floor", "lift": 0.0},
	"crt": {"name": "브라운관 TV", "tab": 1, "price": 18000, "size": Vector3(2, 3.00976, 1.52), "kind": "floor", "lift": 0.0, "low": 0.00433, "off": Vector2(0, 0.06)},
	"shoecase": {"name": "신발장", "tab": 1, "price": 18000, "size": Vector3(4.36, 2.12, 1.27598), "kind": "floor", "lift": 0.0, "off": Vector2(0, 0.03799)},
	"bench": {"name": "벤치", "tab": 1, "price": 21000, "size": Vector3(2.7, 0.9, 1.05), "kind": "floor", "lift": 0.0},
	"armchair": {"name": "안락의자", "tab": 1, "price": 27000, "size": Vector3(2, 1.71279, 1.9), "kind": "floor", "lift": 0.0},
	"sofa2": {"name": "2인용 소파", "tab": 1, "price": 80000, "size": Vector3(4, 1.71279, 1.9), "kind": "floor", "lift": 0.0},
	"tv": {"name": "평면 TV", "tab": 1, "price": 90000, "size": Vector3(3.5, 2.94, 1.185), "kind": "floor", "lift": 0.0, "off": Vector2(0, 0.0675)},
	"sunbed": {"name": "선베드", "tab": 1, "price": 90000, "size": Vector3(1.7, 1.80904, 4.2), "kind": "floor", "lift": 0.0},
	"armchair_navy": {"name": "남색 안락의자", "tab": 1, "price": 120000, "size": Vector3(2.1, 1.71279, 2), "kind": "floor", "lift": 0.0},
	"coffee_marble": {"name": "대리석 탁자", "tab": 1, "price": 140000, "size": Vector3(3, 0.82766, 1.6), "kind": "floor", "lift": 0.0},
	"sofa_corner": {"name": "코너 소파", "tab": 1, "price": 190000, "size": Vector3(7, 1.71, 5.2), "kind": "floor", "lift": 0.0,
		"parts": [Rect2(-3.5, -2.6, 7, 1.94), Rect2(-3.5, -0.66, 1.94, 3.26)]},
	"sofa_navy": {"name": "남색 소파", "tab": 1, "price": 275000, "size": Vector3(5.6, 1.71279, 2), "kind": "floor", "lift": 0.0},
	"fireplace": {"name": "벽난로", "tab": 1, "price": 300000, "size": Vector3(3.6, 3.4, 1.3), "kind": "floor", "lift": 0.0},
	"fireplace_round": {"name": "원형 벽난로", "tab": 1, "price": 375000, "size": Vector3(2.4, 3.2, 2.4), "kind": "floor", "lift": 0.0},
	"sofa_curve": {"name": "반원형 소파", "tab": 1, "price": 450000, "size": Vector3(8.4, 1.72, 4.2), "kind": "floor", "lift": 0.0,
		"parts": [
			Rect2(-2, -2.1, 4, 0.5), Rect2(-3, -1.6, 6, 0.75),
			Rect2(-3.5, -0.85, 7, 0.65),
			Rect2(-3.85, -0.2, 2.95, 0.5), Rect2(0.9, -0.2, 2.95, 0.5),
			Rect2(-4.1, 0.3, 2.4, 0.8), Rect2(1.7, 0.3, 2.4, 0.8),
			Rect2(-4.2, 1.1, 2.1, 1), Rect2(2.1, 1.1, 2.1, 1),
		]},
	"billiard": {"name": "당구대", "tab": 1, "price": 600000, "size": Vector3(5, 1.504, 2.9), "kind": "floor", "lift": 0.0},
	"piano": {"name": "그랜드 피아노", "tab": 1, "price": 10000000, "size": Vector3(4.40506, 2.99851, 5.4), "kind": "floor", "lift": 0.0, "off": Vector2(-0.00253, 0)},

	"bapsang": {"name": "밥상", "tab": 2, "price": 4000, "size": Vector3(2.8, 1.094, 2.8), "kind": "floor", "lift": 0.0},
	"drying": {"name": "빨래 건조대", "tab": 2, "price": 5000, "size": Vector3(2.59, 1.6974, 1.28889), "kind": "floor", "lift": 0.0, "low": 0.0026},
	"sink_old": {"name": "낡은 싱크대", "tab": 2, "price": 15000, "size": Vector3(3, 2.50904, 1.67), "kind": "floor", "lift": 0.0, "off": Vector2(0, 0.035)},
	"toilet": {"name": "변기", "tab": 2, "price": 18000, "size": Vector3(1.2, 1.965, 1.8), "kind": "floor", "lift": 0.0},
	"basin": {"name": "세면대", "tab": 2, "price": 21000, "size": Vector3(1.9, 4, 1.2), "kind": "floor", "lift": 0.0},
	"kitchen_side": {"name": "보조 조리대", "tab": 2, "price": 27000, "size": Vector3(3, 1.87636, 1.6), "kind": "floor", "lift": 0.0},
	"kitchen_upper": {"name": "주방 상부장", "tab": 2, "price": 27000, "size": Vector3(6, 1.6, 0.9), "kind": "wall", "lift": 0.0, "low": 3.1},
	"dining2": {"name": "2인용 식탁", "tab": 2, "price": 50000, "size": Vector3(4.4, 1.84, 2), "kind": "floor", "lift": 0.0},
	"fridge": {"name": "냉장고", "tab": 2, "price": 60000, "size": Vector3(1.9, 3.6, 1.76393), "kind": "floor", "lift": 0.0, "off": Vector2(0, -0.00003)},
	"bath": {"name": "욕조", "tab": 2, "price": 75000, "size": Vector3(4, 1.3, 1.9), "kind": "floor", "lift": 0.0},
	"shower": {"name": "샤워 부스", "tab": 2, "price": 80000, "size": Vector3(2, 3.8, 2), "kind": "floor", "lift": 0.0},
	"dining4": {"name": "4인용 식탁", "tab": 2, "price": 90000, "size": Vector3(4.4, 1.84, 4.6), "kind": "floor", "lift": 0.0},
	"kitchen": {"name": "싱크대", "tab": 2, "price": 110000, "size": Vector3(6, 1.87893, 1.6), "kind": "floor", "lift": 0.0},
	"island": {"name": "아일랜드 조리대", "tab": 2, "price": 130000, "size": Vector3(4.4, 1.87682, 1.9), "kind": "floor", "lift": 0.0},
	"dining6": {"name": "6인용 식탁", "tab": 2, "price": 160000, "size": Vector3(5.6, 1.76, 4.6), "kind": "floor", "lift": 0.0},
	"fridge_steel": {"name": "스테인리스 냉장고", "tab": 2, "price": 240000, "size": Vector3(2.6, 4, 1.76484), "kind": "floor", "lift": 0.0, "off": Vector2(0, 0.00042)},
	"bath_free": {"name": "독립형 욕조", "tab": 2, "price": 325000, "size": Vector3(4.2, 1.46188, 1.99), "kind": "floor", "lift": 0.0, "off": Vector2(0, 0.005)},
	"dining8": {"name": "8인용 식탁", "tab": 2, "price": 400000, "size": Vector3(7, 2.392, 4.8), "kind": "floor", "lift": 0.0},

	"shoes": {"name": "신발", "tab": 3, "price": 600, "size": Vector3(2.28, 0.17, 0.64), "kind": "floor", "lift": 0.0},
	"plant_small": {"name": "작은 화분", "tab": 3, "price": 1600, "size": Vector3(0.87118, 1.4, 0.8648), "kind": "floor", "lift": 0.0, "off": Vector2(0.00213, 0.00425)},
	"wallclock": {"name": "벽시계", "tab": 3, "price": 3000, "size": Vector3(1.2, 2.1, 0.49854), "kind": "wall", "lift": 2.6, "off": Vector2(0, 0.25927)},
	"lamp_floor": {"name": "장스탠드", "tab": 3, "price": 8000, "size": Vector3(1.32, 3.55, 1.32), "kind": "floor", "lift": 0.0},
	"plant_big": {"name": "큰 화분", "tab": 3, "price": 8000, "size": Vector3(1.304, 2.806, 1.304), "kind": "floor", "lift": 0.0},
	"plant_tree": {"name": "나무 화분", "tab": 3, "price": 18000, "size": Vector3(1.6, 3, 1.6), "kind": "floor", "lift": 0.0},
	"rug_round": {"name": "원형 러그", "tab": 3, "price": 18000, "size": Vector3(6, 0.04, 6), "kind": "rug", "lift": 0.0},
	"rug_rect": {"name": "사각 러그", "tab": 3, "price": 24000, "size": Vector3(7, 0.04, 5), "kind": "rug", "lift": 0.0},
	"parasol": {"name": "파라솔", "tab": 3, "price": 80000, "size": Vector3(4.4, 4.2, 4.4), "kind": "floor", "lift": 0.0},
	"chandelier": {"name": "샹들리에", "tab": 3, "price": 450000, "size": Vector3(2.34, 1.38876, 2.06391), "kind": "top", "lift": 0.0, "low": 4.51124},
	"aquarium": {"name": "대형 수족관", "tab": 3, "price": 5000000, "size": Vector3(5.6, 3.2, 1.3), "kind": "floor", "lift": 0.0},
	# 아늑한 집 가구: 가구점이 아니라 장사꾼이 돈 받고 판다 (대표님 2026-12-26, 그림 art/gemini_raw/home_furniture_1226.png)
	"beanbag": {"name": "빈백 소파", "tab": 1, "price": 20000, "merchant": true, "size": Vector3(2.3, 1.5, 2.2), "kind": "floor", "lift": 0.0},
	"tent_tipi": {"name": "인디언 텐트", "tab": 0, "price": 35000, "merchant": true, "size": Vector3(3.2, 4, 3.2), "kind": "floor", "lift": 0.0},
	"record_player": {"name": "레코드 전축", "tab": 1, "price": 45000, "merchant": true, "size": Vector3(3, 2.6, 1.55), "kind": "floor", "lift": 0.0},
	"toy_train": {"name": "장난감 기차", "tab": 3, "price": 50000, "merchant": true, "size": Vector3(3.2, 1, 3.2), "kind": "floor", "lift": 0.0},
	"swing_chair": {"name": "그네 의자", "tab": 1, "price": 70000, "merchant": true, "size": Vector3(2.2, 4, 2.2), "kind": "floor", "lift": 0.0},
	"popcorn_cart": {"name": "팝콘 기계", "tab": 2, "price": 90000, "merchant": true, "size": Vector3(2.2, 3.3, 1.6), "kind": "floor", "lift": 0.0},
	"massage_chair": {"name": "안마의자", "tab": 1, "price": 400000, "merchant": true, "size": Vector3(2.1, 3.2, 3.2), "kind": "floor", "lift": 0.0},
	"gift_boxes": {"name": "선물 상자", "tab": 3, "price": 15000, "merchant": true, "size": Vector3(2.4, 1.8, 1.8), "kind": "floor", "lift": 0.0},
	"moon_lamp": {"name": "달 조명", "tab": 3, "price": 25000, "merchant": true, "size": Vector3(1.4, 1.7, 1.4), "kind": "floor", "lift": 0.0},
	"xmas_tree": {"name": "크리스마스트리", "tab": 3, "price": 60000, "merchant": true, "winter": true, "size": Vector3(2.4, 4, 2.4), "kind": "floor", "lift": 0.0},
	"teddy_big": {"name": "큰 곰인형", "tab": 3, "price": 120000, "merchant": true, "size": Vector3(2.6, 2.9, 2.4), "kind": "floor", "lift": 0.0},
	# 한정 동물 가구: 일일보상 7일째에 이 순서로 하나씩. 가게에서는 안 팔고, 팔아도 돈이 안 된다 (대표님 2026-12-24)
	"bed_bear": {"name": "곰 침대", "tab": 0, "price": 0, "gift": true, "size": Vector3(2.97, 2.996, 4.695), "kind": "floor", "lift": 0.0},
	"clock_owl": {"name": "부엉이 벽시계", "tab": 3, "price": 0, "gift": true, "size": Vector3(1.695, 2.086, 0.647), "kind": "wall", "lift": 2.6, "off": Vector2(0, 0.3235)},
	"sofa_cat": {"name": "고양이 소파", "tab": 1, "price": 0, "gift": true, "size": Vector3(4.209, 2.431, 2.031), "kind": "floor", "lift": 0.0},
	"fridge_penguin": {"name": "펭귄 냉장고", "tab": 2, "price": 0, "gift": true, "size": Vector3(2.1, 3.705, 1.8), "kind": "floor", "lift": 0.0},
	"table_turtle": {"name": "거북이 탁자", "tab": 1, "price": 0, "gift": true, "size": Vector3(2.599, 0.933, 3.46), "kind": "floor", "lift": 0.0},
	"lamp_giraffe": {"name": "기린 스탠드", "tab": 3, "price": 0, "gift": true, "size": Vector3(1.7, 3.53, 1.3), "kind": "floor", "lift": 0.0},
	"chair_rabbit": {"name": "토끼 안락의자", "tab": 1, "price": 0, "gift": true, "size": Vector3(2.24, 3.125, 2.001), "kind": "floor", "lift": 0.0},
	"rug_paw": {"name": "발바닥 러그", "tab": 3, "price": 0, "gift": true, "size": Vector3(4.8, 0.049, 4), "kind": "rug", "lift": 0.0},
	# 단골 선물: from 손님이 단골이 되면 준다. 장사꾼도 해마다 하나씩 판다 (대표님 2026-12-24)
	"cushion_bone": {"name": "뼈다귀 쿠션", "tab": 0, "price": 0, "gift": true, "from": "dog", "size": Vector3(1.9, 0.56, 1.1), "kind": "floor", "lift": 0.0},
	"basket_yarn": {"name": "털실 바구니", "tab": 3, "price": 0, "gift": true, "from": "gcat", "size": Vector3(1.5, 1.35, 1.4), "kind": "floor", "lift": 0.0},
	"pot_carrot": {"name": "당근 화분", "tab": 3, "price": 0, "gift": true, "from": "rabbit", "size": Vector3(1.2, 1.99, 1.31), "kind": "floor", "lift": 0.0},
	"jar_honey": {"name": "꿀단지", "tab": 2, "price": 0, "gift": true, "from": "bear", "size": Vector3(1.3, 1.65, 1.49), "kind": "floor", "lift": 0.0},
	"pot_sunflower": {"name": "해바라기 화분", "tab": 3, "price": 0, "gift": true, "from": "hamster", "size": Vector3(1.3, 2.62, 1.43), "kind": "floor", "lift": 0.0},
	"cushion_sheep": {"name": "양털 방석", "tab": 1, "price": 0, "gift": true, "from": "sheep", "size": Vector3(1.9, 1.2, 2), "kind": "floor", "lift": 0.0},
	"rocking_horse": {"name": "흔들목마", "tab": 3, "price": 0, "gift": true, "from": "horse", "size": Vector3(1.1, 2.5, 2.6), "kind": "floor", "lift": 0.0},
	"mirror_lion": {"name": "사자 거울", "tab": 3, "price": 0, "gift": true, "from": "lion", "size": Vector3(2, 2.3, 0.35), "kind": "wall", "lift": 2.4, "off": Vector2(0, 0.175)},
	"painting_tiger": {"name": "호랑이 그림", "tab": 3, "price": 0, "gift": true, "from": "tiger", "size": Vector3(2.4, 2.2, 0.2), "kind": "wall", "lift": 2.4, "off": Vector2(0, 0.1),
		"art": "res://art/home/painting_tiger.png", "face": Vector2(2.02, 1.59), "at": Vector3(0, 0.985, 0.145)},
	"pot_elephant": {"name": "코끼리 화분", "tab": 3, "price": 0, "gift": true, "from": "elephant", "size": Vector3(1.5, 2.2, 2.2), "kind": "floor", "lift": 0.0},
	"pond_turtle": {"name": "거북이 연못", "tab": 3, "price": 0, "gift": true, "from": "turtle", "size": Vector3(2.2, 0.95, 2), "kind": "floor", "lift": 0.0},
	"lamp_igloo": {"name": "이글루 무드등", "tab": 3, "price": 0, "gift": true, "from": "penguin", "size": Vector3(2.2, 1.5, 2.2), "kind": "floor", "lift": 0.0},
}

## 단골이 되면 from 손님만 가구를 준다. 사진 액자는 없앴다 (대표님 2026-12-26)
const NAMES = preload("res://shop3d/regulars.gd").NAMES
const GOODS := BASE

## 줄 가구가 없는 손님은 ""
static func gift_of(animal: String) -> String:
	for id in BASE: if BASE[id].get("from","") == animal: return id
	return ""

## 장사꾼도 파는 선물
static func on_sale() -> Array: return BASE.keys().filter(func(id): return BASE[id].has("from"))

## 장사꾼이 늘 파는 집 가구를 싼 것부터
static func carried(month: int) -> Array:
	var ids := BASE.keys().filter(func(id): return BASE[id].get("merchant",false) and (month in WINTER or not BASE[id].get("winter",false)))
	ids.sort_custom(func(a,b): return BASE[a].price < BASE[b].price)
	return ids

static func file(id: String) -> String:
	return "res://shop3d/models/homes/%s.glb" % id

static func make(id: String) -> Node3D:
	var node: Node3D = load(file(id)).instantiate()
	if id == "toy_train": node.set_script(preload("res://shop3d/home/toy_train.gd"))
	if BASE[id].has("art"):   # 틀은 모델, 안의 그림은 여기서 붙인다
		var face := MeshInstance3D.new()
		face.mesh = QuadMesh.new()
		face.mesh.size = BASE[id].face
		face.position = BASE[id].at
		var skin := StandardMaterial3D.new()
		skin.albedo_texture = load(BASE[id].art)
		skin.roughness = 1.0
		face.material_override = skin
		face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(face)
	return node

static func sale(id: String) -> int:
	return floori(GOODS[id].price * 0.5)
