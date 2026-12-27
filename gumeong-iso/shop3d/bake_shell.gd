@tool
extends "res://shop3d/bake_finish.gd"
# 마당과 마트 건물용. 게임이 재질 이름으로 찾아 고치는 조각(front.gd, sidewalk.gd, underground.gd)과 밤에 켜지는 등은 그대로 두고 나머지만 합친다.
const KEEP_PARTS := ["Lawn","실내바닥","바닥과벽","외벽","보도와주차장","지하주차장","카트차양"]
func _skip(part: MeshInstance3D) -> bool:
	return KEEP_PARTS.any(func(id): return String(part.name).begins_with(id))

func _plain(mat: StandardMaterial3D) -> bool:
	return not mat.resource_name in ["FFDA79","FFE39A"] and super._plain(mat)
