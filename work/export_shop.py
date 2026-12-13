import bpy as b, os
ctx=b.context
out=os.path.abspath('gumeong-iso/shop3d')
os.makedirs(out,exist_ok=True)
def select(objs):
 b.ops.object.select_all(action='DESELECT')
 for o in objs:o.select_set(True)
 ctx.view_layer.objects.active=objs[0]
def export(name,groups):
 parts=[]
 for label,ids in groups:
  objs=[o for c in b.data.collections if c.name[:2] in ids for o in c.objects if o.type in ('MESH','CURVE') and (o.name=='Head')==(label=='Head')]
  if ids==['03']:
   def section(o):
    if o.name in ('CarryL','CarryR'):return o.name
    if o.name.startswith(('Boot','Leg')):return 'Left' if o.location.x<0 else 'Right'
    if o.name.startswith(('Sleeve','Forearm','Paw','Thumb')):return 'CarryL' if o.location.x<0 else 'CarryR'
    return 'Uniform'
   objs=[o for o in objs if section(o)==label]
  select(objs)
  b.ops.object.convert(target='MESH')
  objs=list(ctx.selected_objects)
  for o in objs:
   if name=='courier' and label!='Tail' and len(o.data.polygons)>400:
    mod=o.modifiers.new('Game','DECIMATE')
    mod.ratio=.055 if o.name=='Head' else .105
    mod.use_collapse_triangulate=True
  b.ops.object.convert(target='MESH')
  objs=list(ctx.selected_objects)
  b.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
  b.ops.object.transform_apply(location=True,rotation=True,scale=True)
  for o in objs:
   if o.name=='Head':
    a=o.active_material
    a.use_nodes=False
    a.diffuse_color=(1,1,1,1)
    for n in list(a.node_tree.nodes):
     if n.type=='VERTEX_COLOR':a.node_tree.nodes.remove(n)
    next(n for n in a.node_tree.nodes if n.type=='BSDF_PRINCIPLED').inputs[0].default_value=(1,1,1,1)
  if len(objs)>1:b.ops.object.join()
  p=ctx.object;p.name=label
  parts.append(p)
 select(parts)
 b.ops.export_scene.gltf(filepath=out+'/'+name+'.glb',use_selection=True,export_format='GLB',export_vertex_color='ACTIVE',export_normals=True,export_texcoords=False,export_animations=False)
if '--courier-only' not in __import__('sys').argv:
 export('store',[('Floor',['07']),('LeftWall',['08']),('BackWall',['09'])])
export('courier',[('Face',['01']),('Head',['01']),('Cap',['02']),('CarryL',['03']),('CarryR',['03']),('Uniform',['03']),('Left',['03']),('Right',['03']),('Tail',['04']),('Parcel',['06'])])
