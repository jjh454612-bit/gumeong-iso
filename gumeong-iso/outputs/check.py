import bpy as b
from mathutils import Vector
b.ops.wm.read_factory_settings(use_empty=True)
for name in ['store','courier','models/delivery_van','models/cat']:
 b.ops.import_scene.gltf(filepath='shop3d/'+name+'.glb')
 objs=[o for o in b.context.selected_objects if o.type=='MESH']
 def bounds(obs):
  pts=[o.matrix_world@Vector(v) for o in obs for v in o.bound_box]
  return [[round(f(a),2) for a in zip(*pts)] for f in [min,max]]
 print(name,len(objs),bounds(objs))
 if name=='store':
  for o in sorted(objs,key=lambda o:-o.dimensions.length)[:20]: print(o.name,bounds([o]))
