extends RefCounted

# 보도와주차장의 충전기 오른쪽 네 칸. 도로는 +Z, 매장은 -Z.
static var SEDAN := 13.93
static var EAGLE := 18.39
static var MAIL := 22.85
static var VAN := 27.31
static var TRUCK := 6.9
static var road := 23.43   # 도로가 시작하는 자리. 보도를 깔 때 맞춘다
const SIZE := 0.74
const AISLE := 13.7
const SHIFT := 2.67      # 주차장 앞선을 인도 끝(17.1)에 맞추려고 도로 쪽으로 옮긴 거리
const STOP := 19.65+SHIFT   # 차가 서는 자리

## 가게 단계마다 주차선 가운데를 맞춘다 (2: 중형마트, 3: 대형마트, 4: 백화점)
static func fit(stage: int) -> void:
	var dept := stage == 4
	TRUCK = 11.95 if dept else 6.9
	SEDAN = 16.93 if dept else 13.93
	EAGLE = 21.06 if dept else 18.39
	MAIL = 24.94 if dept else 22.85

# away는 주차 완료 시 0, 화면 밖에서 1. 출차 때 같은 곡선을 후진한 뒤 직진한다.
static func drive(car: Node3D, bay: float, away: float, arriving: bool, from_right := false, size := SIZE) -> float:
	var side := -1.0 if from_right else 1.0
	var bend := 0.48 if arriving else 0.58
	var u := clampf(away / bend, 0, 1)
	var radius := 2.5
	var base := STOP + (0.24 if bay == TRUCK else 0.0)
	# 오른쪽으로 가는 차는 바깥 차선, 왼쪽으로 가는 차는 가게 쪽 차선 가운데
	var straight := road + (2.4 if from_right else 6.9) - radius - base
	var distance := u * (straight + radius * PI / 2)
	var angle := maxf(0, distance - straight) / radius
	var road := maxf(0, (away - bend) / (1 - bend))
	var x := bay - side * radius * (1 - cos(angle))
	var z := base + minf(distance, straight) + radius * sin(angle)
	var turn_x := x
	if arriving:
		x = lerpf(x, 65 if from_right else -40, road * (0.2 + 0.8 * road))
	else:
		x = lerpf(x, -40 if from_right else 65, road * road)
	car.position = Vector3(x, 0.01, z)
	car.rotation.y = side * (PI / 2 - angle)
	car.scale = Vector3.ONE * size
	return x - turn_x - side * distance

# 옆문에서 차체를 따라 나온 다음 주차면 앞 보도를 걷는다.
static func walk(start: Vector3, finish: Vector3, fraction: float) -> Vector3:
	var corner := Vector3(start.x, 0, AISLE)
	var first := start.distance_to(corner)
	var d := (first + corner.distance_to(finish)) * fraction
	return start.move_toward(corner, d) if d < first else corner.move_toward(finish, d - first)
