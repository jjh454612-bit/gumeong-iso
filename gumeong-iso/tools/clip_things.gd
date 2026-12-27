extends SceneTree
# 홍보영상 왼쪽 아래에 놓을 물건을 게임 모형으로 찍는다 (바탕은 비움): promo/things/<이름>.png
const W := "res://shop3d/models/works/"
var view := SubViewport.new()
func _initialize(): run.call_deferred()
func put(path, at: Vector3, yaw := 0.0, size := 1.0, tilt := Vector3.ZERO) -> Node3D:
	var a: Node3D = path.duplicate() if path is Node3D else load(path).instantiate()
	view.add_child(a); a.show()
	a.position = at; a.rotation_degrees = Vector3(tilt.x,yaw,tilt.z); a.scale = Vector3.ONE*size
	if path is String and path.begins_with(W) and not "Mole" in path:
		var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.roughness = 0.8
		for p in a.find_children("*","MeshInstance3D",true,false)+([a] if a is MeshInstance3D else []):
			if p.mesh.surface_get_material(0) == null or p.mesh.surface_get_format(0)&Mesh.ARRAY_FORMAT_COLOR: p.material_override = m
	return a
func boxes(n: Node3D) -> AABB:
	var out := AABB(); var first := true
	for p in n.find_children("*","MeshInstance3D",true,false)+([n] if n is MeshInstance3D else []):
		var b: AABB = p.global_transform*p.get_aabb()
		out = b if first else out.merge(b); first = false
	return out
func ground(n: Node3D, y := 0.0): n.position.y += y-boxes(n).position.y+0.0
func shoot(title: String):
	var all := AABB(); var first := true
	var cam: Camera3D = view.get_camera_3d()
	for p in view.find_children("*","MeshInstance3D",true,false):
		if not p.is_visible_in_tree(): continue
		var b: AABB = cam.global_transform.affine_inverse()*p.global_transform*p.get_aabb()
		all = b if first else all.merge(b); first = false
	cam.size = maxf(all.size.y,all.size.x*0.75)*1.06
	cam.position += cam.basis*Vector3(all.get_center().x,all.get_center().y,0)
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png("res://promo/things/%s.png" % title)
	print("그림 ",title," ",all.size)
	for c in view.get_children():
		if not c is Camera3D and not c is Light3D: c.free()
func run():
	DirAccess.make_dir_recursive_absolute("res://promo/things")
	view.size = Vector2i(1600,1200); view.transparent_bg = true; view.own_world_3d = true; view.msaa_3d = Viewport.MSAA_8X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var cam := Camera3D.new(); view.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.rotation_degrees = Vector3(-18,0,0); cam.position = Vector3(0,8,30)
	cam.environment = Environment.new(); cam.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color = Color.WHITE; cam.environment.ambient_light_energy = 0.52
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-46,-34,0); sun.light_energy = 0.42; sun.shadow_enabled = true; view.add_child(sun)
	# 공사도구
	for one in [["Bricks",Vector3(-1.1,0,0.7),18.0,1.5],["Cone",Vector3(1.75,0,0.2),0.0,1.5],["Barrier",Vector3(0.2,0,-1.6),0.0,1.15]]:
		ground(put(W+one[0]+".glb",one[1],one[2],one[3]))
	ground(put(W+"MoleHammer.glb",Vector3(0.5,0,1.5),35,2.3,Vector3(0,0,-62)))
	ground(put(W+"MoleShovel.glb",Vector3(2.35,0,-0.6),0,2.7,Vector3(0,0,14)))
	await shoot("공사")
	var source: Node3D = load("res://shop3d/courier.glb").instantiate(); root.add_child(source)
	print("너구리 속 ",source.find_children("*","Node3D",true,false).map(func(n): return n.name))
	var parcel: Node3D
	for n in source.find_children("*","Node3D",true,false):
		if "arcel" in n.name or "Box" in n.name: parcel = n; break
	if parcel:
		var top := 9.0
		for one in [[-0.95,0.0,12.0,1.2],[0.85,-0.1,-10.0,1.3],[1.55,1.25,18.0,0.8],[-0.15,1.0,6.0,1.05]]:
			var b := put(parcel,Vector3.ZERO,one[2],one[3])
			var area := boxes(b)
			b.position += Vector3(one[0],0,one[1] if one[1]!=1.0 else 0.0)-Vector3(area.get_center().x,area.position.y,area.get_center().z)
			if one[1]==1.0: b.position.y += top-0.02
			else: top = minf(top,boxes(b).end.y)
		await shoot("배달")
	for one in [["briefcase","투자"],["shopping","입점"]]:
		var f: String = "res://promo/things/"+one[0]+".glb"
		if not FileAccess.file_exists(f): continue
		var doc := GLTFDocument.new(); var state := GLTFState.new()
		assert(doc.append_from_file(ProjectSettings.globalize_path(f),state) == OK)
		var prop: Node = doc.generate_scene(state)
		view.add_child(prop)
		for m in prop.find_children("*","MeshInstance3D",true,false)+([prop] if prop is MeshInstance3D else []):   # 색은 꼭짓점에 칠해져 있다
			var coat := StandardMaterial3D.new(); coat.vertex_color_use_as_albedo = true; coat.roughness = 0.8
			m.material_override = coat
		await shoot(one[1])
	quit()
