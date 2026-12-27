extends Node3D
## 장난감 기차: 기차 세 칸이 철길을 따라 돈다 (모델의 회전축이 철길 가운데)
var cars := []
func _ready() -> void: cars = find_children("Car*","Node3D",true,false)
func _process(dt: float) -> void:
	if is_visible_in_tree(): for car in cars: car.rotation.y += dt*0.6
