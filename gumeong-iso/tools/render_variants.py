import bpy as b, os
from mathutils import Vector
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
s.render.engine='CYCLES'
s.cycles.samples=14
s.cycles.use_denoising=True
s.render.resolution_x=s.render.resolution_y=256
s.render.resolution_percentage=100
s.render.film_transparent=True
s.render.image_settings.color_mode='RGBA'
s.view_settings.view_transform='Standard'
s.world=b.data.worlds.new('fill')
s.world.color=(.48,.46,.45)
b.ops.object.camera_add()
cam=s.camera=b.context.object
cam.data.type='ORTHO'
cam.rotation_euler=(1.570796,0,0)
for pos,power,size,color in [((-3,-4,6),410,4,(1,.94,.86)),((3,-3,3),135,4,(.88,.94,1)),((0,3,5),360,3,(1,.89,.72))]:
 b.ops.object.light_add(type='AREA',location=pos)
 l=b.context.object
 l.rotation_euler=(Vector((0,0,1.5))-l.location).to_track_quat('-Z','Y').to_euler()
 l.data.energy=power
 l.data.size=size
 l.data.color=color

# Run tools/render_variants.gd in Godot first to get the in-game material overrides
# and accessory transforms, then Blender -b -P tools/render_variants.py.
import json,sys
from pathlib import Path
data=json.loads(Path('.godot/looks.json').read_text())
groups=[['dog','wdog','spotdog','blackdog','dog_chestnut','dog_honey'],
        ['gcat','wcat','blackcat','ginger','creamcat','cat_brown']]
for species in 'rabbit bear hamster sheep deer horse lion tiger cheetah elephant turtle pig otter seaotter penguin fennec arcticfox chick hen duck mallard'.split():
 groups.append([id for id in data if id==species or id.startswith(species+'_')])
for species in ('squirrel','rhino','gibbon','giraffe'):
 groups.append([id for id in data if id==species or id.startswith(species+'_')])
order=sum(groups,[])
assert sorted(order)==sorted(data)
rows=[order[i:i+12] for i in range(0,len(order),12)]
def rgb(c):
 return [((v/255+.055)/1.055)**2.4 for v in bytes.fromhex(c)]+[1]

def paint(m,c,pattern=None):
 m.use_nodes=True
 tree=m.node_tree
 socket=tree.nodes.get('Principled BSDF').inputs['Base Color']
 socket.default_value=rgb(c)
 if not pattern:return
 # Mirror guest_coat.gdshader in Blender object space (X, -Z, Y).
 def op(operation,*args):
  node=tree.nodes.new('ShaderNodeMath')
  node.operation=operation
  for i,v in enumerate(args):
   if isinstance(v,(float,int)):node.inputs[i].default_value=v
   else:tree.links.new(v,node.inputs[i])
  return node.outputs[0]
 split=tree.nodes.new('ShaderNodeSeparateXYZ')
 tree.links.new(tree.nodes.new('ShaderNodeTexCoord').outputs['Object'],split.inputs[0])
 x,z,y=split.outputs
 if pattern=='spotdog':
  def sq(v,center,r):return op('POWER',op('ABSOLUTE',op('DIVIDE',op('SUBTRACT',v,center),r)),2)
  def spot(a,h,w,r):return op('LESS_THAN',op('ADD',sq(x,a,w),sq(y,h,r)),1)
  mask=op('MAXIMUM',spot(-.46,2.04,.43,.46),spot(.91,2.47,.42,.49))
  patch='393640'
 else:
  t=op('MINIMUM',1,op('MAXIMUM',0,op('DIVIDE',op('SUBTRACT',-.35,z),.37)))
  f=op('MULTIPLY',op('MULTIPLY',t,t),op('SUBTRACT',3,op('MULTIPLY',2,t)))
  a=op('MULTIPLY',op('ADD',x,.04),3.7)
  blaze=op('MULTIPLY',.69,op('EXPONENT',op('MULTIPLY',-1,op('MULTIPLY',a,a))))
  mask=op('LESS_THAN',y,op('ADD',1.62,op('MULTIPLY',blaze,f)))
  patch='FFF9ED'
 mix=tree.nodes.new('ShaderNodeMixRGB')
 tree.links.new(mask,mix.inputs[0])
 mix.inputs[1].default_value=rgb(c)
 mix.inputs[2].default_value=rgb(patch)
 tree.links.new(mix.outputs[0],socket)

sheet='animals4' in sys.argv
if sheet:
 order=sum(groups[-4:],[])
 if 'face' in sys.argv:order=groups[-2]+['dog','gcat','bear','gibbon']
 for light in list(b.data.objects):
  if light.type=='LIGHT':b.data.objects.remove(light,do_unlink=True)
for index,id in enumerate(order):
 kind,size,colors,pieces=data[id]
 if not sheet and '--' in sys.argv and id not in sys.argv[sys.argv.index('--')+1:]:continue
 b.ops.import_scene.gltf(filepath=os.path.abspath('shop3d/models/'+kind+'.glb'))
 objs=list(b.context.selected_objects)
 body=next(o for o in objs if o.name.startswith('Body'))
 for o in objs:
  if o.type!='MESH':continue
  for slot in o.material_slots:
   key=slot.material.name.split('.')[0]
   if key in colors:
    pattern=id if o==body and (id,key) in [('spotdog','E9AD69'),('creamcat','FFF4E6')] else None
    slot.material=slot.material.copy()
    paint(slot.material,colors[key],pattern)
 for c,x,y,z,w,d,h,tilt in pieces:
  b.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=14,location=(x,y,z))
  o=b.context.object
  o.scale=(w,d,h)
  o.rotation_euler.y=-tilt
  b.ops.object.shade_smooth()
  m=b.data.materials.new('cloth')
  paint(m,c)
  o.data.materials.append(m)
  objs.append(o)
 b.context.view_layer.update()
 if sheet:
  from mathutils import Matrix
  from math import pi
  if 'staff' in sys.argv:
   b.ops.import_scene.gltf(filepath=os.path.abspath('shop3d/models/aprons/'+kind+'.glb'))
   objs.extend(b.context.selected_objects)
  for o in objs:
   for j in range(2):
    copy=o.copy()
    b.context.collection.objects.link(copy)
    x=(index%4*2+j-3.5)*2.62
    if kind=='squirrel':x+=.16 if j else -.21
    copy.matrix_world=Matrix.Translation((x,0,4.54-index//4*3.05)) @ Matrix.Rotation(j*pi/2,4,'Z') @ Matrix.Scale(size,4) @ o.matrix_world
   b.data.objects.remove(o,do_unlink=True)
  continue
 if not Path('art/regulars/'+id+'.png').exists() or '--' in sys.argv:
  pts=[o.matrix_world@v.co for o in [body]+(objs[-len(pieces):] if pieces else []) for v in o.data.vertices]
  top=max(p.z for p in pts)
  scale=max(max(abs(p.x) for p in pts)*2.16, (top-.79)*1.06)
  cam.location=(0,-8,top-scale*.46)
  cam.rotation_euler=(1.570796,0,0)
  cam.data.ortho_scale=scale
  s.render.resolution_x=s.render.resolution_y=256
  s.render.filepath=os.path.abspath('art/regulars/'+id+'.png')
  b.ops.render.render(write_still=True)
 target=Vector((0,0,1.41/size))
 cam.location=target+Vector((-1.65,-10,1.5))
 cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler()
 cam.data.ortho_scale=3.48/size
 s.render.resolution_x=s.render.resolution_y=320
 s.render.filepath=os.path.abspath('.godot/'+id+'.png')
 b.ops.render.render(write_still=True)
 for o in objs:b.data.objects.remove(o,do_unlink=True)
if sheet:
 for pos,power in [((-4,-5,7),2.1),((4,-3,3),1.0),((1,3,4),2.2)]:
  b.ops.object.light_add(type='SUN',location=pos)
  l=b.context.object
  l.data.energy=power
  l.data.angle=.55
  l.rotation_euler=(-Vector(pos)).to_track_quat('-Z','Y').to_euler()
 cam.location=(0,-35,4.35 if 'face' in sys.argv else 1.35)
 cam.data.ortho_scale=21
 s.render.film_transparent=False
 s.world.use_nodes=True
 tree=s.world.node_tree
 mix=tree.nodes.new('ShaderNodeMixRGB')
 mix.inputs[1].default_value=(.54,.52,.51,1)
 mix.inputs[2].default_value=(.952,.916,.854,1)
 tree.links.new(tree.nodes.new('ShaderNodeLightPath').outputs[0],mix.inputs[0])
 tree.links.new(mix.outputs[0],tree.nodes['Background'].inputs[0])
 s.cycles.samples=12 if 'final' in sys.argv else 3
 k=2 if 'final' in sys.argv else 1
 s.render.resolution_x=1600*k
 s.render.resolution_y=966*k
 s.render.filepath=os.path.abspath('.godot/four_staff.png' if 'staff' in sys.argv else 'outputs/animals4.png')
 if 'face' in sys.argv:
  s.render.resolution_y=490*k
  s.render.filepath=os.path.abspath('outputs/gibbon_face.png')
 b.ops.render.render(write_still=True)
else:
 Path('.godot/rows.json').write_text(json.dumps(rows))
