extends Node3D

# 원점은 손잡이를 잡은 기사 발밑, 진행 방향은 +Z.
const DECK := Vector3(0,0.34,1.59)
const RADIUS := 0.116
var tires: Array[Node3D] = []

func build(shop) -> void:
	hide()
	shop.block(self,Vector3(0,0.27,1.59),Vector3(1.49,0.12,1.62),"dc5034")
	shop.block(self,Vector3(0,0.337,1.59),Vector3(1.41,0.02,1.54),"fff0c8")
	for side in [-1,1]:
		shop.block(self,Vector3(0.67*side,0.58,0.79),Vector3(0.07,0.7,0.07),"93adb2")
		for z in [1.01,2.17]:
			var tire: Node3D = shop.model("van_tire",self)
			tire.position = Vector3(0.59*side,RADIUS,z)
			tire.rotation.y = PI/2
			tire.scale = Vector3.ONE*RADIUS/0.599
			tires.append(tire)
	shop.block(self,Vector3(0,0.92,0.79),Vector3(1.42,0.095,0.095),"313340")

## 손잡이 쪽 사람 자리와 짐칸 자리로 세운다 (직원이 끌 때)
func place(hand: Vector3, deck: Vector3) -> void:
	var distance := position.distance_to(hand)
	position = hand
	rotation.y = atan2(deck.x-hand.x,deck.z-hand.z)
	if distance < 1.0:
		for tire in tires: tire.rotation.z -= distance/RADIUS

## 짐칸 아래에서 n번째 상자 자리
func slot(n: int) -> Transform3D:
	return global_transform.orthonormalized()*Transform3D(Basis.IDENTITY,DECK+Vector3.UP*0.68*n)

func push(driver: Node3D, shoulders: Array) -> void:
	var distance := position.distance_to(driver.position)
	position = driver.position
	rotation.y = driver.rotation.y
	for tire in tires: tire.rotation.z += distance/RADIUS
	# 상체의 걸음 흔들림을 상쇄해 양손을 가로대에 고정한다.
	for i in shoulders.size():
		var arm: Node3D = shoulders[i]
		arm.global_transform = global_transform * Transform3D(Basis.IDENTITY,Vector3(-0.49 if i==0 else 0.49,1.04,0.145))

func release(shoulders: Array) -> void:
	for i in shoulders.size():
		shoulders[i].transform = Transform3D(Basis.IDENTITY,Vector3(-0.49 if i==0 else 0.49,0.44,0.065))
