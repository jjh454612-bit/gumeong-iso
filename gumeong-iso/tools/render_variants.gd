extends SceneTree
const Looks = preload("res://shop3d/guest_variants.gd")
const Names = preload("res://shop3d/regulars.gd").NAMES

func _initialize():
	if 'sheet' in OS.get_cmdline_user_args():
		compose()
	else:
		run.call_deferred()

func run():
	var data := {}
	var names := {}
	for id in Names:
		assert(not names.has(Names[id]))
		names[Names[id]] = true
		var kind := Looks.model_id(id)
		var a: Node3D = load("res://shop3d/models/"+kind+".glb").instantiate()
		Looks.dress(a,id)
		root.add_child(a)
		var colors := {}
		var pieces := []
		for m in a.find_children("*","MeshInstance3D",true,false):
			if m.mesh is SphereMesh:
				var t: Transform3D = m.global_transform
				var r := t.basis.get_scale()*.5
				pieces.append([m.mesh.material.albedo_color.to_html(false), t.origin.x,-t.origin.z,t.origin.y,r.x,r.z,r.y,atan2(t.basis.x.y,t.basis.x.x)])
			else:
				for i in m.mesh.get_surface_count():
					var mat = m.get_surface_override_material(i)
					if mat:
						var key = m.mesh.surface_get_material(i).resource_name
						colors[key] = Looks.colors_for(id)[key]
		if Looks.LOOKS.has(id):
			assert(colors == Looks.colors_for(id),id)
		data[id] = [kind,Looks.size_for(id),colors,pieces]
		if a.has_node("Tail"):
			preload("res://shop3d/tail_motion.gd").new().attach(a,kind)
		var walk := preload("res://shop3d/walk.gd").new()
		walk.bind(a,kind)
		walk.advance(.24,.1)
		assert(walk.feet.size()==2)
		if kind in ["hen","duck","squirrel","rhino","gibbon","giraffe"]:
			assert(walk.arms.size()==2 and walk.torso.has_node("TailPivot/Tail") == (kind != "gibbon"))
			assert(walk.arms[0].rotation.x != 0 and walk.feet[0].position != walk.rest[0])
		if id == "gibbon":
			for shoulder in walk.arms:
				var arm := shoulder.get_child(0) as MeshInstance3D
				var vertices := arm.mesh.get_faces()
				for step in 64:
					walk.advance(walk.stride/64.0, .1)
					var pose := arm.global_transform
					for vertex in vertices:
						assert((pose * vertex).y > 0.0, "Gibbon hand below floor")
		a.free()
	var out := FileAccess.open("res://.godot/looks.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(data, "", false))
	print("Checked ",names.size()," guests")
	quit()

func compose():
	var rows = JSON.parse_string(FileAccess.get_file_as_string("res://.godot/rows.json"))
	var sheet := Image.create_empty(320*12,320*rows.size(),false,Image.FORMAT_RGBA8)
	var palette := ["FFEDD3","E0F2EE","FFE0D6","DAEBF8"]
	for row in rows.size():
		var group_size := 6 if row == 0 else 4
		for col in rows[row].size():
			var pos := Vector2i(col*320,row*320)
			var group := floori(float(col)/group_size)
			sheet.fill_rect(Rect2i(pos,Vector2i(320,320)),Color(palette[(row*2+group)%4]))
			var pic = Image.load_from_file("res://.godot/"+rows[row][col]+".png")
			sheet.blend_rect(pic,Rect2i(0,0,320,320),pos)
	sheet.save_png("res://outputs/variants2.png")
	quit()

