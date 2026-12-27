@tool
extends "res://shop3d/bake_colors.gd"
# 차와 관계자처럼 광택 종류가 많은 모델용: 거칠기와 금속 느낌도 색표처럼 한 줄 그림에 적어 한 덩어리로 묶는다.
func _finish(mat: StandardMaterial3D) -> String:
	return "%s|%s" % [mat.metallic_specular,mat.cull_mode]

func _polish(mat: StandardMaterial3D) -> void:
	mat.roughness = 1.0
	mat.roughness_texture = sheen
	mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	mat.metallic = 1.0
	mat.metallic_texture = sheen
	mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
