@tool
extends EditorScenePostImport
# 색마다 나뉜 조각을 한 덩어리로 합친다 (대표님 2026-12-22: 물건·손님이 많아져도 안 끊기게).
# 모양의 UV에는 색 번호만 적고, 진짜 색은 한 줄짜리 색표 그림에 둔다. 색표만 바꾸면 옷 색이 바뀐다.
# glb를 고친 뒤 --import 하면 저절로 다시 합쳐진다.

func _post_import(scene: Node) -> Object:
	var names: Array[String] = []
	var colors: Array[Color] = []
	var finishes: Array[Color] = []
	var parts := scene.find_children("*","MeshInstance3D",true,false)
	for part in parts:
		for i in part.mesh.get_surface_count():
			var mat: StandardMaterial3D = part.mesh.surface_get_material(i)
			if _plain(mat) and not names.has(mat.resource_name):
				names.append(mat.resource_name)
				colors.append(mat.albedo_color)
				finishes.append(Color(0,mat.roughness,mat.metallic))
	sheen = preload("res://shop3d/color_sheet.gd").make(finishes)
	var shared := {}   # 재질 성질 → 재질 (색만 다르면 하나로)
	var table: ImageTexture = preload("res://shop3d/color_sheet.gd").make(colors)
	var done := {}     # 나무처럼 같은 모양을 나눠 쓰는 것은 합친 뒤에도 나눠 쓴다
	for part in parts:
		if _skip(part): continue
		if not done.has(part.mesh): done[part.mesh] = _merge(part.mesh,names,table,shared)
		part.mesh = done[part.mesh]
	scene.set_meta(&"color_names",PackedStringArray(names))
	scene.set_meta(&"colors",PackedColorArray(colors))
	return scene

# 게임이 재질 이름으로 찾아 쓰는 조각은 건드리지 않는다 (bake_shell.gd)
func _skip(_part: MeshInstance3D) -> bool:
	return false

# 밤에 켜지는 차 불빛(lighting.gd)과 색을 바꿔 칠하는 차체(underground.gd)는 이름으로 찾으므로 따로 둔다
const KEEP := ["fffdee","fff7dc","d8202c","fd3029","ff4635","paint","lamp"]

# 투명하거나 빛나는 재질은 따로 둔다
func _plain(mat: StandardMaterial3D) -> bool:
	if KEEP.has(mat.resource_name.to_lower()) or mat.vertex_color_use_as_albedo: return false
	return mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not mat.emission_enabled and mat.albedo_texture == null and mat.albedo_color.a == 1.0

# 같은 광택끼리만 묶는다. bake_finish.gd는 광택도 표에 적어 더 많이 묶는다.
var sheen: ImageTexture
func _finish(mat: StandardMaterial3D) -> String:
	return "%s|%s|%s|%s" % [mat.roughness,mat.metallic,mat.metallic_specular,mat.cull_mode]

func _polish(_mat: StandardMaterial3D) -> void:
	pass

func _merge(source: ArrayMesh, names: Array[String], table: ImageTexture, shared: Dictionary) -> ArrayMesh:
	var groups := {}
	var out := ArrayMesh.new()
	out.resource_name = source.resource_name
	for i in source.get_surface_count():
		var mat: StandardMaterial3D = source.surface_get_material(i)
		var key := "따로%d" % i
		# 모양에 직접 칠한 색(너구리 얼굴)은 합치면 지워지므로 따로 둔다 (2026-12-25)
		if _plain(mat) and not source.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR: key = _finish(mat)
		if not groups.has(key): groups[key] = []
		groups[key].append(i)
	for key in groups:
		var first: StandardMaterial3D = source.surface_get_material(groups[key][0])
		var points := PackedVector3Array()
		var normals := PackedVector3Array()
		var uvs := PackedVector2Array()
		var indices := PackedInt32Array()
		var pieces := []   # 조각마다 시작 번호와 멀리서 쓰는 간단한 모양들
		var steps := {}
		for i in groups[key]:
			var arrays := source.surface_get_arrays(i)
			var base := points.size()
			var count: int = arrays[Mesh.ARRAY_VERTEX].size()
			points.append_array(arrays[Mesh.ARRAY_VERTEX])
			normals.append_array(arrays[Mesh.ARRAY_NORMAL])
			var uv := PackedVector2Array()
			uv.resize(count)
			uv.fill(Vector2((names.find(source.surface_get_material(i).resource_name)+0.5)/maxi(1,names.size()),0.5))
			uvs.append_array(uv)
			var full := _moved(arrays[Mesh.ARRAY_INDEX],base)
			indices.append_array(full)
			var levels := []
			for lod in RenderingServer.mesh_get_surface(source.get_rid(),i).get("lods",[]):
				var bytes: PackedByteArray = lod.index_data
				var list := PackedInt32Array()
				if count > 65536: list = bytes.to_int32_array()
				else:
					list.resize(bytes.size()/2)
					for k in list.size(): list[k] = bytes.decode_u16(k*2)
				levels.append([lod.edge_length,_moved(list,base)])
				steps[lod.edge_length] = true
			pieces.append([full,levels])
		var lods := {}
		var edges := steps.keys()
		edges.sort()
		var last := indices.size()
		for edge in edges:
			var joined := PackedInt32Array()
			for piece in pieces:
				var best: PackedInt32Array = piece[0]
				var reach := 0.0
				for level in piece[1]:
					if level[0] <= edge and level[0] > reach:
						reach = level[0]
						best = level[1]
				joined.append_array(best)
			# 네 조각 중 하나는 줄어들 때만 남긴다 (단계가 너무 많으면 메모리만 먹음)
			if joined.size() > last*0.75: continue
			last = joined.size()
			lods[edge] = joined
		var merged := []
		merged.resize(Mesh.ARRAY_MAX)
		merged[Mesh.ARRAY_VERTEX] = points
		merged[Mesh.ARRAY_NORMAL] = normals
		merged[Mesh.ARRAY_TEX_UV] = uvs
		merged[Mesh.ARRAY_INDEX] = indices
		if str(key).begins_with("따로"):   # 그림 붙은 조각은 원래 그림 자리와 색을 그대로
			var own := source.surface_get_arrays(groups[key][0])
			for kind in [Mesh.ARRAY_TEX_UV,Mesh.ARRAY_COLOR,Mesh.ARRAY_TANGENT]: merged[kind] = own[kind]
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,merged,[],lods)
		if not str(key).begins_with("따로") and not shared.has(key):
			var mat: StandardMaterial3D = first.duplicate()
			mat.resource_name = "색표"
			mat.albedo_color = Color.WHITE
			mat.albedo_texture = table
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			_polish(mat)
			shared[key] = mat
		out.surface_set_material(out.get_surface_count()-1,shared.get(key,first))
	return out

func _moved(list: PackedInt32Array, base: int) -> PackedInt32Array:
	if base == 0: return list
	var out := list.duplicate()
	for k in out.size(): out[k] += base
	return out
