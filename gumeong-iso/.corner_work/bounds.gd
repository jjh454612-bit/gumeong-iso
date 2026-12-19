extends SceneTree
func _initialize(): run.call_deferred()
func run():
 print(OS.get_user_data_dir())
 for id in ["정육","채소과일","수산","베이커리","즉석반찬","유제품","과자간식","생활용품"]:
  var m=load("res://shop3d/models/corners/"+id+".glb").instantiate()
  root.add_child(m)
  var box=AABB()
  var parts=m.find_children("*","MeshInstance3D",true,false)
  for p in parts:
   var b=p.global_transform*p.get_aabb()
   box=b if p==parts[0] else box.merge(b)
  print(id," ",box," ",parts.size()," ",m.transform)
  m.free()
 quit()

