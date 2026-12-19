extends RefCounted

# 보도와주차장의 충전기 오른쪽 네 칸. 도로는 +Z, 매장은 -Z.
const SEDAN := 13.93
const EAGLE := 18.39
const MAIL := 22.85
const VAN := 27.31
const SIZE := 0.74
const AISLE := 13.7

# away는 주차 완료 시 0, 화면 밖에서 1. 출차 때 같은 곡선을 후진한 뒤 직진한다.
static func drive(car: Node3D, bay: float, away: float, arriving: bool, from_right := false) -> float:
	if car.has_meta("curb_stop"):
		# 대형마트에는 주차면이 없으므로 승하차 때만 인도에 나란히 붙인다.
		var stop: float = car.get_meta("curb_stop")
		var edge := 65.0 if arriving == from_right else -40.0
		var offset := (edge-stop) * away * away
		var turn := smoothstep(0.0,10.0,absf(offset))
		car.position = Vector3(stop+offset,0.01,19.0+5.6*turn)
		car.rotation.y = (-1 if arriving == from_right else 1)*0.65*sin(PI*turn)
		car.scale = Vector3.ONE * SIZE
		return -offset if from_right else offset
	var side := -1.0 if from_right else 1.0
	var bend := 0.48 if arriving else 0.58
	var u := clampf(away / bend, 0, 1)
	var radius := 2.5
	var straight := 2.9
	var distance := u * (straight + radius * PI / 2)
	var angle := maxf(0, distance - straight) / radius
	var road := maxf(0, (away - bend) / (1 - bend))
	var x := bay - side * radius * (1 - cos(angle))
	var z := 19.65 + minf(distance, straight) + radius * sin(angle)
	var turn_x := x
	if arriving:
		x = lerpf(x, 65 if from_right else -40, road * (0.2 + 0.8 * road))
	else:
		x = lerpf(x, -40 if from_right else 65, road * road)
	car.position = Vector3(x, 0.01, z)
	car.rotation.y = side * (PI / 2 - angle)
	car.scale = Vector3.ONE * SIZE
	return x - turn_x - side * distance

# 옆문에서 차체를 따라 나온 다음 주차면 앞 보도를 걷는다.
static func walk(start: Vector3, finish: Vector3, fraction: float) -> Vector3:
	var corner := Vector3(start.x, 0, AISLE)
	var first := start.distance_to(corner)
	var d := (first + corner.distance_to(finish)) * fraction
	return start.move_toward(corner, d) if d < first else corner.move_toward(finish, d - first)
